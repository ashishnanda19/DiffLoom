import Foundation

/// Path patterns and line searches shared by the rules.
enum Matching {
    static func path(_ name: String, _ patterns: [String]) -> Bool {
        let parts = name.split(separator: "/").map(String.init)
        guard let file = parts.last else { return false }
        return patterns.contains { pattern in
            if pattern.hasSuffix("/") {
                let folder = String(pattern.dropLast())
                return parts.dropLast().contains { glob(folder, $0) }
            }
            if pattern.contains("/") {
                return parts.indices.contains { glob(pattern, parts[$0...].joined(separator: "/")) }
            }
            return glob(pattern, file)
        }
    }

    private static func glob(_ pattern: String, _ text: String) -> Bool {
        fnmatch(pattern, text, FNM_CASEFOLD) == 0
    }

    static func expressions(_ patterns: [String]) -> [NSRegularExpression] {
        patterns.compactMap { try? NSRegularExpression(pattern: $0) }
    }

    static func matches(_ text: String, _ expressions: [NSRegularExpression]) -> Bool {
        let range = NSRange(text.startIndex..., in: text)
        return expressions.contains { $0.firstMatch(in: text, range: range) != nil }
    }
}

extension ReviewFile {
    /// Added lines with their line numbers in the file as it is now.
    var addedLines: [(number: Int, text: String)] {
        var result: [(Int, String)] = []
        for hunk in hunks {
            var number = hunk.newStart
            for line in hunk.lines {
                if line.kind == .added { result.append((number, line.text)) }
                if line.kind != .removed { number += 1 }
            }
        }
        return result
    }

    var removedLines: [String] {
        hunks.flatMap(\.lines).filter { $0.kind == .removed }.map(\.text)
    }

    /// Whether this deleted file's lines turn up in a new one: moved, not removed.
    func wasMoved(among files: [ReviewFile]) -> Bool {
        guard change == .deleted else { return false }
        let gone = removedLines.filter { $0.trimmingCharacters(in: .whitespaces).count > 1 }
        guard !gone.isEmpty else { return false }
        return files.contains { other in
            guard other.change == .added else { return false }
            let new = Set(other.addedLines.map(\.text))
            return gone.filter(new.contains).count * 5 >= gone.count * 3
        }
    }
}
