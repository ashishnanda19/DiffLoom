import Foundation

/// R1: files that usually hold secrets.
struct SensitiveFileRule: RiskRule {
    let id = "R1"

    func evaluate(_ change: ReviewFile, context: RiskContext) -> [Flag] {
        guard Matching.path(change.name, context.config.sensitiveFiles) else { return [] }
        return [flag(.critical, "Sensitive file changed", change)]
    }
}

/// R5: how the project is built and deployed.
struct InfrastructureRule: RiskRule {
    let id = "R5"

    func evaluate(_ change: ReviewFile, context: RiskContext) -> [Flag] {
        let manifest =
            Matching.path(change.name, ["*.yml", "*.yaml"])
            && change.addedLines.contains { $0.text.hasPrefix("apiVersion:") }
        guard manifest || Matching.path(change.name, context.config.infrastructureFiles) else {
            return []
        }
        return [flag(.warning, "CI or infrastructure file changed", change)]
    }
}

/// R6: what the project depends on.
struct DependencyRule: RiskRule {
    let id = "R6"

    func evaluate(_ change: ReviewFile, context: RiskContext) -> [Flag] {
        if Matching.path(change.name, context.config.dependencyFiles) {
            return [flag(.warning, "Dependencies file changed", change)]
        }
        let size = change.addedLines.count + change.removedLines.count
        guard Matching.path(change.name, context.config.lockfiles),
            size >= context.config.lockfileLines
        else { return [] }
        return [flag(.warning, "Large lockfile change: \(size) lines", change)]
    }
}

/// R7: the shape of stored data.
struct MigrationRule: RiskRule {
    let id = "R7"

    func evaluate(_ change: ReviewFile, context: RiskContext) -> [Flag] {
        guard Matching.path(change.name, context.config.migrationFiles) else { return [] }
        return [flag(.warning, "Migration or schema file changed", change)]
    }
}
