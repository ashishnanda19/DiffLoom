import DiffloomCore
import Foundation
import Observation
import os

/// Keeps the board up to date: rebuilds it off the main thread, at most once per
/// 500 ms burst of events. The buttons' work is in `ReviewModel+Actions`.
@MainActor
@Observable
final class ReviewModel {
    private(set) var board: ReviewBoard
    /// A path inside the group that is open in the panel.
    var openGroup: String?
    /// The file shown in the diff window.
    var diffPath: String?
    /// The group in the Send back window.
    var sendBackPath: String?
    private(set) var failure: String?
    /// What the last action did, shown in the panel.
    var message: String?
    /// The revert "Undo last revert" would undo.
    private(set) var lastRevert: Backup?
    /// The AI review of each group, by group id. Empty until the button is pressed.
    var aiStates: [String: AIState] = [:]

    var database: SessionDatabase?
    var actions: ReviewActions?
    /// Raises banners for the notices each new board earns.
    var notifier: Notifier?
    private var noticeSnapshot: NoticeSnapshot?
    private var loader: BoardLoader?
    private var waiting = false
    private var running = false
    private var again = false
    private var timer: Task<Void, Never>?
    nonisolated let logger = Logger(subsystem: "com.example.diffloom", category: "review")
    /// Group, risk and diff work happens on `queue`, never on the main thread.
    private let queue = DispatchQueue(label: "com.example.diffloom.review", qos: .userInitiated)
    /// Reverts, undo and editor launches wait here, so they never delay a rebuild.
    let actionQueue = DispatchQueue(label: "com.example.diffloom.actions", qos: .userInitiated)
    /// An AI review takes up to two minutes: it has its own queue.
    let aiQueue = DispatchQueue(label: "com.example.diffloom.ai", qos: .userInitiated)

    init(board: ReviewBoard = .empty) {
        self.board = board
    }

    func start(database: SessionDatabase, settings: URL, backups: URL) {
        self.database = database
        actions = ReviewActions(database: database, backups: backups)
        loader = BoardLoader(database: database, settings: settings)
        refresh()
        // Quiet sessions turn stale with time, not with events.
        timer = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(30))
                self?.refresh()
            }
        }
    }

    /// An event came in. The first of a burst starts a 500 ms wait; the rest ride along.
    func eventArrived() {
        guard !waiting else { return }
        waiting = true
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(500))
            self?.waiting = false
            self?.refresh()
        }
    }

    func refresh() {
        guard let loader else { return }
        guard !running else {
            again = true
            return
        }
        running = true
        let actions = actions
        queue.async { [weak self] in
            let started = ContinuousClock.now
            let result = Result { try loader.board(now: Date()) }
            let took = started.duration(to: .now)
            let last = actions?.lastRevert()
            Task { @MainActor in self?.finish(result, last: last, took: took) }
        }
    }

    /// Takes finished work out of the review. Nothing is deleted.
    func clear() {
        guard let database else { return }
        openGroup = nil
        queue.async { [weak self] in
            do {
                try database.clear(at: Date())
            } catch {
                self?.logger.error("clear: \(String(describing: error), privacy: .private)")
            }
            Task { @MainActor in self?.refresh() }
        }
    }

    private func finish(_ result: Result<ReviewBoard, any Error>, last: Backup?, took: Duration) {
        running = false
        lastRevert = last
        switch result {
        case .success(let board):
            if board != self.board {
                self.board = board
                // Counts only: nothing about the user's files or prompts is logged.
                let dot = board.worst?.rawValue ?? "none"
                let ms = took.components.attoseconds / 1_000_000_000_000_000 + took.components.seconds * 1000
                logger.info(
                    "board: \(board.cards.count) groups, \(board.readyCount) ready, \(board.chips.count) sessions, dot \(dot, privacy: .public), \(ms) ms"
                )
            }
            failure = nil
            let quiet = !Notifier.isOn || Notifier.isQuiet
            let result = NotificationPlanner.next(previous: noticeSnapshot, board: board, quiet: quiet)
            noticeSnapshot = result.snapshot
            notifier?.post(result.notices)
        case .failure(let error):
            failure = "Could not read the review: \(error.localizedDescription)"
            logger.error("board: \(String(describing: error), privacy: .private)")
        }
        if again {
            again = false
            refresh()
        }
    }
}
