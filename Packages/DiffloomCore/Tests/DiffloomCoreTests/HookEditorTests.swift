import Foundation
import Testing

@testable import DiffloomCore

@Suite("Hook editor")
struct HookEditorTests {
    /// Shaped like hooks another tool put in a real settings file.
    static let other = """
        {
          "model": "opus",
          "hooks": {
            "PreToolUse": [
              {
                "matcher": "^request_user_input$",
                "hooks": [
                  {
                    "type": "command",
                    "command": "other-tool"
                  }
                ]
              }
            ],
            "Stop": [
              {
                "hooks": [
                  {
                    "type": "command",
                    "command": "other-stop"
                  }
                ]
              }
            ]
          },
          "theme": "dark"
        }

        """

    private func text(_ plan: HookPlan) -> String { String(decoding: plan.after, as: UTF8.self) }

    private func commands(_ data: Data) throws -> [String: [String]] {
        let object = try JSONSerialization.jsonObject(with: data)
        let hooks = (object as? [String: Any])?["hooks"] as? [String: [[String: Any]]] ?? [:]
        return hooks.mapValues { groups in
            groups.flatMap { $0["hooks"] as? [[String: Any]] ?? [] }.compactMap { $0["command"] as? String }
        }
    }

    @Test("install keeps the other tool's hooks and every other key, in order")
    func keepsOthers() throws {
        for target in HookTarget.allCases {
            let plan = try HookEditor.install(target, into: Data(Self.other.utf8))
            #expect(plan.changed)
            let found = try commands(plan.after)
            #expect(Set(found.keys) == Set(target.events).union(["PreToolUse", "Stop"]))
            #expect(found["Stop"] == ["other-stop", target.command])
            #expect(found["PreToolUse"] == ["other-tool", target.command])
            let body = text(plan)
            // The user's own keys keep their order.
            let model = try #require(body.range(of: "\"model\""))
            let hooks = try #require(body.range(of: "\"hooks\""))
            let theme = try #require(body.range(of: "\"theme\""))
            #expect(model.lowerBound < hooks.lowerBound && hooks.lowerBound < theme.lowerBound)
        }
    }

    @Test("a second install changes nothing")
    func idempotent() throws {
        for target in HookTarget.allCases {
            let first = try HookEditor.install(target, into: Data(Self.other.utf8))
            let again = try HookEditor.install(target, into: first.after)
            #expect(!again.changed)
            #expect(again.after == first.after)
        }
    }

    @Test("remove gives back the original, for a file with and without other hooks", arguments: [
        Self.other, "{\n  \"description\": \"x\"\n}\n",
    ])
    func removes(original: String) throws {
        for target in HookTarget.allCases {
            let installed = try HookEditor.install(target, into: Data(original.utf8))
            let removed = try HookEditor.remove(target, from: installed.after)
            #expect(text(removed) == original)
        }
    }

    @Test("remove with nothing of ours is no change")
    func nothingToRemove() throws {
        let plan = try HookEditor.remove(.claude, from: Data(Self.other.utf8))
        #expect(!plan.changed)
        #expect(plan.preview.isEmpty)
    }

    @Test("a missing or blank file becomes a new one")
    func missing() throws {
        for existing in [nil, Data(), Data("  \n".utf8)] {
            let plan = try HookEditor.install(.codex, into: existing)
            #expect(plan.changed)
            #expect(try commands(plan.after).count == HookTarget.codex.events.count)
        }
    }

    @Test("a file that is not a JSON object is refused", arguments: [
        "{ not json", "[1, 2]", "\"text\"", "{\"a\": 1} trailing", "{\"a\": }",
    ])
    func refuses(bad: String) {
        #expect(throws: HookEditError.notAnObject) {
            try HookEditor.install(.claude, into: Data(bad.utf8))
        }
    }

    @Test("the preview is a unified diff of exactly what is added")
    func preview() throws {
        let plan = try HookEditor.install(.codex, into: Data("{\n  \"a\": 1\n}\n".utf8))
        #expect(plan.preview.hasPrefix("--- current\n+++ proposed\n@@"))
        #expect(plan.preview.contains("+    \"SessionStart\": ["))
        #expect(plan.preview.contains("+            \"command\": \"$HOME/.diffloom/bin/diffloom-hook codex\","))
        #expect(plan.preview.contains("+            \"timeout\": 5"))
        // The one line that changes is the comma the new key needs.
        #expect(plan.preview.contains("-  \"a\": 1\n+  \"a\": 1,\n"))
    }

    @Test("odd but valid JSON survives: unicode, escapes, numbers, duplicate keys")
    func survives() throws {
        let original = "{\n  \"note\": \"caf\\u00e9 \\\"x\\\" \\n 😀\",\n  \"n\": 1.50e2,\n  \"a\": 1,\n  \"a\": 2\n}\n"
        let plan = try HookEditor.install(.claude, into: Data(original.utf8))
        let body = text(plan)
        #expect(body.contains("\"note\": \"café \\\"x\\\" \\n 😀\""))
        #expect(body.contains("\"n\": 1.50e2"))
        #expect(body.contains("\"a\": 2"))
        #expect(!body.contains("\"a\": 1"))
    }

    /// The Swift editor and the shell installers must agree, byte for byte.
    @Test("same result as the shell installers", arguments: [
        ("tools/install-claude-hooks.sh", HookTarget.claude, ".claude/settings.json"),
        ("tools/install-codex-hooks.sh", HookTarget.codex, ".codex/hooks.json"),
    ])
    func parity(script: String, target: HookTarget, file: String) throws {
        for original in [Self.other, "{\n  \"description\": \"x\"\n}\n"] {
            let home = try temporaryFolder()
            let settings = home.appending(path: file)
            try FileManager.default.createDirectory(
                at: settings.deletingLastPathComponent(), withIntermediateDirectories: true)
            try original.write(to: settings, atomically: true, encoding: .utf8)

            #expect(try runScript(script, ["--yes"], home: home).status == 0)
            let byScript = try Data(contentsOf: settings)
            let byCode = try HookEditor.install(target, into: Data(original.utf8)).after
            #expect(byScript == byCode)
        }
    }
}
