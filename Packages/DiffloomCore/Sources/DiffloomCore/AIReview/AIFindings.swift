import Foundation

public enum AIReviewError: Error, Equatable, CustomStringConvertible {
    case notInstalled
    case timedOut
    case failed(String)
    case badAnswer(String)
    /// Every file was left out (secrets, binary, too large), so there is nothing to ask about.
    case nothingToSend([AILeftOut])
    case cache(String)

    public var description: String {
        switch self {
        case .notInstalled:
            "Claude Code was not found. Install it and sign in, then try again."
        case .timedOut: "The AI review took too long and was stopped."
        case .failed(let why): "The AI review failed: \(why)"
        case .badAnswer(let start): "The AI answered in a form Diffloom cannot read: \(start)"
        case .nothingToSend: "None of this group's files can be sent for review."
        case .cache(let why): "The review could not be saved: \(why)"
        }
    }
}

/// One thing the AI pointed out.
public struct AIFinding: Equatable, Sendable, Codable {
    public let severity: Severity
    /// File names as the AI gave them.
    public let files: [String]
    public let line: Int?
    public let title: String
    public let explanation: String
    public let suggestedFix: String?

    /// A flag with rule id `AI1`. It links to a file only when the name matches one of the
    /// group's files; otherwise the finding is kept without a link.
    public func flag(in group: [ReviewFile]) -> Flag {
        let file = files.lazy.compactMap { AIFindings.match($0, in: group) }.first
        return Flag(
            ruleID: AIFindings.ruleID, severity: severity, message: title, path: file?.path,
            line: file == nil ? nil : line)
    }
}

/// Reads the AI's answer (amendment A31). Pure and defensive; it never guesses.
public enum AIFindings {
    public static let ruleID = "AI1"

    /// The findings, and how many items could not be read. The array may sit inside a code
    /// fence, have text around it, or be the `findings` of an object.
    public static func parse(_ answer: String) throws(AIReviewError) -> (findings: [AIFinding], skipped: Int) {
        let items = try array(in: answer)
        var found: [AIFinding] = []
        var skipped = 0
        for item in items {
            if let finding = (item as? [String: Any]).flatMap(finding(from:)) {
                found.append(finding)
            } else {
                skipped += 1
            }
        }
        return (found, skipped)
    }

    static func match(_ name: String, in files: [ReviewFile]) -> ReviewFile? {
        let wanted = name.trimmingCharacters(in: .whitespaces)
        guard !wanted.isEmpty else { return nil }
        return files.first { $0.name == wanted }
            ?? files.first { $0.name.hasSuffix("/" + wanted) || wanted.hasSuffix("/" + $0.name) }
    }

    private static func array(in answer: String) throws(AIReviewError) -> [Any] {
        let text = answer.trimmingCharacters(in: .whitespacesAndNewlines)
        let start = String(text.prefix(80))
        if let whole = decode(text) { return try items(of: whole, start) }
        // Text or a fence around it: take the first balanced array.
        guard let span = firstArray(in: text), let found = decode(span) else {
            throw .badAnswer(start)
        }
        return try items(of: found, start)
    }

    private static func items(of value: Any, _ start: String) throws(AIReviewError) -> [Any] {
        if let list = value as? [Any] { return list }
        if let object = value as? [String: Any], let list = object["findings"] as? [Any] { return list }
        throw .badAnswer(start)
    }

    private static func decode(_ text: String) -> Any? {
        try? JSONSerialization.jsonObject(with: Data(text.utf8))
    }

    /// The first `[` to its matching `]`, ignoring brackets inside strings.
    private static func firstArray(in text: String) -> String? {
        let characters = Array(text)
        guard let open = characters.firstIndex(of: "[") else { return nil }
        var depth = 0
        var inString = false
        var escaped = false
        for index in open..<characters.count {
            let character = characters[index]
            if inString {
                if escaped { escaped = false } else if character == "\\" { escaped = true }
                else if character == "\"" { inString = false }
                continue
            }
            switch character {
            case "\"": inString = true
            case "[": depth += 1
            case "]":
                depth -= 1
                if depth == 0 { return String(characters[open...index]) }
            default: break
            }
        }
        return nil
    }

    private static func finding(from item: [String: Any]) -> AIFinding? {
        guard let title = (item["title"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
            !title.isEmpty
        else { return nil }
        return AIFinding(
            severity: severity(item["severity"] as? String),
            files: names(item["files"] ?? item["file"]),
            line: line(item["line"]),
            title: title,
            explanation: (item["explanation"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "",
            suggestedFix: (item["suggestedFix"] as? String)
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.flatMap { $0.isEmpty ? nil : $0 })
    }

    /// Never above `warning`: a guess is not critical (amendment A31).
    private static func severity(_ word: String?) -> Severity {
        switch word?.lowercased() {
        case "warning", "warn", "medium", "high", "critical", "error": .warning
        default: .review
        }
    }

    private static func names(_ value: Any?) -> [String] {
        if let list = value as? [String] { return list }
        if let one = value as? String { return [one] }
        return []
    }

    private static func line(_ value: Any?) -> Int? {
        let number: Int?
        switch value {
        case let int as Int: number = int
        case let text as String: number = Int(text.trimmingCharacters(in: .whitespaces))
        default: number = nil
        }
        return number.flatMap { $0 > 0 ? $0 : nil }
    }
}
