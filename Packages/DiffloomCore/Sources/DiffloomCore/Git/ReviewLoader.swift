import Foundation

/// Reads what grouping needs: the diffs, the files as they are now, and who changed them.
/// The only part of grouping that touches the disk.
public struct ReviewLoader: Sendable {
    private let database: SessionDatabase
    private let diffs: DiffService
    private let locator: RepoLocator
    private let cache: DiffCache

    public init(database: SessionDatabase, git: any GitRunning = GitRunner()) {
        self.init(database: database, git: git, cache: DiffCache())
    }

    init(database: SessionDatabase, git: any GitRunning, cache: DiffCache) {
        self.database = database
        diffs = DiffService(database: database, git: git)
        locator = RepoLocator(git: git)
        self.cache = cache
    }

    /// Changed files by project: the shared git folder, or the folder itself without git.
    public func files(_ sessions: [Session]) throws(DatabaseFailure) -> [String: [ReviewFile]] {
        struct Found {
            var project: String
            var name: String
            var edits: [Touch] = []
            /// The sessions that touched it, with the time of each one's first touch.
            var candidates: [(session: Session, first: Date)] = []
        }
        var found: [String: Found] = [:]
        for var session in sessions.sorted(by: { $0.startedAt < $1.startedAt }) {
            // A session recorded without its repository would look like another project.
            if session.commonDir == nil, let repo = locator.locate(session.cwd) {
                session.repoRoot = repo.root
                session.commonDir = repo.commonDir
            }
            // A deleted repository or worktree leaves nothing to review or revert.
            guard FolderCheck.exists(session.repoRoot ?? session.cwd) else { continue }
            let touches = try database.touches(sessionID: session.id)
            for (path, edits) in Dictionary(grouping: touches, by: \.path) {
                var entry =
                    found[path]
                    ?? Found(
                        project: session.commonDir ?? session.cwd,
                        name: DiffService.name(path, in: session))
                entry.edits += edits
                entry.candidates.append((session, edits.map(\.time).min() ?? session.startedAt))
                found[path] = entry
            }
        }

        // One diff per file, however many sessions touched it. It is taken from the session
        // that touched the file first, whose "before" copy covers every later change. That is
        // not always the session that started first: one that starts later can edit sooner.
        var diffed: [String: (diff: FileDiff, base: String)] = [:]
        for (path, entry) in found {
            for candidate in entry.candidates.sorted(by: { $0.first < $1.first }) {
                let session = candidate.session
                if let diff = try cache.diff(
                    session: session.id, path: path, root: session.repoRoot,
                    compute: { () throws(DatabaseFailure) in try diffs.diff(session, path: path) })
                {
                    diffed[path] = (diff, session.id)
                    break
                }
            }
        }

        var projects: [String: [ReviewFile]] = [:]
        for (path, entry) in found.sorted(by: { $0.key < $1.key }) {
            // No session's diff shows anything: the file is as it was.
            guard let (diff, base) = diffed[path] else { continue }
            projects[entry.project, default: []].append(
                ReviewFile(
                    path: path, name: entry.name,
                    change: diff.isNew ? .added : diff.isDeleted ? .deleted : .modified,
                    isBinary: diff.isBinary, hunks: diff.hunks, text: Self.text(path),
                    edits: entry.edits, baseSessionID: base))
        }
        return projects
    }

    private static func text(_ path: String) -> String {
        guard let data = ChangeRecorder.read(path).content else { return "" }
        return String(data: data, encoding: .utf8) ?? ""
    }
}
