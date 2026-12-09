import Foundation

/// What the buttons call: states, planning a revert, doing it and undoing it.
public struct ReviewActions: Sendable {
    private let database: SessionDatabase
    private let store: BackupStore
    private let reverter: Reverter

    public init(database: SessionDatabase, backups: URL, git: any GitRunning = GitRunner()) {
        self.database = database
        store = BackupStore(root: backups)
        reverter = Reverter(store: store, database: database, git: git)
    }

    /// Plans a revert of a whole file, or of one hunk, after looking up the before-copy.
    public func plan(_ file: ReviewFile, hunk: Hunk? = nil, owners: [Session]) throws(RevertError)
        -> RevertPlan
    {
        var before: Snapshot?
        if let base = file.baseSessionID {
            before = try? database.snapshot(sessionID: base, path: file.path)
        }
        return try Revert.plan(file, hunk: hunk, before: before, owners: owners)
    }

    /// Backs up and reverts in one go.
    public func revert(_ plan: RevertPlan, now: Date) throws(RevertFailure) -> Backup {
        try reverter.run(plan, now: now)
    }

    /// Step one of a confirmed revert: the copy is made, so it can be named to the user.
    public func prepare(_ plan: RevertPlan, now: Date) throws(RevertFailure) -> Backup {
        try reverter.prepare(plan, now: now)
    }

    /// Step two: the user agreed.
    public func perform(_ plan: RevertPlan, backup: Backup, now: Date) throws(RevertFailure) -> Backup {
        try reverter.perform(plan, backup: backup, now: now)
    }

    /// The user declined: the copy is removed.
    public func cancel(_ backup: Backup) { reverter.cancel(backup) }

    public func undo() throws(RevertFailure) -> Backup { try reverter.undoLast() }

    /// The revert "Undo last revert" would undo.
    public func lastRevert() -> Backup? { store.latest() }

    /// The shell commands that put a backup's files back by hand.
    public func restoreCommands(_ backup: Backup) -> [String] { store.restoreCommands(backup) }

    public func folder(_ backup: Backup) -> URL { store.folder(backup) }

    /// Gives files a state for their diff as it is now. Unreviewed removes the state.
    public func set(_ state: ReviewState, files: [ReviewFile], now: Date) throws(DatabaseFailure) {
        for file in files {
            if state == .unreviewed {
                try database.clearReview(path: file.path)
            } else {
                try database.setReview(
                    ReviewRecord(path: file.path, state: state, hash: DiffHash.of(file)), at: now)
            }
        }
    }
}
