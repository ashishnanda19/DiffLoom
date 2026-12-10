import Foundation

/// One rule as the Risk rules page shows it.
public struct RuleRow: Equatable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let detail: String
    /// The most severe flag the rule can raise.
    public let severity: Severity
    public let enabled: Bool
    /// Flags it raised on the shown groups and sessions.
    public let hits: Int
}

public enum RuleCatalog {
    private static let rules: [(id: String, title: String, detail: String, severity: Severity)] = [
        ("R1", "Sensitive file", ".env, keys, certificates, credentials and secrets files", .critical),
        ("R2", "Secret-looking text", "Added text that looks like an access key or a private key", .critical),
        ("R3", "Tests weakened", "Assertions removed, tests skipped, or a test file deleted", .critical),
        ("R4", "Publishing command", "git push, npm publish, terraform apply and the like", .critical),
        ("R5", "CI or infrastructure", "Workflows, Dockerfiles, Terraform and Kubernetes files", .warning),
        ("R6", "Dependencies", "Package manifests, and large lockfile changes", .warning),
        ("R7", "Migration or schema", "Database migrations and schema files", .warning),
        ("R8", "Destructive pattern", "rm -rf, DROP TABLE, chmod 777, curl piped into a shell", .warning),
        ("R9", "Large deletion", "Over 200 lines lost, or over 40 percent of a file", .warning),
        ("R10", "Money-sensitive", "Payment, billing, price, discount, coupon or checkout", .review),
    ]

    /// R1 to R10 in order, with whether `risk.json` leaves each on and how often it fired.
    public static func rows(config: RiskConfig, board: ReviewBoard) -> [RuleRow] {
        let flags = board.cards.flatMap(\.risk.flags) + board.chips.flatMap(\.flags)
        let hits = Dictionary(grouping: flags, by: \.ruleID).mapValues(\.count)
        let enabled = Set(config.enabled)
        return rules.map { rule in
            RuleRow(
                id: rule.id, title: rule.title, detail: rule.detail, severity: rule.severity,
                enabled: enabled.contains(rule.id), hits: hits[rule.id] ?? 0)
        }
    }
}
