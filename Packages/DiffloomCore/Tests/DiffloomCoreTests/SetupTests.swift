import Foundation
import Testing

@testable import DiffloomCore

@Suite("Setup: install, toolchain, connection test, uninstall")
struct SetupTests {
    let shim = Data("#!/bin/bash\nexit 0\n".utf8)
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func make() throws -> (home: URL, installer: HookInstaller) {
        let home = try temporaryFolder()
        return (home, HookInstaller(paths: SetupPaths(home: home), shim: shim))
    }

    private func write(_ text: String, to url: URL) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try text.write(to: url, atomically: true, encoding: .utf8)
    }

    private func backups(of url: URL) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: url.deletingLastPathComponent().path)
            .filter { $0.contains("diffloom-backup") }
    }

    @Test("preview changes nothing; install backs up first, keeps the mode, copies the shim")
    func install() throws {
        let (_, installer) = try make()
        let settings = installer.paths.settings(.claude)
        try write(HookEditorTests.other, to: settings)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: settings.path)

        let plan = try installer.preview(.claude)
        #expect(plan.changed)
        #expect(try String(contentsOf: settings, encoding: .utf8) == HookEditorTests.other)
        #expect(!installer.isInstalled(.claude))

        let done = try installer.install(.claude, now: now)
        let backup = try #require(done.backup)
        #expect(try String(contentsOf: backup, encoding: .utf8) == HookEditorTests.other)
        #expect(try Data(contentsOf: settings) == plan.after)
        #expect(installer.isInstalled(.claude))
        let mode = try FileManager.default.attributesOfItem(atPath: settings.path)[.posixPermissions] as? Int
        #expect(mode == 0o600)
        let shimMode = try FileManager.default.attributesOfItem(atPath: installer.paths.shim.path)[.posixPermissions] as? Int
        #expect(shimMode == 0o755)
        #expect(try Data(contentsOf: installer.paths.shim) == shim)
    }

    @Test("a second install writes no new backup and no new settings")
    func again() throws {
        let (_, installer) = try make()
        let settings = installer.paths.settings(.codex)
        try write(HookEditorTests.other, to: settings)
        try installer.install(.codex, now: now)
        let written = try Data(contentsOf: settings)

        let second = try installer.install(.codex, now: now.addingTimeInterval(60))

        #expect(!second.changed && second.backup == nil)
        #expect(try Data(contentsOf: settings) == written)
        #expect(try backups(of: settings).count == 1)
    }

    @Test("a missing file is created, with no backup")
    func missing() throws {
        let (_, installer) = try make()
        let done = try installer.install(.claude, now: now)
        #expect(done.changed && done.backup == nil)
        #expect(installer.isInstalled(.claude))
    }

    @Test("a broken file is refused and left alone")
    func broken() throws {
        let (_, installer) = try make()
        let settings = installer.paths.settings(.claude)
        try write("{ not json", to: settings)
        #expect(throws: SetupError.notAnObject(settings.path)) { try installer.preview(.claude) }
        #expect(throws: SetupError.notAnObject(settings.path)) { try installer.install(.claude, now: now) }
        #expect(try String(contentsOf: settings, encoding: .utf8) == "{ not json")
        #expect(!FileManager.default.fileExists(atPath: installer.paths.shim.path))
    }

    @Test("a symlinked settings file stays a link and the target is updated")
    func symlink() throws {
        let (home, installer) = try make()
        let real = home.appending(path: "dotfiles/settings.json")
        try write("{}\n", to: real)
        let link = installer.paths.settings(.claude)
        try FileManager.default.createDirectory(
            at: link.deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: real)

        try installer.install(.claude, now: now)

        #expect((try? FileManager.default.destinationOfSymbolicLink(atPath: link.path)) == real.path)
        #expect(try String(contentsOf: real, encoding: .utf8).contains("diffloom-hook"))
    }

    @Test("Codex home can be moved")
    func codexHome() throws {
        let home = try temporaryFolder()
        let elsewhere = home.appending(path: "somewhere")
        let paths = SetupPaths(home: home, codexHome: elsewhere)
        #expect(paths.settings(.codex) == elsewhere.appending(path: "hooks.json"))
        #expect(paths.settings(.claude) == home.appending(path: ".claude/settings.json"))
    }

    @Test("git check, in every state")
    func git() {
        let ok: Toolchain.Run = { path, _ in path.hasSuffix("xcode-select") ? (0, "/Library/Developer\n") : (0, "git version 2.50.1\n") }
        let noTools: Toolchain.Run = { _, _ in (2, "error") }
        let brokenGit: Toolchain.Run = { path, _ in path.hasSuffix("xcode-select") ? (0, "/x") : (1, "") }
        let cannotRun: Toolchain.Run = { _, _ in nil }
        #expect(Toolchain.git(run: ok) == .found("git version 2.50.1"))
        #expect(Toolchain.git(run: ok).isReady)
        #expect(Toolchain.git(run: noTools) == .needsCommandLineTools)
        #expect(Toolchain.git(run: cannotRun) == .needsCommandLineTools)
        #expect(!Toolchain.git(run: brokenGit).isReady)
    }

    @Test("the real launcher returns output and status, and nil for a program that is not there")
    func launcher() {
        let echoed = Toolchain.launch("/bin/echo", ["hi"])
        #expect(echoed?.status == 0 && echoed?.text == "hi\n")
        #expect(Toolchain.launch("/bin/sh", ["-c", "exit 3"])?.status == 3)
        #expect(Toolchain.launch("/no/such/program", []) == nil)
    }

    @Test("the test event is recognised, and the real shim spools it when no app listens")
    func connection() throws {
        let home = try temporaryFolder()
        let shim = repositoryRoot.appending(path: "scripts/diffloom-hook")
        ConnectionTest.send(shim: shim, home: home)

        let spool = home.appending(path: "Library/Application Support/Diffloom/spool")
        let entries = Spool.pending(in: spool)
        let entry = try #require(entries.first)
        let raw = RawEvent(
            receivedAt: now, agent: entry.agent, payload: try Data(contentsOf: entry.url))
        #expect(ConnectionTest.isTest(raw))
        let other = RawEvent(receivedAt: now, agent: .claude, payload: Data(#"{"hook_event_name":"Stop"}"#.utf8))
        #expect(!ConnectionTest.isTest(other))
        // Not an agent event: it must never become a session.
        #expect(Normalizer.normalize(raw) == nil)
    }

    @Test("uninstall removes our hooks, the shim and the data, and nothing else")
    func uninstall() throws {
        let (home, installer) = try make()
        let support = SupportPaths.standard(home: home)
        try write(HookEditorTests.other, to: installer.paths.settings(.claude))
        try installer.install(.claude, now: now)
        try installer.install(.codex, now: now)
        try write("data", to: support.database)
        try write("keep", to: home.appending(path: "Documents/mine.txt"))

        let plan = Uninstaller.plan(installer: installer, support: support)
        #expect(plan.hookFiles.count == 2)
        #expect(plan.shim != nil && plan.data == support.root)

        let result = Uninstaller.run(installer: installer, support: support, now: now.addingTimeInterval(5))
        #expect(result.failures.isEmpty)
        #expect(result.backups.count == 2)
        #expect(try String(contentsOf: installer.paths.settings(.claude), encoding: .utf8) == HookEditorTests.other)
        #expect(!installer.isInstalled(.codex))
        #expect(!FileManager.default.fileExists(atPath: installer.paths.shimFolder.path))
        #expect(!FileManager.default.fileExists(atPath: support.root.path))
        #expect(FileManager.default.fileExists(atPath: home.appending(path: "Documents/mine.txt").path))
        #expect(Uninstaller.plan(installer: installer, support: support).isEmpty)
    }

    @Test("uninstall keeps a shim folder that holds something else")
    func foreignFolder() throws {
        let (home, installer) = try make()
        let support = SupportPaths.standard(home: home)
        try installer.install(.claude, now: now)
        try write("x", to: installer.paths.shimFolder.appending(path: "notes.txt"))
        _ = Uninstaller.run(installer: installer, support: support, now: now)
        #expect(FileManager.default.fileExists(atPath: installer.paths.shimFolder.appending(path: "notes.txt").path))
        #expect(!FileManager.default.fileExists(atPath: installer.paths.shim.path))
    }

    @Test("line diff: same text is empty, a change shows context")
    func diff() {
        #expect(LineDiff.unified("a\nb\n", "a\nb\n", oldName: "x", newName: "y").isEmpty)
        let text = LineDiff.unified("1\n2\n3\n4\n5\n6\n7\n8\n9\n", "1\n2\n3\n4\nFIVE\n6\n7\n8\n9\n", oldName: "x", newName: "y")
        #expect(text == "--- x\n+++ y\n@@ -2,7 +2,7 @@\n 2\n 3\n 4\n-5\n+FIVE\n 6\n 7\n 8\n")
    }
}
