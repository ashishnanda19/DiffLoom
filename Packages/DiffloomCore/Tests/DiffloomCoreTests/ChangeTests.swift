import Foundation
import Testing

@testable import DiffloomCore

@Suite("Session changes")
struct ChangeTests {
    @Test("the user's own uncommitted work is not the session's")
    func ownWork() throws {
        let repo = try TempRepo(commit: ["a.js": "one\ntwo\n"])
        try repo.write("a.js", "one\nmine\n")
        try repo.write("notes.js", "mine\n")
        let player = try Player()
        try player.send("session_start", cwd: repo.folder.path)
        try player.edit(repo, "a.js", to: "one\nmine\nagent\n")

        let files = try player.changes()
        #expect(files.map(\.name) == ["a.js"])
        #expect(marks(files.first) == ["+agent"])
        #expect(files.first?.change == .modified)
        #expect(files.first?.approximate == false)
        let session = try player.session()
        #expect(session.repoRoot == repo.root)
        #expect(session.commonDir == repo.root + "/.git")
        #expect(session.baselineCommit?.count == 40)
    }

    @Test("a shell command's new, changed and deleted files")
    func shell() throws {
        let repo = try TempRepo(commit: ["clean.js": "c\n", "dirty.js": "d\n", "gone.js": "g\n"])
        try repo.write("dirty.js", "mine\n")
        try repo.write("untouched.js", "mine\n")
        let player = try Player()
        try player.send("pre_tool_use_bash", cwd: repo.folder.path)
        try repo.write("clean.js", "c\nmore\n")
        try repo.write("dirty.js", "mine\nmore\n")
        try repo.write("new.js", "n\n")
        try FileManager.default.removeItem(atPath: repo.path("gone.js"))
        try player.send("post_tool_use_bash", cwd: repo.folder.path)

        let files = try player.changes()
        #expect(files.map(\.name) == ["clean.js", "dirty.js", "gone.js", "new.js"])
        #expect(files.map(\.change) == [.modified, .modified, .deleted, .added])
        #expect(marks(files[1]) == ["+more"])
        #expect(files.allSatisfy { $0.tool == "Bash" && !$0.approximate })
    }

    @Test("a command that fails is settled when the turn ends")
    func failedCommand() throws {
        let repo = try TempRepo(commit: ["a.js": "a\n"])
        let player = try Player()
        try player.send("pre_tool_use_bash", cwd: repo.folder.path)
        try repo.write("half.js", "h\n")
        #expect(try player.changes().isEmpty)
        try player.send("stop", cwd: repo.folder.path)
        #expect(try player.changes().map(\.name) == ["half.js"])
    }

    @Test("committing is not changing")
    func commits() throws {
        let repo = try TempRepo(commit: ["a.js": "a\n"])
        try repo.write("a.js", "mine\n")
        let player = try Player()
        try player.send("pre_tool_use_bash", cwd: repo.folder.path)
        try repo.commit()
        try player.send("post_tool_use_bash", cwd: repo.folder.path)
        #expect(try player.changes().isEmpty)
    }

    @Test("a refused edit leaves no stale copy")
    func refusedEdit() throws {
        let repo = try TempRepo(commit: ["a.js": "one\n"])
        let player = try Player()
        try player.send("pre_tool_use_edit", cwd: repo.folder.path, file: repo.path("a.js"))
        try repo.write("a.js", "one\nmine\n")
        try player.edit(repo, "a.js", to: "one\nmine\nagent\n")
        #expect(marks(try player.changes().first) == ["+agent"])
    }

    @Test("two edits compare with the file before the first")
    func twice() throws {
        let repo = try TempRepo(commit: ["a.js": "one\n"])
        let player = try Player()
        try player.edit(repo, "a.js", to: "one\ntwo\n")
        try player.edit(repo, "a.js", to: "one\ntwo\nthree\n")
        #expect(marks(try player.changes().first) == ["+two", "+three"])
    }

