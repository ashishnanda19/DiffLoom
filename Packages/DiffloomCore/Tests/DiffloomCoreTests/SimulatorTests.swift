import DiffloomSim
import Foundation
import Testing

@testable import DiffloomCore

let scenarios = repositoryRoot.appending(path: "tools/sim/scenarios")

/// The small shop, or the production-sized acme store.
private func sandbox(_ name: String = "shop") throws -> URL {
    let folder = try temporaryFolder().appending(path: "sandbox-\(name)")
    let script = name == "shop" ? "tools/sim/make-sandbox.sh" : "tools/sim/make-prod-sandbox.sh"
    _ = try runScript(script, [folder.path], home: try temporaryFolder())
    return folder
}

/// Plays a scenario into a recorder, the way the app takes events from the shim.
func play(_ name: String) throws -> (SessionDatabase, [String: String]) {
    let scenario = try Scenario.load(scenarios.appending(path: "\(name).json"))
    let folder = try sandbox(scenario.sandboxName)
    let player = SimPlayer(scenario: scenario, sandbox: folder, fixtures: FixtureTests.folder, run: "t")
    let database = try SessionDatabase(path: nil)
    let recorder = ChangeRecorder(database: database)
    var seconds: TimeInterval = 100
    try player.play(send: { agent, payload in
        seconds += 1
        let raw = RawEvent(
            receivedAt: Date(timeIntervalSince1970: seconds), agent: agent, payload: payload)
        try recorder.ingest(raw, live: true, now: raw.receivedAt)
    })
    let names = Dictionary(uniqueKeysWithValues: scenario.sessions.map { (player.sessionID($0), $0) })
    return (database, names)
}

@Suite("Scenarios")
struct SimulatorTests {
    @Test("each matches its expected file", arguments: [
        "coupon", "overlap", "risky", "single", "stuck", "mixed", "prod", "showcase",
    ])
    func golden(name: String) throws {
        let (database, names) = try play(name)
        let outcome = try Outcome.of(database, names: names, now: Date(timeIntervalSince1970: 200))
        let expected = try Outcome.load(scenarios.appending(path: "\(name).expected.json"))
        #expect(outcome.differences(from: expected) == [])
    }

    @Test("a stuck session goes stale and its group turns green")
    func stale() throws {
        let (database, names) = try play("stuck")
        let later = Date(timeIntervalSince1970: 200 + SessionTracker.staleAfter)
        let outcome = try Outcome.of(database, names: names, now: later)
        #expect(outcome.sessions == ["A": "stale"])
        #expect(outcome.groups.map(\.status) == ["green"])
    }

    @Test("differences are reported")
    func differences() throws {
        let expected = try Outcome.load(scenarios.appending(path: "single.expected.json"))
        var other = expected
        #expect(other.differences(from: expected).isEmpty)
        other.groups[0].status = "red"
        other.groups[0].reasons = []
        other.sessions["A"] = "working"
        #expect(other.differences(from: expected).count == 3)
    }

    @Test("a copy of the database holds what the original did")
    func copy() throws {
        let folder = try temporaryFolder()
        let original = folder.appending(path: "a.sqlite").path
        let database = try SessionDatabase(path: original)
        try database.record(
            NormalizedEvent(
                agent: .claude, sessionID: "s", event: .prompt,
                time: Date(timeIntervalSince1970: 1), cwd: "/x"),
            now: Date(timeIntervalSince1970: 1))
        let copy = folder.appending(path: "b.sqlite").path
        try SessionDatabase.copy(from: original, to: copy)
        let sessions = try SessionDatabase(path: copy).sessions(now: Date(timeIntervalSince1970: 2))
        #expect(sessions.map(\.id) == ["s"])
        let mode = try FileManager.default.attributesOfItem(atPath: copy)[.posixPermissions]
        #expect(mode as? Int == 0o600)
    }

    @Test("a scenario cannot leave the sandbox", arguments: [
        "../a.js", "/etc/hosts", ".git/config", "a/../../b",
    ])
    func paths(path: String) {
        #expect(throws: SimError.badPath(path)) {
            try Scenario.url(path, in: URL(filePath: "/tmp/shop"))
        }
    }
}

@Suite("Sandbox reset")
struct SandboxTests {
    @Test("keeps a copy of what it discards")
    func reset() throws {
        let folder = try sandbox()
        try Data("mine\n".utf8).write(to: folder.appending(path: "mine.txt"))
        try Data("changed\n".utf8).write(to: folder.appending(path: "coupon.js"))
        let box = Sandbox(folder: folder)
        #expect(try box.pending().count == 2)
        let backups = try temporaryFolder()
        let backup = try #require(try box.reset(backups: backups, now: Date(timeIntervalSince1970: 0)))
        #expect(try box.pending().isEmpty)
        #expect(!FileManager.default.fileExists(atPath: folder.appending(path: "mine.txt").path))
        let kept = try String(contentsOf: backup.appending(path: "mine.txt"), encoding: .utf8)
        #expect(kept == "mine\n")
        // Nothing to lose, no copy.
        #expect(try box.reset(backups: backups, now: Date(timeIntervalSince1970: 1)) == nil)
    }

    @Test("the acme sandbox is a production-sized repository that resets to its first commit")
    func acme() throws {
        let folder = try sandbox("acme")
        let files = try FileManager.default.subpathsOfDirectory(atPath: folder.path)
            .filter { !$0.hasPrefix(".git/") && $0 != ".git" }
        #expect(files.count >= 30)
        try Data("changed\n".utf8).write(to: folder.appending(path: "src/services/pricing.js"))
        let box = Sandbox(folder: folder, firstCommit: "Initial acme")
        #expect(try box.pending().count == 1)
        _ = try box.reset(backups: try temporaryFolder(), now: Date(timeIntervalSince1970: 0))
        #expect(try box.pending().isEmpty)
        // The shop's name does not fit this repository.
        #expect(throws: SimError.self) { try Sandbox(folder: folder).check() }
    }

    @Test("refuses a folder inside another repository")
    func inside() throws {
        let repo = try TempRepo(commit: ["a.js": "a\n"])
        let folder = repo.folder.appending(path: "sandbox-shop")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try repo.write("a.js", "uncommitted\n")
        #expect(throws: SimError.self) {
            try Sandbox(folder: folder).reset(backups: try temporaryFolder(), now: Date())
        }
        #expect(try String(contentsOfFile: repo.path("a.js"), encoding: .utf8) == "uncommitted\n")
    }

    @Test("refuses a repository that is not the sandbox")
    func other() throws {
        let repo = try TempRepo(commit: ["a.js": "a\n"])
        try repo.write("a.js", "uncommitted\n")
        #expect(throws: SimError.notSandbox("its first commit is not \"Initial shop\"")) {
            try Sandbox(folder: repo.folder).reset(backups: try temporaryFolder(), now: Date())
        }
        #expect(try String(contentsOfFile: repo.path("a.js"), encoding: .utf8) == "uncommitted\n")
    }
}
