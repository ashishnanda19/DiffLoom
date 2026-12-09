import Foundation
import Testing

@testable import DiffloomCore

private func file(_ lines: [Hunk.Line], start: Int = 1, name: String = "a.js") -> ReviewFile {
    ReviewFile(
        path: "/shop/\(name)", name: name,
        hunks: [Hunk(oldStart: start, oldLines: 1, newStart: start, newLines: 1, lines: lines)],
        edits: [touch()])
}

private let change: [Hunk.Line] = [.init(.context, "keep"), .init(.removed, "old"), .init(.added, "new")]

@Suite("Review state")
struct ReviewStateTests {
    @Test("the hash ignores line numbers and context, and sees any other change")
    func hash() {
        let base = DiffHash.of(file(change))
        #expect(DiffHash.of(file(change, start: 90)) == base)
        #expect(DiffHash.of(file([.init(.context, "other"), .init(.removed, "old"), .init(.added, "new")])) == base)
        #expect(DiffHash.of(file([.init(.removed, "old"), .init(.added, "newer")])) != base)
        #expect(DiffHash.of(file([.init(.added, "old"), .init(.removed, "new")])) != base)
        #expect(DiffHash.of(file([.init(.removed, "old"), .init(.added, "new", noNewline: true)])) != base)
    }

    @Test("an approval holds while the diff is the same")
    func holds() {
        let shown = file(change)
        let record = ReviewRecord(path: shown.path, state: .approved, hash: DiffHash.of(shown))
        #expect(ReviewStates.resolve(shown, record: record) == FileReview(state: .approved, changedSince: nil))
        #expect(ReviewStates.resolve(file(change, start: 50), record: record).state == .approved)
    }

    @Test("a changed diff returns to unreviewed with a note", arguments: [
        (ReviewState.approved, ReviewState?.some(.approved)), (.sentBack, .some(.sentBack)),
        (.reverted, nil),
    ])
    func lapses(state: ReviewState, note: ReviewState?) {
        let record = ReviewRecord(path: "/shop/a.js", state: state, hash: DiffHash.of(file(change)))
        let now = ReviewStates.resolve(file([.init(.added, "something else")]), record: record)
        #expect(now == FileReview(state: .unreviewed, changedSince: note))
    }

    @Test("no record means unreviewed")
    func none() {
        #expect(ReviewStates.resolve(file(change), record: nil) == .unreviewed)
    }

    @Test("a group is approved only when every file is")
    func group() {
        let yes = FileReview(state: .approved, changedSince: nil)
        let sent = FileReview(state: .sentBack, changedSince: nil)
        #expect(ReviewStates.group([yes, yes]) == .approved)
        #expect(ReviewStates.group([yes, .unreviewed]) == .unreviewed)
        #expect(ReviewStates.group([sent, sent]) == .sentBack)
        #expect(ReviewStates.group([yes, sent]) == .unreviewed)
        #expect(ReviewStates.group([]) == .unreviewed)
    }

    @Test("states are stored, replaced and cleared")
    func stored() throws {
        let path = try temporaryFolder().appending(path: "a.sqlite").path
        let database = try SessionDatabase(path: path)
        let time = Date(timeIntervalSince1970: 5)
        try database.setReview(ReviewRecord(path: "/a", state: .approved, hash: "h1"), at: time)
        try database.setReview(ReviewRecord(path: "/b", state: .sentBack, hash: "h2"), at: time)
        try database.setReview(ReviewRecord(path: "/a", state: .reverted, hash: "h3"), at: time)
        let reopened = try SessionDatabase(path: path)
        #expect(try reopened.reviews() == [
            "/a": ReviewRecord(path: "/a", state: .reverted, hash: "h3"),
            "/b": ReviewRecord(path: "/b", state: .sentBack, hash: "h2"),
        ])
        try reopened.clearReview(path: "/a")
        #expect(try reopened.reviews().keys.sorted() == ["/b"])
    }
}

@Suite("Approving on the board")
struct ApproveBoardTests {
    private let now = Date(timeIntervalSince1970: 200)

    @Test("approving every file approves the group and takes it off the count and the dot")
    func approve() throws {
        let (database, _) = try play("single")
        let loader = BoardLoader(database: database)
        let actions = ReviewActions(database: database, backups: try temporaryFolder())
        let first = try loader.board(now: now)
        let card = try #require(first.cards.first)
        #expect(first.readyCount == 1)
        #expect(first.worst == .yellow)

        try actions.set(.approved, files: [card.group.files[0]], now: now)
        let half = try loader.board(now: now)
        #expect(half.cards.first?.state == .unreviewed)
        #expect(half.readyCount == 1)

        try actions.set(.approved, files: card.group.files, now: now)
        let done = try loader.board(now: now)
        #expect(done.cards.first?.state == .approved)
        #expect(done.readyCount == 0)
        #expect(done.worst == nil)
        #expect(done.cards.count == 1)

        try actions.set(.unreviewed, files: card.group.files, now: now)
        #expect(try loader.board(now: now).readyCount == 1)
    }

    @Test("approved groups go last in the list")
    func order() {
        let calm = reviewFile("a.txt", "x\n", root: "/calm", edits: [touch("a")])
        let risky = reviewFile(".env", "K=1\n", root: "/risky", edits: [touch("b")])
        let sessions = [reviewSession("a"), reviewSession("b")]
        let records = [
            "/risky/.env": ReviewRecord(path: "/risky/.env", state: .approved, hash: DiffHash.of(risky))
        ]
        let board = ReviewBoard.make(
            projects: ["/calm/.git": [calm], "/risky/.git": [risky]], sessions: sessions,
            commands: [], reviews: records)
        #expect(board.cards.map(\.project) == ["calm", "risky"])
        #expect(board.cards.map(\.isApproved) == [false, true])
        #expect(board.worst == .green)
    }

    @Test("a file approved and then changed is unreviewed again, with a note")
    func changedAfter() throws {
        let repo = try TempRepo(commit: ["a.js": "one\n"])
        let player = try Player()
        try player.edit(repo, "a.js", to: "two\n")
        try player.finish(repo)
        let actions = ReviewActions(database: player.database, backups: try temporaryFolder())
        let loader = BoardLoader(database: player.database)
        let card = try #require(try loader.board(now: now).cards.first)
        try actions.set(.approved, files: card.group.files, now: now)
        #expect(try loader.board(now: now).cards.first?.state == .approved)

        try player.edit(repo, "a.js", to: "three\n", session: "s")
        try player.finish(repo)
        let again = try #require(try loader.board(now: now).cards.first)
        #expect(again.state == .unreviewed)
        #expect(again.reviews.values.first?.changedSince == .approved)
    }

    @Test("a reverted hunk leaves the rest of the file marked reverted until it changes")
    func revertedState() throws {
        let long = (1...30).map { "line \($0)" }.joined(separator: "\n") + "\n"
        let repo = try TempRepo(commit: ["a.js": long])
        let player = try Player()
        try player.edit(repo, "a.js", to: long
            .replacingOccurrences(of: "line 3\n", with: "THREE\n")
            .replacingOccurrences(of: "line 28\n", with: "TWENTY-EIGHT\n"))
        try player.finish(repo)
        let (files, sessions) = try player.review()
        let file = try #require(files.first)
        let rig = try Rig(player)
        _ = try rig.revert(file, hunk: file.hunks[0], sessions: sessions)

        let card = try #require(try BoardLoader(database: player.database).board(now: now).cards.first)
        #expect(card.group.files.first?.hunks.count == 1)
        #expect(card.reviews.values.first == FileReview(state: .reverted, changedSince: nil))
    }
}
