import Foundation

/// A shell command a session asked to run.
public struct ShellCommand: Equatable, Sendable {
    public let sessionID: String
    public let command: String
    /// False when no result came back: refused, or failed.
    public let ran: Bool

    public init(sessionID: String, command: String, ran: Bool) {
        self.sessionID = sessionID
        self.command = command
        self.ran = ran
    }
}

/// R4: commands that publish or change things outside this Mac.
/// R8, for a command an agent ran rather than a line it wrote into a file: `rm -rf`,
/// `DROP TABLE` in a `psql` call, and the like.
public enum CommandRule {
    public static let id = "R4"
    public static let destructiveID = "R8"

    public static func flags(_ commands: [ShellCommand], config: RiskConfig = RiskConfig()) -> [Flag] {
        var flags: [Flag] = []
        let patterns = Matching.expressions(config.destructivePatterns)
        for command in commands {
            if config.enabled.contains(id) {
                for name in published(command.command, config.publishCommands) {
                    let flag = Flag(
                        ruleID: id, severity: command.ran ? .critical : .warning,
                        message: command.ran ? "Ran \(name)" : "Tried to run \(name)",
                        sessionID: command.sessionID)
                    if !flags.contains(flag) { flags.append(flag) }
                }
            }
            if config.enabled.contains(destructiveID), destroys(command.command, patterns) {
                let flag = Flag(
                    ruleID: destructiveID, severity: .warning,
                    message: command.ran ? "Ran a destructive command" : "Tried a destructive command",
                    sessionID: command.sessionID)
                if !flags.contains(flag) { flags.append(flag) }
            }
        }
        return flags
    }

    /// True when a command the line really runs matches a destructive pattern. Text that is
    /// only printed or searched for (`echo "rm -rf x"`, `git commit -m "drop table"`) is not.
    static func destroys(_ line: String, _ patterns: [NSRegularExpression]) -> Bool {
        let runs = ShellLine.commands(line).filter { words in
            guard let program = words.first.map({ ($0 as NSString).lastPathComponent }) else {
                return false
            }
            if ["echo", "printf", "grep", "rg", "cat"].contains(program) { return false }
            return !(program == "git" && ["commit", "log", "grep", "tag"].contains(where: words.contains))
        }.map { $0.joined(separator: " ") }
        // Together too, for a download piped into a shell.
        return (runs + [runs.joined(separator: " | ")]).contains { Matching.matches($0, patterns) }
    }

    /// The watched commands a command line really runs.
    static func published(_ line: String, _ watched: [String], depth: Int = 0) -> [String] {
        ShellLine.commands(line).flatMap { words -> [String] in
            guard let program = words.first.map({ ($0 as NSString).lastPathComponent }) else {
                return []
            }
            var rest = Array(words.dropFirst())
            // "bash -c '...'" runs its argument.
            if ["sh", "bash", "zsh"].contains(program), depth < 2,
                let option = rest.firstIndex(where: { $0.hasPrefix("-") && $0.hasSuffix("c") }),
                option + 1 < rest.count
            {
                return published(rest[option + 1], watched, depth: depth + 1)
            }
            if rest.contains("--dry-run") || program == "git" && rest.contains("-n") { return [] }
            var arguments: [String] = []
            while !rest.isEmpty {
                let word = rest.removeFirst()
                // These take a value that is not the subcommand.
                if ["-C", "-c", "--prefix", "--git-dir", "--work-tree"].contains(word) {
                    if !rest.isEmpty { rest.removeFirst() }
                } else if !word.hasPrefix("-") {
                    arguments.append(word)
                }
            }
            return watched.filter { name in
                let parts = name.split(separator: " ").map(String.init)
                return parts.first == program && arguments.starts(with: parts.dropFirst())
            }
        }
    }
}
