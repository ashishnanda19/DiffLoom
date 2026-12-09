import Foundation
import GRDB

extension SessionDatabase {
    /// A saved review of exactly these diffs, if any.
    public func aiReview(hash: String) throws(DatabaseFailure) -> AIReviewResult? {
        do {
            return try queue.read { db in
                guard let json = try Data.fetchOne(
                    db, sql: "SELECT json FROM ai_review WHERE hash = ?", arguments: [hash])
                else { return nil }
                return try? JSONDecoder().decode(AIReviewResult.self, from: json)
            }
        } catch {
            throw .read(String(describing: error))
        }
    }

    public func saveAIReview(_ result: AIReviewResult) throws(DatabaseFailure) {
        do {
            let json = try JSONEncoder().encode(result)
            try queue.write { db in
                try db.execute(
                    sql: "INSERT OR REPLACE INTO ai_review(hash, json, at) VALUES (?,?,?)",
                    arguments: [result.hash, json, result.at.timeIntervalSince1970])
            }
        } catch {
            throw .write(String(describing: error))
        }
    }
}
