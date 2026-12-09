import GRDB
import Testing

@testable import DiffloomCore

@Suite("Skeleton")
struct SkeletonTests {
    @Test("every area of Core has its type", arguments: [
        (String(describing: Events.self), "Events"),
        (String(describing: Store.self), "Store"),
        (String(describing: Sessions.self), "Sessions"),
        (String(describing: Git.self), "Git"),
        (String(describing: Grouping.self), "Grouping"),
        (String(describing: Risk.self), "Risk"),
        (String(describing: Actions.self), "Actions"),
    ])
    func areaExists(name: String, expected: String) {
        #expect(name == expected)
    }

    @Test("GRDB opens an in-memory database")
    func databaseOpens() throws {
        let queue = try DatabaseQueue()
        let value = try queue.read { db in
            try Int.fetchOne(db, sql: "SELECT 1 + 1")
        }
        #expect(value == 2)
    }
}
