import Foundation
import Testing

@testable import DiffloomCore

private func file(
    _ name: String = "a.js", change: ChangedFile.Change = .modified, binary: Bool = false,
    hunks: [Hunk] = []
) -> ReviewFile {
    ReviewFile(
        path: "/shop/\(name)", name: name, change: change, isBinary: binary, hunks: hunks,
        edits: [touch()])
}

private let hunk = Hunk(
    oldStart: 10, oldLines: 3, newStart: 20, newLines: 3,
    lines: [
        .init(.context, "keep"), .init(.removed, "old"), .init(.added, "new"),
        .init(.added, "more"), .init(.context, "tail"),
    ])

@Suite("Diff page")
struct DiffPageTests {
    @Test("lines are numbered from the hunk header")
    func numbers() {
        let page = DiffPage.make(file(hunks: [hunk]), flags: [])
        #expect(page.rows.map(\.kind) == [.hunk, .context, .removed, .added, .added, .context])
        #expect(page.rows[0].text == "@@ -10,3 +20,3 @@")
        #expect(page.rows.map(\.old) == [nil, 10, 11, nil, nil, 12])
        #expect(page.rows.map(\.new) == [nil, 20, nil, 21, 22, 23])
        #expect(page.rows.map(\.id) == Array(0..<6))
        #expect(page.message == nil)
    }

    @Test("a flag lands on its line of the file as it is now")
    func flagged() {
        let flag = Flag(
            ruleID: "R3", severity: .critical, message: "A test was turned off", path: "/shop/a.js",
            line: 22)
        let page = DiffPage.make(file(hunks: [hunk]), flags: [flag])
        #expect(page.rows.filter { !$0.flags.isEmpty }.map(\.text) == ["more"])
        #expect(page.notes.isEmpty)
    }

    @Test("a flag about the file, or about a line not shown, is a note")
    func notes() {
        let flags = [
            Flag(ruleID: "R10", severity: .review, message: "file", path: "/shop/a.js"),
            Flag(ruleID: "R2", severity: .critical, message: "far", path: "/shop/a.js", line: 900),
        ]
        let page = DiffPage.make(file(hunks: [hunk]), flags: flags)
        #expect(page.notes.map(\.message) == ["file", "far"])
        #expect(page.rows.allSatisfy { $0.flags.isEmpty })
    }

    @Test("flags of other files and of commands are left out")
    func others() {
        let flags = [
            Flag(ruleID: "R1", severity: .critical, message: "x", path: "/shop/other.js", line: 21),
            Flag(ruleID: "R4", severity: .critical, message: "y", sessionID: "a"),
        ]
        let page = DiffPage.make(file(hunks: [hunk]), flags: flags)
        #expect(page.notes.isEmpty)
        #expect(page.rows.allSatisfy { $0.flags.isEmpty })
    }

    @Test("a binary file says so, even if lines were read")
    func binary() {
        let page = DiffPage.make(file(binary: true, hunks: [hunk]), flags: [])
        #expect(page.rows.isEmpty)
        #expect(page.message == "Binary file: there are no lines to show.")
    }

    @Test("messages for files with no lines", arguments: [
        (ChangedFile.Change.deleted, false, "An empty file was deleted."),
        (.added, false, "An empty file was added."),
        (.modified, false, "Changed, but there are no lines to compare."),
        (.deleted, true, "A binary file was deleted."),
    ])
    func empty(change: ChangedFile.Change, binary: Bool, message: String) {
        #expect(DiffPage.make(file(change: change, binary: binary), flags: []).message == message)
    }

    @Test("a deleted file shows its lines as removed")
    func deleted() {
        let gone = Hunk(
            oldStart: 1, oldLines: 2, newStart: 0, newLines: 0,
            lines: [.init(.removed, "a"), .init(.removed, "b")])
        let page = DiffPage.make(file(change: .deleted, hunks: [gone]), flags: [])
        #expect(page.rows.map(\.old) == [nil, 1, 2])
        #expect(page.rows.map(\.new) == [nil, nil, nil])
    }
}
