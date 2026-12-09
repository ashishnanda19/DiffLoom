import Foundation
import Testing

@testable import DiffloomCore

@Suite("Send back")
struct SendBackTests {
    private func name(_ path: String) -> String { String(path.split(separator: "/").last ?? "") }

    @Test("a line per flag, then the note")
    func prompt() {
        let flags = [
            Flag(ruleID: "R3", severity: .critical, message: "A test was turned off", path: "/s/coupon.test.js", line: 9),
            Flag(ruleID: "R10", severity: .review, message: "Money-related file: coupon", path: "/s/coupon.js"),
            Flag(ruleID: "R4", severity: .critical, message: "Ran git push", sessionID: "a"),
        ]
        let text = SendBack.prompt(flags: flags, note: "  Never let the discount exceed the total.\n", name: name)
        #expect(text == """
            Please look at these points in your changes:
            - In coupon.test.js (line 9): A test was turned off.
            - In coupon.js: Money-related file: coupon.
            - Ran git push.

            Never let the discount exceed the total.
            """)
    }

    @Test("only a note, only flags, or nothing")
    func parts() {
        #expect(SendBack.prompt(flags: [], note: "Add a test.", name: name) == "Add a test.")
        let flag = Flag(ruleID: "R1", severity: .critical, message: "Sensitive file changed", path: "/s/.env")
        #expect(SendBack.prompt(flags: [flag], note: "", name: name)
            == "Please look at these points in your changes:\n- In .env: Sensitive file changed.")
        #expect(SendBack.prompt(flags: [], note: " \n", name: name) == "")
    }
}

@Suite("Resume in Terminal")
struct ResumeScriptTests {
    @Test("the command changes folder and resumes the session")
    func command() {
        #expect(ResumeScript.command(cwd: "/Users/me/shop", sessionID: "abc-123")
            == "cd '/Users/me/shop' && claude --resume 'abc-123'")
    }

    @Test("a hostile folder name stays one word and stays inside the script", arguments: [
        "/tmp/it's here", "/tmp/a b", "/tmp/$(touch pwned)", "/tmp/`id`", "/tmp/q\"uote", "/tmp/back\\slash",
    ])
    func hostile(cwd: String) {
        let script = ResumeScript.appleScript(cwd: cwd, sessionID: "id")
        #expect(script.hasPrefix("tell application \"Terminal\""))
        // Undo the AppleScript escaping, then the shell quoting: the folder must come out as it went in.
        let line = script.split(separator: "\n").first { $0.contains("do script") }.map(String.init) ?? ""
        let literal = String(line.dropFirst("    do script \"".count).dropLast())
        let unescaped = literal.replacingOccurrences(of: "\\\"", with: "\"").replacingOccurrences(of: "\\\\", with: "\\")
        #expect(unescaped == ResumeScript.command(cwd: cwd, sessionID: "id"))
        // The shell, given that command with `cd` and `claude` swapped for printf, shows the folder.
        let shown = unescaped.replacingOccurrences(of: "cd ", with: "printf %s ")
            .components(separatedBy: " && ")[0]
        #expect(shell(shown) == cwd)
    }

    private func shell(_ command: String) -> String {
        let process = Process()
        process.executableURL = URL(filePath: "/bin/sh")
        process.arguments = ["-c", command]
        let pipe = Pipe()
        process.standardOutput = pipe
        try? process.run()
        let data = (try? pipe.fileHandleForReading.readToEnd()) ?? Data()
        process.waitUntilExit()
        return String(decoding: data, as: UTF8.self)
    }
}

@Suite("Editor command")
struct EditorCommandTests {
    @Test("the standard command, with a line")
    func standard() {
        #expect(EditorCommand.build("", path: "/a/b.js", line: 8) == "code -g '/a/b.js':8")
        #expect(EditorCommand.build("   ", path: "/a/b.js", line: nil) == "code -g '/a/b.js':1")
        #expect(EditorCommand.build("code -g {path}:{line}", path: "/a/b.js", line: 0) == "code -g '/a/b.js':1")
    }

    @Test("another editor")
    func other() {
        #expect(EditorCommand.build("subl {path}:{line}", path: "/x", line: 3) == "subl '/x':3")
        #expect(EditorCommand.build("open -a Xcode {path}", path: "/x", line: 3) == "open -a Xcode '/x'")
    }

    @Test("it runs, and a hostile path stays one word")
    func runs() throws {
        let folder = try temporaryFolder()
        let target = folder.appending(path: "it's a $(touch pwned) `file`.txt")
        try EditorCommand.open("printf %s {line} > {path}", path: target.path, line: 7)
        #expect(try String(contentsOf: target, encoding: .utf8) == "7")
        #expect(!FileManager.default.fileExists(atPath: folder.appending(path: "pwned").path))
    }

    @Test("a failing command is reported")
    func fails() {
        #expect(throws: EditorError.self) { try EditorCommand.open("exit 3", path: "/x", line: 1) }
        #expect(throws: EditorError.self) {
            try EditorCommand.open("definitely-not-an-editor-xyz {path}", path: "/x", line: 1)
        }
    }

    @Test("a command that never ends is stopped")
    func slow() {
        #expect(throws: EditorError.timedOut) {
            try EditorCommand.open("sleep 5", path: "/x", line: 1, timeout: 0.3)
        }
    }

    @Test("shell quoting", arguments: [
        ("plain", "'plain'"), ("it's", "'it'\\''s'"), ("", "''"), ("a b", "'a b'"),
    ])
    func quote(text: String, quoted: String) {
        #expect(Shell.quote(text) == quoted)
    }
}

@Suite("Hunk patch")
struct HunkPatchTests {
    private let hunk = Hunk(
        oldStart: 3, oldLines: 2, newStart: 3, newLines: 2,
        lines: [.init(.context, "keep"), .init(.removed, "old"), .init(.added, "new", noNewline: true)])

    private func file(_ path: String, _ name: String) -> ReviewFile {
        ReviewFile(path: path, name: name, hunks: [hunk], edits: [touch()])
    }

    @Test("a file in a worktree: run at its top, named relative to it")
    func inTree() {
        let patch = HunkPatch.make(file("/Users/me/shop/src/a.js", "src/a.js"), hunk: hunk)
        #expect(patch.directory == "/Users/me/shop")
        #expect(patch.text == """
            diff --git a/src/a.js b/src/a.js
            --- a/src/a.js
            +++ b/src/a.js
            @@ -3,2 +3,2 @@
             keep
            -old
            +new
            \\ No newline at end of file

            """)
    }

    @Test("a file outside any repository: run in its own folder")
    func outside() {
        let patch = HunkPatch.make(file("/tmp/loose/a.js", "/tmp/loose/a.js"), hunk: hunk)
        #expect(patch.directory == "/tmp/loose")
        #expect(patch.text.hasPrefix("diff --git a/a.js b/a.js\n"))
    }

    @Test("a name with a space or a quote is written the way git writes it")
    func names() {
        let spaced = HunkPatch.make(file("/s/my file.js", "my file.js"), hunk: hunk)
        #expect(spaced.text.hasPrefix("diff --git \"a/my file.js\" \"b/my file.js\"\n"))
        let quoted = HunkPatch.make(file("/s/q\"x.js", "q\"x.js"), hunk: hunk)
        #expect(quoted.text.hasPrefix("diff --git \"a/q\\\"x.js\" \"b/q\\\"x.js\"\n"))
    }
}

@Suite("Backups")
struct BackupStoreTests {
    @Test("copies, a private folder, and a way to put them back by hand")
    func create() throws {
        let folder = try temporaryFolder()
        let kept = folder.appending(path: "it's.txt")
        try Data([1, 2, 3, 0, 255]).write(to: kept)
        let store = BackupStore(root: folder.appending(path: "backups"))
        let backup = try store.create(
            paths: [kept.path, folder.appending(path: "gone.txt").path], now: Date(timeIntervalSince1970: 0))

        #expect(backup.id.hasPrefix("1970-01-01T00-00-00Z-"))
        #expect(backup.entries.map(\.existed) == [true, false])
        let copy = store.folder(backup).appending(path: "files/0")
        #expect(FileManager.default.contents(atPath: copy.path) == Data([1, 2, 3, 0, 255]))
        let modes = try [store.folder(backup), copy].map {
            try FileManager.default.attributesOfItem(atPath: $0.path)[.posixPermissions] as? Int
        }
        #expect(modes == [0o700, 0o600])
        let commands = store.restoreCommands(backup)
        #expect(commands[0] == "cp -p '\(copy.path)' '\(folder.path)/it'\\''s.txt'")
        #expect(commands[1] == "rm -f '\(folder.path)/gone.txt'")
        // Not finished: nothing to undo yet.
        #expect(store.latest() == nil)
    }

    @Test("the newest finished, un-undone backup is the latest")
    func latest() throws {
        let folder = try temporaryFolder()
        let path = folder.appending(path: "a.txt").path
        try Data("a".utf8).write(to: URL(filePath: path))
        let store = BackupStore(root: folder.appending(path: "backups"))
        let older = try store.finish(store.create(paths: [path], now: Date(timeIntervalSince1970: 10)))
        let newer = try store.finish(store.create(paths: [path], now: Date(timeIntervalSince1970: 20)))
        #expect(store.latest()?.id == newer.id)
        try store.markUndone(newer)
        #expect(store.latest()?.id == older.id)
        store.discard(older)
        #expect(store.latest() == nil)
    }

    @Test("a restore that would lose a later change writes nothing")
    func guarded() throws {
        let folder = try temporaryFolder()
        let (one, two) = (folder.appending(path: "1.txt").path, folder.appending(path: "2.txt").path)
        try Data("one".utf8).write(to: URL(filePath: one))
        try Data("two".utf8).write(to: URL(filePath: two))
        let store = BackupStore(root: folder.appending(path: "backups"))
        let created = try store.create(paths: [one, two], now: Date(timeIntervalSince1970: 1))
        try Data("one, reverted".utf8).write(to: URL(filePath: one))
        try Data("two, reverted".utf8).write(to: URL(filePath: two))
        let backup = try store.finish(created)
        try Data("two, changed again".utf8).write(to: URL(filePath: two))

        #expect(throws: BackupError.changedSince(two)) { try store.restore(backup, force: false) }
        #expect(bytes(one) == Data("one, reverted".utf8))
        try store.restore(backup, force: true)
        #expect(bytes(one) == Data("one".utf8))
        #expect(bytes(two) == Data("two".utf8))
    }

    @Test("a file is replaced in one step, keeping its mode, and through a link")
    func atomic() throws {
        let folder = try temporaryFolder()
        let real = folder.appending(path: "real.txt")
        try Data("old".utf8).write(to: real)
        try FileManager.default.setAttributes([.posixPermissions: 0o640], ofItemAtPath: real.path)
        let link = folder.appending(path: "link.txt")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: real)

        try AtomicFile.write(Data("new".utf8), to: link.path)
        #expect(bytes(real.path) == Data("new".utf8))
        let mode = try FileManager.default.attributesOfItem(atPath: real.path)[.posixPermissions]
        #expect(mode as? Int == 0o640)
        #expect((try? FileManager.default.destinationOfSymbolicLink(atPath: link.path)) == real.path)
        // No temporary file is left beside it.
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted() == ["link.txt", "real.txt"])
    }
}

@Suite("Revert planning")
struct RevertPlanTests {
    private func file(_ change: ChangedFile.Change = .modified, binary: Bool = false) -> ReviewFile {
        ReviewFile(
            path: "/s/a.js", name: "a.js", change: change, isBinary: binary,
            hunks: [Hunk(oldStart: 1, oldLines: 1, newStart: 1, newLines: 1, lines: [.init(.added, "x")])],
            edits: [touch()])
    }

    private func session(_ state: SessionState) -> Session {
        var session = reviewSession("a")
        session.state = state
        return session
    }

    private let copy = Snapshot(existed: true, content: Data("before".utf8))

    @Test("refused while a session that changed the file is at work", arguments: [
        SessionState.working, .needsYou,
    ])
    func busy(state: SessionState) {
        #expect(throws: RevertError.sessionWorking(["claude in shop"])) {
            try Revert.plan(file(), before: copy, owners: [session(state)])
        }
        // Done, ended and stale sessions do not stop it.
        for finished in [SessionState.done, .ended, .stale] {
            #expect((try? Revert.plan(file(), before: copy, owners: [session(finished)])) != nil)
        }
    }

    @Test("no copy means no whole-file revert")
    func noCopy() {
        for before in [nil, Snapshot(existed: true, content: nil)] {
            #expect(throws: RevertError.noCopy("a.js")) {
                try Revert.plan(file(), before: before, owners: [])
            }
        }
        // A hunk needs no copy: git applies it backwards.
        let hunk = file().hunks[0]
        #expect((try? Revert.plan(file(), hunk: hunk, before: nil, owners: [])) != nil)
    }

    @Test("what each kind of file becomes")
    func steps() throws {
        let modified = try Revert.plan(file(), before: copy, owners: [])
        #expect(modified.steps == [.restore(path: "/s/a.js", content: Data("before".utf8))])
        let made = try Revert.plan(file(.added), before: Snapshot(existed: false, content: nil), owners: [])
        #expect(made.steps == [.delete(path: "/s/a.js")])
        let gone = try Revert.plan(file(.deleted), before: copy, owners: [])
        #expect(gone.steps == [.restore(path: "/s/a.js", content: Data("before".utf8))])
        #expect(gone.summary.hasPrefix("Bring back"))
        #expect(gone.paths == ["/s/a.js"])
    }

    @Test("a hunk of a new file is a revert of the whole file")
    func newFileHunk() throws {
        let added = file(.added)
        let plan = try Revert.plan(
            added, hunk: added.hunks[0], before: Snapshot(existed: false, content: nil), owners: [])
        #expect(plan.steps == [.delete(path: "/s/a.js")])
    }

    @Test("a hunk that is not in the file is refused")
    func noHunk() {
        let other = Hunk(oldStart: 9, oldLines: 1, newStart: 9, newLines: 1, lines: [.init(.added, "y")])
        #expect(throws: RevertError.noSuchHunk) {
            try Revert.plan(file(), hunk: other, before: copy, owners: [])
        }
    }

    @Test("every refusal can be read")
    func messages() {
        let errors: [RevertError] = [
            .sessionWorking(["claude in shop"]), .noCopy("a.js"), .nothingToRevert("a.js"), .noSuchHunk, .binaryHunk,
        ]
        #expect(errors.allSatisfy { $0.description.count > 20 })
        let failures: [RevertFailure] = [
            .backup(.changedSince("/a")), .backup(.cannotWrite("/a")), .backup(.unreadable("/a")),
            .doesNotFit("x"), .write("/a"), .rolledBack("x"), .rollbackFailed("x"), .nothingToUndo,
        ]
        #expect(failures.allSatisfy { $0.description.count > 10 })
    }
}
