import Foundation

extension Normalizer {
    /// Whichever vendor sent it. Nil for events that change nothing.
    public static func normalize(_ raw: RawEvent) -> NormalizedEvent? {
        switch raw.agent {
        case .claude: claude(raw)
        case .codex: codex(raw)
        }
    }

    /// Codex hook payloads. Field names come from Fixtures/codex (real captures):
    /// `apply_patch` carries the patch text in `tool_input.command`, shell commands are
    /// `Bash`, and `turn_id` marks the turn. There is no `Notification` event.
    /// Returns nil for events Diffloom does not use (subagents, compaction, model calls).
    public static func codex(_ raw: RawEvent) -> NormalizedEvent? {
        guard raw.agent == .codex,
            let payload = (try? JSONSerialization.jsonObject(with: raw.payload)) as? [String: Any],
            let name = payload["hook_event_name"] as? String,
            let session = payload["session_id"] as? String,
            let kind = codexKind(of: name)
        else { return nil }

        let cwd = payload["cwd"] as? String ?? ""
        let toolName = payload["tool_name"] as? String
        let tool = toolName.map(codexTool(named:))
        let command = (payload["tool_input"] as? [String: Any])?["command"] as? String

        return NormalizedEvent(
            agent: .codex,
            sessionID: session,
            turnID: payload["turn_id"] as? String,
            event: kind,
            time: raw.receivedAt,
            cwd: cwd,
            tool: tool,
            toolName: toolName,
            files: tool == .edit ? ApplyPatch.files(command ?? "", cwd: cwd) : [],
            command: tool == .shell ? command : nil,
            prompt: kind == .prompt ? payload["prompt"] as? String : nil,
            // The patch has no line numbers, so which lines changed is not known.
            edit: tool == .edit ? NormalizedEvent.Edit(old: nil, new: nil, ranges: [.unknown]) : nil)
    }

    private static func codexKind(of name: String) -> NormalizedEvent.Kind? {
        switch name {
        case "SessionStart": .sessionStart
        case "UserPromptSubmit": .prompt
        case "PreToolUse": .preToolUse
        case "PostToolUse": .postToolUse
        case "PermissionRequest": .needsInput
        case "Stop": .stop
        case "SessionEnd": .sessionEnd
        default: nil
        }
    }

    private static func codexTool(named name: String) -> NormalizedEvent.Tool {
        switch name {
        case "apply_patch": .edit
        case "Bash": .shell
        default: .other
        }
    }
}
