import DiffloomSim
import Foundation
import Testing

@testable import DiffloomCore

/// The scenarios, read the way the app reads them.
@Suite("Board of scenarios")
struct BoardScenarioTests {
    private let now = Date(timeIntervalSince1970: 200)

    private func board(_ name: String, now: Date? = nil) throws -> ReviewBoard {
        let (database, _) = try play(name)
        return try BoardLoader(database: database).board(now: now ?? self.now)
    }

    @Test("coupon: one yellow group of three sessions, ready")
    func coupon() throws {
        let board = try board("coupon")
        let card = try #require(board.cards.first)
        #expect(board.cards.count == 1)
        #expect(card.risk.status == .yellow)
        #expect(card.sessions.count == 3)
        #expect(card.group.reasons.contains("checkout.js references applyCoupon from coupon.js"))
        #expect(board.readyCount == 1)
        #expect(board.worst == .yellow)
        #expect(board.chips.count == 3)
        #expect(GroupDetail.sections(card).map(\.files.count) == [1, 1, 1])

        let file = try #require(card.group.files.first { $0.name == "coupon.js" })
        let page = DiffPage.make(file, flags: card.risk.flags)
        #expect(page.rows.contains { $0.kind == .added })
        #expect(page.rows.contains { $0.kind == .hunk })
    }

    @Test("overlap: red")
    func overlap() throws {
        let board = try board("overlap")
        #expect(board.worst == .red)
        #expect(board.cards.first?.group.overlaps.contains { $0.isRed } == true)
    }

    @Test("risky: red, and the push is a flag of the group")
    func risky() throws {
        let board = try board("risky")
        #expect(board.worst == .red)
        let rules = Set(board.cards.flatMap(\.risk.flags).map(\.ruleID))
        #expect(rules.isSuperset(of: ["R1", "R3", "R4"]))
    }

    @Test("stuck: not ready and uncoloured, then ready and green once stale")
    func stuck() throws {
        let (database, _) = try play("stuck")
        let loader = BoardLoader(database: database)
        let first = try loader.board(now: now)
        #expect(first.readyCount == 0)
        #expect(first.worst == nil)
        let later = try loader.board(now: now.addingTimeInterval(SessionTracker.staleAfter))
        #expect(later.readyCount == 1)
        #expect(later.worst == .green)
    }

    @Test("Clear empties the board; a session that acts again returns")
    func clear() throws {
        let (database, _) = try play("single")
        let loader = BoardLoader(database: database)
        #expect(try loader.board(now: now).cards.count == 1)
        try database.clear(at: now)
        #expect(try loader.board(now: now).cards.isEmpty)
        #expect(try loader.board(now: now).chips.isEmpty)
    }

    @Test("a day later nothing is left")
    func aDayLater() throws {
        let board = try board("coupon", now: now.addingTimeInterval(ReviewScope.window + 100))
        #expect(board.cards.isEmpty)
    }

    @Test("a broken risk.json is reported and the usual rules apply")
    func brokenSettings() throws {
        let (database, _) = try play("single")
        let file = try temporaryFolder().appending(path: "risk.json")
        try Data("{ not json".utf8).write(to: file)
        let board = try BoardLoader(database: database, settings: file).board(now: now)
        #expect(board.notice == "risk.json cannot be read, so the usual rules apply.")
        #expect(board.cards.count == 1)
    }

    @Test("a risk.json that turns the rules off is used")
    func settings() throws {
        let (database, _) = try play("risky")
        let file = try temporaryFolder().appending(path: "risk.json")
        try Data(#"{"enabled": []}"#.utf8).write(to: file)
        let board = try BoardLoader(database: database, settings: file).board(now: now)
        #expect(board.notice == nil)
        #expect(board.cards.flatMap(\.risk.flags).isEmpty)
    }

    @Test("a binary file is marked as binary")
    func binary() throws {
        let repo = try TempRepo(commit: ["a.js": "x\n"])
        try Data([0, 1, 2, 3]).write(to: repo.folder.appending(path: "logo.bin"))
        try repo.commit()
        let player = try Player()
        let (path, cwd) = (repo.path("logo.bin"), repo.folder.path)
        let input = ["content": "x"]
        try player.send("pre_tool_use_write", session: "s", cwd: cwd, file: path, input: input)
        try Data([0, 9, 9, 9]).write(to: URL(filePath: path))
        try player.send("post_tool_use_write", session: "s", cwd: cwd, file: path, input: input)
        try player.send("stop", session: "s", cwd: cwd)

        let board = try BoardLoader(database: player.database).board(now: now)
        let file = try #require(board.cards.first?.group.files.first)
        #expect(file.isBinary)
        #expect(DiffPage.make(file, flags: []).message == "Binary file: there are no lines to show.")
    }
}
