import Foundation

public struct ChangedFile: Equatable, Sendable {
    public enum Change: String, Sendable { case added, modified, deleted }

    public let path: String
    /// Relative to the working tree when inside it.
    public let name: String
    public let change: Change
    /// The tool that last changed it.
    public let tool: String
    /// No copy from before was kept, so this compares with the baseline commit.
    public let approximate: Bool
    public let diff: FileDiff
}

/// What a session changed, and how.
public struct DiffService: Sendable {
    private static let diffOptions = [
        "diff", "--no-ext-diff", "--no-textconv", "--no-color", "--src-prefix=a/", "--dst-prefix=b/",
    ]
    private let database: SessionDatabase
    private let git: any GitRunning

    public init(database: SessionDatabase, git: any GitRunning = GitRunner()) {
        self.database = database
        self.git = git
    }

    /// The debug report for one session.
    public func report(sessionID: String) -> String {
        do {
            guard let session = try database.session(id: sessionID) else {
                return "That session is not recorded."
            }
            return ChangeReport.text(session, try changedFiles(session))
        } catch {
            return "Could not read the changes: \(error)"
        }
    }

    /// Files the session touched that still differ from before, by name.
    public func changedFiles(_ session: Session) throws(DatabaseFailure) -> [ChangedFile] {
        var tools: [String: String] = [:]
        for touch in try database.touches(sessionID: session.id) { tools[touch.path] = touch.tool }

        var files: [ChangedFile] = []
        for (path, tool) in tools {
            guard let diff = try diff(session, path: path) else { continue }
            let copy = try database.snapshot(sessionID: session.id, path: path)
            files.append(
                ChangedFile(
                    path: path, name: Self.name(path, in: session),
                    change: diff.isNew ? .added : diff.isDeleted ? .deleted : .modified,
                    tool: tool, approximate: copy == nil || (copy?.existed == true && copy?.content == nil),
                    diff: diff))
        }
        return files.sorted { $0.name < $1.name }
    }

    /// Nil when the file is as it was before.
    public func diff(_ session: Session, path: String) throws(DatabaseFailure) -> FileDiff? {
        let copy = try database.snapshot(sessionID: session.id, path: path)
        let exists = FileManager.default.fileExists(atPath: path)
        var result: FileDiff?

        if let copy, !copy.existed {
            result = exists ? compare("/dev/null", path) : nil
        } else if let content = copy?.content {
            // Same text: unchanged, even if the permissions differ from the copy's.
            if exists, FileManager.default.contents(atPath: path) == content { return nil }
            let folder = FileManager.default.temporaryDirectory.appending(path: "diffloom-\(UUID())")
            defer { try? FileManager.default.removeItem(at: folder) }
            try? FileManager.default.createDirectory(
                at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            let before = folder.appending(path: "before").path
            _ = FileManager.default.createFile(atPath: before, contents: content)
            result = compare(before, exists ? path : "/dev/null")
        } else {
            result = sinceBaseline(session, path: path, existed: copy?.existed == true)
        }

        let shown = Self.name(path, in: session)
        if result?.oldPath != nil { result?.oldPath = shown }
        if result?.newPath != nil { result?.newPath = shown }
        return result
    }

    static func name(_ path: String, in session: Session) -> String {
        guard let root = session.repoRoot, path.hasPrefix(root + "/") else { return path }
        return String(path.dropFirst(root.count + 1))
    }

    private func compare(_ old: String, _ new: String) -> FileDiff? {
        run(Self.diffOptions + ["--no-index", "--", old, new], in: NSTemporaryDirectory())
    }

    private func sinceBaseline(_ session: Session, path: String, existed: Bool) -> FileDiff? {
        guard let root = session.repoRoot, let commit = session.baselineCommit,
            path.hasPrefix(root + "/")
        else { return existed ? FileDiff(oldPath: path, newPath: path) : nil }
        let relative = Self.name(path, in: session)
        let known = try? git.run(["cat-file", "-e", "\(commit):\(relative)"], in: root, timeout: 5)
        if known?.status == 0 {
            return run(Self.diffOptions + [commit, "--", relative], in: root)
        }
        // It was there before but no copy was kept: changed, with nothing to compare.
        if existed { return FileDiff(oldPath: path, newPath: path) }
        // Not in the baseline: the whole file is new.
        return FileManager.default.fileExists(atPath: path) ? compare("/dev/null", path) : nil
    }

    /// git exits 1 when there are differences, 0 when there are none.
    private func run(_ arguments: [String], in directory: String) -> FileDiff? {
        guard let result = try? git.run(arguments, in: directory, timeout: 10), result.status <= 1
        else { return nil }
        return DiffParser.parse(result.text).first
    }
}
