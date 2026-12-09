import DiffloomCore
import Foundation
import Observation
import os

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
    /// How many setup test events the listener has heard (see `ConnectionTest`).
    private(set) var testEvents = 0
    /// The row picked in the Sessions window, and the report on what it changed.
    var selection: Session.ID?
    private(set) var changes = ""
    private var database: SessionDatabase?
    let review: ReviewModel

    private static let limit = 200
    private var nextID = 0
    private var listener: EventListener?
    private var intake: Intake?
    private var backoff = Backoff()
    private var stopping = false
    private let token = UUID().uuidString + UUID().uuidString
    private let paths: SupportPaths
    private let logger = Logger(subsystem: "com.example.diffloom", category: "capture")
    /// Every read and write of the log happens here, one at a time.
    private let queue = DispatchQueue(label: "com.example.diffloom.capture")

    init(paths: SupportPaths, review: ReviewModel = ReviewModel()) {
        self.paths = paths
        self.review = review
    }

    func start() {
        let paths = paths
        do {
            try paths.prepare()
        } catch {
            problem = "Not listening: \(error)"
            return
        }
        let intake = Intake(path: paths.database.path)
        self.intake = intake
        database = intake.database
        if let database {
            review.start(database: database, settings: paths.riskConfig, backups: paths.backups)
        } else {
            problem = "The database could not be opened."
        }
        if let aside = intake.setAside {
            problem = "The database could not be read. It was kept as \(aside.lastPathComponent) and a new one started."
        }
        startListener(first: true)
        scheduleCleanup()
        scheduleSpoolDrain()
    }

    /// Starts the listener. When it fails, the connection files are removed (so the shim
    /// spools instead of waiting on a dead port) and it is started again after a growing
    /// pause. Events that arrive meanwhile wait in the spool and are replayed.
    private func startListener(first: Bool) {
        guard !stopping, let intake else { return }
        let paths = paths
        let queue = queue
        let limit = Self.limit
        let log = RawLog(url: paths.rawLog)
        let logger = logger
        do {
            let listener = try EventListener(token: token, queue: queue) { [weak self] agent, payload in
                let event = RawEvent(receivedAt: Date(), agent: agent, payload: payload)
                do {
                    try log.append(event)
                } catch {
                    logger.error("log: \(String(describing: error), privacy: .private)")
                    return false
                }
                let sessions = intake.take([event], live: true)
                let isTest = ConnectionTest.isTest(event)
                Task { @MainActor in
                    self?.add([event], sessions)
                    if isTest { self?.testEvents += 1 }
                }
                return true
            }
            self.listener = listener
            let token = token
            listener.start(
                ready: { [weak self] port in
                    // Runs on `queue`, so new events wait until the old ones are in.
                    let earlier = first ? log.recent(limit) : []
                    var waiting: [RawEvent] = []
                    do {
                        waiting = try Spool.replay(from: paths.spool, into: log)
                    } catch {
                        logger.error("spool: \(String(describing: error), privacy: .private)")
                    }
                    intake.rebuild()
                    let sessions = intake.take(waiting, live: false)
                    var written = true
                    do {
                        try paths.writePrivate(token, to: paths.token)
                        try paths.writePrivate(String(port), to: paths.port)
                    } catch {
                        written = false
                        logger.error("connection files: \(String(describing: error), privacy: .private)")
                    }
                    Task { @MainActor in
                        self?.listenerReady(earlier + waiting, sessions, written: written)
                    }
                },
                failed: { [weak self] message in
                    Task { @MainActor in self?.listenerFailed(message) }
                })
        } catch {
            listenerFailed(error.localizedDescription)
        }
    }

    private func listenerReady(_ events: [RawEvent], _ sessions: [Session], written: Bool) {
        backoff.becameReady(at: Date())
        add(events, sessions)
        if !written {
            problem = "Could not write the connection files."
        } else if problem?.hasPrefix("Not listening") == true {
            problem = nil
        }
    }

    private func listenerFailed(_ message: String) {
        guard !stopping else { return }
        listener?.stop()
        listener = nil
        removeConnectionFiles()
        let delay = backoff.delayAfterFailure(at: Date())
        logger.error("listener failed: \(message, privacy: .public); restart in \(delay, privacy: .public) s")
        problem = "Not listening: \(message) Trying again in \(Int(delay)) s."
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            self?.startListener(first: false)
        }
    }

    /// For the Debug menu: makes the listener fail the way a system error would.
    func simulateListenerFailure() {
        listener?.simulateFailure()
    }

    /// The shim waits one second for the app. When the app is busy, an event goes to the
    /// spool even though the app is running, and would sit there until the next launch. So
    /// the spool is emptied every few seconds as well as at launch.
    private func scheduleSpoolDrain() {
        let (paths, logger, queue) = (paths, logger, queue)
        let log = RawLog(url: paths.rawLog)
        Task { @MainActor [weak self] in
            while !Task.isCancelled, let self, !self.stopping {
                try? await Task.sleep(for: .seconds(5))
                guard let intake = self.intake else { continue }
                queue.async {
                    guard !Spool.pending(in: paths.spool).isEmpty else { return }
                    var waiting: [RawEvent] = []
                    do {
                        waiting = try Spool.replay(from: paths.spool, into: log)
                    } catch {
                        logger.error("spool drain: \(String(describing: error), privacy: .private)")
                    }
                    guard !waiting.isEmpty else { return }
                    let sessions = intake.take(waiting, live: false)
                    logger.info("drained \(waiting.count) spooled events")
                    Task { @MainActor in self.add(waiting, sessions) }
                }
            }
        }
    }

    /// Prunes at launch and then once a day.
    private func scheduleCleanup() {
        let log = RawLog(url: paths.rawLog)
        Task { @MainActor [weak self] in
            while !Task.isCancelled, let self {
                if let intake = self.intake {
                    self.queue.async { intake.prune(log: log) }
                }
                try? await Task.sleep(for: .seconds(24 * 60 * 60))
            }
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
        stopping = true
        listener?.stop()
        removeConnectionFiles()
    }

    private func removeConnectionFiles() {
        for url in [paths.port, paths.token] where FileManager.default.fileExists(atPath: url.path) {
            do { try FileManager.default.removeItem(at: url) } catch {
                logger.error("remove \(url.lastPathComponent, privacy: .public): \(String(describing: error), privacy: .private)")
            }
        }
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
