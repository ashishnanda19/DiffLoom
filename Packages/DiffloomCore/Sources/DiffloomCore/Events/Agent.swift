/// The coding agents Diffloom listens to.
public enum Agent: String, Sendable, CaseIterable, Codable {
    case claude
    case codex
}

extension Agent {
    /// The name to show people.
    public var title: String {
        switch self {
        case .claude: "Claude Code"
        case .codex: "Codex"
        }
    }
}
