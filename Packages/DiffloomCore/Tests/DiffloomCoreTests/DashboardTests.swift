import Foundation
import Testing

@testable import DiffloomCore

private func session(_ id: String, _ state: SessionState, at seconds: TimeInterval = 0) -> Session {
    var session = reviewSession(id, at: seconds)
    session.state = state
    return session
}

private func chip(_ session: Session, flags: [Flag] = []) -> SessionChip {
    SessionChip(session: session, flags: flags)
}

private let pushFlag = Flag(ruleID: "R4", severity: .critical, message: "ran git push", sessionID: "a")

@Suite("Session board")
struct SessionBoardTests {
    @Test("each state lands in its column", arguments: [
        (SessionState.working, BoardColumn.working),
        (.needsYou, .needsYou),
        (.done, .done),
        (.ended, .done),
        (.stale, .done),
    ])
    func column(state: SessionState, column: BoardColumn) {
        #expect(BoardColumn(state) == column)
    }

    @Test("three columns in order, even when empty")
    func empty() {
        let lanes = SessionBoard.lanes(.empty, now: Date(timeIntervalSince1970: 0))
        #expect(lanes.map(\.column) == [.working, .needsYou, .done])
        #expect(lanes.allSatisfy { $0.items.isEmpty })
    }

    @Test("needs you shows the longest wait first; the others the latest first")
    func order() {
        let board = ReviewBoard(
            cards: [],
            chips: [
                chip(session("w1", .working, at: 10)), chip(session("w2", .working, at: 20)),
                chip(session("n1", .needsYou, at: 10)), chip(session("n2", .needsYou, at: 20)),
                chip(session("d1", .done, at: 10)), chip(session("d2", .ended, at: 20)),
            ])
        let lanes = SessionBoard.lanes(board, now: Date(timeIntervalSince1970: 30))
        #expect(lanes.map { $0.items.map(\.id) } == [["w2", "w1"], ["n1", "n2"], ["d2", "d1"]])
    }

    @Test("a quiet working session turns stale and moves to done")
    func stale() {
        let board = ReviewBoard(cards: [], chips: [chip(session("a", .working, at: 0))])
        let lanes = SessionBoard.lanes(board, now: Date(timeIntervalSince1970: 16 * 60))
        #expect(lanes[2].items.first?.session.state == .stale)
        #expect(lanes[0].items.isEmpty)
    }

    @Test("files, flags and the group come from the review")
    func counts() {
        let built = ReviewBoard.make(
            projects: ["/shop/.git": [
                reviewFile("a.txt", "x\n", edits: [touch("a")]),
                reviewFile("b.txt", "y\n", edits: [touch("a"), touch("b")]),
            ]],
            sessions: [session("a", .done), session("b", .done)], commands: [])
        let board = ReviewBoard(
            cards: built.cards, chips: built.chips.map { $0.id == "a" ? chip($0.session, flags: [pushFlag]) : $0 })
        let items = SessionBoard.lanes(board, now: Date(timeIntervalSince1970: 0))[2].items
        let a = items.first { $0.id == "a" }
        let b = items.first { $0.id == "b" }
        #expect(a?.files == 2)
        #expect(b?.files == 1)
        #expect(a?.flags == 1)
        #expect(a?.groupID == built.cards.first?.id)
    }
}

@Suite("Overview summary")
struct OverviewSummaryTests {
    private let now = Date(timeIntervalSince1970: 60)

    @Test("the counts line", arguments: [
        ([SessionState](), "Nothing is waiting for you"),
        ([.working], "1 working"),
        ([.needsYou], "1 session needs you"),
        ([.needsYou, .needsYou, .working, .working], "2 sessions need you · 2 working"),
    ])
    func line(states: [SessionState], expected: String) {
        let chips = states.enumerated().map { chip(session("s\($0.offset)", $0.element, at: 30)) }
        let summary = OverviewSummary.make(
            board: ReviewBoard(cards: [], chips: chips), agents: 1, listening: true, now: now)
        #expect(summary.line == expected)
    }

    @Test("ready groups lead the line")
    func ready() {
        let board = ReviewBoard.make(
            projects: ["/shop/.git": [reviewFile("a.txt", "x\n")]], sessions: [session("a", .done)],
            commands: [])
        let summary = OverviewSummary.make(board: board, agents: 1, listening: true, now: now)
        #expect(summary.line == "1 group ready")
        #expect(summary.status == .ready(1))
        #expect(summary.title == "A group is ready for review.")
    }

    @Test("the most urgent status wins", arguments: [
        (false, 1, SessionState.needsYou, OverviewSummary.Status.notListening),
        (true, 0, .needsYou, .needsYou(1)),
        (true, 1, .needsYou, .needsYou(1)),
        (true, 1, .working, .allSet),
    ])
    func status(listening: Bool, agents: Int, state: SessionState, expected: OverviewSummary.Status) {
        let board = ReviewBoard(cards: [], chips: [chip(session("a", state, at: 30))])
        let summary = OverviewSummary.make(board: board, agents: agents, listening: listening, now: now)
        #expect(summary.status == expected)
        #expect(!summary.title.isEmpty && !summary.detail.isEmpty)
    }

