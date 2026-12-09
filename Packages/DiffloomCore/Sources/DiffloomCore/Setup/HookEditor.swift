import Foundation

/// The two agents Diffloom installs hooks for, and the settings file each reads.
public enum HookTarget: String, Sendable, CaseIterable {
    case claude
    case codex

    public var title: String { self == .claude ? "Claude Code" : "Codex" }

    /// The events Diffloom listens to (SPEC A16 and A30).
    var events: [String] {
        switch self {
        case .claude:
            [
                "SessionStart", "UserPromptSubmit", "PreToolUse", "PostToolUse", "PermissionRequest",
                "Notification", "Stop", "StopFailure", "SessionEnd",
            ]
        case .codex:
            [
                "SessionStart", "UserPromptSubmit", "PreToolUse", "PermissionRequest", "PostToolUse",
                "Stop", "SessionEnd",
            ]
        }
    }

    /// Kept literal: the agent runs it through a shell, which expands `$HOME`.
    var command: String { "$HOME/.diffloom/bin/diffloom-hook \(rawValue)" }
}

public enum HookEditError: Error, Equatable {
    /// The settings file is not JSON, or not a JSON object. Nothing is changed.
    case notAnObject
}

/// What an install or removal would do to one settings file.
public struct HookPlan: Equatable, Sendable {
    /// The whole new file.
    public let after: Data
    /// A unified diff of the change; empty when nothing changes.
    public let preview: String

    public var changed: Bool { !preview.isEmpty }
}

/// Adds or removes Diffloom's hooks in an agent's settings JSON. Pure: bytes in, bytes out.
/// Our entries are the ones whose command contains `diffloom-hook`; everything else is kept
/// in its place. The same rules as `tools/install-*-hooks.sh`.
public enum HookEditor {
    public static func install(
        _ target: HookTarget, into existing: Data?
    ) throws(HookEditError) -> HookPlan {
        try plan(target, existing, adding: true)
    }

    public static func remove(
        _ target: HookTarget, from existing: Data?
    ) throws(HookEditError) -> HookPlan {
        try plan(target, existing, adding: false)
    }

    private static func plan(
        _ target: HookTarget, _ existing: Data?, adding: Bool
    ) throws(HookEditError) -> HookPlan {
        let text = existing.map { String(decoding: $0, as: UTF8.self) } ?? ""
        let blank = text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let before: JSON
        if blank {
            before = .object([])
        } else {
            guard let parsed = try? JSON.parse(Data(text.utf8)), case .object = parsed
            else { throw .notAnObject }
            before = parsed
        }

        var after = strip(before)
        if adding {
            for event in target.events { after = append(target, event: event, to: after) }
        }
        // Compared as JSON, so formatting alone never counts as a change.
        guard after != before else { return HookPlan(after: Data(text.utf8), preview: "") }
        let printed = after.printed()
        return HookPlan(
            after: Data(printed.utf8),
            preview: LineDiff.unified(
                blank ? "" : text, printed, oldName: "current", newName: "proposed"))
    }

    private static func isOurs(_ handler: JSON) -> Bool {
        guard case .string(let command)? = handler["command"] else { return false }
        return command.contains("diffloom-hook")
    }

    private static func handlers(_ group: JSON) -> [JSON] {
        guard case .array(let list)? = group["hooks"] else { return [] }
        return list
    }

    /// Removes our handlers, then any group, event or `hooks` key they leave empty.
    private static func strip(_ root: JSON) -> JSON {
        guard case .object(var members) = root,
            let at = members.firstIndex(where: { $0.key == "hooks" }),
            case .object(let events) = members[at].value
        else { return root }

        var kept: [JSON.Member] = []
        for event in events {
            guard case .array(let groups) = event.value,
                groups.contains(where: { handlers($0).contains(where: isOurs) })
            else {
                kept.append(event)
                continue
            }
            var left: [JSON] = []
            for group in groups {
                guard handlers(group).contains(where: isOurs), case .object(var fields) = group
                else {
                    left.append(group)
                    continue
                }
                let rest = handlers(group).filter { !isOurs($0) }
                if rest.isEmpty { continue }
                if let index = fields.firstIndex(where: { $0.key == "hooks" }) {
                    fields[index].value = .array(rest)
                }
                left.append(.object(fields))
            }
            if !left.isEmpty { kept.append(JSON.Member(key: event.key, value: .array(left))) }
        }
        if kept.isEmpty {
            members.remove(at: at)
        } else {
            members[at].value = .object(kept)
        }
        return .object(members)
    }

    private static func append(_ target: HookTarget, event: String, to root: JSON) -> JSON {
        guard case .object(var members) = root else { return root }
        let entry = JSON.object([
            .init(key: "hooks", value: .array([
                .object([
                    .init(key: "type", value: .string("command")),
                    .init(key: "command", value: .string(target.command)),
                    .init(key: "timeout", value: .number("5")),
                ])
            ]))
        ])
        var events: [JSON.Member] = []
        var place = members.count
        if let at = members.firstIndex(where: { $0.key == "hooks" }) {
            place = at
            if case .object(let found) = members[at].value { events = found }
        }
        if let index = events.firstIndex(where: { $0.key == event }),
            case .array(let groups) = events[index].value
        {
            events[index].value = .array(groups + [entry])
        } else {
            events.append(JSON.Member(key: event, value: .array([entry])))
        }
        let hooks = JSON.Member(key: "hooks", value: .object(events))
        if place < members.count { members[place] = hooks } else { members.append(hooks) }
        return .object(members)
    }
}
