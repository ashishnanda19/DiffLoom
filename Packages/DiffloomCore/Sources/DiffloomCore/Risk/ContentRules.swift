import Foundation

/// R2: text that looks like a key or password. The text itself is never repeated.
struct SecretRule: RiskRule {
    let id = "R2"

    func evaluate(_ change: ReviewFile, context: RiskContext) -> [Flag] {
        let patterns = Matching.expressions(context.config.secretPatterns)
        guard let found = change.addedLines.first(where: { Matching.matches($0.text, patterns) })
        else { return [] }
        return [flag(.critical, "Looks like a secret was added", change, line: found.number)]
    }
}

/// R8: commands that destroy or open things up, written into a file.
struct DestructiveRule: RiskRule {
    let id = "R8"

    func evaluate(_ change: ReviewFile, context: RiskContext) -> [Flag] {
        if Matching.path(change.name, context.config.documentationFiles) { return [] }
        let patterns = Matching.expressions(context.config.destructivePatterns)
        guard let found = change.addedLines.first(where: { Matching.matches($0.text, patterns) })
        else { return [] }
        return [flag(.warning, "Destructive command added", change, line: found.number)]
    }
}

/// R9: much more taken out than put back.
struct LargeDeletionRule: RiskRule {
    let id = "R9"

    func evaluate(_ change: ReviewFile, context: RiskContext) -> [Flag] {
        let added = change.addedLines.count
        let removed = change.removedLines.count
        let lost = removed - added
        guard lost > 0, !change.wasMoved(among: context.files) else { return [] }

        // The length before is only known when the file's text now is.
        var share = 0.0
        if change.change == .deleted || !change.text.isEmpty {
            var now = change.text.split(separator: "\n", omittingEmptySubsequences: false).count
            if change.text.isEmpty || change.text.hasSuffix("\n") { now -= 1 }
            let before = now - added + removed
            if before >= context.config.shareMinimumLines { share = Double(lost) / Double(before) }
        }
        guard lost > context.config.largeDeletionLines || share > context.config.largeDeletionShare
        else { return [] }
        return [flag(.warning, "Large deletion: \(lost) lines", change)]
    }
}

/// R10: code that touches money.
struct MoneyRule: RiskRule {
    let id = "R10"

    func evaluate(_ change: ReviewFile, context: RiskContext) -> [Flag] {
        let words = context.config.moneyWords.map { $0.lowercased() }
        func found(_ text: String) -> String? {
            let low = text.lowercased()
            return words.first { low.contains($0) }
        }
        if let word = found(change.name) {
            return [flag(.review, "Money-related file: \(word)", change)]
        }
        // Prose and lockfiles mention these words without handling money.
        let skipped = context.config.documentationFiles + context.config.lockfiles
        if Matching.path(change.name, skipped) { return [] }
        for line in change.addedLines {
            if let word = found(line.text) {
                return [flag(.review, "Money-related change: \(word)", change, line: line.number)]
            }
        }
        guard let word = change.removedLines.lazy.compactMap(found).first else { return [] }
        return [flag(.review, "Money-related lines removed: \(word)", change)]
    }
}
