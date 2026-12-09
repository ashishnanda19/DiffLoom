import DiffloomCore
import Foundation
import Observation
import os

/// Keeps the board up to date: rebuilds it off the main thread, at most once per
/// 500 ms burst of events.
@MainActor
@Observable
final class ReviewModel {
    private(set) var board: ReviewBoard
    /// A path inside the group that is open in the panel.
    var openGroup: String?
    /// The file shown in the diff window.
    var diffPath: String?
    private(set) var failure: String?

    private var database: SessionDatabase?
    private var loader: BoardLoader?
    private var waiting = false
    private var running = false
    private var again = false
    private var timer: Task<Void, Never>?
    private let logger = Logger(subsystem: "com.example.diffloom", category: "review")
    private let queue = DispatchQueue(label: "com.example.diffloom.review", qos: .userInitiated)

    init(board: ReviewBoard = .empty) {
        self.board = board
    }

    /// Group, risk and diff work happens on `queue`, never on the main thread.
    func start(database: SessionDatabase, settings: URL) {
        self.database = database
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
        queue.async { [weak self] in
            let started = ContinuousClock.now
            let result = Result { try loader.board(now: Date()) }
            let took = started.duration(to: .now)
            Task { @MainActor in self?.finish(result, took: took) }
        }
    }

    /// Takes finished work out of the review. Nothing is deleted.
    func clear() {
        guard let database else { return }
        openGroup = nil
        queue.async { [weak self] in
            try? database.clear(at: Date())
            Task { @MainActor in self?.refresh() }
        }
    }

    private func finish(_ result: Result<ReviewBoard, any Error>, took: Duration) {
        running = false
        switch result {
        case .success(let board):
            if board != self.board {
                self.board = board
                // Counts only: nothing about the user's files or prompts is logged.
                let dot = board.worst?.rawValue ?? "none"
                logger.info(
                    "board: \(board.cards.count) groups, \(board.readyCount) ready, \(board.chips.count) sessions, dot \(dot, privacy: .public), \(took.components.attoseconds / 1_000_000_000_000_000 + took.components.seconds * 1000) ms"
                )
            }
            failure = nil
        case .failure(let error):
            failure = "Could not read the review: \(error.localizedDescription)"
        }
        if again {
            again = false
            refresh()
        }
    }
}
