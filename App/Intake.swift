import DiffloomCore
import Foundation
import os

/// Hands raw events to the database. Used on the capture queue only. A database
/// problem is logged and never stops events being captured.
struct Intake: Sendable {
    let database: SessionDatabase?
    private let logger = Logger(subsystem: "com.example.diffloom", category: "capture")

    init(path: String) {
        database = try? SessionDatabase(path: path)
    }

    func rebuild() {
        do {
            try database?.rebuild(now: Date())
        } catch {
            logger.error("rebuild: \(String(describing: error), privacy: .private)")
        }
    }

    /// Records the events and returns every session as it now stands.
    func take(_ events: [RawEvent]) -> [Session] {
        guard let database else { return [] }
        for raw in events {
            do {
                if try !database.ingest(raw, now: Date()) {
                    let name = EventSummary(raw).eventName ?? "unreadable"
                    logger.info("ignored \(name, privacy: .public)")
                }
            } catch {
                logger.error("record: \(String(describing: error), privacy: .private)")
            }
        }
        return (try? database.sessions(now: Date())) ?? []
    }
}
