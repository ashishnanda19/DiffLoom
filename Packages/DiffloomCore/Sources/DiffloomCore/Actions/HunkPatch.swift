import Foundation

/// One hunk written as a patch git can apply. Pure.
public enum HunkPatch {
    public struct Patch: Equatable, Sendable {
        /// Where to run `git apply`: the top of the worktree, or the file's own folder.
        public let directory: String
        public let text: String
    }

    public static func make(_ file: ReviewFile, hunk: Hunk) -> Patch {
        // A name that differs from the path is relative to its worktree's top.
        let inTree = file.name != file.path && file.path.hasSuffix("/" + file.name)
        let directory = inTree ? String(file.path.dropLast(file.name.count + 1)) : dirname(file.path)
        let name = inTree ? file.name : String((file.path as NSString).lastPathComponent)

        var text = "diff --git \(quoted("a/" + name)) \(quoted("b/" + name))\n"
        text += "--- \(quoted("a/" + name))\n+++ \(quoted("b/" + name))\n"
        text += "@@ -\(hunk.oldStart),\(hunk.oldLines) +\(hunk.newStart),\(hunk.newLines) @@\n"
        for line in hunk.lines {
            let mark = line.kind == .added ? "+" : line.kind == .removed ? "-" : " "
            text += mark + line.text + "\n"
            if line.noNewline { text += "\\ No newline at end of file\n" }
        }
        return Patch(directory: directory, text: text)
    }

    private static func dirname(_ path: String) -> String {
        let folder = (path as NSString).deletingLastPathComponent
        return folder.isEmpty ? "/" : folder
    }

    /// Git writes a name with a space, quote, backslash or control character in quotes.
    private static func quoted(_ name: String) -> String {
        let plain = name.unicodeScalars.allSatisfy { $0.value > 32 && $0 != "\"" && $0 != "\\" && $0.value != 127 }
        guard !plain else { return name }
        var text = "\""
        for scalar in name.unicodeScalars {
            switch scalar {
            case "\"": text += "\\\""
            case "\\": text += "\\\\"
            case "\n": text += "\\n"
            case "\t": text += "\\t"
            default:
                if scalar.value < 32 || scalar.value == 127 {
                    text += String(format: "\\%03o", scalar.value)
                } else {
                    text.unicodeScalars.append(scalar)
                }
            }
        }
        return text + "\""
    }
}
