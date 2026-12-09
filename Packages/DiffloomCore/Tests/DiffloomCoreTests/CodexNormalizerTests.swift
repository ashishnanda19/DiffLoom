import Foundation
import Testing

@testable import DiffloomCore

let codexFolder = repositoryRoot.appending(
    path: "Packages/DiffloomCore/Tests/DiffloomCoreTests/Fixtures/codex")

/// A real Codex payload from Fixtures/codex, with the given top-level fields replaced.
func codexFixture(_ name: String, replacing top: [String: Any] = [:]) throws -> RawEvent {
    var payload = try #require(
        try JSONSerialization.jsonObject(
            with: Data(contentsOf: codexFolder.appending(path: "\(name).json"))) as? [String: Any])
    for (key, value) in top { payload[key] = value }
    return RawEvent(
        receivedAt: at, agent: .codex,
        payload: try JSONSerialization.data(withJSONObject: payload))
}

private let sandbox = "/Users/dev/Desktop/DiffLoom/sandbox-shop"

@Suite("Codex normalizer")
struct CodexNormalizerTests {
    struct Row: Sendable {
        let fixture: String
        var event: NormalizedEvent.Kind
        var tool: NormalizedEvent.Tool? = nil
        var toolName: String? = nil
        var files: [String] = []
        var command: String? = nil
        var hasTurn = true
    }

    static let patchFiles = ["coupon.js", "notes.txt", "hello.txt", "README.md", "GUIDE.md"]

    @Test("one row per captured fixture", arguments: [
        Row(fixture: "session_start", event: .sessionStart, hasTurn: false),
        Row(fixture: "user_prompt_submit", event: .prompt),
        Row(
            fixture: "pre_tool_use_bash", event: .preToolUse, tool: .shell, toolName: "Bash",
            command: "printf '# README\\n' > README.md\nls"),
        Row(
            fixture: "post_tool_use_bash", event: .postToolUse, tool: .shell, toolName: "Bash",
            command: "printf '# README\\n' > README.md\nls"),
        Row(
            fixture: "pre_tool_use_apply_patch", event: .preToolUse, tool: .edit,
            toolName: "apply_patch", files: patchFiles),
        Row(
            fixture: "post_tool_use_apply_patch", event: .postToolUse, tool: .edit,
            toolName: "apply_patch", files: patchFiles),
        Row(fixture: "stop", event: .stop),
        Row(fixture: "session_end", event: .sessionEnd, hasTurn: false),
    ])
    func normalizes(row: Row) throws {
        let event = try #require(Normalizer.codex(try codexFixture(row.fixture)))
        #expect(event.agent == .codex)
        #expect(event.event == row.event)
        #expect(event.tool == row.tool)
        #expect(event.toolName == row.toolName)
        #expect(event.files == row.files.map { "\(sandbox)/\($0)" })
        #expect(event.command == row.command)
        #expect(event.cwd == sandbox)
        #expect(event.time == at)
        #expect(event.sessionID.count == 36)
        #expect((event.turnID != nil) == row.hasTurn)
        #expect((event.prompt != nil) == (row.event == .prompt))
        // A patch has no line numbers: the overlap check must not trust "no ranges".
        #expect(event.edit?.ranges == (row.tool == .edit ? [.unknown] : nil))
    }

    @Test("the turn id is the prompt grouping key")
    func turn() throws {
        // The prompt and the tool calls of one turn carry the same id.
        let ids = try ["user_prompt_submit", "pre_tool_use_bash", "stop"].map { name in
            let raw = try codexFixture(name, replacing: ["turn_id": "t-1"])
            return try #require(Normalizer.codex(raw)).turnID
        }
        #expect(ids == ["t-1", "t-1", "t-1"])
        // And the real captures have one.
        #expect(try Normalizer.codex(try codexFixture("user_prompt_submit"))?.turnID?.count == 36)
    }

    @Test("PermissionRequest is needs_input (documented shape; no real capture yet)")
    func permission() throws {
        // Codex's docs give PermissionRequest the same fields as PreToolUse. Replace this
        // with a real fixture when one is captured.
        let raw = try codexFixture(
            "pre_tool_use_apply_patch", replacing: ["hook_event_name": "PermissionRequest"])
        let event = try #require(Normalizer.codex(raw))
        #expect(event.event == .needsInput)
        #expect(event.tool == .edit)
    }

    @Test("events Diffloom does not use are dropped", arguments: [
        "SubagentStop", "SubagentStart", "Interrupt", "PreModelRequest", "PostModelRequest",
        "PreCompact", "PostCompact", "Notification", "Whatever",
    ])
    func ignored(name: String) throws {
        let raw = try codexFixture("stop", replacing: ["hook_event_name": name])
        #expect(Normalizer.codex(raw) == nil)
    }

    @Test("damaged or foreign input is dropped")
    func damaged() throws {
        #expect(Normalizer.codex(RawEvent(receivedAt: at, agent: .codex, payload: Data("nope".utf8))) == nil)
        let noSession = try codexFixture("stop", replacing: ["session_id": NSNull()])
        #expect(Normalizer.codex(noSession) == nil)
        // Claude's own payload is not read as Codex, and the other way round.
        let claude = try fixture("stop")
        #expect(Normalizer.codex(RawEvent(receivedAt: at, agent: .claude, payload: claude.payload)) == nil)
        #expect(Normalizer.claude(try codexFixture("stop")) == nil)
    }

    @Test("normalize picks the reader by agent")
    func dispatch() throws {
        #expect(Normalizer.normalize(try codexFixture("stop"))?.agent == .codex)
        #expect(Normalizer.normalize(try fixture("stop"))?.agent == .claude)
    }

    @Test("agents have display names")
    func titles() {
        #expect(Agent.claude.title == "Claude Code")
        #expect(Agent.codex.title == "Codex")
    }
}
