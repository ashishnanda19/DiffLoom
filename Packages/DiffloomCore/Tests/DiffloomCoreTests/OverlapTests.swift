import Foundation
import Testing

@testable import DiffloomCore

private func block(_ start: Int, _ count: Int, _ removed: Int = 0) -> NormalizedEvent.LineRange {
    .init(start: start, count: count, removed: removed)
}

private func kind(_ edits: [Touch]) -> Overlap.Kind? {
    OverlapDetector.overlap(reviewFile("a.js", edits: edits))?.kind
}

@Suite("Overlaps")
struct OverlapTests {
    @Test("two sessions, by the lines they changed", arguments: [
        // B rewrites a line A wrote.
        ([block(10, 3)], [block(11, 1, 1)], Overlap.Kind.sameLines),
        // B inserts inside A's block.
        ([block(10, 3)], [block(11, 1)], .sameLines),
        // Next to it, or far away.
        ([block(10, 3)], [block(13, 1)], .sameFile),
        ([block(10, 3)], [block(10, 1)], .sameFile),
        ([block(10, 3)], [block(40, 1, 1)], .sameFile),
    ])
    func lines(first: [NormalizedEvent.LineRange], second: [NormalizedEvent.LineRange], expected: Overlap.Kind) {
        let edits = [touch("a", at: 1, ranges: first), touch("b", at: 2, ranges: second)]
        #expect(kind(edits) == expected)
    }

    @Test("later insertions move earlier lines")
    func shifted() {
        let written = touch("a", at: 1, ranges: [block(10, 2)])
        let above = touch("b", at: 2, ranges: [block(1, 5)])
        // A's lines are now 15 and 16.
        let missed = touch("b", at: 3, ranges: [block(10, 1, 1)])
        let hit = touch("b", at: 3, ranges: [block(16, 1, 1)])
        #expect(kind([written, above, missed]) == .sameFile)
        #expect(kind([written, above, hit]) == .sameLines)
    }

    @Test("one session overlapping itself is nothing")
    func alone() {
        let edits = [touch("a", ranges: [block(1, 3)]), touch("a", at: 1, ranges: [block(1, 1, 1)])]
        #expect(kind(edits) == nil)
    }

    @Test("unknown lines are only yellow", arguments: [
        touch("b", at: 2, tool: "Bash"),
        touch("b", at: 2, ranges: [.init(start: 1, count: 9, removed: nil)]),
    ])
    func unknown(second: Touch) {
        let overlap = OverlapDetector.overlap(
            reviewFile("a.js", edits: [touch("a", at: 1, ranges: [block(1, 3)]), second]))
        #expect(overlap?.kind == .sameFile)
        #expect(overlap?.isRed == false)
        #expect(overlap?.note == "2 sessions changed a.js; which lines is not known")
    }

    @Test("undo needs the added lines to be gone", arguments: [
        ("const cap = 5;\nreturn cap;", "return 0;", Overlap.Kind.undo),
        // Kept, with something added around it.
        ("const cap = 5;\nreturn cap;", "log();\nconst cap = 5;\nreturn cap;", .sameFile),
        // Not what the first session wrote.
        ("something else", "return 0;", .sameFile),
    ])
    func undo(old: String, new: String, expected: Overlap.Kind) {
        let edits = [
            touch("a", at: 1, old: "return 1;", new: "const cap = 5;\nreturn cap;"),
            touch("b", at: 2, old: old, new: new),
        ]
        #expect(kind(edits) == expected)
    }

    @Test("rewriting one line of a whole new file is not an undo")
    func rewrite() {
        let file = "line one\nline two\nline three\nline four\n"
        let edits = [
            touch("a", at: 1, tool: "Write", new: file),
            touch("b", at: 2, tool: "Write", old: file, new: file.replacing("two", with: "2")),
        ]
        #expect(kind(edits) == .sameFile)
    }
}
