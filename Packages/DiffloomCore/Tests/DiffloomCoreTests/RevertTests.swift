import Foundation
import Testing

@testable import DiffloomCore

@Suite("Revert and undo")
struct RevertTests {
    private let longFile = (1...30).map { "line \($0)" }.joined(separator: "\n") + "\n"

    @Test("a modified file goes back byte for byte, and comes back on undo")
    func modified() throws {
        let repo = try TempRepo(commit: ["a.js": "one\ntwo\n"])
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o750], ofItemAtPath: repo.path("a.js"))
        let player = try Player()
        let original = try #require(bytes(repo.path("a.js")))
        try player.edit(repo, "a.js", to: "one\nCHANGED\nmore\n")
        try player.finish(repo)
        let edited = try #require(bytes(repo.path("a.js")))
        let (files, sessions) = try player.review()
        let rig = try Rig(player)

        let file = try #require(files.first)
        let backup = try rig.revert(file, sessions: sessions)
        #expect(bytes(repo.path("a.js")) == original)
        let mode = try FileManager.default.attributesOfItem(atPath: repo.path("a.js"))[.posixPermissions]
        #expect(mode as? Int == 0o750)
        #expect(try rig.actions.lastRevert()?.id == backup.id)

        _ = try rig.actions.undo()
        #expect(bytes(repo.path("a.js")) == edited)
        #expect(rig.actions.lastRevert() == nil)
    }

    @Test("a file the agent created is deleted, and recreated on undo")
    func created() throws {
        let repo = try TempRepo(commit: ["a.js": "one\n"])
        let player = try Player()
        try player.edit(repo, "new.js", to: "brand new\n")
        try player.finish(repo)
        let made = try #require(bytes(repo.path("new.js")))
        let (files, sessions) = try player.review()
        let file = try #require(files.first { $0.name == "new.js" })
        let rig = try Rig(player)

        _ = try rig.revert(file, sessions: sessions)
        #expect(!FileManager.default.fileExists(atPath: repo.path("new.js")))
        _ = try rig.actions.undo()
        #expect(bytes(repo.path("new.js")) == made)
    }

    @Test("a binary file goes back byte for byte")
    func binary() throws {
        let original = Data([0, 1, 2, 255, 254, 10, 13, 0])
        let repo = try TempRepo(commit: ["a.js": "one\n"])
        try original.write(to: repo.folder.appending(path: "logo.bin"))
        try repo.commit()
        let player = try Player()
        let edited = Data([0, 9, 9, 200, 0])
        try player.change(repo, "logo.bin", bytes: edited)
        try player.finish(repo)
        let (files, sessions) = try player.review()
        let file = try #require(files.first)
        #expect(file.isBinary)
        let rig = try Rig(player)

        #expect(throws: RevertError.binaryHunk) {
            try rig.actions.plan(file, hunk: Hunk(oldStart: 1, oldLines: 0, newStart: 1, newLines: 0, lines: []), owners: sessions)
        }
        _ = try rig.revert(file, sessions: sessions)
        #expect(bytes(repo.path("logo.bin")) == original)
        _ = try rig.actions.undo()
        #expect(bytes(repo.path("logo.bin")) == edited)
    }

    @Test("a file the agent deleted is brought back, and deleted again on undo")
    func deleted() throws {
        let repo = try TempRepo(commit: ["a.js": "one\ntwo\n", "keep.js": "k\n"])
        let player = try Player()
        let original = try #require(bytes(repo.path("a.js")))
        try player.remove(repo, "a.js")
        try player.finish(repo)
        let (files, sessions) = try player.review()
        let file = try #require(files.first { $0.name == "a.js" })
        #expect(file.change == .deleted)
        let rig = try Rig(player)

        _ = try rig.revert(file, sessions: sessions)
        #expect(bytes(repo.path("a.js")) == original)
        _ = try rig.actions.undo()
        #expect(!FileManager.default.fileExists(atPath: repo.path("a.js")))
    }

    @Test("one hunk is undone, the others stay, and undo restores every byte",
        arguments: ["a.js", "my file.js", "q\"uote.js"])
    func hunk(name: String) throws {
        let repo = try TempRepo(commit: [name: longFile])
        let player = try Player()
        let original = try #require(bytes(repo.path(name)))
        let edited = longFile.replacingOccurrences(of: "line 3\n", with: "THREE\n")
            .replacingOccurrences(of: "line 28\n", with: "TWENTY-EIGHT\n")
        try player.edit(repo, name, to: edited)
        try player.finish(repo)
        let (files, sessions) = try player.review()
        let file = try #require(files.first)
        #expect(file.hunks.count == 2)
        let rig = try Rig(player)

        _ = try rig.revert(file, hunk: file.hunks[0], sessions: sessions)
        let data = try #require(bytes(repo.path(name)))
        let now = String(decoding: data, as: UTF8.self)
        #expect(now.contains("line 3\n") && !now.contains("THREE"))
        #expect(now.contains("TWENTY-EIGHT"))

        _ = try rig.actions.undo()
        #expect(bytes(repo.path(name)) == Data(edited.utf8))
        #expect(original != Data(edited.utf8))
    }

    @Test("a hunk that no longer fits changes nothing")
    func staleHunk() throws {
        let repo = try TempRepo(commit: ["a.js": longFile])
        let player = try Player()
        try player.edit(repo, "a.js", to: longFile.replacingOccurrences(of: "line 3\n", with: "THREE\n"))
        try player.finish(repo)
        let (files, sessions) = try player.review()
        let file = try #require(files.first)
        let rig = try Rig(player)
        let plan = try rig.actions.plan(file, hunk: file.hunks[0], owners: sessions)

        // Someone rewrote those lines after the diff was drawn.
        try repo.write("a.js", longFile.replacingOccurrences(of: "line 3\n", with: "SOMETHING ELSE\n"))
        let before = try #require(bytes(repo.path("a.js")))
        #expect(throws: RevertFailure.self) { try rig.actions.revert(plan, now: Date()) }
        #expect(bytes(repo.path("a.js")) == before)
        #expect(rig.actions.lastRevert() == nil)
        // The unneeded backup is not left behind.
        #expect(try FileManager.default.contentsOfDirectory(atPath: rig.backups.path).isEmpty)
    }

    @Test("a failure half way puts the first file back")
    func rollback() throws {
        let repo = try TempRepo(commit: ["a.js": "one\n", "b.js": "two\n"])
        let player = try Player()
        try repo.write("a.js", "changed a\n")
        try repo.write("b.js", "changed b\n")
        let rig = try Rig(player)
        let steps: [RevertPlan.Step] = [
            .restore(path: repo.path("a.js"), content: Data("one\n".utf8)),
            .reverseHunk(path: repo.path("b.js"), directory: repo.folder.path, patch: "not a patch\n"),
        ]
        let plan = RevertPlan(steps: steps, summary: "two files", names: ["a.js", "b.js"])

        do {
            _ = try rig.actions.revert(plan, now: Date())
            Issue.record("expected a failure")
        } catch {
            guard case .rolledBack = error else {
                Issue.record("wrong failure: \(error)")
                return
            }
        }
        #expect(bytes(repo.path("a.js")) == Data("changed a\n".utf8))
        #expect(bytes(repo.path("b.js")) == Data("changed b\n".utf8))
    }

    @Test("undo refuses a file that changed since, and touches nothing")
    func changedSince() throws {
        let repo = try TempRepo(commit: ["a.js": "one\n"])
        let player = try Player()
        try player.edit(repo, "a.js", to: "two\n")
        try player.finish(repo)
        let (files, sessions) = try player.review()
        let rig = try Rig(player)
        let file = try #require(files.first)
        _ = try rig.revert(file, sessions: sessions)
        try repo.write("a.js", "the agent went on\n")

        do {
            _ = try rig.actions.undo()
            Issue.record("expected a refusal")
        } catch {
            #expect(error == .backup(.changedSince(file.path)))
        }
        #expect(bytes(repo.path("a.js")) == Data("the agent went on\n".utf8))
        #expect(rig.actions.lastRevert() != nil)
    }

    @Test("with nothing to undo, undo says so")
    func nothing() throws {
        let rig = try Rig(try Player())
        #expect(throws: RevertFailure.nothingToUndo) { try rig.actions.undo() }
    }

    @Test("an undone revert is not undone twice, and the one before it is next")
    func twice() throws {
        let repo = try TempRepo(commit: ["a.js": "one\n", "b.js": "one\n"])
        let player = try Player()
        try player.edit(repo, "a.js", to: "a two\n")
        try player.edit(repo, "b.js", to: "b two\n")
        try player.finish(repo)
        let (files, sessions) = try player.review()
        let rig = try Rig(player)
        _ = try rig.revert(files[0], sessions: sessions, at: 300)
        _ = try rig.revert(files[1], sessions: sessions, at: 400)
        #expect(try rig.actions.undo().entries.first?.path == files[1].path)
        #expect(try rig.actions.undo().entries.first?.path == files[0].path)
        #expect(rig.actions.lastRevert() == nil)
    }
}