    @Test("no hooks found, but sessions arrive: not 'connect an agent'")
    func heard() {
        let none = OverviewSummary.make(board: .empty, agents: 0, listening: true, now: now)
        #expect(none.status == .noAgents)
        let board = ReviewBoard(cards: [], chips: [chip(session("a", .working, at: 30))])
        #expect(OverviewSummary.make(board: board, agents: 0, listening: true, now: now).status == .allSet)
    }

    @Test("the greeting follows the hour", arguments: [
        (4, DayPart.evening), (5, .morning), (11, .morning), (12, .afternoon), (16, .afternoon),
        (17, .evening), (23, .evening),
    ])
    func greeting(hour: Int, part: DayPart) throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let date = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: hour)))
        #expect(DayPart.of(date, calendar: calendar) == part)
        #expect(part.greeting.hasPrefix("Good "))
    }
}

@Suite("Command index")
struct CommandIndexTests {
    private let items = [
        CommandItem(id: "overview", kind: .page, title: "Overview"),
        CommandItem(id: "settings", kind: .page, title: "Settings", keywords: ["preferences"]),
        CommandItem(id: "g1", kind: .group, title: "Coupon feature", subtitle: "shop · 3 sessions"),
        CommandItem(id: "g2", kind: .group, title: "Add a coupon box"),
        CommandItem(id: "dnd", kind: .action, title: "Turn on Do Not Disturb"),
    ]

    @Test("matches, best first", arguments: [
        ("", ["overview", "settings", "g1", "g2", "dnd"]),
        ("cou", ["g1", "g2"]),
        ("COUPON", ["g1", "g2"]),
        ("box", ["g2"]),
        ("prefer", ["settings"]),
        ("shop", ["g1"]),
        ("disturb on", ["dnd"]),
        ("upon", ["g1", "g2"]),
        ("zzz", []),
    ])
    func search(query: String, expected: [String]) {
        #expect(CommandIndex.search(query, in: items).map(\.id) == expected)
    }

    @Test("accents and the limit")
    func folding() {
        let cafe = [CommandItem(id: "c", kind: .group, title: "Café menu")]
        #expect(CommandIndex.search("cafe", in: cafe).map(\.id) == ["c"])
        #expect(CommandIndex.search("", in: items, limit: 2).count == 2)
    }
}

@Suite("Rule catalog")
struct RuleCatalogTests {
    @Test("R1 to R10 in order, with severities")
    func rows() {
        let rows = RuleCatalog.rows(config: RiskConfig(), board: .empty)
        #expect(rows.map(\.id) == (1...10).map { "R\($0)" })
        #expect(rows.allSatisfy { $0.enabled })
        #expect(rows.allSatisfy { $0.hits == 0 })
        #expect(rows.first?.severity == .critical)
        #expect(rows.last?.severity == .review)
    }

    @Test("hits count flags on groups and on sessions; disabled rules show off")
    func hits() {
        let board = ReviewBoard.make(
            projects: ["/shop/.git": [reviewFile(".env", "K=1\n")]], sessions: [session("a", .done)],
            commands: [])
        let withChip = ReviewBoard(cards: board.cards, chips: [chip(session("b", .done), flags: [pushFlag])])
        var config = RiskConfig()
        config.enabled = ["R1", "R4"]
        let rows = RuleCatalog.rows(config: config, board: withChip)
        let byID = Dictionary(uniqueKeysWithValues: rows.map { ($0.id, $0) })
        #expect(byID["R1"]?.hits == 1)
        #expect(byID["R4"]?.hits == 1)
        #expect(byID["R2"]?.enabled == false)
    }
}

@Suite("Ago")
struct AgoTests {
    @Test("short and rounded down", arguments: [
        (0.0, "now"), (59, "now"), (60, "1m"), (3599, "59m"), (3600, "1h"), (86_399, "23h"),
        (86_400, "1d"), (-30, "now"),
    ])
    func text(seconds: TimeInterval, expected: String) {
        let now = Date(timeIntervalSince1970: 100_000)
        #expect(Ago.text(now.addingTimeInterval(-seconds), now: now) == expected)
    }
}

@Suite("Connection")
struct ConnectionTests {
    typealias Case = (installed: Set<Agent>, heard: [Agent], expected: [Agent])
    static let cases: [Case] = [
        ([], [], []),
        ([.codex], [], [.codex]),
        ([], [.codex], [.codex]),
        ([.codex], [.claude], [.claude, .codex]),
        ([.claude], [.claude], [.claude]),
    ]

    @Test("installed or heard, in a fixed order", arguments: cases)
    func agents(installed: Set<Agent>, heard: [Agent], expected: [Agent]) {
        let chips = heard.enumerated().map { index, agent in
            SessionChip(
                session: Session(
                    id: "s\(index)", agent: agent, cwd: "/shop", startedAt: .distantPast, state: .done,
                    lastEventAt: .distantPast),
                flags: [])
        }
        #expect(Connection.agents(installed: installed, board: ReviewBoard(cards: [], chips: chips)) == expected)
    }

    @Test("each hook target names its agent")
    func targets() {
        #expect(HookTarget.allCases.map(\.agent) == [.claude, .codex])
        #expect(HookTarget.allCases.map(\.title) == HookTarget.allCases.map(\.agent.title))
    }
}
