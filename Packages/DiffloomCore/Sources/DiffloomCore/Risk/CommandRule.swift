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
public enum CommandRule {
    public static let id = "R4"

    public static func flags(_ commands: [ShellCommand], config: RiskConfig = RiskConfig()) -> [Flag] {
        guard config.enabled.contains(id) else { return [] }
        var flags: [Flag] = []
        for command in commands {
            for name in published(command.command, config.publishCommands) {
                let flag = Flag(
                    ruleID: id, severity: command.ran ? .critical : .warning,
                    message: command.ran ? "Ran \(name)" : "Tried to run \(name)",
                    sessionID: command.sessionID)
                if !flags.contains(flag) { flags.append(flag) }
            }
        }
        return flags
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
