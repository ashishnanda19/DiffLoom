import Foundation
import Testing

@testable import DiffloomCore

@Suite("A folder that is gone")
struct MissingFolderTests {
    @Test("a deleted repository does not break the board")
    func deletedRepo() throws {
        let repo = try TempRepo(commit: ["a.js": "a\n"])
        let player = try Player()
        try player.edit(repo, "a.js", to: "b\n")
        let loader = BoardLoader(database: player.database)
        let before = try loader.board(now: Date(timeIntervalSince1970: 200))
        #expect(before.cards.count == 1)

        try FileManager.default.removeItem(at: repo.folder)

        let after = try loader.board(now: Date(timeIntervalSince1970: 200))
        // The session is still listed, marked; with nothing left to review, it has no group.
        #expect(after.chips.map(\.session.id) == ["s"])
        #expect(after.chips.first?.folderGone == true)
        #expect(after.cards.isEmpty)
    }

    @Test("a deleted linked worktree leaves the main one alone")
    func deletedWorktree() throws {
        let repo = try TempRepo(commit: ["a.js": "a\n"])
        let linked = try temporaryFolder().appending(path: "linked")
        try repo.git("worktree", "add", "-q", linked.path)
        let player = try Player()
        try player.edit(repo, "a.js", to: "main\n", session: "main")
        try player.send("pre_tool_use_bash", session: "linked", cwd: linked.path)
        try Data("linked\n".utf8).write(to: linked.appending(path: "a.js"))
        try player.send("post_tool_use_bash", session: "linked", cwd: linked.path)
        try FileManager.default.removeItem(at: linked)

        let board = try BoardLoader(database: player.database).board(now: Date(timeIntervalSince1970: 200))

        #expect(board.chips.count == 2)
        #expect(board.cards.count == 1)
        #expect(board.cards.first?.sessions.map(\.id) == ["main"])
        #expect(board.chips.first { $0.session.id == "linked" }?.folderGone == true)
        #expect(board.chips.first { $0.session.id == "main" }?.folderGone == false)
    }

    @Test("a session whose folder never existed is just a chip")
    func neverExisted() throws {
        let player = try Player()
        try player.send("pre_tool_use_bash", cwd: "/no/such/folder/anywhere")
        try player.send("post_tool_use_bash", cwd: "/no/such/folder/anywhere")
        let board = try BoardLoader(database: player.database).board(now: Date(timeIntervalSince1970: 200))
        #expect(board.cards.isEmpty)
        #expect(board.chips.count == 1)
    }

    @Test("the check the app uses to say a folder is gone")
    func exists() throws {
        let folder = try temporaryFolder()
        #expect(FolderCheck.exists(folder.path))
        try FileManager.default.removeItem(at: folder)
        #expect(!FolderCheck.exists(folder.path))
        #expect(!FolderCheck.exists(""))
    }
}
