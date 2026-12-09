import Foundation
import Testing

@testable import DiffloomCore

/// Real Claude Code payloads captured from the sandbox, with names and text replaced.
@Suite("Claude fixtures")
struct FixtureTests {
    static let folder = repositoryRoot.appending(
        path: "Packages/DiffloomCore/Tests/DiffloomCoreTests/Fixtures/claude")

    @Test("each captured event survives the log and shows in it", arguments: [
        ("session_start", "SessionStart", nil),
        ("user_prompt_submit", "UserPromptSubmit", nil),
        ("pre_tool_use_edit", "PreToolUse", "Edit"),
        ("post_tool_use_edit", "PostToolUse", "Edit"),
        ("post_tool_use_read", "PostToolUse", "Read"),
        ("pre_tool_use_bash", "PreToolUse", "Bash"),
        ("post_tool_use_bash", "PostToolUse", "Bash"),
        ("notification_idle", "Notification", nil),
        ("notification_permission", "Notification", nil),
        ("permission_request_write", "PermissionRequest", "Write"),
        ("pre_tool_use_write", "PreToolUse", "Write"),
        ("post_tool_use_write", "PostToolUse", "Write"),
        ("stop", "Stop", nil),
        ("session_end", "SessionEnd", nil),
    ] as [(String, String, String?)])
    func fixture(name: String, event: String, tool: String?) throws {
        let payload = try Data(contentsOf: Self.folder.appending(path: "\(name).json"))
        let raw = RawEvent(
            receivedAt: Date(timeIntervalSince1970: 0), agent: .claude, payload: payload)
        let stored = try #require(RawEvent(logLine: raw.logLine))

        let summary = EventSummary(stored)
        #expect(summary.eventName == event)
        #expect(summary.toolName == tool)
        #expect(summary.session?.count == 8)

        let text = String(decoding: payload, as: UTF8.self)
        let homes = text.matches(of: /\/Users\/([A-Za-z0-9_]+)/).map { String($0.1) }
        #expect(homes.allSatisfy { $0 == "dev" })
    }
}
