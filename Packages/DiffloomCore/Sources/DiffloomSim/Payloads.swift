import DiffloomCore
import Foundation

/// Builds hook payloads from the real ones captured in Phase 1 and 2, replacing only
/// ids, paths and text.
struct Payloads {
    let fixtures: URL
    let cwd: String

    func make(
        _ fixture: String, session: String, prompt: String, tool: String? = nil,
        top: [String: Any] = [:], input: [String: Any] = [:], response: [String: Any] = [:]
    ) throws(SimError) -> Data {
        let url = fixtures.appending(path: "\(fixture).json")
        guard let data = FileManager.default.contents(atPath: url.path),
            var payload = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        else { throw .unreadable(url.path) }

        var ids: [String: Any] = [
            "session_id": session, "cwd": cwd, "prompt_id": prompt,
            "transcript_path": "/dev/null", "scratchpad_dir": NSTemporaryDirectory(),
        ]
        ids["tool_use_id"] = tool
        // Only keys the real payload has are set.
        for (key, value) in ids.merging(top, uniquingKeysWith: { _, new in new })
        where payload[key] != nil {
            payload[key] = value
        }
        for (name, values) in [("tool_input", input), ("tool_response", response)] {
            guard var part = payload[name] as? [String: Any] else { continue }
            for (key, value) in values where part[key] != nil { part[key] = value }
            payload[name] = part
        }
        guard let result = try? JSONSerialization.data(withJSONObject: payload) else {
            throw .unreadable(fixture)
        }
        return result
    }

    /// Codex's `apply_patch` text (Fixtures/codex): a new file, or the one stretch that changed.
    static func applyPatch(path: String, old: String?, new: String) -> String {
        func marked(_ text: String, _ mark: String) -> [String] {
            var parts = text.components(separatedBy: "\n")
            if parts.last == "" { parts.removeLast() }
            return parts.map { mark + $0 }
        }
        let head = ["*** Begin Patch"], tail = ["*** End Patch"]
        guard let old else {
            return (head + ["*** Add File: \(path)"] + marked(new, "+") + tail).joined(separator: "\n")
        }
        let change = strings(old, new)
        return (head + ["*** Update File: \(path)", "@@"] + marked(change.old, "-")
            + marked(change.new, "+") + tail).joined(separator: "\n")
    }

    /// The patch in the shape Claude Code reports, from git's own diff.
    static func patch(_ before: String, _ after: String) throws(SimError) -> [[String: Any]] {
        let folder = FileManager.default.temporaryDirectory.appending(path: "sim-\(UUID())")
        defer { try? FileManager.default.removeItem(at: folder) }
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data(before.utf8).write(to: folder.appending(path: "old"))
            try Data(after.utf8).write(to: folder.appending(path: "new"))
        } catch {
            throw .unreadable(folder.path)
        }
        let arguments = ["diff", "--no-index", "--no-color", "--no-ext-diff", "--", "old", "new"]
        guard let result = try? GitRunner().run(arguments, in: folder.path, timeout: 10),
            result.status <= 1
        else { throw .git("diff") }
        return (DiffParser.parse(result.text).first?.hunks ?? []).map { hunk in
            let lines = hunk.lines.map { line in
                (line.kind == .added ? "+" : line.kind == .removed ? "-" : " ") + line.text
            }
            return [
                "oldStart": hunk.oldStart, "oldLines": hunk.oldLines, "newStart": hunk.newStart,
                "newLines": hunk.newLines, "lines": lines,
            ]
        }
    }

    /// The one stretch that changed, as an edit tool's old and new strings.
    static func strings(_ before: String, _ after: String) -> (old: String, new: String) {
        let old = before.split(separator: "\n", omittingEmptySubsequences: false)
        let new = after.split(separator: "\n", omittingEmptySubsequences: false)
        var start = zip(old, new).prefix { $0 == $1 }.count
        var end = zip(old.reversed(), new.reversed()).prefix { $0 == $1 }.count
        end = min(end, old.count - start, new.count - start)
        // An insertion or deletion needs a neighbouring line to be found by.
        if (old.count - start - end == 0 || new.count - start - end == 0) && start > 0 { start -= 1 }
        let join = { (lines: [Substring]) in
            lines[start..<max(start, lines.count - end)].joined(separator: "\n")
        }
        return (join(old), join(new))
    }
}
