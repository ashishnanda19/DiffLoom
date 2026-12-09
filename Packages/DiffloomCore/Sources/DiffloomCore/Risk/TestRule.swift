import Foundation

/// R3: tests turned off, checking less, or gone.
struct WeakenedTestRule: RiskRule {
    let id = "R3"

    func evaluate(_ change: ReviewFile, context: RiskContext) -> [Flag] {
        if Matching.path(change.name, context.config.documentationFiles) { return [] }
        let isTest = TestName.isTest(change.name)
        if change.change == .deleted {
            // A placeholder or data file in a test folder holds no test.
            let holdsTests =
                TestName.subject(change.name) != nil || isTest && Language(name: change.name) != nil
            let gone = holdsTests && !change.wasMoved(among: context.files)
            return gone ? [flag(.critical, "Test file deleted", change)] : []
        }

        var flags: [Flag] = []
        let skips = Matching.expressions(
            context.config.skipAnywherePatterns + (isTest ? context.config.skipPatterns : []))
        let added = change.addedLines.filter { Matching.matches($0.text, skips) }
        // As many taken out as put in: a skipped test was renamed or moved.
        let removed = change.removedLines.filter { Matching.matches($0, skips) }
        if added.count > removed.count, let first = added.first {
            flags.append(flag(.critical, "A test was turned off", change, line: first.number))
        }
        if isTest {
            let checks = Matching.expressions(context.config.assertionPatterns)
            let count = { (lines: [String]) in
                lines.filter { !Self.isComment($0) && Matching.matches($0, checks) }.count
            }
            let lost = count(change.removedLines) - count(change.addedLines.map(\.text))
            if lost > 0 {
                let noun = lost == 1 ? "assertion" : "assertions"
                flags.append(flag(.critical, "\(lost) \(noun) removed from a test", change))
            }
        }
        return flags
    }

    /// A commented-out assertion no longer checks anything.
    private static func isComment(_ line: String) -> Bool {
        let text = line.trimmingCharacters(in: .whitespaces)
        if ["//", "/*", "*"].contains(where: text.hasPrefix) { return true }
        return text.hasPrefix("#") && !["#expect", "#require", "#["].contains(where: text.hasPrefix)
    }
}
