import Foundation
import Testing

@testable import DiffloomCore

@Suite("Git runner and locator")
struct GitRunnerTests {
    @Test("output, errors and exit code")
    func run() throws {
        let repo = try TempRepo(commit: ["a.txt": "a\n"])
        let good = try GitRunner().run(["ls-files"], in: repo.folder.path, timeout: 10)
        #expect(good == GitResult(output: Data("a.txt\n".utf8)))
        let bad = try GitRunner().run(["rev-parse", "nope"], in: repo.folder.path, timeout: 10)
        #expect(bad.status != 0)
        #expect(!bad.errorText.isEmpty)
    }

    @Test("a slow git is stopped")
    func timeout() throws {
        let folder = try temporaryFolder()
        let slow = folder.appending(path: "slow")
        try Data("#!/bin/sh\nexec /bin/sleep 5\n".utf8).write(to: slow)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: slow.path)
        #expect(throws: GitError.timedOut) {
            try GitRunner(executable: slow.path).run(["status"], in: folder.path, timeout: 0.2)
        }
    }

    @Test("a missing git is reported")
    func missing() {
        #expect(throws: GitError.self) {
            try GitRunner(executable: "/nope/git").run([], in: "/", timeout: 1)
        }
    }

    @Test("root from a subfolder, and no repository")
    func locate() throws {
        let repo = try TempRepo(commit: ["a.txt": "a\n"])
        let sub = repo.folder.appending(path: "sub")
        try FileManager.default.createDirectory(at: sub, withIntermediateDirectories: true)
        let locator = RepoLocator(git: GitRunner())
        let found = try #require(locator.locate(sub.path))
        #expect(found.root == repo.root)
        #expect(found.commonDir == repo.root + "/.git")
        #expect(!found.isLinkedWorktree)
        #expect(locator.locate(try temporaryFolder().path) == nil)
    }

    @Test("a linked worktree shares its project")
    func worktree() throws {
        let repo = try TempRepo(commit: ["a.txt": "a\n"])
        let other = try temporaryFolder().appending(path: "linked")
        try repo.git("worktree", "add", "-q", other.path)
        let locator = RepoLocator(git: GitRunner())
        let linked = try #require(locator.locate(other.path))
        let main = try #require(locator.locate(repo.folder.path))
        #expect(linked.isLinkedWorktree)
        #expect(linked.commonDir == main.commonDir)
        #expect(linked.root != main.root)
    }

    @Test("head, with and without commits")
    func head() throws {
        let locator = RepoLocator(git: GitRunner())
        let empty = try TempRepo()
        #expect(locator.head(empty.root) == RepoLocator.emptyTree)
        let repo = try TempRepo(commit: ["a.txt": "a\n"])
        #expect(locator.head(repo.root)?.count == 40)
        #expect(locator.head(repo.root) != RepoLocator.emptyTree)
    }
}

@Suite("Status snapshot")
struct StatusSnapshotTests {
    @Test("porcelain paths, renames included")
    func paths() {
        let output = Data(" M a b.js\0R  new.js\0old.js\0?? x.js\0".utf8)
        #expect(StatusSnapshot.paths(porcelain: output) == ["a b.js", "new.js", "old.js", "x.js"])
    }

    @Test("only files that differ between two looks")
    func changed() throws {
        let repo = try TempRepo(commit: ["a.txt": "a\n", "b.txt": "b\n", "c.txt": "c\n"])
        try repo.write("a.txt", "mine\n")
        try repo.write("b.txt", "mine\n")
        let git = GitRunner()
        let before = try #require(StatusSnapshot.take(root: repo.root, git: git, timeout: 10))
        try repo.write("b.txt", "changed again\n")
        try repo.write("c.txt", "now dirty\n")
        try repo.write("d.txt", "new\n")
        let after = try #require(StatusSnapshot.take(root: repo.root, git: git, timeout: 10))
        #expect(before.changed(to: after) == ["b.txt", "c.txt", "d.txt"])
    }
}
