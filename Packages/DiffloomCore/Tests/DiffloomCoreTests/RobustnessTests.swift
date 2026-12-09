import Foundation
import Testing

@testable import DiffloomCore

private func session(_ id: String, _ state: SessionState, agent: Agent = .claude) -> Session {
    var session = reviewSession(id)
    session.state = state
    return Session(
        id: id, agent: agent, cwd: "/shop", startedAt: .init(timeIntervalSince1970: 0),
        state: state, lastEventAt: .init(timeIntervalSince1970: 0))
}

private func board(
    _ sessions: [Session], files: [ReviewFile] = [reviewFile("a.txt", "x\n")]
) -> ReviewBoard {
    ReviewBoard.make(projects: ["/shop/.git": files], sessions: sessions, commands: [])
}

@Suite("Notification planner")
struct NotificationPlannerTests {
    @Test("the first board only seeds: old work never fires")
    func seeds() {
        let result = NotificationPlanner.next(previous: nil, board: board([session("a", .done)]), quiet: false)
        #expect(result.notices.isEmpty)
        #expect(!result.snapshot.readyPaths.isEmpty)
    }

    @Test("a group that becomes ready fires once")
    func ready() throws {
        let working = NotificationPlanner.next(previous: nil, board: board([session("a", .working)]), quiet: false)
        let done = NotificationPlanner.next(
            previous: working.snapshot, board: board([session("a", .done)]), quiet: false)
        let notice = try #require(done.notices.first)
        #expect(done.notices.count == 1)
        #expect(notice.title == "Ready for review: Other changes")
        #expect(notice.body == "shop · 1 session · no flags")
        #expect(notice.id.hasPrefix("group:"))

        let again = NotificationPlanner.next(
            previous: done.snapshot, board: board([session("a", .done)]), quiet: false)
        #expect(again.notices.isEmpty)
    }

    @Test("a group that works again and finishes again fires again")
    func repeats() {
        var snapshot = NotificationPlanner.next(previous: nil, board: board([session("a", .done)]), quiet: false).snapshot
        snapshot = NotificationPlanner.next(previous: snapshot, board: board([session("a", .working)]), quiet: false).snapshot
        let result = NotificationPlanner.next(previous: snapshot, board: board([session("a", .done)]), quiet: false)
        #expect(result.notices.count == 1)
    }

    @Test("a file joining a ready group does not announce it twice")
    func joins() {
        let first = NotificationPlanner.next(previous: nil, board: board([session("a", .done)]), quiet: false).snapshot
        let more = board(
            [session("a", .done)],
            files: [reviewFile("a.txt", "x\n"), reviewFile("0-first.txt", "y\n")])
        #expect(NotificationPlanner.next(previous: first, board: more, quiet: false).notices.isEmpty)
    }

    @Test("a session that needs you fires once per time it asks, naming the agent")
    func needs() throws {
        let start = NotificationPlanner.next(previous: nil, board: board([session("a", .working, agent: .codex)]), quiet: false).snapshot
        let asking = NotificationPlanner.next(
            previous: start, board: board([session("a", .needsYou, agent: .codex)]), quiet: false)
        let notice = try #require(asking.notices.first { $0.id == "session:a" })
        #expect(notice.title == "Codex needs you")
        #expect(notice.body == "It is waiting for an answer in shop.")
        let still = NotificationPlanner.next(
            previous: asking.snapshot, board: board([session("a", .needsYou, agent: .codex)]), quiet: false)
        #expect(still.notices.isEmpty)
        let back = NotificationPlanner.next(previous: still.snapshot, board: board([session("a", .working)]), quiet: false)
        let ask = NotificationPlanner.next(previous: back.snapshot, board: board([session("a", .needsYou)]), quiet: false)
        #expect(ask.notices.contains { $0.id == "session:a" })
    }

    @Test("Do Not Disturb drops notices and turning it off replays nothing")
    func quiet() {
        let start = NotificationPlanner.next(previous: nil, board: board([session("a", .working)]), quiet: false).snapshot
        let muted = NotificationPlanner.next(previous: start, board: board([session("a", .done)]), quiet: true)
        #expect(muted.notices.isEmpty)
        let after = NotificationPlanner.next(previous: muted.snapshot, board: board([session("a", .done)]), quiet: false)
        #expect(after.notices.isEmpty)
    }

    @Test("an approved group never notifies")
    func approved() {
        let start = NotificationPlanner.next(previous: nil, board: .empty, quiet: false).snapshot
        let file = reviewFile("a.txt", "x\n")
        let approved = ReviewBoard.make(
            projects: ["/shop/.git": [file]], sessions: [session("a", .done)], commands: [],
            reviews: [file.path: ReviewRecord(path: file.path, state: .approved, hash: DiffHash.of(file))])
        #expect(NotificationPlanner.next(previous: start, board: approved, quiet: false).notices.isEmpty)
    }
}

@Suite("Backoff")
struct BackoffTests {
    let t0 = Date(timeIntervalSince1970: 1000)

