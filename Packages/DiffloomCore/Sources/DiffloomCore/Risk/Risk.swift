/// Rules that flag risky changes. Pure: data in, data out.
public enum Risk {}

public enum Severity: String, Sendable, Codable, Comparable {
    /// Look carefully: nothing is wrong by itself.
    case review
    case warning
    case critical

    public static func < (a: Severity, b: Severity) -> Bool {
        let order: [Severity] = [.review, .warning, .critical]
        return (order.firstIndex(of: a) ?? 0) < (order.firstIndex(of: b) ?? 0)
    }
}

public struct Flag: Equatable, Sendable {
    public let ruleID: String
    public let severity: Severity
    /// Never holds the text that was found: it may be a secret.
    public let message: String
    /// The file, or nil for a flag about a command.
    public let path: String?
    /// A line of the file as it is now.
    public let line: Int?
    public let sessionID: String?

    public init(
        ruleID: String, severity: Severity, message: String, path: String? = nil, line: Int? = nil,
        sessionID: String? = nil
    ) {
        self.ruleID = ruleID
        self.severity = severity
        self.message = message
        self.path = path
        self.line = line
        self.sessionID = sessionID
    }
}

public struct RiskContext: Sendable {
    public let config: RiskConfig
    /// Every changed file of the project, so a moved file can be told from a deleted one.
    public let files: [ReviewFile]

    public init(config: RiskConfig = RiskConfig(), files: [ReviewFile] = []) {
        self.config = config
        self.files = files
    }
}

/// A rule about one changed file.
public protocol RiskRule: Sendable {
    var id: String { get }
    func evaluate(_ change: ReviewFile, context: RiskContext) -> [Flag]
}

extension RiskRule {
    func flag(_ severity: Severity, _ message: String, _ file: ReviewFile, line: Int? = nil) -> Flag {
        Flag(ruleID: id, severity: severity, message: message, path: file.path, line: line)
    }
}
