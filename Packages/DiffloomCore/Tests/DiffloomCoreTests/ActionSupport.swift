import Foundation

@testable import DiffloomCore

extension Player {
    /// An edit tool writing raw bytes into a file.
    func change(_ repo: TempRepo, _ name: String, bytes: Data, session: String = "s") throws {
        let (path, cwd) = (repo.path(name), repo.folder.path)
        let input = ["content": "x"]
        try send("pre_tool_use_write", session: session, cwd: cwd, file: path, input: input)
        try bytes.write(to: URL(filePath: path))
        try send("post_tool_use_write", session: session, cwd: cwd, file: path, input: input)
    }

    /// An edit tool whose change is to remove the file.
    func remove(_ repo: TempRepo, _ name: String, session: String = "s") throws {
        let (path, cwd) = (repo.path(name), repo.folder.path)
        try send("pre_tool_use_edit", session: session, cwd: cwd, file: path)
        try FileManager.default.removeItem(atPath: path)
        try send("post_tool_use_edit", session: session, cwd: cwd, file: path, original: .some(""))
    }

    func finish(_ repo: TempRepo, session: String = "s") throws {
        try send("stop", session: session, cwd: repo.folder.path)
    }

    /// What the review shows now, and the sessions behind it.
    func review(now: TimeInterval = 200) throws -> (files: [ReviewFile], sessions: [Session]) {
        let sessions = try database.sessions(now: Date(timeIntervalSince1970: now))
        let files = try ReviewLoader(database: database).files(sessions).values.flatMap { $0 }
        return (files.sorted { $0.name < $1.name }, sessions)
    }
}

/// Backups in a throwaway folder, with the actions that use them.
struct Rig {
    let backups: URL
    let actions: ReviewActions

    init(_ player: Player) throws {
        backups = try temporaryFolder().appending(path: "backups")
        actions = ReviewActions(database: player.database, backups: backups)
    }

    func revert(
        _ file: ReviewFile, hunk: Hunk? = nil, sessions: [Session], at seconds: TimeInterval = 300
    ) throws -> Backup {
        let plan = try actions.plan(file, hunk: hunk, owners: sessions)
        return try actions.revert(plan, now: Date(timeIntervalSince1970: seconds))
    }
}

func bytes(_ path: String) -> Data? { FileManager.default.contents(atPath: path) }
