import Foundation
import Testing

@testable import DiffloomCore

@Suite("Grouper")
struct GrouperTests {
    @Test("unrelated files stay apart")
    func unrelated() {
        let files = [
            reviewFile("a.js", edits: [touch("a")]), reviewFile("docs/b.md", edits: [touch("b")]),
        ]
        let groups = Grouper.groups(files: files, sessions: [reviewSession("a"), reviewSession("b")])
        #expect(groups.map(\.label) == ["Other changes"])
        #expect(groups.first?.reasons == [])
        #expect(groups.first?.sessionIDs == ["a", "b"])
    }

    @Test("weights add up to the threshold", arguments: [("b.js", 1), ("sub/b.js", 0)])
    func added(second: String, linked: Int) {
        // Same session (2) plus same folder (1) joins them; the session alone does not.
        let groups = Grouper.groups(files: [reviewFile("a.js"), reviewFile(second)], sessions: [])
        #expect(groups.filter { $0.label != Grouper.otherLabel }.count == linked)
    }

    @Test("linked groups come first, oldest first")
    func order() {
        let files = [
            reviewFile("late/x.js", edits: [touch("l", at: 50, turn: "p")]),
            reviewFile("late/y.js", edits: [touch("l", at: 50, turn: "p")]),
            reviewFile("early/x.py", edits: [touch("e", at: 1, turn: "q")]),
            reviewFile("early/y.py", edits: [touch("e", at: 1, turn: "q")]),
            reviewFile("alone.md", edits: [touch("z")]),
        ]
        let groups = Grouper.groups(
            files: files,
            sessions: [reviewSession("l", prompt: "Late"), reviewSession("e", prompt: "Early")])
        #expect(groups.map(\.label) == ["Early", "Late", "Other changes"])
        #expect(groups.first?.id == "/shop/early/x.py")
    }

    @Test("the label", arguments: [
        ("\n  Add coupons  \nand tests", "Add coupons"),
        (String(repeating: "x", count: 80), String(repeating: "x", count: 60)),
        (String(repeating: "x", count: 59) + " cut here", String(repeating: "x", count: 59)),
        (nil, "a.js, b.js"),
    ] as [(String?, String)])
    func label(prompt: String?, expected: String) {
        let groups = Grouper.groups(
            files: [reviewFile("a.js"), reviewFile("b.js")],
            sessions: [reviewSession("a", prompt: prompt)])
        #expect(groups.map(\.label) == [expected])
    }

    @Test("the earliest session with a prompt names the group")
    func earliest() {
        let files = [
            reviewFile("a.js", "function applyCoupon() {}", edits: [touch("later")]),
            reviewFile("b.js", "applyCoupon();", edits: [touch("first")]),
        ]
        let groups = Grouper.groups(
            files: files,
            sessions: [
                reviewSession("later", prompt: "Second", at: 9),
                reviewSession("first", prompt: "First", at: 1),
            ])
        #expect(groups.first?.label == "First")
        #expect(groups.first?.sessionIDs == ["first", "later"])
    }

    @Test("two worktrees: one group, a yellow note on each")
    func worktrees() {
        let files = [
            reviewFile("a.js", edits: [touch("a")]),
            reviewFile("a.js", root: "/shop-2", edits: [touch("b")]),
        ]
        let groups = Grouper.groups(files: files, sessions: [])
        #expect(groups.count == 1)
        #expect(groups.first?.overlaps.map(\.kind) == [.otherWorktree, .otherWorktree])
        #expect(groups.first?.overlaps.allSatisfy { !$0.isRed } == true)
        #expect(groups.first?.overlaps.first?.note == "a.js was also changed in another worktree")
    }

    @Test("a file two sessions changed reports the overlap")
    func overlap() {
        let file = reviewFile("a.js", edits: [touch("a"), touch("b", at: 1)])
        let groups = Grouper.groups(files: [file], sessions: [])
        #expect(groups.first?.overlaps.map(\.kind) == [.sameFile])
    }

    @Test("nothing changed, no groups")
    func empty() {
        #expect(Grouper.groups(files: [], sessions: []).isEmpty)
    }
}
