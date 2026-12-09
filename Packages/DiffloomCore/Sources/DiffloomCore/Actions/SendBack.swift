import Foundation

/// Text for telling an agent what to fix. Pure.
public enum SendBack {
    /// One line per flag, then the user's note. `name` gives a file's short name.
    public static func prompt(flags: [Flag], note: String, name: (String) -> String) -> String {
        var lines = flags.map { flag -> String in
            guard let path = flag.path else { return "- \(flag.message)." }
            let place = flag.line.map { " (line \($0))" } ?? ""
            return "- In \(name(path))\(place): \(flag.message)."
        }
        if !lines.isEmpty { lines.insert("Please look at these points in your changes:", at: 0) }
        let extra = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if !extra.isEmpty { lines += (lines.isEmpty ? [] : [""]) + [extra] }
        return lines.joined(separator: "\n")
    }
}

/// The AppleScript that opens Terminal on a Claude Code session. Pure.
public enum ResumeScript {
    /// `claude --resume <id>` is in `claude --help`.
    public static func command(cwd: String, sessionID: String) -> String {
        "cd \(Shell.quote(cwd)) && claude --resume \(Shell.quote(sessionID))"
    }

    public static func appleScript(cwd: String, sessionID: String) -> String {
        let command = Shell.appleScript(command(cwd: cwd, sessionID: sessionID))
        return """
            tell application "Terminal"
                activate
                do script "\(command)"
            end tell
            """
    }
}
