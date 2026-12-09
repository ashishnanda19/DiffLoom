import Foundation
import GRDB

/// A file as it was before a session first changed it (amendments A1 and A2).
public struct Snapshot: Equatable, Sendable {
    public let existed: Bool
    /// Nil when the file did not exist, or was too large to keep.
    public let content: Data?

    public init(existed: Bool, content: Data?) {
        self.existed = existed
        self.content = content
    }
}

extension SessionDatabase {
    public func session(id: String) throws(DatabaseFailure) -> Session? {
        do {
            return try queue.read { db in try Self.session(db, id: id) }
        } catch {
            throw .read(String(describing: error))
        }
    }

    /// Records where a session works. Each value is set once and never moved (A3).
    public func setRepo(sessionID: String, repo: Repo, baseline: String?) throws(DatabaseFailure) {
        try write(
            """
            UPDATE sessions SET repoRoot = COALESCE(repoRoot, ?),
              commonDir = COALESCE(commonDir, ?), baselineCommit = COALESCE(baselineCommit, ?)
            WHERE id = ?
            """, [repo.root, repo.commonDir, baseline, sessionID])
    }

    /// The latest copy wins until the session has actually changed the file; after that
    /// the copy is fixed. So a refused or failed edit leaves nothing stale behind.
    public func keep(_ snapshot: Snapshot, sessionID: String, path: String) throws(DatabaseFailure) {
        try write(
            """
            INSERT INTO snapshots(sessionId, path, existed, content) VALUES (?,?,?,?)
            ON CONFLICT(sessionId, path) DO UPDATE
              SET existed = excluded.existed, content = excluded.content
              WHERE NOT EXISTS (SELECT 1 FROM touches t
                WHERE t.sessionId = excluded.sessionId AND t.path = excluded.path)
            """, [sessionID, path, snapshot.existed, snapshot.content])
    }

    public func snapshot(sessionID: String, path: String) throws(DatabaseFailure) -> Snapshot? {
        do {
            return try queue.read { db in
                try Row.fetchOne(
                    db, sql: "SELECT existed, content FROM snapshots WHERE sessionId = ? AND path = ?",
                    arguments: [sessionID, path]
                ).map { Snapshot(existed: $0["existed"], content: $0["content"]) }
            }
        } catch {
            throw .read(String(describing: error))
        }
    }

    /// Notes a change that no edit tool reported: a shell command made it.
    public func addTouch(
        sessionID: String, path: String, tool: String, turnID: String? = nil, time: Date
    ) throws(DatabaseFailure) {
        try write(
            "INSERT INTO touches(sessionId, path, ts, tool, turnID, ranges) VALUES (?,?,?,?,?,'[]')",
            [sessionID, path, time.timeIntervalSince1970, tool, turnID])
    }

    /// Whether any session is already recorded as changing this file at or after `time`.
    public func touched(path: String, since time: Date) throws(DatabaseFailure) -> Bool {
        do {
            return try queue.read { db in
                try Int.fetchOne(
                    db, sql: "SELECT 1 FROM touches WHERE path = ? AND ts >= ?",
                    arguments: [path, time.timeIntervalSince1970]) != nil
            }
        } catch {
            throw .read(String(describing: error))
        }
    }

    private func write(_ sql: String, _ arguments: StatementArguments) throws(DatabaseFailure) {
        do {
            try queue.write { db in try db.execute(sql: sql, arguments: arguments) }
        } catch {
            throw .write(String(describing: error))
        }
    }
}
