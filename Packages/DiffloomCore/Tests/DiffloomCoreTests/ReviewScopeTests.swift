import Foundation
import Testing

@testable import DiffloomCore

private func session(_ id: String, _ state: SessionState, last seconds: TimeInterval) -> Session {
    var session = reviewSession(id, at: seconds)
    session.state = state
    return session
}

@Suite("Review scope")
struct ReviewScopeTests {
    private let now = Date(timeIntervalSince1970: 1_000_000)
    private func ids(_ sessions: [Session], cleared: TimeInterval? = nil) -> [String] {
        ReviewScope.sessions(
            sessions, clearedAt: cleared.map(Date.init(timeIntervalSince1970:)), now: now
        ).map(\.id)
    }

    @Test("the last 24 hours, measured from the last event")
    func window() {
        let day = ReviewScope.window
        let all = [
            session("fresh", .done, last: 1_000_000 - 60),
            session("edge", .done, last: 1_000_000 - day),
            session("old", .done, last: 1_000_000 - day - 1),
        ]
        #expect(ids(all) == ["fresh", "edge"])
    }

    @Test("Clear hides finished sessions only", arguments: [
        (SessionState.done, false), (.ended, false), (.stale, false),
        (.working, true), (.needsYou, true),
    ])
    func clear(state: SessionState, stays: Bool) {
        let all = [session("s", state, last: 999_900)]
        #expect(ids(all, cleared: 999_950) == (stays ? ["s"] : []))
    }

    @Test("a cleared session returns with a later event")
    func returns() {
        let all = [session("s", .done, last: 999_960)]
        #expect(ids(all, cleared: 999_950) == ["s"])
    }

    @Test("a quiet session counts as stale, so Clear hides it")
    func stale() {
        // Working 20 minutes ago and never heard from since.
        let all = [session("s", .working, last: 1_000_000 - 20 * 60)]
        #expect(ids(all, cleared: 999_999) == [])
        #expect(ids(all) == ["s"])
    }

    @Test("the order is kept")
    func order() {
        let all = [session("b", .done, last: 999_000), session("a", .done, last: 999_500)]
        #expect(ids(all) == ["b", "a"])
    }

    @Test("Clear is remembered by the database")
    func remembered() throws {
        let folder = try temporaryFolder().appending(path: "a.sqlite").path
        let database = try SessionDatabase(path: folder)
        #expect(try database.clearedAt() == nil)
        try database.clear(at: Date(timeIntervalSince1970: 5))
        try database.clear(at: Date(timeIntervalSince1970: 9))
        #expect(try SessionDatabase(path: folder).clearedAt() == Date(timeIntervalSince1970: 9))
    }
}
