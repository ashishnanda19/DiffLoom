import Foundation

/// Which shareable definitions each line of a file belongs to, judged by indentation.
enum Definitions {
    struct Definition: Equatable {
        let name: String
        /// The type this is a member of, if it is not at top level.
        let owner: String?
    }

    private struct Open {
        let indent: Int
        let name: String
        let isType: Bool
        let shared: Definition?
    }

    /// For every line, the definitions it is part of. Blank lines belong to none.
    static func owners(_ lines: [String], language: Language) -> [[Definition]] {
        var stack: [Open] = []
        return lines.map { line in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty { return [] }
            let indent = line.prefix { $0 == " " || $0 == "\t" }.count
            // A closing bracket or lone brace on its own line does not end a signature.
            if !trimmed.hasPrefix(")") && !trimmed.hasPrefix("]") && trimmed != "{" {
                while let last = stack.last, last.indent >= indent { stack.removeLast() }
            }
            if let found = match(line, language: language, insideType: stack.last?.isType == true) {
                // Shareable at top level, or directly inside types only.
                let isMember = !stack.isEmpty
                let shared =
                    (indent == 0 || isMember && stack.allSatisfy(\.isType)) && found.visible
                stack.append(
                    Open(
                        indent: indent, name: found.name, isType: found.isType,
                        shared: shared && !found.isExtension
                            ? Definition(name: found.name, owner: stack.last?.name) : nil))
            }
            return stack.compactMap(\.shared)
        }
    }

    private struct Found {
        let name: String
        let isType: Bool
        var visible = true
        /// Holds members of a type but defines no name of its own.
        var isExtension = false
    }

    private static let keywords: Set<String> = [
        "if", "for", "while", "switch", "catch", "function", "return", "else",
    ]

    private static func match(_ line: String, language: Language, insideType: Bool) -> Found? {
        switch language {
        case .javaScript:
            // An import is not a definition.
            if line.contains("require(") || line.contains("import(") { return nil }
            let prefix = #"^\s*(?:export\s+)?(?:default\s+)?(?:declare\s+)?(?:abstract\s+)?"#
            if let name = capture(line, prefix + #"(?:class|interface|enum)\s+([\w$]+)"#) {
                return Found(name: name, isType: true)
            }
            if let name = capture(line, prefix + #"(?:async\s+)?function\b\s*\*?\s*([\w$]+)"#)
                ?? capture(line, prefix + #"(?:const|let|var|type)\s+([\w$]+)"#)
                ?? capture(line, #"^\s*(?:module\.)?exports\.([\w$]+)\s*="#)
            {
                return Found(name: name, isType: false)
            }
            let method = #"^\s+(?:(?:public|static|async|get|set)\s+)*([\w$]+)\s*\([^)]*\)[^;=]*\{"#
            if insideType, let name = capture(line, method), !keywords.contains(name) {
                return Found(name: name, isType: false)
            }
        case .python:
            if let name = capture(line, #"^\s*class\s+(\w+)"#) {
                return Found(name: name, isType: true, visible: !name.hasPrefix("_"))
            }
            if let name = capture(line, #"^\s*(?:async\s+)?def\s+(\w+)"#)
                ?? capture(line, #"^([A-Za-z_]\w*)\s*(?::[^=]+)?=(?!=)"#)
            {
                return Found(name: name, isType: false, visible: !name.hasPrefix("_"))
            }
        case .swift:
            let modifiers =
                #"^\s*(?:@\w+(?:\([^)]*\))?\s+)*((?:(?:public|package|internal|private|fileprivate|open|final|static|override|mutating|nonisolated|indirect|lazy|weak)(?:\(set\))?\s+|class\s+(?=func|var))*)"#
            let hidden = capture(line, modifiers + #"\w"#).map {
                $0.range(of: #"\b(?:private|fileprivate)\s"#, options: .regularExpression) != nil
            } ?? false
            if let name = capture(line, modifiers + #"(?:class|struct|enum|protocol|actor)\s+(\w+)"#, 2) {
                return Found(name: name, isType: true, visible: !hidden)
            }
            if let name = capture(line, modifiers + #"extension\s+(\w+)"#, 2) {
                return Found(name: name, isType: true, isExtension: true)
            }
            if let name = capture(line, modifiers + #"(?:func|let|var|typealias)\s+(\w+)"#, 2) {
                return Found(name: name, isType: false, visible: !hidden)
            }
        }
        return nil
    }

    private static func capture(_ line: String, _ pattern: String, _ group: Int = 1) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
            let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
            match.numberOfRanges > group,
            let range = Range(match.range(at: group), in: line)
        else { return nil }
        return String(line[range])
    }
}
