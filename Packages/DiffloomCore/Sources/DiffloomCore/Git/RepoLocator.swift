import Foundation

public struct Repo: Equatable, Sendable {
    /// The top of this working tree.
    public let root: String
    /// The shared git folder: the same for every worktree, so it identifies the project.
    public let commonDir: String
    public let isLinkedWorktree: Bool
}

public struct RepoLocator: Sendable {
    /// What a repository with no commits is compared against.
    public static let emptyTree = "4b825dc642cb6eb9a060e54bf8d69288fbee4904"
    private let git: any GitRunning

    public init(git: any GitRunning) {
        self.git = git
    }

    /// Nil when `directory` is not inside a working tree.
    public func locate(_ directory: String, timeout: TimeInterval = 5) -> Repo? {
        let arguments = [
            "rev-parse", "--path-format=absolute", "--show-toplevel", "--git-common-dir", "--git-dir",
        ]
        guard let result = try? git.run(arguments, in: directory, timeout: timeout),
            result.status == 0
        else { return nil }
        let lines = result.text.split(separator: "\n").map(String.init)
        guard lines.count == 3 else { return nil }
        return Repo(root: lines[0], commonDir: lines[1], isLinkedWorktree: lines[1] != lines[2])
    }

    /// The commit checked out now, or the empty tree before the first commit.
    public func head(_ root: String, timeout: TimeInterval = 5) -> String? {
        guard let result = try? git.run(
            ["rev-parse", "--verify", "--quiet", "HEAD"], in: root, timeout: timeout)
        else { return nil }
        let commit = result.text.trimmingCharacters(in: .whitespacesAndNewlines)
        return result.status == 0 && !commit.isEmpty ? commit : Self.emptyTree
    }
}
