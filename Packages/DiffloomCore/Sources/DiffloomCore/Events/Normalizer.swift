import Foundation

/// Turns a vendor payload into a `NormalizedEvent`. Pure. Field names come from the
/// payloads in Tests/DiffloomCoreTests/Fixtures.
public enum Normalizer {
    /// Returns nil for events that change nothing: unknown ones, and notifications
    /// other than a permission request (the idle reminder, amendment A6).
    public static func claude(_ raw: RawEvent) -> NormalizedEvent? {
        guard raw.agent == .claude,
            let payload = (try? JSONSerialization.jsonObject(with: raw.payload)) as? [String: Any],
            let name = payload["hook_event_name"] as? String,
            let session = payload["session_id"] as? String,
            let kind = kind(of: name, payload)
        else { return nil }

        let toolName = payload["tool_name"] as? String
        let tool = toolName.map(tool(named:))
        let input = payload["tool_input"] as? [String: Any]
        let path = input?["file_path"] as? String

        return NormalizedEvent(
            agent: .claude,
            sessionID: session,
            turnID: payload["prompt_id"] as? String,
            event: kind,
            time: raw.receivedAt,
            cwd: payload["cwd"] as? String ?? "",
            tool: tool,
            toolName: toolName,
            files: tool == .edit ? [path].compactMap { $0 } : [],
            command: tool == .shell ? input?["command"] as? String : nil,
            prompt: kind == .prompt ? payload["prompt"] as? String : nil,
            edit: tool == .edit
                ? edit(input, response: payload["tool_response"] as? [String: Any]) : nil)
    }

    /// The whole file as it was before a finished edit, when the agent reports it.
    public static func originalFile(_ raw: RawEvent) -> Snapshot? {
        guard let payload = (try? JSONSerialization.jsonObject(with: raw.payload)) as? [String: Any],
            let response = payload["tool_response"] as? [String: Any]
        else { return nil }
        if let original = response["originalFile"] as? String {
            return Snapshot(existed: true, content: Data(original.utf8))
        }
        return response["type"] as? String == "create" ? Snapshot(existed: false, content: nil) : nil
    }

    private static func kind(of name: String, _ payload: [String: Any]) -> NormalizedEvent.Kind? {
        switch name {
        case "SessionStart": .sessionStart
        case "UserPromptSubmit": .prompt
        case "PreToolUse": .preToolUse
        case "PostToolUse": .postToolUse
        case "PermissionRequest": .needsInput
        case "Notification":
            payload["notification_type"] as? String == "permission_prompt" ? .needsInput : nil
        // StopFailure replaces Stop when the API fails (amendment A16).
        case "Stop", "StopFailure": .stop
        case "SessionEnd": .sessionEnd
        default: nil
        }
    }

    private static func tool(named name: String) -> NormalizedEvent.Tool {
        switch name {
        case "Edit", "Write": .edit
        case "Bash": .shell
        default: .other
        }
    }

    /// Edit sends old and new text; Write sends the whole new content, and its response
    /// carries what was there before. Line ranges exist only once the edit has happened.
    private static func edit(
        _ input: [String: Any]?, response: [String: Any]?
    ) -> NormalizedEvent.Edit? {
        guard let input else { return nil }
        let content = input["content"] as? String
        let old = input["old_string"] as? String ?? response?["originalFile"] as? String
        let new = input["new_string"] as? String ?? content

        let patch = response?["structuredPatch"] as? [[String: Any]] ?? []
        var ranges = patch.flatMap(changedBlocks)
        // A new file has no patch: all of it is new.
        if ranges.isEmpty, response?["type"] as? String == "create", let content, !content.isEmpty {
            let lines = content.split(separator: "\n", omittingEmptySubsequences: false).count
            ranges = [.init(start: 1, count: content.hasSuffix("\n") ? lines - 1 : lines)]
        }
        return NormalizedEvent.Edit(old: old, new: new, ranges: ranges)
    }

    /// The runs of added and removed lines in one hunk, leaving out its context lines.
    private static func changedBlocks(_ hunk: [String: Any]) -> [NormalizedEvent.LineRange] {
        guard var line = hunk["newStart"] as? Int, let lines = hunk["lines"] as? [String] else {
            return []
        }
        var blocks: [NormalizedEvent.LineRange] = []
        var open: (start: Int, added: Int, removed: Int)?
        func close() {
            if let block = open {
                blocks.append(
                    .init(start: max(block.start, 1), count: block.added, removed: block.removed))
            }
            open = nil
        }
        for text in lines where !text.hasPrefix("\\") {
            if text.hasPrefix("+") || text.hasPrefix("-") {
                var block = open ?? (line, 0, 0)
                if text.hasPrefix("+") {
                    block.added += 1
                    line += 1
                } else {
                    block.removed += 1
                }
                open = block
            } else {
                close()
                line += 1
            }
        }
        close()
        return blocks
    }
}
