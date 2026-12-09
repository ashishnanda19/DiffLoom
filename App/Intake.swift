import DiffloomCore
import Foundation
import os

/// Hands raw events to the recorder. Used on the capture queue only, which is what
/// makes it safe to share. A database problem is logged and never stops capture.
final class Intake: @unchecked Sendable {
    let database: SessionDatabase?
    /// Where an unreadable database was moved, so the user can be told.
    let setAside: URL?
    private let recorder: ChangeRecorder?
    private let logger = Logger(subsystem: "com.example.diffloom", category: "capture")

    init(path: String) {
        var opened: OpenedDatabase?
        do {
            opened = try SessionDatabase.openOrRecover(path: path, now: Date())
        } catch {
            logger.error("open: \(String(describing: error), privacy: .private)")
        }
        database = opened?.database
        setAside = opened?.setAside
        recorder = opened.map { ChangeRecorder(database: $0.database) }
        if let setAside {
            logger.error("database unreadable, kept as \(setAside.lastPathComponent, privacy: .public)")
        }
    }

    func rebuild() {
        do {
            try database?.rebuild(now: Date())
        } catch {
            logger.error("rebuild: \(String(describing: error), privacy: .private)")
        }
    }

    /// Records the events and returns every session as it now stands. `live` is false
    /// for events that waited in the spool while the app was closed.
    func take(_ events: [RawEvent], live: Bool) -> [Session] {
        guard let database, let recorder else { return [] }
        for raw in events {
            do {
                if try !recorder.ingest(raw, live: live, now: Date()) {
                    let name = EventSummary(raw).eventName ?? "unreadable"
                    logger.info("ignored \(name, privacy: .public)")
                }
            } catch {
                logger.error("record: \(String(describing: error), privacy: .private)")
            }
        }
        do {
            return try database.sessions(now: Date())
        } catch {
            logger.error("sessions: \(String(describing: error), privacy: .private)")
            return []
        }
    }

    /// Drops what is older than 30 days. Call on the capture queue.
    func prune(log: RawLog) {
        do {
            let done = try database?.prune(now: Date())
            let lines = try log.prune(now: Date())
            logger.info("pruned \(done?.sessions ?? 0) sessions, \(done?.events ?? 0) events, \(lines) log lines")
        } catch {
            logger.error("prune: \(String(describing: error), privacy: .private)")
        }
    }
}
