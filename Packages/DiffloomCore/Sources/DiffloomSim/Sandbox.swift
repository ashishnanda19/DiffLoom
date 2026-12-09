import DiffloomCore
import Foundation

/// Returns a sandbox repository to its first commit, keeping a copy of what it held.
public struct Sandbox {
    public static let firstCommit = "Initial shop"
    private let folder: URL
    private let first: String
    private let git: any GitRunning

    public init(
        folder: URL, firstCommit: String = Sandbox.firstCommit, git: any GitRunning = GitRunner()
    ) {
        self.folder = folder
        self.first = firstCommit
        self.git = git
    }

    /// The first commit's hash, after making sure this really is the sandbox: its own
    /// repository, never a folder inside another one.
    public func check() throws(SimError) -> String {
        let repo = RepoLocator(git: git).locate(folder.path)
        let real = realpath(folder.path, nil).map { pointer in
            defer { free(pointer) }
            return String(cString: pointer)
        }
        guard let repo, repo.root == real else {
            throw .notSandbox("\(folder.path) is not its own git repository")
        }
        let roots = try run("rev-list", "--max-parents=0", "HEAD").split(separator: "\n")
        guard roots.count == 1, let root = roots.first.map(String.init),
            try run("log", "-1", "--format=%s", root) == first + "\n"
        else { throw .notSandbox("its first commit is not \"\(first)\"") }
        return root
    }

    /// What a reset would discard, one line each.
    public func pending() throws(SimError) -> [String] {
        let root = try check()
        let files = try run("status", "--porcelain", "--untracked-files=all", "--ignored")
        let commits = try run("log", "--format=commit %h %s", "\(root)..HEAD")
        return (files + commits).split(separator: "\n").map(String.init)
    }

    /// Resets, first copying the whole folder into `backups` if anything would be lost.
    /// Returns that copy.
    @discardableResult
    public func reset(backups: URL, now: Date) throws(SimError) -> URL? {
        let root = try check()
        var backup: URL?
        if try !pending().isEmpty {
            let name = ISO8601DateFormatter().string(from: now).replacing(":", with: "-")
            let target = backups.appending(path: "\(name)-\(UUID().uuidString.prefix(4))")
            do {
                try FileManager.default.createDirectory(
                    at: backups, withIntermediateDirectories: true)
                try FileManager.default.copyItem(at: folder, to: target)
            } catch {
                throw .unreadable("backup: \(error.localizedDescription)")
            }
            backup = target
        }
        _ = try run("reset", "-q", "--hard", root)
        _ = try run("clean", "-q", "-fdx")
        return backup
    }

    private func run(_ arguments: String...) throws(SimError) -> String {
        guard let result = try? git.run(arguments, in: folder.path, timeout: 20) else {
            throw .git(arguments.joined(separator: " "))
        }
        guard result.status == 0 else { throw .git(result.errorText) }
        return result.text
    }
}
