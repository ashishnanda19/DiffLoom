import Foundation
import Testing

@testable import DiffloomCore

private func event(
    _ kind: NormalizedEvent.Kind, at seconds: TimeInterval = 10, prompt: String? = nil
) -> NormalizedEvent {
    NormalizedEvent(
        agent: .claude, sessionID: "s", event: kind,
        time: Date(timeIntervalSince1970: seconds), cwd: "/Users/dev/shop", prompt: prompt)
}

private func session(_ state: SessionState) -> Session {
    Session(
        id: "s", agent: .claude, cwd: "/Users/dev/shop", startedAt: .init(timeIntervalSince1970: 0),
        state: state, lastEventAt: .init(timeIntervalSince1970: 5))
}

@Suite("Session tracker")
struct SessionTrackerTests {
    @Test("every state and every event", arguments: [
        (SessionState.done, NormalizedEvent.Kind.sessionStart, SessionState.done),
        (.done, .prompt, .working),
        (.done, .preToolUse, .working),
        (.done, .postToolUse, .working),
        (.done, .needsInput, .needsYou),
        (.done, .stop, .done),
        (.done, .sessionEnd, .ended),
        (.working, .sessionStart, .working),
        (.working, .prompt, .working),
        (.working, .preToolUse, .working),
        (.working, .postToolUse, .working),
        (.working, .needsInput, .needsYou),
        (.working, .stop, .done),
        (.working, .sessionEnd, .ended),
        (.needsYou, .sessionStart, .needsYou),
        (.needsYou, .prompt, .working),
        (.needsYou, .preToolUse, .working),
        (.needsYou, .postToolUse, .working),
        (.needsYou, .needsInput, .needsYou),
        (.needsYou, .stop, .done),
        (.needsYou, .sessionEnd, .ended),
        (.stale, .sessionStart, .done),
        (.stale, .prompt, .working),
        (.stale, .preToolUse, .working),
        (.stale, .postToolUse, .working),
        (.stale, .needsInput, .needsYou),
        (.stale, .stop, .done),
        (.stale, .sessionEnd, .ended),
        (.ended, .sessionStart, .done),
        (.ended, .prompt, .working),
        (.ended, .preToolUse, .ended),
        (.ended, .postToolUse, .ended),
        (.ended, .needsInput, .ended),
        (.ended, .stop, .ended),
        (.ended, .sessionEnd, .ended),
    ])
    func transition(from: SessionState, kind: NormalizedEvent.Kind, to: SessionState) {
        let next = SessionTracker.reduce(
            session(from), event(kind), now: .init(timeIntervalSince1970: 10))
        #expect(next.state == to)
    }

    @Test("a new session remembers where and when it began, and its first prompt")
    func fresh() {
        let started = SessionTracker.reduce(nil, event(.sessionStart, at: 1), now: .init(timeIntervalSince1970: 1))
        #expect(started.state == .done)
        #expect(started.folderName == "shop")
        #expect(started.startedAt == Date(timeIntervalSince1970: 1))
        let first = SessionTracker.reduce(started, event(.prompt, at: 2, prompt: "one"), now: .init(timeIntervalSince1970: 2))
        let second = SessionTracker.reduce(first, event(.prompt, at: 3, prompt: "two"), now: .init(timeIntervalSince1970: 3))
        #expect(second.firstPrompt == "one")
        let ended = SessionTracker.reduce(second, event(.sessionEnd, at: 4), now: .init(timeIntervalSince1970: 4))
        #expect(ended.endedAt == Date(timeIntervalSince1970: 4))
        let resumed = SessionTracker.reduce(ended, event(.sessionStart, at: 5), now: .init(timeIntervalSince1970: 5))
        #expect(resumed.endedAt == nil)
    }