    @Test("an edit undone is no change, even for a script")
    func undone() throws {
        let repo = try TempRepo(commit: ["run.sh": "echo\n"])
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o755], ofItemAtPath: repo.path("run.sh"))
        let player = try Player()
        try player.edit(repo, "run.sh", to: "echo hi\n")
        try player.edit(repo, "run.sh", to: "echo\n")
        #expect(try player.changes().isEmpty)
    }

    @Test("another session's edit during a command is not the command's")
    func otherSession() throws {
        let repo = try TempRepo(commit: ["a.js": "a\n"])
        let player = try Player()
        try player.send("pre_tool_use_bash", session: "shell", cwd: repo.folder.path)
        try player.edit(repo, "a.js", to: "b\n", session: "editor")
        try player.send("post_tool_use_bash", session: "shell", cwd: repo.folder.path)
        #expect(try player.changes("shell").isEmpty)
        #expect(try player.changes("editor").map(\.name) == ["a.js"])
    }

    @Test("two worktrees of one repository stay apart")
    func worktrees() throws {
        let repo = try TempRepo(commit: ["a.js": "a\n"])
        let linked = try temporaryFolder().appending(path: "linked")
        try repo.git("worktree", "add", "-q", linked.path)
        let player = try Player()
        try player.edit(repo, "a.js", to: "main\n", session: "main")
        try player.send("pre_tool_use_bash", session: "linked", cwd: linked.path)
        try Data("linked\n".utf8).write(to: linked.appending(path: "a.js"))
        try player.send("post_tool_use_bash", session: "linked", cwd: linked.path)

        #expect(try player.session("main").commonDir == player.session("linked").commonDir)
        #expect(try player.session("main").repoRoot != player.session("linked").repoRoot)
        #expect(marks(try player.changes("main").first) == ["-a", "+main"])
        #expect(marks(try player.changes("linked").first) == ["-a", "+linked"])
    }

    @Test("a repository with no commits")
    func noCommits() throws {
        let repo = try TempRepo()
        let player = try Player()
        try player.send("pre_tool_use_bash", cwd: repo.folder.path)
        try repo.write("first.js", "1\n")
        try player.send("post_tool_use_bash", cwd: repo.folder.path)
        #expect(try player.session().baselineCommit == RepoLocator.emptyTree)
        #expect(try player.changes().map(\.change) == [.added])
    }

    @Test("a folder without git still shows edits")
    func noRepository() throws {
        let folder = try temporaryFolder()
        let file = folder.appending(path: "a.txt")
        try Data("a\n".utf8).write(to: file)
        let player = try Player()
        try player.send("pre_tool_use_edit", cwd: folder.path, file: file.path)
        try Data("b\n".utf8).write(to: file)
        try player.send("post_tool_use_edit", cwd: folder.path, file: file.path)
        #expect(try player.session().baselineCommit == nil)
        #expect(marks(try player.changes().first) == ["-a", "+b"])
    }

    @Test("replayed events use the event's own copy of the file")
    func replayed() throws {
        let repo = try TempRepo(commit: ["a.js": "old\n"])
        try repo.write("a.js", "new\n")
        try repo.write("made.js", "m\n")
        let player = try Player()
        try player.send(
            "post_tool_use_edit", cwd: repo.folder.path, file: repo.path("a.js"),
            original: "before\n", live: false)
        try player.send(
            "post_tool_use_write", cwd: repo.folder.path, file: repo.path("made.js"), live: false)
        let files = try player.changes()
        #expect(marks(files.first) == ["-before", "+new"])
        #expect(files.map(\.change) == [.modified, .added])
    }

    @Test("a file too large to copy is compared with the commit")
    func large() throws {
        let big = String(repeating: "x\n", count: ChangeRecorder.sizeLimit)
        let repo = try TempRepo(commit: ["big.txt": big])
        let player = try Player()
        try player.send("pre_tool_use_edit", cwd: repo.folder.path, file: repo.path("big.txt"))
        try repo.write("big.txt", big + "y\n")
        try player.send(
            "post_tool_use_edit", cwd: repo.folder.path, file: repo.path("big.txt"), original: .some(nil))
        let file = try #require(try player.changes().first)
        #expect(file.approximate)
        #expect(marks(file) == ["+y"])
    }

    @Test("a file that existed but was never copied is not called new")
    func neverCalledNew() throws {
        let big = String(repeating: "x\n", count: ChangeRecorder.sizeLimit)
        let repo = try TempRepo(commit: ["a.js": "a\n"])
        try repo.write("mine.log", big)
        let player = try Player()
        try player.send("pre_tool_use_bash", cwd: repo.folder.path)
        try repo.write("mine.log", big + "more\n")
        try player.send("post_tool_use_bash", cwd: repo.folder.path)
        let file = try #require(try player.changes().first)
        #expect(file.change == .modified)
        #expect(file.approximate)
        #expect(file.diff.hunks.isEmpty)
    }

    @Test("rebuilding statuses keeps what git said")
    func rebuild() throws {
        let repo = try TempRepo(commit: ["a.js": "a\n"])
        let player = try Player()
        try player.send("session_start", cwd: repo.folder.path)
        let before = try player.session()
        try player.database.rebuild(now: Date(timeIntervalSince1970: 200))
        let after = try player.session()
        #expect(after.baselineCommit == before.baselineCommit)
        #expect(after.commonDir == before.commonDir)
        #expect(after.repoRoot == before.repoRoot)
    }

    @Test("the plain text report")
    func report() throws {
        let repo = try TempRepo(commit: ["a.js": "a\n"])
        let player = try Player()
        let session = { try player.session() }
        try player.send("session_start", cwd: repo.folder.path)
        #expect(ChangeReport.text(try session(), []).hasSuffix("No changed files."))
        try player.edit(repo, "a.js", to: "b\n")
        let text = ChangeReport.text(try session(), try player.changes())
        #expect(text.contains("modified  a.js  (Edit)"))
        #expect(text.contains("=== a.js\n@@ -1,1 +1,1 @@\n-a\n+b"))
        let service = DiffService(database: player.database)
        #expect(service.report(sessionID: "s") == text)
        #expect(service.report(sessionID: "nope") == "That session is not recorded.")
    }
}
