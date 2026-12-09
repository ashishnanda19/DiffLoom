import Foundation

public enum RevertFailure: Error, Equatable, CustomStringConvertible {
    case backup(BackupError)
    /// The hunk no longer fits the file, or git refused it.
    case doesNotFit(String)
    case write(String)
    /// A step failed and the files were put back from the backup.
    case rolledBack(String)
    /// A step failed and putting the files back failed too.
    case rollbackFailed(String)
    case nothingToUndo

    public var description: String {
        switch self {
        case .backup(.changedSince(let path)):
            "\(path) has changed since the revert, so undoing it would lose that change. Nothing was changed."
        case .backup(.cannotWrite(let path)): "Could not write \(path). Nothing was changed."
        case .backup(.unreadable(let path)): "Could not read \(path). Nothing was changed."
        case .doesNotFit(let why): "The change does not fit the file any more. Nothing was changed. \(why)"
        case .write(let path): "Could not write \(path)."
        case .rolledBack(let why): "The revert failed, and the files were put back as they were. \(why)"
        case .rollbackFailed(let why): "The revert failed and the files could not be put back. Use the backup. \(why)"
        case .nothingToUndo: "There is no revert to undo."
        }
    }
}

/// Carries out a revert plan: back up, change, and put everything back if anything fails.
public struct Reverter: Sendable {
    private let store: BackupStore
    private let git: any GitRunning
    private let database: SessionDatabase?

    public init(store: BackupStore, database: SessionDatabase? = nil, git: any GitRunning = GitRunner()) {
        self.store = store
        self.database = database
        self.git = git
    }

    /// Backs up and changes in one go.
    public func run(_ plan: RevertPlan, now: Date) throws(RevertFailure) -> Backup {
        try perform(plan, backup: try prepare(plan, now: now))
    }

    /// Copies the files first, so the user can be told a backup exists before they decide.
    public func prepare(_ plan: RevertPlan, now: Date) throws(RevertFailure) -> Backup {
        do {
            return try store.create(paths: plan.paths, now: now)
        } catch {
            throw .backup(error)
        }
    }

    /// The user said no: the copy is not needed.
    public func cancel(_ backup: Backup) { store.discard(backup) }

    /// Changes the files. If anything fails, everything is put back from `backup`.
    public func perform(_ plan: RevertPlan, backup: Backup, now: Date = Date()) throws(RevertFailure) -> Backup {
        do {
            for step in plan.steps { try apply(step) }
        } catch {
            do {
                try store.restore(backup, force: true)
            } catch {
                throw .rollbackFailed("The backup is at \(store.folder(backup).path).")
            }
            // Everything is as it was, so the copy has nothing to offer.
            store.discard(backup)
            throw .rolledBack(error.description)
        }
        let done: Backup
        do {
            done = try store.finish(backup)
        } catch {
            throw .backup(error)
        }
        try? remember(plan, now: now)
        return done
    }

    /// Puts the last revert back, byte for byte. Refuses if a file changed since.
    public func undoLast() throws(RevertFailure) -> Backup {
        guard let backup = store.latest() else { throw .nothingToUndo }
        do {
            try store.restore(backup, force: false)
            try store.markUndone(backup)
        } catch {
            throw .backup(error)
        }
        for entry in backup.entries { try? database?.clearReview(path: entry.path) }
        return backup
    }

    private func apply(_ step: RevertPlan.Step) throws(RevertFailure) {
        switch step {
        case .restore(let path, let content):
            do {
                try AtomicFile.write(content, to: path)
            } catch {
                throw .write(path)
            }
        case .delete(let path):
            do {
                if FileManager.default.fileExists(atPath: path) {
                    try FileManager.default.removeItem(atPath: path)
                }
            } catch {
                throw .write(path)
            }
        case .reverseHunk(_, let directory, let patch):
            try reverse(patch, in: directory)
        }
    }

    /// `git apply` changes nothing unless the whole patch fits; `--check` first says so.
    private func reverse(_ patch: String, in directory: String) throws(RevertFailure) {
        let file = FileManager.default.temporaryDirectory.appending(path: "diffloom-\(UUID()).patch")
        defer { try? FileManager.default.removeItem(at: file) }
        guard FileManager.default.createFile(
            atPath: file.path, contents: Data(patch.utf8), attributes: [.posixPermissions: 0o600])
        else { throw .write(file.path) }
        for check in [true, false] {
            let arguments = ["apply", "-R", "--whitespace=nowarn"] + (check ? ["--check"] : []) + [file.path]
            let result: GitResult
            do {
                result = try git.run(arguments, in: directory, timeout: 10)
            } catch {
                throw .doesNotFit("\(error)")
            }
            if result.status != 0 { throw .doesNotFit(result.errorText.trimmingCharacters(in: .whitespacesAndNewlines)) }
        }
    }

    /// A reverted file keeps what is left of its diff, so a later change shows.
    private func remember(_ plan: RevertPlan, now: Date) throws(DatabaseFailure) {
        guard let database else { return }
        for path in plan.paths {
            if let hash = plan.afterHash {
                try database.setReview(ReviewRecord(path: path, state: .reverted, hash: hash), at: now)
            } else {
                try database.clearReview(path: path)
            }
        }
    }
}
