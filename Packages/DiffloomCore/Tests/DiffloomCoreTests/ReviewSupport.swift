import Foundation

@testable import DiffloomCore

/// One change by a session, `at` seconds after the start.
func touch(
    _ session: String = "a", at seconds: TimeInterval = 0, path: String = "", tool: String = "Edit",
    turn: String? = nil, old: String? = nil, new: String? = nil,
    ranges: [NormalizedEvent.LineRange] = []
) -> Touch {
    Touch(
        sessionID: session, path: path, time: Date(timeIntervalSince1970: seconds), tool: tool,
        turnID: turn, oldString: old, newString: new, ranges: ranges)
}

/// A file whose whole text is new (unless `changed` is false), in the worktree `root`.
func reviewFile(
    _ name: String, _ text: String = "", root: String = "/shop", edits: [Touch] = [touch()],
    changed: Bool = true
) -> ReviewFile {
    let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
        .map { Hunk.Line(.added, String($0)) }
    let hunk = Hunk(oldStart: 0, oldLines: 0, newStart: 1, newLines: lines.count, lines: lines)
    return ReviewFile(
        path: "\(root)/\(name)", name: name, hunks: text.isEmpty || !changed ? [] : [hunk], text: text,
        edits: edits)
}

func reviewSession(_ id: String, prompt: String? = nil, at seconds: TimeInterval = 0) -> Session {
    Session(
        id: id, agent: .claude, cwd: "/shop", startedAt: Date(timeIntervalSince1970: seconds),
        state: .done, firstPrompt: prompt, lastEventAt: Date(timeIntervalSince1970: seconds))
}
