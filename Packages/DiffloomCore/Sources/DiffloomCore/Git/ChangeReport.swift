import Foundation

/// Plain text for the debug window: the files a session changed and their diffs. Pure.
public enum ChangeReport {
    public static func text(_ session: Session, _ files: [ChangedFile]) -> String {
        var lines = [
            "\(session.folderName) · \(session.agent.rawValue) · \(session.state.rawValue)",
            "Baseline: \(session.baselineCommit.map { String($0.prefix(8)) } ?? "none (not a git folder, or not readable)")",
            "",
        ]
        if files.isEmpty { return (lines + ["No changed files."]).joined(separator: "\n") }

        for file in files {
            let how = file.approximate ? "\(file.tool), compared with the commit" : file.tool
            lines.append("\(file.change.rawValue)  \(file.name)  (\(how))")
        }
        for file in files {
            lines += ["", "=== \(file.name)"]
            if file.diff.isBinary {
                lines.append("Binary file")
            } else if file.diff.hunks.isEmpty {
                lines.append("No lines to show")
            }
            for hunk in file.diff.hunks {
                lines.append("@@ -\(hunk.oldStart),\(hunk.oldLines) +\(hunk.newStart),\(hunk.newLines) @@")
                for line in hunk.lines {
                    let mark = line.kind == .added ? "+" : line.kind == .removed ? "-" : " "
                    lines.append(mark + line.text)
                    if line.noNewline { lines.append("\\ No newline at end of file") }
                }
            }
        }
        return lines.joined(separator: "\n")
    }
}
