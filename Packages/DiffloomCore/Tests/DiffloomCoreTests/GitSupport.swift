import Foundation

@testable import DiffloomCore

/// A real repository in a throwaway folder.
struct TempRepo {
    let folder: URL

    init(commit files: [String: String] = [:]) throws {
        folder = try temporaryFolder()
        try git("init", "-q", "-b", "main")
        if !files.isEmpty {
            for (name, text) in files { try write(name, text) }
            try commit()
        }
    }

    /// The folder as git names it, with symlinks resolved.
    var root: String { RepoLocator(git: GitRunner()).locate(folder.path)?.root ?? folder.path }

    func path(_ name: String) -> String { folder.appending(path: name).path }

    func write(_ name: String, _ text: String) throws {
        try Data(text.utf8).write(to: folder.appending(path: name))
    }

    func commit() throws {
        try git("add", "-A")
        try git(
            "-c", "user.name=t", "-c", "user.email=t@example.com", "-c", "commit.gpgsign=false",
            "commit", "-qm", "c")
    }

    @discardableResult
    func git(_ arguments: String...) throws -> String {
        try GitRunner().run(arguments, in: folder.path, timeout: 10).text
    }
}

/// Plays one session's hooks into a recorder, using the real captured payloads with
/// only their values changed.
final class Player {
    let database: SessionDatabase
    let recorder: ChangeRecorder
    private var seconds: TimeInterval = 100

    init() throws {
        database = try SessionDatabase(path: nil)
        recorder = ChangeRecorder(database: database)
    }

    func send(
        _ name: String, session: String = "s", cwd: String, file: String? = nil,
        original: String?? = nil, live: Bool = true, input values: [String: Any] = [:],
        patch: [[String: Any]]? = nil, prompt: String? = nil, withoutGit: Bool = false
    ) throws {
        let data = try Data(contentsOf: FixtureTests.folder.appending(path: "\(name).json"))
        var payload = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
        payload["session_id"] = session
        payload["cwd"] = cwd
        if let file, var input = payload["tool_input"] as? [String: Any] {
            input["file_path"] = file
            input.merge(values) { _, new in new }
            payload["tool_input"] = input
        }
        if let patch, var response = payload["tool_response"] as? [String: Any] {
            response["structuredPatch"] = patch
            payload["tool_response"] = response
        }
        if let prompt { payload["prompt"] = prompt }
        if let original, var response = payload["tool_response"] as? [String: Any] {
            response["originalFile"] = original ?? NSNull()
            payload["tool_response"] = response
        }
        seconds += 1
        let raw = RawEvent(
            receivedAt: Date(timeIntervalSince1970: seconds), agent: .claude,
            payload: try JSONSerialization.data(withJSONObject: payload))
        // `withoutGit` stores the event as if git could not be asked.
        if withoutGit {
            try database.ingest(raw, now: raw.receivedAt)
        } else {
            try recorder.ingest(raw, live: live, now: raw.receivedAt)
        }
    }

    /// An edit tool changing a file: the hook before, the change, the hook after.
    func edit(_ repo: TempRepo, _ name: String, to text: String, session: String = "s") throws {
        let before = try? String(contentsOfFile: repo.path(name), encoding: .utf8)
        try send("pre_tool_use_edit", session: session, cwd: repo.folder.path, file: repo.path(name))
        try repo.write(name, text)
        try send(
            "post_tool_use_edit", session: session, cwd: repo.folder.path, file: repo.path(name),
            original: .some(before))
    }

    func session(_ id: String = "s") throws -> Session {
        guard let session = try database.session(id: id) else { throw CocoaError(.fileNoSuchFile) }
        return session
    }

    func changes(_ id: String = "s") throws -> [ChangedFile] {
        try DiffService(database: database).changedFiles(session(id))
    }
}

/// The added and removed lines, as "+text" and "-text".
func marks(_ file: ChangedFile?) -> [String] {
    (file?.diff.hunks ?? []).flatMap(\.lines).compactMap { line in
        switch line.kind {
        case .added: "+" + line.text
        case .removed: "-" + line.text
        case .context: nil
        }
    }
}
