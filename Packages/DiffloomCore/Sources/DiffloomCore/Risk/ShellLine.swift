import Foundation

/// Splits a shell line into the commands it runs, as lists of words. Enough to tell a
/// command from a mention of one; it is not a shell.
enum ShellLine {
    private static let prefixes: Set<String> = [
        "sudo", "env", "time", "nohup", "command", "then", "do", "else", "!", "exec", "if",
        "elif", "while", "until",
    ]

    static func commands(_ line: String) -> [[String]] {
        var commands: [[String]] = []
        var words: [String] = []
        var word = ""
        var hasWord = false
        var quote: Character?
        var comment = false
        var escaped = false

        func endWord() {
            if hasWord { words.append(word) }
            word = ""
            hasWord = false
        }
        func endCommand() {
            endWord()
            // Skip "VAR=value", sudo and the like to reach the program.
            let start = words.firstIndex {
                !prefixes.contains($0)
                    && $0.range(of: #"^\w+="#, options: .regularExpression) == nil
            }
            if let start { commands.append(Array(words[start...])) }
            words = []
        }

        for character in withoutHeredocs(line) {
            if comment {
                if character != "\n" { continue }
                comment = false
            }
            if escaped {
                if character != "\n" { word.append(character) }
                escaped = false
            } else if let open = quote {
                if character == open { quote = nil } else { word.append(character) }
            } else if character == "\\" {
                escaped = true
                hasWord = true
            } else if character == "'" || character == "\"" {
                quote = character
                hasWord = true
            } else if character == "#" && !hasWord {
                comment = true
            } else if ";|&\n()`".contains(character) {
                endCommand()
            } else if character == " " || character == "\t" {
                endWord()
            } else {
                word.append(character)
                hasWord = true
            }
        }
        endCommand()
        return commands
    }

    /// The body of `<<EOF ... EOF` is text, not commands.
    private static func withoutHeredocs(_ line: String) -> String {
        var kept: [Substring] = []
        var end: String?
        for text in line.split(separator: "\n", omittingEmptySubsequences: false) {
            if let marker = end {
                if text.trimmingCharacters(in: .whitespaces) == marker { end = nil }
                continue
            }
            kept.append(text)
            // Not "<<<", and not a shift such as 1<<2: a marker starts with a letter.
            if let found = text.range(
                of: #"(?<!<)<<(?!<)[-~]?\s*['"]?[A-Za-z_]\w*"#, options: .regularExpression)
            {
                end = String(text[found].drop { !($0.isLetter || $0 == "_") })
            }
        }
        return kept.joined(separator: "\n")
    }
}