    @Test("stale after 15 quiet minutes, unless ended", arguments: [
        (SessionState.working, 899.0, SessionState.working),
        (.working, 900, .stale),
        (.needsYou, 900, .stale),
        (.done, 900, .stale),
        (.ended, 90_000, .ended),
    ])
    func stale(state: SessionState, quiet: Double, expected: SessionState) {
        let now = Date(timeIntervalSince1970: 5 + quiet)
        #expect(SessionTracker.refresh(session(state), now: now).state == expected)
    }

    @Test("a late event does not undo a newer one")
    func late() {
        let next = SessionTracker.reduce(
            session(.done), event(.preToolUse, at: 1), now: .init(timeIntervalSince1970: 6))
        #expect(next.state == .done)
        #expect(next.lastEventAt == Date(timeIntervalSince1970: 5))
    }

    @Test("an old event replayed today is already stale")
    func replayed() {
        let next = SessionTracker.reduce(nil, event(.prompt, at: 0), now: .init(timeIntervalSince1970: 3_600))
        #expect(next.state == .stale)
    }
}

@Suite("Session database")
struct SessionDatabaseTests {
    /// The captured fixtures in the order a session sends them, a second apart.
    private let story = [
        "session_start", "user_prompt_submit", "pre_tool_use_edit", "post_tool_use_edit",
        "pre_tool_use_write", "permission_request_write", "notification_permission",
    ]

    private func play(_ names: [String], into database: SessionDatabase) throws {
        for (index, name) in names.enumerated() {
            let raw = try fixture(name)
            let timed = RawEvent(
                receivedAt: at.addingTimeInterval(Double(index)), agent: .claude, payload: raw.payload)
            // Fixtures come from several sessions: give them one id here.
            let normalized = try #require(Normalizer.claude(timed))
            let data = try JSONEncoder().encode(normalized)
            var object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
            object["session_id"] = "one"
            let event = try JSONDecoder().decode(
                NormalizedEvent.self, from: try JSONSerialization.data(withJSONObject: object))
            try database.record(event, now: event.time)
        }
    }

    @Test("stores status and only finished edits")
    func stores() throws {
        let database = try SessionDatabase(path: nil)
        try play(story, into: database)

        let sessions = try database.sessions(now: at.addingTimeInterval(10))
        #expect(sessions.map(\.state) == [.needsYou])
        #expect(sessions.first?.firstPrompt?.hasPrefix("Add a one-line") == true)
        let touches = try database.touches(sessionID: "one")
        #expect(touches.map(\.tool) == ["Edit"])
        #expect(touches.first?.ranges == [.init(start: 1, count: 4)])
        #expect(touches.first?.path.hasSuffix("checkout.js") == true)
    }

    @Test("rebuilds the same status after reopening, in a private file")
    func rebuilds() throws {
        let path = try temporaryFolder().appending(path: "d.sqlite").path
        let first = try SessionDatabase(path: path)
        try play(story + ["post_tool_use_write", "stop", "session_end"], into: first)
        let before = try first.sessions(now: at.addingTimeInterval(20))

        let second = try SessionDatabase(path: path)
        try second.rebuild(now: at.addingTimeInterval(20))

        #expect(try second.sessions(now: at.addingTimeInterval(20)) == before)
        #expect(before.map(\.state) == [.ended])
        #expect(try second.touches(sessionID: "one").count == 2)
        let mode = try FileManager.default.attributesOfItem(atPath: path)[.posixPermissions]
        #expect(mode as? Int == 0o600)
    }

    @Test("takes raw events, and says when one changes nothing", arguments: [
        ("stop", true), ("notification_idle", false),
    ])
    func ingests(name: String, recorded: Bool) throws {
        let database = try SessionDatabase(path: nil)
        #expect(try database.ingest(try fixture(name), now: at) == recorded)
        #expect(try database.sessions(now: at).count == (recorded ? 1 : 0))
    }

    @Test("a file it cannot open is a typed error")
    func cannotOpen() {
        #expect(throws: DatabaseFailure.self) { try SessionDatabase(path: "/nonexistent/x.sqlite") }
    }
}
