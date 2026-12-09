import Foundation
import Testing

@testable import DiffloomCore

/// Counts the diffs git is asked for.
private final class Counting: GitRunning, @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0

    var diffs: Int {
        lock.lock()
        defer { lock.unlock() }
        return count
    }

    func run(_ arguments: [String], in directory: String, timeout: TimeInterval) throws(GitError)
        -> GitResult
    {
        if arguments.contains("diff") {
            lock.lock()
            count += 1
            lock.unlock()
        }
        return try GitRunner().run(arguments, in: directory, timeout: timeout)
    }
}

private final class Clock: @unchecked Sendable {
    private let lock = NSLock()
    private var seconds: TimeInterval = 1_000

    var now: Date {
        lock.lock()
        defer { lock.unlock() }
        return Date(timeIntervalSince1970: seconds)
    }

    func advance(_ by: TimeInterval) {
        lock.lock()
        seconds += by
        lock.unlock()
    }
}

@Suite("Diff cache")
struct DiffCacheTests {
    private let now = Date(timeIntervalSince1970: 200)

    @Test("a session that starts later but edits first is not left out of the diff")
    func editedFirst() throws {
        let repo = try TempRepo(commit: ["a.js": "one\ntwo\nthree\nfour\nfive\nsix\nseven\neight\nnine\nten\n"])
        let player = try Player()
        let cwd = repo.folder.path
        // "early" starts first but edits last; "late" starts after it and edits first.
        try player.send("session_start", session: "early", cwd: cwd)
        try player.send("session_start", session: "late", cwd: cwd)
        try player.edit(
            repo, "a.js", to: "ONE\ntwo\nthree\nfour\nfive\nsix\nseven\neight\nnine\nten\n",
            session: "late")
        try player.edit(
            repo, "a.js", to: "ONE\ntwo\nthree\nfour\nfive\nsix\nseven\neight\nnine\nTEN\n",
            session: "early")

        let sessions = try player.database.sessions(now: now)
        let files = try ReviewLoader(database: player.database).files(sessions).values.flatMap { $0 }
        let file = try #require(files.first)
        let added = file.hunks.flatMap(\.lines).filter { $0.kind == .added }.map(\.text)
        #expect(added == ["ONE", "TEN"])
        #expect(file.baseSessionID == "late")
    }

    @Test("a second look at unchanged files asks git for nothing")
    func remembered() throws {
        let repo = try TempRepo(commit: ["a.js": "one\n", "b.js": "one\n"])
        let player = try Player()
        try player.edit(repo, "a.js", to: "two\n")
        try player.edit(repo, "b.js", to: "two\n")
        let git = Counting()
        let loader = ReviewLoader(database: player.database, git: git)
        let sessions = try player.database.sessions(now: now)

        let first = try loader.files(sessions)
        let asked = git.diffs
        #expect(asked == 2)
        let second = try loader.files(sessions)
        #expect(git.diffs == asked)
        #expect(second == first)
    }

    @Test("a changed file is read again, the others are not")
    func changed() throws {
        let repo = try TempRepo(commit: ["a.js": "one\n", "b.js": "one\n"])
        let player = try Player()
        try player.edit(repo, "a.js", to: "two\n")
        try player.edit(repo, "b.js", to: "two\n")
        let git = Counting()
        let loader = ReviewLoader(database: player.database, git: git)
        let sessions = try player.database.sessions(now: now)
        _ = try loader.files(sessions)
        let asked = git.diffs

        try repo.write("a.js", "three, and longer\n")
        let files = try loader.files(sessions).values.flatMap { $0 }
        #expect(git.diffs == asked + 1)
        let added = files.first { $0.name == "a.js" }?.hunks.flatMap(\.lines)
            .filter { $0.kind == .added }.map(\.text)
        #expect(added == ["three, and longer"])
    }

    @Test("a file put back as it was drops out at once")
    func putBack() throws {
        let repo = try TempRepo(commit: ["a.js": "one\n"])
        let player = try Player()
        try player.edit(repo, "a.js", to: "two\n")
        let loader = ReviewLoader(database: player.database, git: Counting())
        let sessions = try player.database.sessions(now: now)
        #expect(try loader.files(sessions).values.flatMap { $0 }.count == 1)
        try repo.write("a.js", "one\n")
        #expect(try loader.files(sessions).values.flatMap { $0 }.isEmpty)
    }

    private func cache(_ clock: Clock) -> DiffCache { DiffCache { clock.now } }

    private func file() throws -> String {
        let path = try temporaryFolder().appending(path: "f.txt")
        try Data("x".utf8).write(to: path)
        return path.path
    }

    @Test("a diff is kept for as long as the file is the same")
    func kept() throws {
        let (clock, path) = (Clock(), try file())
        let cache = cache(clock)
        var runs = 0
        func get() -> FileDiff? {
            cache.diff(session: "s", path: path, root: nil) { () throws(Never) in
                runs += 1
                return FileDiff(oldPath: "a", newPath: "a")
            }
        }
        _ = get()
        clock.advance(DiffCache.quiet * 10)
        _ = get()
        #expect(runs == 1)
    }

    @Test("no change is believed only for a while")
    func unchangedExpires() throws {
        let (clock, path) = (Clock(), try file())
        let cache = cache(clock)
        var runs = 0
        func get() {
            _ = cache.diff(session: "s", path: path, root: nil) { () throws(Never) in
                runs += 1
                return nil
            }
        }
        get()
        clock.advance(DiffCache.quiet - 1)
        get()
        #expect(runs == 1)
        clock.advance(2)
        get()
        #expect(runs == 2)
    }

    @Test("another session, or another worktree, has its own diff")
    func keys() throws {
        let (clock, path) = (Clock(), try file())
        let cache = cache(clock)
        var runs = 0
        for (session, root) in [("a", "/r"), ("b", "/r"), ("a", "/other"), ("a", "/r")] {
            _ = cache.diff(session: session, path: path, root: root) { () throws(Never) in
                runs += 1
                return FileDiff()
            }
        }
        #expect(runs == 3)
    }
}
