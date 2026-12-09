import Foundation

/// Takes each raw event, stores it, and asks git what is needed to answer later
/// "what did this session change?". Use it from one queue only: it remembers the
/// shell commands that are still running.
public final class ChangeRecorder {
    public static let sizeLimit = 1 << 20
    /// The hook gives up after one second, so all the git work for one event shares this.
    private static let budget: TimeInterval = 0.7
    private static let dirtyLimit = 200

    private struct Running {
        let before: StatusSnapshot
        let head: String
        let copies: [String: Snapshot]
        let since: Date
        let turnID: String?
        var commands = 1
        var credited: Set<String> = []
    }

    private let database: SessionDatabase
    private let git: any GitRunning
    private let locator: RepoLocator
    private var running: [String: Running] = [:]
    private var deadline = Date.distantPast

    private var timeLeft: TimeInterval { max(0.05, deadline.timeIntervalSinceNow) }

    public init(database: SessionDatabase, git: any GitRunning = GitRunner()) {
        self.database = database
        self.git = git
        locator = RepoLocator(git: git)
    }

    /// `live` is false for events replayed from the spool: the files have changed since,
    /// so nothing may be copied from disk. False is returned when the event changes nothing.
    @discardableResult
    public func ingest(_ raw: RawEvent, live: Bool, now: Date) throws(DatabaseFailure) -> Bool {
        guard var event = Normalizer.normalize(raw) else { return false }
        event = event.with(files: event.files.map(Self.canonical))
        deadline = Date().addingTimeInterval(Self.budget)

        // A failed command sends no "finished" event: settle it when the session moves on.
        let nextEdit = event.event == .preToolUse && event.tool == .edit
        if nextEdit || [.stop, .prompt, .sessionEnd].contains(event.event) {
            try settle(event.sessionID, at: event.time, closing: true)
        }
        try database.record(event, now: now)
        try locateRepo(event)

        switch (event.event, event.tool) {
        case (.preToolUse, .edit) where live:
            for path in event.files {
                try database.keep(Self.read(path), sessionID: event.sessionID, path: path)
            }
        case (.postToolUse, .edit):
            // Only used if nothing was copied before the edit.
            if let original = Normalizer.originalFile(raw) {
                for path in event.files {
                    try database.keep(original, sessionID: event.sessionID, path: path)
                }
            }
        case (.preToolUse, .shell) where live:
            try begin(event)
        case (.postToolUse, .shell):
            try settle(event.sessionID, at: event.time, closing: false)
        default:
            break
        }
        return true
    }

    private func locateRepo(_ event: NormalizedEvent) throws(DatabaseFailure) {
        guard let session = try database.session(id: event.sessionID), session.baselineCommit == nil,
            let repo = locator.locate(session.cwd, timeout: timeLeft)
        else { return }
        try database.setRepo(
            sessionID: session.id, repo: repo, baseline: locator.head(repo.root, timeout: timeLeft))
    }

    private func begin(_ event: NormalizedEvent) throws(DatabaseFailure) {
        if running[event.sessionID] != nil {
            running[event.sessionID]?.commands += 1
            return
        }
        guard let root = try database.session(id: event.sessionID)?.repoRoot,
            let head = locator.head(root, timeout: timeLeft),
            let before = StatusSnapshot.take(root: root, git: git, timeout: timeLeft)
        else { return }
        // Files already modified are copied now: their last commit is not "before".
        var copies: [String: Snapshot] = [:]
        for path in before.dirty.keys.sorted().prefix(Self.dirtyLimit) {
            copies[path] = Self.read("\(root)/\(path)")
        }
        running[event.sessionID] = Running(
            before: before, head: head, copies: copies, since: event.time, turnID: event.turnID)
    }

    private func settle(_ sessionID: String, at time: Date, closing: Bool) throws(DatabaseFailure) {
        guard var command = running[sessionID] else { return }
        command.commands -= 1
        running[sessionID] = closing || command.commands <= 0 ? nil : command

        let root = command.before.root
        guard let after = StatusSnapshot.take(root: root, git: git, timeout: timeLeft) else { return }
        for relative in command.before.changed(to: after) where !command.credited.contains(relative) {
            let path = "\(root)/\(relative)"
            // An edit tool, of this session or another, already accounts for it.
            if try database.touched(path: path, since: command.since) { continue }
            // A file that was already modified but not copied existed, content unknown.
            let earlier =
                command.copies[relative]
                ?? command.before.dirty[relative].map { Snapshot(existed: $0.exists, content: nil) }
                ?? committed(relative, at: command.head, in: root)
            try database.keep(earlier, sessionID: sessionID, path: path)
            try database.addTouch(
                sessionID: sessionID, path: path, tool: "Bash", turnID: command.turnID, time: time)
            command.credited.insert(relative)
        }
        if running[sessionID] != nil { running[sessionID] = command }
    }

    /// A file that was unmodified before a command was as in `commit`; if it is not
    /// there either, it did not exist. When git cannot say, assume it did.
    private func committed(_ path: String, at commit: String, in root: String) -> Snapshot {
        guard let result = try? git.run(
            ["cat-file", "blob", "\(commit):\(path)"], in: root, timeout: timeLeft)
        else { return Snapshot(existed: true, content: nil) }
        guard result.status == 0 else { return Snapshot(existed: false, content: nil) }
        let small = result.output.count <= Self.sizeLimit
        return Snapshot(existed: true, content: small ? result.output : nil)
    }

    static func read(_ path: String) -> Snapshot {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: path) else {
            return Snapshot(existed: false, content: nil)
        }
        let size = attributes[.size] as? Int ?? 0
        let content = size <= sizeLimit ? FileManager.default.contents(atPath: path) : nil
        return Snapshot(existed: true, content: content)
    }

    /// The path with symlinks in its folder resolved, as git reports it.
    static func canonical(_ path: String) -> String {
        var folder = URL(filePath: path)
        var rest: [String] = []
        // Walk up to the nearest folder that exists.
        while folder.path != "/" {
            rest.insert(folder.lastPathComponent, at: 0)
            folder.deleteLastPathComponent()
            if let real = realpath(folder.path, nil) {
                defer { free(real) }
                return ([String(cString: real)] + rest).joined(separator: "/")
                    .replacingOccurrences(of: "//", with: "/")
            }
        }
        return path
    }
}
