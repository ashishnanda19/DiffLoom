import Foundation
import GRDB

/// How much history Diffloom keeps.
public enum Retention {
    public static let days = 30

    public static func cutoff(now: Date) -> Date {
        now.addingTimeInterval(-TimeInterval(days) * 24 * 60 * 60)
    }
}

/// What a pruning removed, for the log.
public struct Pruned: Equatable, Sendable {
    public var sessions = 0
    public var events = 0
}

extension SessionDatabase {
    /// Deletes every session whose last event is older than 30 days, with its events,
    /// file touches and before-copies, and AI results older than that. A session that is
    /// still active keeps all of its history, so a rebuild from the events stays exact.
    @discardableResult
    public func prune(now: Date) throws(DatabaseFailure) -> Pruned {
        let cutoff = Retention.cutoff(now: now).timeIntervalSince1970
        do {
            return try queue.write { db in
                let old = try String.fetchAll(
                    db, sql: "SELECT id FROM sessions WHERE lastEventAt < ?", arguments: [cutoff])
                var pruned = Pruned(sessions: old.count)
                for id in old {
                    try db.execute(sql: "DELETE FROM events WHERE sessionId = ?", arguments: [id])
                    pruned.events += db.changesCount
                    try db.execute(sql: "DELETE FROM touches WHERE sessionId = ?", arguments: [id])
                    try db.execute(sql: "DELETE FROM snapshots WHERE sessionId = ?", arguments: [id])
                    try db.execute(sql: "DELETE FROM sessions WHERE id = ?", arguments: [id])
                }
                try db.execute(sql: "DELETE FROM ai_review WHERE at < ?", arguments: [cutoff])
                return pruned
            }
        } catch {
            throw .write(String(describing: error))
        }
    }
}

extension RawLog {
    /// Rewrites the log without events older than 30 days. A line that is not an event is
    /// dropped too. The new file replaces the old in one step. Call it from the same queue
    /// as `append`.
    @discardableResult
    public func prune(now: Date, chunk: Int = 1 << 20) throws(StoreError) -> Int {
        let cutoff = Retention.cutoff(now: now)
        let files = FileManager.default
        guard files.fileExists(atPath: url.path) else { return 0 }
        let temporary = url.deletingLastPathComponent().appending(path: ".diffloom-\(UUID().uuidString).tmp")
        guard files.createFile(atPath: temporary.path, contents: nil, attributes: [.posixPermissions: 0o600])
        else { throw .cannotWrite(temporary.path) }
        var removed = 0
        do {
            let reader = try FileHandle(forReadingFrom: url)
            let writer = try FileHandle(forWritingTo: temporary)
            defer { try? reader.close(); try? writer.close() }
            var carry = Data()
            func keep(_ line: Data) throws {
                if let event = RawEvent(logLine: line), event.receivedAt >= cutoff {
                    try writer.write(contentsOf: line + [0x0A])
                } else if !line.isEmpty {
                    removed += 1
                }
            }
            while let block = try reader.read(upToCount: chunk), !block.isEmpty {
                carry.append(block)
                while let end = carry.firstIndex(of: 0x0A) {
                    try keep(Data(carry[carry.startIndex..<end]))
                    carry = Data(carry[carry.index(after: end)...])
                }
            }
            try keep(carry)
            guard rename(temporary.path, url.path) == 0 else { throw StoreError.cannotWrite(url.path) }
        } catch {
            try? files.removeItem(at: temporary)
            throw .cannotWrite(url.path)
        }
        return removed
    }
}
