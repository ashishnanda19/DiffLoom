import Foundation
import Testing

@testable import DiffloomCore

private func state(_ id: String, _ state: SessionState) -> Session {
    var session = reviewSession(id)
    session.state = state
    return session
}

private func project(_ files: [ReviewFile]) -> [String: [ReviewFile]] { ["/shop/.git": files] }

@Suite("Review board")
struct ReviewBoardTests {
    @Test("one calm group is green and ready")
    func green() {
        let board = ReviewBoard.make(
            projects: project([reviewFile("notes.txt", "hello\n"), reviewFile("b.txt", "x\n")]),
            sessions: [state("a", .done)], commands: [])
        #expect(board.cards.count == 1)
        #expect(board.cards.first?.project == "shop")
        #expect(board.readyCount == 1)
        #expect(board.worst == .green)
    }

    @Test("a working session keeps its group out of the count, and uncoloured")
    func working() {
        let board = ReviewBoard.make(
            projects: project([reviewFile("notes.txt", "hello\n")]),
            sessions: [state("a", .working)], commands: [])
        #expect(board.cards.first?.risk.status == .inProgress)
        #expect(board.readyCount == 0)
        #expect(board.worst == nil)
    }

    @Test("an empty board has nothing to colour")
    func empty() {
        #expect(ReviewBoard.empty.worst == nil)
        #expect(ReviewBoard.empty.readyCount == 0)
    }

    @Test("the worst group sets the colour and leads the list")
    func worst() {
        let board = ReviewBoard.make(
            projects: [
                "/calm/.git": [reviewFile("a.txt", "x\n", root: "/calm", edits: [touch("a")])],
                "/risky/.git": [reviewFile(".env", "K=1\n", root: "/risky", edits: [touch("b")])],
            ],
            sessions: [state("a", .done), state("b", .done)], commands: [])
        #expect(board.cards.map(\.risk.status) == [.red, .green])
        #expect(board.cards.map(\.project) == ["risky", "calm"])
        #expect(board.worst == .red)
    }

    @Test("equal colours: the most recent change first")
    func recent() {
        let board = ReviewBoard.make(
            projects: [
                "/one/.git": [reviewFile("a.txt", "x\n", root: "/one", edits: [touch("a", at: 10)])],
                "/two/.git": [reviewFile("a.txt", "x\n", root: "/two", edits: [touch("b", at: 99)])],
            ],
            sessions: [state("a", .done), state("b", .done)], commands: [])
        #expect(board.cards.map(\.project) == ["two", "one"])
    }

    @Test("a push by a session that changed no files is shown on its chip and colours the dot")
    func push() {
        let commands = [ShellCommand(sessionID: "p", command: "git push origin main", ran: true)]
        let board = ReviewBoard.make(projects: [:], sessions: [state("p", .done)], commands: commands)
        #expect(board.cards.isEmpty)
        #expect(board.chips.first?.flags.map(\.ruleID) == ["R4"])
        #expect(board.worst == .red)
    }

    @Test("a push by a session that is in a group belongs to the group, not the chip")
    func pushInGroup() {
        let commands = [ShellCommand(sessionID: "a", command: "git push", ran: true)]
        let board = ReviewBoard.make(
            projects: project([reviewFile("notes.txt", "hello\n")]),
            sessions: [state("a", .done)], commands: commands)
        #expect(board.chips.first?.flags == [])
        #expect(board.cards.first?.risk.status == .red)
    }

    @Test("a tried push colours the dot yellow")
    func tried() {
        let commands = [ShellCommand(sessionID: "p", command: "git push", ran: false)]
        let board = ReviewBoard.make(projects: [:], sessions: [state("p", .done)], commands: commands)
        #expect(board.worst == .yellow)
    }

    @Test("a group is found by any of its files")
    func lookup() {
        let board = ReviewBoard.make(
            projects: project([reviewFile("a.txt", "x\n"), reviewFile("b.txt", "y\n")]),
            sessions: [state("a", .done)], commands: [])
        #expect(board.card(containing: "/shop/b.txt")?.id == board.cards.first?.id)
        #expect(board.card(containing: "/shop/none.txt") == nil)
    }

    @Test("a project is named by its folder", arguments: [
        ("/Users/me/shop/.git", "shop"), ("/Users/me/shop", "shop"), ("/Users/me/shop/", "shop"),
    ])
    func name(key: String, expected: String) {
        let board = ReviewBoard.make(
            projects: [key: [reviewFile("a.txt", "x\n")]], sessions: [state("a", .done)], commands: [])
        #expect(board.cards.first?.project == expected)
    }

    @Test("a risk.json setting changes the colour")
    func config() throws {
        let config = try RiskConfig.parse(Data(#"{"enabled": []}"#.utf8))
        let board = ReviewBoard.make(
            projects: project([reviewFile(".env", "K=1\n")]), sessions: [state("a", .done)],
            commands: [], config: config)
        #expect(board.cards.first?.risk.status == .green)
    }
}

@Suite("Group detail")
struct GroupDetailTests {
    @Test("a file two sessions changed is listed under both, with its overlap")
    func shared() {
        let file = reviewFile(
            "a.js", "x\n",
            edits: [touch("a", at: 1, path: "/shop/a.js"), touch("b", at: 2, path: "/shop/a.js")])
        let other = reviewFile("b.js", "y\n", edits: [touch("b", at: 3)])
        let board = ReviewBoard.make(
            projects: project([file, other]), sessions: [state("a", .done), state("b", .done)],
            commands: [])
        let sections = GroupDetail.sections(try! #require(board.cards.first))
        #expect(sections.map(\.session.id) == ["a", "b"])
        #expect(sections[0].files.map(\.file.name) == ["a.js"])
        #expect(sections[1].files.map(\.file.name) == ["a.js", "b.js"])
        #expect(sections[0].files.first?.overlaps.map(\.kind) == [.sameFile])
        #expect(sections[1].files.last?.overlaps.isEmpty == true)
    }
}
