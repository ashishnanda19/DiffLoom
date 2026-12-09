import DiffloomCore
import Foundation
import Observation

/// Glue between the listener, the files and the views.
@MainActor
@Observable
final class CaptureModel {
    struct Row: Identifiable {
        let id: Int
        let summary: EventSummary
    }

    /// The newest events, newest first.
    private(set) var rows: [Row] = []
    private(set) var sessions: [Session] = []
    private(set) var problem: String?
    /// The row picked in the Sessions window, and the report on what it changed.
    var selection: Session.ID?
    private(set) var changes = ""
    private var database: SessionDatabase?
    let review: ReviewModel

    private static let limit = 200
    private var nextID = 0
    private var listener: EventListener?
    private let paths: SupportPaths
    /// Every read and write of the log happens here, one at a time.
    private let queue = DispatchQueue(label: "com.example.diffloom.capture")

    init(paths: SupportPaths, review: ReviewModel = ReviewModel()) {
        self.paths = paths
        self.review = review
    }

    func start() {
        let paths = paths
        let queue = queue
        let limit = Self.limit
        let log = RawLog(url: paths.rawLog)
        let token = UUID().uuidString + UUID().uuidString
        do {
            try paths.prepare()
            let intake = Intake(path: paths.database.path)
            database = intake.database
            if let database {
                review.start(database: database, settings: paths.riskConfig, backups: paths.backups)
            } else {
                problem = "The database could not be opened."
            }
            let listener = try EventListener(token: token, queue: queue) { [weak self] agent, payload in
                let event = RawEvent(receivedAt: Date(), agent: agent, payload: payload)
                guard (try? log.append(event)) != nil else { return false }
                let sessions = intake.take([event], live: true)
                Task { @MainActor in self?.add([event], sessions) }
                return true
            }
            self.listener = listener
            listener.start(
                ready: { [weak self] port in
                    // Runs on `queue`, so new events wait until the old ones are in.
                    let earlier = log.recent(limit)
                    let waiting = (try? Spool.replay(from: paths.spool, into: log)) ?? []
                    intake.rebuild()
                    let sessions = intake.take(waiting, live: false)
                    let written =
                        (try? paths.writePrivate(token, to: paths.token)) != nil
                        && (try? paths.writePrivate(String(port), to: paths.port)) != nil
                    Task { @MainActor in
                        self?.add(earlier + waiting, sessions)
                        if !written { self?.problem = "Could not write the connection files." }
                    }
                },
                failed: { [weak self] message in
                    Task { @MainActor in self?.problem = "Not listening: \(message)" }
                })
        } catch {
            problem = "Not listening: \(error.localizedDescription)"
        }
    }

    /// Works out the selected session's changes. Off the capture queue, so a long diff
    /// never delays a hook.
    func loadChanges() {
        guard let database, let id = selection else {
            changes = "Pick a session in the Sessions window first."
            return
        }
        changes = "Reading changes…"
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let text = DiffService(database: database).report(sessionID: id)
            Task { @MainActor in
                if self?.selection == id { self?.changes = text }
            }
        }
    }

    /// Removes the connection files, so the shim stops trying a closed port.
    func stop() {
        try? FileManager.default.removeItem(at: paths.port)
        try? FileManager.default.removeItem(at: paths.token)
    }

    private func add(_ events: [RawEvent], _ latest: [Session]) {
        sessions = latest
        review.eventArrived()
        for event in events {
            rows.insert(Row(id: nextID, summary: EventSummary(event)), at: 0)
            nextID += 1
        }
        rows.sort { ($0.summary.time, $0.id) > ($1.summary.time, $1.id) }
        if rows.count > Self.limit { rows.removeLast(rows.count - Self.limit) }
    }
}
