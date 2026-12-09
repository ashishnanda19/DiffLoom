import Foundation
import GRDB

extension SessionDatabase {
    /// A session's shell commands. One with a "finished" event ran; one without was
    /// refused or failed. A command the session is still on is left out.
    public func commands(sessionID: String) throws(DatabaseFailure) -> [ShellCommand] {
        let events: [NormalizedEvent]
        do {
            events = try queue.read { db in
                try Row.fetchAll(
                    db, sql: "SELECT json FROM events WHERE sessionId = ? ORDER BY ts, id",
                    arguments: [sessionID]
                ).compactMap { row in
                    let json: Data = row["json"]
                    return try? JSONDecoder().decode(NormalizedEvent.self, from: json)
                }
            }
        } catch {
            throw .read(String(describing: error))
        }

        var waiting: [(command: String, index: Int)] = []
        var commands: [ShellCommand] = []
        for (index, event) in events.enumerated() where event.tool == .shell {
            guard let command = event.command else { continue }
            if event.event == .preToolUse {
                waiting.append((command, index))
            } else if event.event == .postToolUse {
                if let match = waiting.firstIndex(where: { $0.command == command }) {
                    waiting.remove(at: match)
                }
                commands.append(ShellCommand(sessionID: sessionID, command: command, ran: true))
            }
        }
        // Moved on means something happened after, other than asking permission.
        let over = events.lastIndex { $0.event != .needsInput } ?? 0
        commands += waiting.filter { $0.index < over }.map {
            ShellCommand(sessionID: sessionID, command: $0.command, ran: false)
        }
        return commands
    }
}
