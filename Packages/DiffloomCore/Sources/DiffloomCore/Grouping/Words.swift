import Foundation

/// The identifiers a file really uses: comments and strings are blanked first.
enum Words {
    static func used(in text: String, language: Language) -> (all: Set<String>, dotted: Set<String>) {
        let quoted = #""(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'"#
        let noise =
            switch language {
            case .python: #""{3}[\s\S]*?"{3}|'{3}[\s\S]*?'{3}|#[^\n]*|"# + quoted
            case .javaScript: #"//[^\n]*|/\*[\s\S]*?\*/|`(?:\\.|[^`\\])*`|"# + quoted
            case .swift: #"//[^\n]*|/\*[\s\S]*?\*/|"{3}[\s\S]*?"{3}|"(?:\\.|[^"\\\n])*""#
            }
        let code = text.replacingOccurrences(of: noise, with: " ", options: .regularExpression)
        var all: Set<String> = []
        var dotted: Set<String> = []
        guard let regex = try? NSRegularExpression(pattern: #"(\.?)([A-Za-z_$][\w$]*)"#) else {
            return (all, dotted)
        }
        for match in regex.matches(in: code, range: NSRange(code.startIndex..., in: code)) {
            guard let word = Range(match.range(at: 2), in: code) else { continue }
            all.insert(String(code[word]))
            if match.range(at: 1).length > 0 { dotted.insert(String(code[word])) }
        }
        return (all, dotted)
    }
}

/// Which names a file takes from which module. Swift imports whole modules only.
enum Imports {
    static func found(in text: String, language: Language) -> [String: String] {
        var result: [String: String] = [:]
        func add(_ names: String, from module: String) {
            for part in names.split(whereSeparator: { "{},*()\n".contains($0) }) {
                // "a as b" is used as b; "a: b" in a require pattern likewise.
                let words = part.split(whereSeparator: { " \t:".contains($0) })
                if let name = words.last { result[String(name)] = module }
            }
        }
        switch language {
        case .javaScript:
            for pattern in [
                #"(?:import|export)\s+(?:type\s+)?([^;'"]+?)\s+from\s+['"]([^'"]+)['"]"#,
                #"(?:const|let|var)\s+(\{[^}]*\}|[\w$]+)\s*=\s*require\(\s*['"]([^'"]+)['"]"#,
            ] {
                for match in matches(pattern, text) { add(match.0, from: match.1) }
            }
        case .python:
            let pattern = #"(?m)^[ \t]*from[ \t]+([\w.]+)[ \t]+import[ \t]+(\([^)]*\)|[^\n#]+)"#
            for match in matches(pattern, text) { add(match.1, from: match.0) }
            // "import shop.coupon" and "import shop.coupon as c".
            for match in matches(#"(?m)^[ \t]*import[ \t]+([\w.]+)()"#, text) {
                let module = match.0
                let alias = matches(
                    #"(?m)^[ \t]*import[ \t]+"# + NSRegularExpression.escapedPattern(for: module)
                        + #"[ \t]+as[ \t]+(\w+)()"#, text
                ).first?.0
                result[alias ?? module] = module
            }
        case .swift:
            break
        }
        return result
    }

    /// The names a JavaScript file exports, or nil if it exports nothing: then it may be
    /// a plain script whose names are global.
    static func exported(in text: String) -> Set<String>? {
        var names: Set<String> = []
        var any = false
        let declared =
            #"(?m)^\s*export\s+(?:default\s+)?(?:declare\s+)?(?:abstract\s+)?(?:async\s+)?"#
            + #"(?:function\s*\*?|class|const|let|var|interface|type|enum)\s+([\w$]+)()"#
        for pattern in [
            declared,
            #"(?m)^\s*export\s*(?:type\s*)?\{([^}]*)\}()"#,
            #"(?m)^\s*export\s+default\s+([\w$]+)\s*;?\s*$()"#,
            #"(?:module\.)?exports\s*=\s*\{([^}]*)\}()"#,
            #"module\.exports\s*=\s*([\w$]+)()"#,
            #"(?:module\.)?exports\.([\w$]+)\s*=()"#,
        ] {
            for match in matches(pattern, text) {
                any = true
                for word in match.0.split(whereSeparator: { !($0.isLetter || $0.isNumber || "_$".contains($0)) }) {
                    names.insert(String(word))
                }
            }
        }
        return any ? names : nil
    }

    private static func matches(_ pattern: String, _ text: String) -> [(String, String)] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap {
            guard let first = Range($0.range(at: 1), in: text),
                let second = Range($0.range(at: 2), in: text)
            else { return nil }
            return (String(text[first]), String(text[second]))
        }
    }
}
