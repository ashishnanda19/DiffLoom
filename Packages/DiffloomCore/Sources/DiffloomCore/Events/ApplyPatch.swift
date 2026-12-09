import Foundation

/// Reads the files named in a Codex `apply_patch` (the text in `tool_input.command`).
/// Pure. The format is the one in Fixtures/codex: header lines start in the first column,
/// and every line of a hunk starts with a space, `+`, `-` or `@@`, so a header cannot be
/// mistaken for file content.
public enum ApplyPatch {
    public struct Change: Equatable, Sendable {
        public enum Kind: Equatable, Sendable { case add, update, delete }
        public let kind: Kind
        /// Where the file was. For an add, where it is now.
        public let path: String
        /// Set when an update also renames the file.
        public let movedTo: String?
    }

    private static let headers: [(prefix: String, kind: Change.Kind)] = [
        ("*** Add File: ", .add), ("*** Update File: ", .update), ("*** Delete File: ", .delete),
    ]
    private static let move = "*** Move to: "

    /// The changes in file order. A `Move to` line belongs to the update just before it.
    public static func changes(_ patch: String) -> [Change] {
        var result: [Change] = []
        // `.newlines` also splits "\r\n", which Swift counts as one character.
        for text in patch.components(separatedBy: .newlines) where !text.isEmpty {
            if let (prefix, kind) = headers.first(where: { text.hasPrefix($0.prefix) }) {
                let path = String(text.dropFirst(prefix.count)).trimmingCharacters(in: .whitespaces)
                if !path.isEmpty { result.append(Change(kind: kind, path: path, movedTo: nil)) }
            } else if text.hasPrefix(move), let last = result.last, last.kind == .update,
                last.movedTo == nil
            {
                let path = String(text.dropFirst(move.count)).trimmingCharacters(in: .whitespaces)
                if !path.isEmpty {
                    result[result.count - 1] = Change(kind: .update, path: last.path, movedTo: path)
                }
            }
        }
        return result
    }

    /// Every file the patch touches, as an absolute path (a relative one is taken from
    /// `cwd`), once each, in order. A rename lists both the old and the new name.
    public static func files(_ patch: String, cwd: String) -> [String] {
        var seen = Set<String>()
        return changes(patch)
            .flatMap { [$0.path] + ($0.movedTo.map { [$0] } ?? []) }
            .map { absolute($0, cwd: cwd) }
            .filter { seen.insert($0).inserted }
    }

    private static func absolute(_ path: String, cwd: String) -> String {
        let full = path.hasPrefix("/") ? path : "\(cwd)/\(path)"
        return URL(filePath: full).standardizedFileURL.path
    }
}
