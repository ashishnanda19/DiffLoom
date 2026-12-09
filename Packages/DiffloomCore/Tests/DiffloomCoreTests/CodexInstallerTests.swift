import Foundation
import Testing

@testable import DiffloomCore

@Suite("Codex hook installer")
struct CodexInstallerTests {
    let installer = "tools/install-codex-hooks.sh"
    let ours = "$HOME/.diffloom/bin/diffloom-hook codex"
    /// Shaped like the hooks another tool put in the real ~/.codex/hooks.json: a handler
    /// with a matcher, and an event Diffloom also wants.
    let existing = """
        {
          "hooks": {
            "PreToolUse": [
              {
                "matcher": "^request_user_input$",
                "hooks": [
                  {
                    "type": "command",
                    "command": "[ -n \\"$OTHER\\" ] && other-tool || true"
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
          }
        }

        """

    private func prepare(_ text: String?, config: String? = nil) throws -> (home: URL, hooks: URL) {
        let home = try temporaryFolder()
        let folder = home.appending(path: ".codex")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let hooks = folder.appending(path: "hooks.json")
        if let text { try text.write(to: hooks, atomically: true, encoding: .utf8) }
        if let config {
            try config.write(
                to: folder.appending(path: "config.toml"), atomically: true, encoding: .utf8)
        }
        return (home, hooks)
    }

    private func commands(_ file: URL) throws -> [String: [String]] {
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: file))
        let hooks = (object as? [String: Any])?["hooks"] as? [String: [[String: Any]]] ?? [:]
        return hooks.mapValues { groups in
            groups.flatMap { $0["hooks"] as? [[String: Any]] ?? [] }.compactMap { $0["command"] as? String }
        }
    }

    @Test("adds seven hooks once, keeps the other tool's, backs up, copies the shim, says to trust")
    func install() throws {
        let (home, hooks) = try prepare(existing)

        let first = try runScript(installer, ["--yes"], home: home)
        #expect(first.status == 0)
        #expect(first.output.contains("/hooks"))
        let written = try Data(contentsOf: hooks)
        let again = try runScript(installer, ["--yes"], home: home)
        #expect(again.output.contains("Already installed"))
        #expect(again.output.contains("/hooks"))
        #expect(try Data(contentsOf: hooks) == written)

        let found = try commands(hooks)
        #expect(Set(found.keys) == [
            "SessionStart", "UserPromptSubmit", "PreToolUse", "PermissionRequest",
            "PostToolUse", "Stop", "SessionEnd",
        ])
        #expect(found["Stop"] == ["other-stop", ours])
        #expect(found["PreToolUse"]?.last == ours)
        #expect(found["PreToolUse"]?.count == 2)

        let folder = hooks.deletingLastPathComponent().path
        let backups = try FileManager.default.contentsOfDirectory(atPath: folder)
            .filter { $0.contains("diffloom-backup") }
        #expect(backups.count == 1)
        #expect(FileManager.default.isExecutableFile(
            atPath: home.appending(path: ".diffloom/bin/diffloom-hook").path))
    }

    @Test("uninstall gives back the original file", arguments: [true, false])
    func uninstall(hasHooks: Bool) throws {
        let original = hasHooks ? existing : "{\n  \"description\": \"x\"\n}\n"
        let (home, hooks) = try prepare(original)

        _ = try runScript(installer, ["--yes"], home: home)
        #expect(try runScript(installer, ["--uninstall", "--yes"], home: home).status == 0)

        #expect(try String(contentsOf: hooks, encoding: .utf8) == original)
    }

    @Test("asks first, and anything but yes changes nothing", arguments: ["", "n\n", "maybe\n"])
    func declined(answer: String) throws {
        let (home, hooks) = try prepare(existing)

        let result = try runScript(installer, home: home, input: answer)

        #expect(result.status == 1)
        #expect(result.output.contains("+"))
        #expect(try String(contentsOf: hooks, encoding: .utf8) == existing)
        #expect(!FileManager.default.fileExists(atPath: home.appending(path: ".diffloom").path))
    }

    @Test("leaves a broken file alone")
    func broken() throws {
        let (home, hooks) = try prepare("{ not json")
        #expect(try runScript(installer, ["--yes"], home: home).status == 1)
        #expect(try String(contentsOf: hooks, encoding: .utf8) == "{ not json")
    }

    @Test("creates the file when there is none")
    func missing() throws {
        let (home, hooks) = try prepare(nil)
        #expect(try runScript(installer, ["--yes"], home: home).status == 0)
        #expect(try commands(hooks).count == 7)
    }

    @Test("warns when config.toml turns hooks off, and does not edit it", arguments: [
        "[features]\nhooks = false\n", "[features]\ncodex_hooks = false\n",
    ])
    func disabled(config: String) throws {
        let (home, _) = try prepare(existing, config: config)
        let result = try runScript(installer, ["--yes"], home: home)
        #expect(result.output.contains("turns hooks off"))
        let file = home.appending(path: ".codex/config.toml")
        #expect(try String(contentsOf: file, encoding: .utf8) == config)
    }

    @Test("no warning when hooks are left on")
    func enabled() throws {
        let (home, _) = try prepare(existing, config: "[features]\nhooks = true\n")
        #expect(!(try runScript(installer, ["--yes"], home: home).output.contains("turns hooks off")))
    }
}
