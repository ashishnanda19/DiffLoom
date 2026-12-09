import Foundation
import Testing

@testable import DiffloomCore

let at = Date(timeIntervalSince1970: 1_800_000_000)

func fixture(_ name: String) throws -> RawEvent {
    let url = FixtureTests.folder.appending(path: "\(name).json")
    return RawEvent(receivedAt: at, agent: .claude, payload: try Data(contentsOf: url))
}

private let sandbox = "/Users/dev/Desktop/DiffLoom/sandbox-shop"

struct Expected: Sendable {
    let fixture: String
    var event: NormalizedEvent.Kind
    var tool: NormalizedEvent.Tool? = nil
    var toolName: String? = nil
    var files: [String] = []
    var command: String? = nil
    var ranges: [NormalizedEvent.LineRange]? = nil
}

@Suite("Claude normalizer")
struct NormalizerTests {
    @Test("one row per captured fixture", arguments: [
        Expected(fixture: "session_start", event: .sessionStart),
        Expected(fixture: "user_prompt_submit", event: .prompt),
        Expected(
            fixture: "pre_tool_use_edit", event: .preToolUse, tool: .edit, toolName: "Edit",
            files: ["checkout.js"], ranges: []),
        Expected(
            fixture: "post_tool_use_edit", event: .postToolUse, tool: .edit, toolName: "Edit",
            files: ["checkout.js"], ranges: [.init(start: 1, count: 1)]),
        Expected(fixture: "post_tool_use_read", event: .postToolUse, tool: .other, toolName: "Read"),
        Expected(
            fixture: "pre_tool_use_write", event: .preToolUse, tool: .edit, toolName: "Write",
            files: ["notes.js"], ranges: []),
        Expected(
            fixture: "post_tool_use_write", event: .postToolUse, tool: .edit, toolName: "Write",
            files: ["notes.js"], ranges: [.init(start: 1, count: 1)]),
        Expected(
            fixture: "pre_tool_use_bash", event: .preToolUse, tool: .shell, toolName: "Bash",
            command: "node --test"),
        Expected(
            fixture: "post_tool_use_bash", event: .postToolUse, tool: .shell, toolName: "Bash",
            command: "node --test"),
        Expected(
            fixture: "permission_request_write", event: .needsInput, tool: .edit,
            toolName: "Write", files: ["notes.js"], ranges: []),
        Expected(fixture: "notification_permission", event: .needsInput),
        Expected(fixture: "stop", event: .stop),
        Expected(fixture: "session_end", event: .sessionEnd),
    ])
    func normalizes(expected: Expected) throws {
        let event = try #require(Normalizer.claude(try fixture(expected.fixture)))
        #expect(event.event == expected.event)
        #expect(event.tool == expected.tool)
        #expect(event.toolName == expected.toolName)
        #expect(event.files == expected.files.map { "\(sandbox)/\($0)" })
        #expect(event.command == expected.command)
        #expect(event.edit?.ranges == expected.ranges)
        #expect(event.cwd == sandbox)
        #expect(event.time == at)
        #expect(event.sessionID.count == 36)
        #expect((event.prompt != nil) == (expected.event == .prompt))
    }

    @Test("keeps the old and new text of an edit")
    func editText() throws {
        let edit = try #require(Normalizer.claude(try fixture("post_tool_use_edit"))?.edit)
        #expect(edit.old == "// Cart totals and checkout for the shop.\n")
        #expect(edit.new?.hasPrefix("// Exports:") == true)
    }

    @Test("the idle reminder changes nothing")
    func idle() throws {
        #expect(Normalizer.claude(try fixture("notification_idle")) == nil)
    }

    // No fixture: it needs an API failure. Only fields every event has are read.
    @Test("an API failure counts as a stop")
    func stopFailure() {
        let payload = #"{"hook_event_name":"StopFailure","session_id":"s","cwd":"/a"}"#
        let raw = RawEvent(receivedAt: at, agent: .claude, payload: Data(payload.utf8))
        #expect(Normalizer.claude(raw)?.event == .stop)
    }

    @Test("ignores what it does not know", arguments: [
        (#"{"hook_event_name":"SomethingNew","session_id":"s"}"#, Agent.claude),
        (#"{"hook_event_name":"Stop"}"#, .claude),
        (#"[1,2]"#, .claude),
        ("not json", .claude),
        (#"{"hook_event_name":"Stop","session_id":"s"}"#, .codex),
    ])
    func unknown(payload: String, agent: Agent) {
        let raw = RawEvent(receivedAt: at, agent: agent, payload: Data(payload.utf8))
        #expect(Normalizer.claude(raw) == nil)
    }

    @Test("encodes every key of the spec, and decodes back")
    func shape() throws {
        let event = try #require(Normalizer.claude(try fixture("stop")))
        let data = try JSONEncoder().encode(event)
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(Set(object.keys) == [
            "v", "agent", "session_id", "turn_id", "event", "ts", "cwd", "repo_root",
            "tool", "tool_name", "files", "command", "prompt", "edit",
        ])
        #expect(object["event"] as? String == "stop")
        #expect(object["command"] is NSNull)
        #expect(try JSONDecoder().decode(NormalizedEvent.self, from: data) == event)
    }
}
