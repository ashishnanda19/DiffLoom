import Foundation

/// Reads what grouping needs: the diffs, the files as they are now, and who changed them.
/// The only part of grouping that touches the disk.
public struct ReviewLoader: Sendable {
    private let database: SessionDatabase
    private let diffs: DiffService
    private let locator: RepoLocator

    public init(database: SessionDatabase, git: any GitRunning = GitRunner()) {
        self.database = database
        diffs = DiffService(database: database, git: git)
        locator = RepoLocator(git: git)
    }

    /// Changed files by project: the shared git folder, or the folder itself without git.
    public func files(_ sessions: [Session]) throws(DatabaseFailure) -> [String: [ReviewFile]] {
        struct Found {
            var project: String
            var name: String
            var edits: [Touch] = []
            var hunks: [Hunk]?
            var change = ChangedFile.Change.modified
        }
        var found: [String: Found] = [:]
        // Oldest first: the earliest "before" copy covers every later change.
        for var session in sessions.sorted(by: { $0.startedAt < $1.startedAt }) {
            // A session recorded without its repository would look like another project.
            if session.commonDir == nil, let repo = locator.locate(session.cwd) {
                session.repoRoot = repo.root
                session.commonDir = repo.commonDir
            }
            let touches = try database.touches(sessionID: session.id)
            let changed = try diffs.changedFiles(session)
            for (path, edits) in Dictionary(grouping: touches, by: \.path) {
                var entry =
                    found[path]
                    ?? Found(
                        project: session.commonDir ?? session.cwd,
                        name: DiffService.name(path, in: session))
                entry.edits += edits
                if entry.hunks == nil, let file = changed.first(where: { $0.path == path }) {
                    entry.hunks = file.diff.hunks
                    entry.change = file.change
                }
                found[path] = entry
            }
        }

        var projects: [String: [ReviewFile]] = [:]
        for (path, entry) in found.sorted(by: { $0.key < $1.key }) {
            // No session's diff shows anything: the file is as it was.
            guard let hunks = entry.hunks else { continue }
            projects[entry.project, default: []].append(
                ReviewFile(
                    path: path, name: entry.name, change: entry.change, hunks: hunks,
                    text: Self.text(path), edits: entry.edits))
        }
        return projects
    }

    private static func text(_ path: String) -> String {
        guard let data = ChangeRecorder.read(path).content else { return "" }
        return String(data: data, encoding: .utf8) ?? ""
    }
}