@Suite("Confirming a revert")
struct ConfirmedRevertTests {
    @Test("the backup exists before the files change, and saying no removes it")
    func steps() throws {
        let repo = try TempRepo(commit: ["a.js": "one\n"])
        let player = try Player()
        try player.edit(repo, "a.js", to: "two\n")
        try player.finish(repo)
        let (files, sessions) = try player.review()
        let file = try #require(files.first)
        let rig = try Rig(player)
        let plan = try rig.actions.plan(file, owners: sessions)

        let backup = try rig.actions.prepare(plan, now: Date(timeIntervalSince1970: 5))
        #expect(bytes(file.path) == Data("two\n".utf8))
        let copy = rig.actions.folder(backup).appending(path: "files/0")
        #expect(bytes(copy.path) == Data("two\n".utf8))
        #expect(rig.actions.restoreCommands(backup).count == 1)

        rig.actions.cancel(backup)
        #expect(!FileManager.default.fileExists(atPath: rig.actions.folder(backup).path))
        #expect(bytes(file.path) == Data("two\n".utf8))

        let again = try rig.actions.prepare(plan, now: Date(timeIntervalSince1970: 6))
        _ = try rig.actions.perform(plan, backup: again, now: Date(timeIntervalSince1970: 6))
        #expect(bytes(file.path) == Data("one\n".utf8))
        #expect(rig.actions.lastRevert()?.id == again.id)
    }
}
