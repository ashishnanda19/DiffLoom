import Foundation
import Testing

@testable import DiffloomCore

/// The phase's own check: revert a hunk in the sandbox, undo it, and compare every byte.
@Suite("Reverting the coupon scenario")
struct ScenarioRevertTests {
    private let now = Date(timeIntervalSince1970: 200)

    @Test("a hunk of checkout.js, then undo, byte for byte")
    func hunk() throws {
        let (database, _) = try play("coupon")
        let card = try #require(try BoardLoader(database: database).board(now: now).cards.first)
        let file = try #require(card.group.files.first { $0.name == "checkout.js" })
        let hunk = try #require(file.hunks.first)
        let edited = try #require(bytes(file.path))
        let rig = try Rig(try Player())
        let actions = ReviewActions(database: database, backups: rig.backups)

        let plan = try actions.plan(file, hunk: hunk, owners: card.sessions)
        _ = try actions.revert(plan, now: now)
        let reverted = try #require(bytes(file.path))
        #expect(reverted != edited)
        #expect(!String(decoding: reverted, as: UTF8.self).contains("applyCoupon"))

        _ = try actions.undo()
        #expect(bytes(file.path) == edited)
    }

    @Test("a whole file the agents created, then undo")
    func created() throws {
        let (database, _) = try play("coupon")
        let card = try #require(try BoardLoader(database: database).board(now: now).cards.first)
        let file = try #require(card.group.files.first { $0.name == "coupon.js" })
        let made = try #require(bytes(file.path))
        let actions = ReviewActions(database: database, backups: try temporaryFolder())

        _ = try actions.revert(try actions.plan(file, owners: card.sessions), now: now)
        #expect(!FileManager.default.fileExists(atPath: file.path))
        // Gone from the review too.
        #expect(try BoardLoader(database: database).board(now: now).cards.first?.group.files.map(\.name) == ["checkout.js", "coupon.test.js"])

        _ = try actions.undo()
        #expect(bytes(file.path) == made)
        #expect(try BoardLoader(database: database).board(now: now).cards.first?.group.files.count == 3)
    }

    @Test("not while a session is still working")
    func working() throws {
        let (database, _) = try play("stuck")
        let card = try #require(try BoardLoader(database: database).board(now: now).cards.first)
        let file = try #require(card.group.files.first)
        let before = try #require(bytes(file.path))
        let actions = ReviewActions(database: database, backups: try temporaryFolder())

        #expect(throws: RevertError.self) { try actions.plan(file, owners: card.sessions) }
        #expect(bytes(file.path) == before)
        // Once it has gone quiet for 15 minutes, it can be reverted.
        let later = now.addingTimeInterval(SessionTracker.staleAfter)
        let stale = try #require(try BoardLoader(database: database).board(now: later).cards.first)
        _ = try actions.revert(try actions.plan(file, owners: stale.sessions), now: later)
        #expect(!FileManager.default.fileExists(atPath: file.path))
    }
}
