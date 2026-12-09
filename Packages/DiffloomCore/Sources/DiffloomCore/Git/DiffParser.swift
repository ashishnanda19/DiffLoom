import Foundation

public struct Hunk: Equatable, Sendable {
    public struct Line: Equatable, Sendable {
        public enum Kind: Equatable, Sendable { case context, added, removed }

        public let kind: Kind
        public let text: String
        /// The file ends here without a newline.
        public var noNewline: Bool

        public init(_ kind: Kind, _ text: String, noNewline: Bool = false) {
            self.kind = kind
            self.text = text
            self.noNewline = noNewline
        }
    }

    public let oldStart: Int
    public let oldLines: Int
    public let newStart: Int
    public let newLines: Int
    public var lines: [Line]

    public init(oldStart: Int, oldLines: Int, newStart: Int, newLines: Int, lines: [Line]) {
        self.oldStart = oldStart
        self.oldLines = oldLines
        self.newStart = newStart
        self.newLines = newLines
        self.lines = lines
    }
}

public struct FileDiff: Equatable, Sendable {
    public var oldPath: String?
    public var newPath: String?
    public var isNew = false
    public var isDeleted = false
    public var isBinary = false
    public var isRename = false
    public var hunks: [Hunk] = []
}

/// Reads git's unified diff. Pure.
public enum DiffParser {
    public static func parse(_ text: String) -> [FileDiff] {
        var files: [FileDiff] = []
        var oldLeft = 0
        var newLeft = 0

        var lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        if lines.last == "" { lines.removeLast() }

        for line in lines {
            if line.hasPrefix("\\") {
                // "\ No newline at end of file" belongs to the line before it.
                if let file = files.indices.last, let hunk = files[file].hunks.indices.last,
                    let last = files[file].hunks[hunk].lines.indices.last
                {
                    files[file].hunks[hunk].lines[last].noNewline = true
                }
                continue
            }
            // Inside a hunk the counts say what a line is, whatever it starts with.
            if oldLeft > 0 || newLeft > 0, let file = files.indices.last,
                let hunk = files[file].hunks.indices.last
            {
                let kind: Hunk.Line.Kind =
                    line.hasPrefix("+") ? .added : line.hasPrefix("-") ? .removed : .context
                if kind != .added { oldLeft -= 1 }
                if kind != .removed { newLeft -= 1 }
                files[file].hunks[hunk].lines.append(.init(kind, String(line.dropFirst())))
                continue
            }
            if line.hasPrefix("diff --git ") {
                files.append(header(line))
                continue
            }
            guard let file = files.indices.last else { continue }
            if line.hasPrefix("@@"), let hunk = hunk(line) {
                files[file].hunks.append(hunk)
                oldLeft = hunk.oldLines
                newLeft = hunk.newLines
            } else if line.hasPrefix("new file mode") {
                files[file].isNew = true
                files[file].oldPath = nil
            } else if line.hasPrefix("deleted file mode") {
                files[file].isDeleted = true
                files[file].newPath = nil
            } else if line.hasPrefix("rename from ") {
                files[file].isRename = true
                files[file].oldPath = String(line.dropFirst(12))
            } else if line.hasPrefix("rename to ") {
                files[file].newPath = String(line.dropFirst(10))
            } else if line.hasPrefix("Binary files ") || line == "GIT binary patch" {
                files[file].isBinary = true
            } else if line.hasPrefix("--- ") {
                files[file].oldPath = path(line.dropFirst(4), prefix: "a/")
            } else if line.hasPrefix("+++ ") {
                files[file].newPath = path(line.dropFirst(4), prefix: "b/")
            }
        }
        return files
    }

    private static func header(_ line: String) -> FileDiff {
        let rest = line.dropFirst("diff --git a/".count)
        guard let split = rest.range(of: " b/") else { return FileDiff() }
        return FileDiff(
            oldPath: String(rest[..<split.lowerBound]), newPath: String(rest[split.upperBound...]))
    }

    private static func path(_ text: Substring, prefix: String) -> String? {
        // git adds a tab after a path that has spaces.
        let value = text.split(separator: "\t").first.map(String.init) ?? String(text)
        if value == "/dev/null" { return nil }
        return value.hasPrefix(prefix) ? String(value.dropFirst(prefix.count)) : value
    }

    /// `@@ -oldStart,oldLines +newStart,newLines @@`; a missing count means 1.
    private static func hunk(_ line: String) -> Hunk? {
        let parts = line.split(separator: " ")
        guard parts.count >= 3 else { return nil }
        func range(_ part: Substring) -> (Int, Int)? {
            let numbers = part.dropFirst().split(separator: ",").map { Int($0) }
            guard let start = numbers.first ?? nil else { return nil }
            return (start, numbers.count > 1 ? numbers[1] ?? 0 : 1)
        }
        guard let old = range(parts[1]), let new = range(parts[2]) else { return nil }
        return Hunk(oldStart: old.0, oldLines: old.1, newStart: new.0, newLines: new.1, lines: [])
    }
}
