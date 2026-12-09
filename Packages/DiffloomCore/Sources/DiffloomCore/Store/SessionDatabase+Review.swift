import Foundation
import GRDB

extension SessionDatabase {
    /// Every stored review state, by absolute path.
    public func reviews() throws(DatabaseFailure) -> [String: ReviewRecord] {
        do {
            return try queue.read { db in
                var found: [String: ReviewRecord] = [:]
                for row in try Row.fetchAll(db, sql: "SELECT path, state, hash FROM review_state") {
                    guard let state = ReviewState(rawValue: row["state"]) else { continue }
                    let path: String = row["path"]
                    found[path] = ReviewRecord(path: path, state: state, hash: row["hash"])
                }
                return found
            }
        } catch {
            throw .read(String(describing: error))
        }
    }

    public func setReview(_ record: ReviewRecord, at time: Date) throws(DatabaseFailure) {
        do {
            try queue.write { db in
                try db.execute(
                    sql: "INSERT OR REPLACE INTO review_state(path, state, hash, at) VALUES (?,?,?,?)",
                    arguments: [record.path, record.state.rawValue, record.hash, time.timeIntervalSince1970])
            }
        } catch {
            throw .write(String(describing: error))
        }
    }

    /// Back to unreviewed.
    public func clearReview(path: String) throws(DatabaseFailure) {
        do {
            try queue.write { db in
                try db.execute(sql: "DELETE FROM review_state WHERE path = ?", arguments: [path])
            }
        } catch {
            throw .write(String(describing: error))
        }
    }
}
