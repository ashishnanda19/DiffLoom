import Foundation

/// A file's diff ready to draw: numbered lines with the flags on them. Pure.
public struct DiffPage: Equatable, Sendable {
    public struct Row: Equatable, Sendable, Identifiable {
        public enum Kind: Equatable, Sendable { case hunk, context, added, removed }

        public let id: Int
        /// The hunk it belongs to, by position in the file.
        public let hunk: Int
        public let kind: Kind
        public let text: String
        public let old: Int?
        public let new: Int?
        /// The flags on this line.
        public var flags: [Flag] = []
    }

    public let rows: [Row]
    /// Flags about the whole file, or about a line the diff does not show.
    public let notes: [Flag]
    /// Said in place of lines when there are none.
    public let message: String?

    public static func make(_ file: ReviewFile, flags: [Flag]) -> DiffPage {
        let own = flags.filter { $0.path == file.path }
        var rows: [Row] = []
        var current = 0
        func add(_ kind: Row.Kind, _ text: String, old: Int? = nil, new: Int? = nil) {
            rows.append(Row(id: rows.count, hunk: current, kind: kind, text: text, old: old, new: new))
        }
        for (index, hunk) in (file.isBinary ? [] : file.hunks).enumerated() {
            current = index
            add(.hunk, "@@ -\(hunk.oldStart),\(hunk.oldLines) +\(hunk.newStart),\(hunk.newLines) @@")
            var (old, new) = (hunk.oldStart, hunk.newStart)
            for line in hunk.lines {
                switch line.kind {
                case .context:
                    add(.context, line.text, old: old, new: new)
                    old += 1
                    new += 1
                case .removed:
                    add(.removed, line.text, old: old)
                    old += 1
                case .added:
                    add(.added, line.text, new: new)
                    new += 1
                }
            }
        }

        var notes: [Flag] = []
        for flag in own {
            if let line = flag.line, let index = rows.firstIndex(where: { $0.new == line }) {
                rows[index].flags.append(flag)
            } else {
                notes.append(flag)
            }
        }
        return DiffPage(rows: rows, notes: notes, message: rows.isEmpty ? empty(file) : nil)
    }

    private static func empty(_ file: ReviewFile) -> String {
        if file.isBinary {
            return file.change == .deleted
                ? "A binary file was deleted." : "Binary file: there are no lines to show."
        }
        switch file.change {
        case .added: return "An empty file was added."
        case .deleted: return "An empty file was deleted."
        case .modified: return "Changed, but there are no lines to compare."
        }
    }
}
