import DiffloomCore
import Foundation
import os

/// Hands raw events to the recorder. Used on the capture queue only, which is what
/// makes it safe to share. A database problem is logged and never stops capture.
final class Intake: @unchecked Sendable {
    let database: SessionDatabase?
    private let recorder: ChangeRecorder?
    private let logger = Logger(subsystem: "com.example.diffloom", category: "capture")

    init(path: String) {
        let database = try? SessionDatabase(path: path)
        self.database = database
        recorder = database.map { ChangeRecorder(database: $0) }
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
        return (try? database.sessions(now: Date())) ?? []
    }
}
