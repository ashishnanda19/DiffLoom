import Foundation

public enum RiskStatus: String, Sendable, Equatable {
    case red, yellow, green
    /// Nothing flagged yet, but a session is still at work.
    case inProgress
}

public struct GroupRisk: Equatable, Sendable {
    public let status: RiskStatus
    /// Most severe first.
    public let flags: [Flag]
    /// For each file of the group, by path.
    public let files: [String: RiskStatus]
}

public enum RiskEngine {
    static let rules: [any RiskRule] = [
        SensitiveFileRule(), SecretRule(), WeakenedTestRule(), InfrastructureRule(),
        DependencyRule(), MigrationRule(), DestructiveRule(), LargeDeletionRule(), MoneyRule(),
    ]

    /// The file rules over every changed file of a project.
    public static func flags(_ files: [ReviewFile], config: RiskConfig = RiskConfig()) -> [Flag] {
        let context = RiskContext(config: config, files: files)
        let active = rules.filter { config.enabled.contains($0.id) }
        return files.flatMap { file in active.flatMap { $0.evaluate(file, context: context) } }
    }

    /// One group's colour. `flags` are the project's file flags, `commands` its sessions'.
    public static func assess(
        _ group: ReviewGroup, flags: [Flag], commands: [ShellCommand], sessions: [Session],
        config: RiskConfig = RiskConfig()
    ) -> GroupRisk {
        let paths = Set(group.files.map(\.path))
        let ids = Set(group.sessionIDs)
        let own =
            flags.filter { $0.path.map(paths.contains) == true }
            + CommandRule.flags(commands.filter { ids.contains($0.sessionID) }, config: config)
        let working = sessions.contains {
            ids.contains($0.id) && ($0.state == .working || $0.state == .needsYou)
        }
        var files: [String: RiskStatus] = [:]
        for path in paths {
            files[path] = status(
                own.filter { $0.path == path }, group.overlaps.filter { $0.path == path },
                working: working)
        }
        return GroupRisk(
            status: status(own, group.overlaps, working: working),
            flags: own.enumerated()
                .sorted { ($1.element.severity, $0.offset) < ($0.element.severity, $1.offset) }
                .map(\.element),
            files: files)
    }

    /// Red on anything critical or a red overlap; yellow on anything else (amendment A5);
    /// green only when every session is done, ended or stale (A17).
    public static func status(_ flags: [Flag], _ overlaps: [Overlap], working: Bool) -> RiskStatus {
        if flags.contains(where: { $0.severity == .critical }) || overlaps.contains(where: \.isRed) {
            return .red
        }
        if !flags.isEmpty || !overlaps.isEmpty { return .yellow }
        return working ? .inProgress : .green
    }
}