    @Test("1, 2, 4, 8, 16, 30, 30")
    func grows() {
        var backoff = Backoff()
        let delays = (0..<7).map { _ in backoff.delayAfterFailure(at: t0) }
        #expect(delays == [1, 2, 4, 8, 16, 30, 30])
    }

    @Test("a listener that stayed up a minute starts over; a shorter one does not")
    func resets() {
        var backoff = Backoff()
        _ = (0..<4).map { _ in backoff.delayAfterFailure(at: t0) }
        backoff.becameReady(at: t0)
        #expect(backoff.delayAfterFailure(at: t0.addingTimeInterval(59)) == 16)
        backoff.becameReady(at: t0)
        #expect(backoff.delayAfterFailure(at: t0.addingTimeInterval(60)) == 1)
    }
}

@Suite("Retention")
struct RetentionTests {
    let now = Date(timeIntervalSince1970: 100 * 86_400)

    private func event(_ id: String, daysAgo: Double, kind: NormalizedEvent.Kind = .stop) -> NormalizedEvent {
        NormalizedEvent(
            agent: .claude, sessionID: id, event: kind,
            time: now.addingTimeInterval(-daysAgo * 86_400), cwd: "/shop")
    }

    @Test("sessions silent for 30 days go, with everything of theirs; the rest stay")
    func prunes() throws {
        let database = try SessionDatabase(path: nil)
        try database.record(event("old", daysAgo: 31, kind: .prompt), now: now)
        try database.record(event("old", daysAgo: 31), now: now)
        try database.record(event("recent", daysAgo: 29, kind: .prompt), now: now)
        try database.record(event("working", daysAgo: 1, kind: .prompt), now: now)

        let pruned = try database.prune(now: now)

        #expect(pruned.sessions == 1 && pruned.events == 2)
        #expect(Set(try database.sessions(now: now).map(\.id)) == ["recent", "working"])
        // A rebuild from what is left still agrees.
        try database.rebuild(now: now)
        #expect(Set(try database.sessions(now: now).map(\.id)) == ["recent", "working"])
        #expect(try database.prune(now: now) == Pruned())
    }

    @Test("the raw log keeps 30 days, drops older and unreadable lines, keeps the rest byte for byte")
    func log() throws {
        let folder = try temporaryFolder()
        let log = RawLog(url: folder.appending(path: "events-raw.jsonl"))
        let payload = Data(#"{"hook_event_name":"Stop","session_id":"s"}"#.utf8)
        let old = RawEvent(receivedAt: now.addingTimeInterval(-40 * 86_400), agent: .claude, payload: payload)
        let fresh = RawEvent(receivedAt: now.addingTimeInterval(-1 * 86_400), agent: .codex, payload: payload)
        try log.append(old)
        try log.append(fresh)
        try FileHandle(forWritingTo: log.url).seekToEndAndWrite("not an event\n")

        #expect(try log.prune(now: now, chunk: 16) == 2)

        #expect(try Data(contentsOf: log.url) == fresh.logLine)
        let mode = try FileManager.default.attributesOfItem(atPath: log.url.path)[.posixPermissions] as? Int
        #expect(mode == 0o600)
        // And appending afterwards still works.
        try log.append(old)
        #expect(log.recent(10).count == 2)
    }

    @Test("pruning a log that does not exist is nothing")
    func noLog() throws {
        let log = RawLog(url: try temporaryFolder().appending(path: "missing"))
        #expect(try log.prune(now: now) == 0)
    }
}

extension FileHandle {
    fileprivate func seekToEndAndWrite(_ text: String) throws {
        defer { try? close() }
        try seekToEnd()
        try write(contentsOf: Data(text.utf8))
    }
}

@Suite("Database recovery")
struct RecoveryTests {
    @Test("a good file opens as it is")
    func fine() throws {
        let path = try temporaryFolder().appending(path: "d.sqlite").path
        _ = try SessionDatabase(path: path)
        #expect(try SessionDatabase.openOrRecover(path: path, now: .now).setAside == nil)
    }

    @Test("an unreadable file is kept under a new name and a fresh database starts")
    func broken() throws {
        let folder = try temporaryFolder()
        let path = folder.appending(path: "d.sqlite").path
        try Data("this is not a database, but it is long enough to be mistaken for one".utf8)
            .write(to: URL(filePath: path))
        let now = Date(timeIntervalSince1970: 1_800_000_000)

        let opened = try SessionDatabase.openOrRecover(path: path, now: now)

        let aside = try #require(opened.setAside)
        #expect(aside.lastPathComponent == "d.sqlite.broken-1800000000")
        #expect(try String(contentsOf: aside, encoding: .utf8).hasPrefix("this is not a database"))
        #expect(try opened.database.sessions(now: now).isEmpty)
    }

    @Test("a missing file is simply created")
    func missing() throws {
        let path = try temporaryFolder().appending(path: "new.sqlite").path
        let opened = try SessionDatabase.openOrRecover(path: path, now: .now)
        #expect(opened.setAside == nil)
        #expect(FileManager.default.fileExists(atPath: path))
    }
}
