import Foundation
import GRDB

extension SessionDatabase {
    private static let clearedKey = "clearedAt"

    /// When the user last pressed Clear.
    public func clearedAt() throws(DatabaseFailure) -> Date? {
        do {
            return try queue.read { db in
                try Double.fetchOne(
                    db, sql: "SELECT value FROM settings WHERE key = ?", arguments: [Self.clearedKey]
                ).map(Date.init(timeIntervalSince1970:))
            }
        } catch {
            throw .read(String(describing: error))
        }
    }

    /// Takes finished work out of the review. Nothing is deleted.
    public func clear(at time: Date) throws(DatabaseFailure) {
        do {
            try queue.write { db in
                try db.execute(
                    sql: "INSERT OR REPLACE INTO settings(key, value) VALUES (?,?)",
                    arguments: [Self.clearedKey, time.timeIntervalSince1970])
            }
        } catch {
            throw .write(String(describing: error))
        }
    }
}
