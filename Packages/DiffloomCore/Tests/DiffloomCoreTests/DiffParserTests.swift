import Foundation
import Testing

@testable import DiffloomCore

/// Output of git 2.54 for: a changed line, a binary file, lines starting with dashes, a
/// deletion, a rename, missing final newlines and a new file with a space in its name.
private let sample = """
    diff --git a/a.txt b/a.txt
    index 4cb29ea..f04eb26 100644
    --- a/a.txt
    +++ b/a.txt
    @@ -1,3 +1,3 @@
     one
    -two
    +2
     three
    diff --git a/bin.dat b/bin.dat
    index d5d0b8b..4a27031 100644
    Binary files a/bin.dat and b/bin.dat differ
    diff --git a/dash.sql b/dash.sql
    index 00c22dc..bb47ba3 100644
    --- a/dash.sql
    +++ b/dash.sql
    @@ -1,2 +1,2 @@
    --- a comment
     ++ plus
    +-- new
    diff --git a/gone.txt b/gone.txt
    deleted file mode 100644
    index b023018..0000000
    --- a/gone.txt
    +++ /dev/null
    @@ -1 +0,0 @@
    -bye
    diff --git a/old.txt b/new.txt
    similarity index 100%
    rename from old.txt
    rename to new.txt
    diff --git a/nn.txt b/nn.txt
    index 20cbb4d..59af270 100644
    --- a/nn.txt
    +++ b/nn.txt
    @@ -1 +1 @@
    -no newline
    \\ No newline at end of file
    +still no newline
    \\ No newline at end of file
    diff --git a/with space.txt b/with space.txt
    new file mode 100644
    index 0000000..45b983b
    --- /dev/null
    +++ b/with space.txt\t
    @@ -0,0 +1 @@
    +hi

    """

@Suite("Diff parser")
struct DiffParserTests {
    private let files = DiffParser.parse(sample)

    @Test("each kind of file", arguments: [
        (0, "a.txt", "a.txt", 1),
        (1, "bin.dat", "bin.dat", 0),
        (2, "dash.sql", "dash.sql", 1),
        (3, "gone.txt", nil, 1),
        (4, "old.txt", "new.txt", 0),
        (5, "nn.txt", "nn.txt", 1),
        (6, nil, "with space.txt", 1),
    ] as [(Int, String?, String?, Int)])
    func shape(index: Int, old: String?, new: String?, hunks: Int) throws {
        #expect(files.count == 7)
        let file = try #require(files.count > index ? files[index] : nil)
        #expect(file.oldPath == old)
        #expect(file.newPath == new)
        #expect(file.hunks.count == hunks)
    }

    @Test("flags")
    func flags() {
        #expect(files.map(\.isBinary) == [false, true, false, false, false, false, false])
        #expect(files.map(\.isDeleted) == [false, false, false, true, false, false, false])
        #expect(files.map(\.isRename) == [false, false, false, false, true, false, false])
        #expect(files.map(\.isNew) == [false, false, false, false, false, false, true])
    }

    @Test("hunk numbers and lines")
    func lines() {
        let hunk = files[0].hunks[0]
        let numbers: [Int] = [hunk.oldStart, hunk.oldLines, hunk.newStart, hunk.newLines]
        let wanted: [Int] = [1, 3, 1, 3]
        #expect(numbers == wanted)
        let expected: [Hunk.Line] = [
            .init(.context, "one"), .init(.removed, "two"), .init(.added, "2"), .init(.context, "three"),
        ]
        #expect(hunk.lines == expected)
        // A missing count means one line.
        #expect(files[3].hunks[0].oldLines == 1)
        #expect(files[3].hunks[0].newLines == 0)
    }

    @Test("lines that look like headers stay lines")
    func dashes() {
        let expected: [Hunk.Line] = [
            .init(.removed, "-- a comment"), .init(.context, "++ plus"), .init(.added, "-- new"),
        ]
        #expect(files[2].hunks[0].lines == expected)
    }

    @Test("no newline at end of file")
    func noNewline() {
        let expected: [Hunk.Line] = [
            .init(.removed, "no newline", noNewline: true),
            .init(.added, "still no newline", noNewline: true),
        ]
        #expect(files[5].hunks[0].lines == expected)
    }

    @Test("empty input")
    func empty() {
        #expect(DiffParser.parse("").isEmpty)
    }
}
