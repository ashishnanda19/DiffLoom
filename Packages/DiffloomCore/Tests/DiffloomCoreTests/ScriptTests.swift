import Foundation
import Testing

@testable import DiffloomCore

@Suite("Hook shim")
struct ShimTests {
    // A made-up payload. It only has to travel unchanged.
    let payload = #"{"note":"test","text":"a \"quote\" and \\n"}"#

    @Test("app closed or gone: saves one file, prints nothing, exits 0 fast", arguments: [false, true])
    func spools(staleAppFiles: Bool) throws {
        let home = try temporaryFolder()
        let paths = SupportPaths.standard(home: home)
        if staleAppFiles {
            try paths.prepare()
            try paths.writePrivate("1", to: paths.port)  // nothing listens on port 1
            try paths.writePrivate("t", to: paths.token)
        }

        let start = ContinuousClock.now
        let result = try runScript("scripts/diffloom-hook", ["claude"], home: home, input: payload)

        #expect(result.status == 0)
        #expect(result.output.isEmpty)
        #expect(ContinuousClock.now - start < .seconds(2))
        let waiting = Spool.pending(in: paths.spool)
        #expect(waiting.map(\.agent) == [.claude])
        #expect(try waiting.map { try String(contentsOf: $0.url, encoding: .utf8) } == [payload])
    }

    @Test("empty input saves nothing")
    func empty() throws {
        let home = try temporaryFolder()
        let result = try runScript("scripts/diffloom-hook", home: home)
        #expect(result.status == 0)
        #expect(Spool.pending(in: SupportPaths.standard(home: home).spool).isEmpty)
    }
}

@Suite("Claude hook installer")
struct InstallerTests {
    let installer = "tools/install-claude-hooks.sh"
    let existing = """
        {
          "model": "x",
          "hooks": {
            "Stop": [
              {
                "hooks": [
                  {
                    "type": "command",
                    "command": "other-tool"
                  }
                ]
              }
            ]
          },
          "last": true
        }

        """

    private func prepare(_ text: String?) throws -> (home: URL, settings: URL) {
        let home = try temporaryFolder()
        let settings = home.appending(path: ".claude/settings.json")
        try FileManager.default.createDirectory(
            at: settings.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let text { try text.write(to: settings, atomically: true, encoding: .utf8) }
        return (home, settings)
    }

    private func commands(_ settings: URL) throws -> [String: [String]] {
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: settings))
        let hooks = (object as? [String: Any])?["hooks"] as? [String: [[String: Any]]] ?? [:]
        return hooks.mapValues { groups in
            groups.flatMap { $0["hooks"] as? [[String: Any]] ?? [] }.compactMap { $0["command"] as? String }
        }
    }

    @Test("adds nine hooks once, keeps others, backs up, and copies the shim")
    func install() throws {
        let (home, settings) = try prepare(existing)

        #expect(try runScript(installer, ["--yes"], home: home).status == 0)
        let first = try Data(contentsOf: settings)
        #expect(try runScript(installer, ["--yes"], home: home).output.contains("Already installed"))
        #expect(try Data(contentsOf: settings) == first)

        let ours = "$HOME/.diffloom/bin/diffloom-hook claude"
        let found = try commands(settings)
        #expect(Set(found.keys) == [
            "SessionStart", "UserPromptSubmit", "PreToolUse", "PostToolUse",
            "PermissionRequest", "Notification", "Stop", "StopFailure", "SessionEnd",
        ])
        #expect(found["Stop"] == ["other-tool", ours])
        #expect(found["PreToolUse"] == [ours])

        let folder = settings.deletingLastPathComponent().path
        let backups = try FileManager.default.contentsOfDirectory(atPath: folder)
            .filter { $0.contains("diffloom-backup") }
        #expect(backups.count == 1)
        #expect(FileManager.default.isExecutableFile(
            atPath: home.appending(path: ".diffloom/bin/diffloom-hook").path))
    }

    @Test("uninstall gives back the original file", arguments: [true, false])
    func uninstall(hasHooks: Bool) throws {
        let original = hasHooks ? existing : "{\n  \"model\": \"x\"\n}\n"
        let (home, settings) = try prepare(original)

        _ = try runScript(installer, ["--yes"], home: home)
        #expect(try runScript(installer, ["--uninstall", "--yes"], home: home).status == 0)

        #expect(try String(contentsOf: settings, encoding: .utf8) == original)
    }

    @Test("asks first, and anything but yes changes nothing", arguments: ["", "n\n", "maybe\n"])
    func declined(answer: String) throws {
        let (home, settings) = try prepare(existing)

        let result = try runScript(installer, home: home, input: answer)

        #expect(result.status == 1)
        #expect(result.output.contains("+"))
        #expect(try String(contentsOf: settings, encoding: .utf8) == existing)
        #expect(!FileManager.default.fileExists(atPath: home.appending(path: ".diffloom").path))
    }

    @Test("leaves a broken settings file alone")
    func broken() throws {
        let (home, settings) = try prepare("{ not json")
        #expect(try runScript(installer, ["--yes"], home: home).status == 1)
        #expect(try String(contentsOf: settings, encoding: .utf8) == "{ not json")
    }

    @Test("creates the file when there is none")
    func missing() throws {
        let (home, settings) = try prepare(nil)
        #expect(try runScript(installer, ["--yes"], home: home).status == 0)
        #expect(try commands(settings).count == 9)
    }
}
