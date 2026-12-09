import Foundation

/// Why a revert cannot go ahead. Nothing has changed when one of these is thrown.
public enum RevertError: Error, Equatable, CustomStringConvertible {
    /// These sessions are still working on the file.
    case sessionWorking([String])
    /// No copy of the file from before the agent was kept.
    case noCopy(String)
    case nothingToRevert(String)
    case noSuchHunk
    /// A binary file has no lines to pick from.
    case binaryHunk

    public var description: String {
        switch self {
        case .sessionWorking(let who):
            "Still being changed by \(who.joined(separator: ", ")). Wait until it is done."
        case .noCopy(let name):
            "No copy of \(name) from before the agent's change was kept (it is over 1 MB, or a shell command changed it), so it cannot be put back safely."
        case .nothingToRevert(let name): "\(name) is already as it was before."
        case .noSuchHunk: "That change is no longer in the file. Reopen the diff."
        case .binaryHunk: "A binary file has no lines to pick from. Revert the whole file."
        }
    }
}

public struct RevertPlan: Equatable, Sendable {
    public enum Step: Equatable, Sendable {
        /// Put these bytes back.
        case restore(path: String, content: Data)
        /// The agent created it.
        case delete(path: String)
        /// Undo one hunk with `git apply -R`.
        case reverseHunk(path: String, directory: String, patch: String)

        public var path: String {
            switch self {
            case .restore(let path, _), .delete(let path), .reverseHunk(let path, _, _): path
            }
        }
    }

    public let steps: [Step]
    /// What is going to happen, for the confirmation.
    public let summary: String
    /// The file's names, relative to its worktree.
    public let names: [String]
    /// The diff hash left over afterwards, nil when no change remains.
    public let afterHash: String?

    public init(steps: [Step], summary: String, names: [String], afterHash: String? = nil) {
        self.steps = steps
        self.summary = summary
        self.names = names
        self.afterHash = afterHash
    }

    /// Every file the plan may touch, once each.
    public var paths: [String] {
        steps.reduce(into: []) { if !$0.contains($1.path) { $0.append($1.path) } }
    }
}

public enum Revert {
    /// A whole file (`hunk` nil) or one of its hunks. `before` is the copy kept before the
    /// first session's change; `owners` are the sessions that changed the file. Pure.
    public static func plan(
        _ file: ReviewFile, hunk: Hunk? = nil, before: Snapshot?, owners: [Session]
    ) throws(RevertError) -> RevertPlan {
        let busy = owners.filter { $0.state == .working || $0.state == .needsYou }
        if !busy.isEmpty {
            throw .sessionWorking(busy.map { "\($0.agent.rawValue) in \($0.folderName)" })
        }
        if file.isBinary, hunk != nil { throw .binaryHunk }

        // Taking a new or deleted file apart by hunks is the same as undoing all of it.
        if let hunk, file.change == .modified {
            guard file.hunks.contains(hunk) else { throw .noSuchHunk }
            let patch = HunkPatch.make(file, hunk: hunk)
            let rest = file.hunks.filter { $0 != hunk }
            return RevertPlan(
                steps: [.reverseHunk(path: file.path, directory: patch.directory, patch: patch.text)],
                summary: "Undo the change at line \(hunk.newStart) of \(file.name).",
                names: [file.name],
                afterHash: rest.isEmpty
                    ? nil : DiffHash.of(hunks: rest, change: file.change))
        }
        if let hunk, !file.hunks.contains(hunk) { throw .noSuchHunk }

        guard let before else { throw .noCopy(file.name) }
        if !before.existed {
            return RevertPlan(
                steps: [.delete(path: file.path)],
                summary: "Delete \(file.name), which the agent created.", names: [file.name])
        }
        guard let content = before.content else { throw .noCopy(file.name) }
        return RevertPlan(
            steps: [.restore(path: file.path, content: content)],
            summary: file.change == .deleted
                ? "Bring back \(file.name), which the agent deleted."
                : "Put \(file.name) back as it was before the agent changed it.",
            names: [file.name])
    }
}
