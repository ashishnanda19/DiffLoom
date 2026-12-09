import Foundation

@testable import DiffloomCore

extension Player {
    /// A Codex hook: the real payload from Fixtures/codex, for this session and folder.
    func codex(
        _ name: String, session: String, cwd: String, turn: String = "turn-1",
        command: String? = nil, prompt: String? = nil
    ) throws {
        let data = try Data(contentsOf: codexFolder.appending(path: "\(name).json"))
        var payload = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
        payload["session_id"] = session
        payload["cwd"] = cwd
        if payload["turn_id"] != nil { payload["turn_id"] = turn }
        if let command, var input = payload["tool_input"] as? [String: Any] {
            input["command"] = command
            payload["tool_input"] = input
        }
        if let prompt { payload["prompt"] = prompt }
        seconds += 1
        let raw = RawEvent(
            receivedAt: Date(timeIntervalSince1970: seconds), agent: .codex,
            payload: try JSONSerialization.data(withJSONObject: payload))
        try recorder.ingest(raw, live: true, now: raw.receivedAt)
    }

    /// Codex's `apply_patch`: the hook before, the files change, the hook after.
    func patch(
        _ repo: TempRepo, _ text: String, session: String, apply: () throws -> Void
    ) throws {
        let cwd = repo.folder.path
        try codex("pre_tool_use_apply_patch", session: session, cwd: cwd, command: text)
        try apply()
        try codex("post_tool_use_apply_patch", session: session, cwd: cwd, command: text)
    }

    /// A Codex shell command: the hook before, what it does, the hook after.
    func shell(
        _ repo: TempRepo, _ command: String, session: String, run: () throws -> Void
    ) throws {
        let cwd = repo.folder.path
        try codex("pre_tool_use_bash", session: session, cwd: cwd, command: command)
        try run()
        try codex("post_tool_use_bash", session: session, cwd: cwd, command: command)
    }
}
