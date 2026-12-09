import Foundation
import Testing

@testable import DiffloomCore

private func request(_ head: String, body: String = "") -> Data {
    Data("\(head)\r\nContent-Length: \(body.utf8.count)\r\n\r\n\(body)".utf8)
}

@Suite("HTTP request")
struct HTTPRequestTests {
    @Test("reads method, path, headers and body")
    func parses() throws {
        let parsed = try HTTPRequest.parse(request("POST /event HTTP/1.1\r\nX-DL-Token: abc", body: "{}"))
        #expect(parsed?.method == "POST")
        #expect(parsed?.path == "/event")
        #expect(parsed?.headers["x-dl-token"] == "abc")
        #expect(parsed?.body == Data("{}".utf8))
    }

    @Test("waits for the rest", arguments: [
        "POST /event HTTP/1.1\r\nContent-Len",
        "POST /event HTTP/1.1\r\nContent-Length: 10\r\n\r\n{}",
    ])
    func incomplete(text: String) throws {
        #expect(try HTTPRequest.parse(Data(text.utf8)) == nil)
    }

    @Test("refuses what it cannot read", arguments: [
        ("nonsense\r\n\r\n", HTTPRequest.ParseError.malformed),
        ("POST /event HTTP/1.1\r\nno colon\r\n\r\n", .malformed),
        ("POST /event HTTP/1.1\r\nContent-Length: -1\r\n\r\n", .malformed),
        ("POST /event HTTP/1.1\r\nContent-Length: 99\r\n\r\n", .tooLarge),
    ])
    func rejects(text: String, error: HTTPRequest.ParseError) {
        #expect(throws: error) { try HTTPRequest.parse(Data(text.utf8), limit: 64) }
    }
}

@Suite("Event gate")
struct EventGateTests {
    struct Case: Sendable {
        let method: String, path: String, token: String?, agent: String?, body: String
        let status: Int
    }

    @Test("turns away bad requests", arguments: [
        Case(method: "GET", path: "/event", token: "secret", agent: "claude", body: "{}", status: 404),
        Case(method: "POST", path: "/other", token: "secret", agent: "claude", body: "{}", status: 404),
        Case(method: "POST", path: "/event", token: nil, agent: "claude", body: "{}", status: 403),
        Case(method: "POST", path: "/event", token: "secreT", agent: "claude", body: "{}", status: 403),
        Case(method: "POST", path: "/event", token: "secret-and-more", agent: "claude", body: "{}", status: 403),
        Case(method: "POST", path: "/event", token: "secret", agent: "other", body: "{}", status: 400),
        Case(method: "POST", path: "/event", token: "secret", agent: "claude", body: "", status: 400),
    ])
    func refuses(test: Case) {
        var headers: [String: String] = [:]
        headers["x-dl-token"] = test.token
        headers["x-dl-agent"] = test.agent
        let request = HTTPRequest(
            method: test.method, path: test.path, headers: headers, body: Data(test.body.utf8))
        #expect(EventGate.decide(request, token: "secret") == .reject(status: test.status))
    }

    @Test("lets the right token in, and never an empty one")
    func accepts() {
        let body = Data("{}".utf8)
        let good = HTTPRequest(
            method: "POST", path: "/event",
            headers: ["x-dl-token": "secret", "x-dl-agent": "codex"], body: body)
        #expect(EventGate.decide(good, token: "secret") == .accept(.codex, payload: body))
        let blank = HTTPRequest(method: "POST", path: "/event", headers: [:], body: body)
        #expect(EventGate.decide(blank, token: "") == .reject(status: 403))
    }
}

@Suite("Raw events")
struct RawEventTests {
    let time = Date(timeIntervalSince1970: 1_800_000_000.5)

    @Test("keeps a payload as it came", arguments: [
        #"{"b":1,"a":"x\ny \"payload\": é"}"#,
        "not json at all\nsecond line",
    ])
    func roundTrips(text: String) {
        let event = RawEvent(receivedAt: time, agent: .claude, payload: Data(text.utf8))
        #expect(event.logLine.filter { $0 == 0x0A }.count == 1)
        #expect(RawEvent(logLine: event.logLine) == event)
    }

    @Test("drops line breaks between JSON tokens only")
    func prettyPrinted() {
        let event = RawEvent(receivedAt: time, agent: .claude, payload: Data("{\n \"a\": 1\n}".utf8))
        #expect(RawEvent(logLine: event.logLine)?.payload == Data("{ \"a\": 1}".utf8))
    }

    @Test("ignores a line it did not write")
    func foreignLine() {
        #expect(RawEvent(logLine: Data("{}".utf8)) == nil)
    }

    // Made-up payloads: real ones become fixtures once captured.
    @Test("summarizes only what the log shows", arguments: [
        (#"{"hook_event_name":"X","tool_name":"Y","session_id":"0123456789"}"#, "X", "Y", "01234567"),
        (#"{}"#, nil, nil, nil),
        ("junk", nil, nil, nil),
    ] as [(String, String?, String?, String?)])
    func summary(text: String, name: String?, tool: String?, session: String?) {
        let summary = EventSummary(RawEvent(receivedAt: time, agent: .claude, payload: Data(text.utf8)))
        #expect(summary.eventName == name)
        #expect(summary.toolName == tool)
        #expect(summary.session == session)
        #expect(summary.time == time)
    }
}

@Suite("Files")
struct FileTests {
    @Test("support folder and token are private")
    func privateFiles() throws {
        let home = try temporaryFolder()
        let paths = SupportPaths.standard(home: home)
        #expect(paths.root.path.hasSuffix("Library/Application Support/Diffloom"))
        #expect(paths.database.lastPathComponent == "diffloom.sqlite")
        try paths.prepare()
        try paths.writePrivate("old", to: paths.token)
        try paths.writePrivate("secret", to: paths.token)
        for (url, mode) in [(paths.root, 0o700), (paths.token, 0o600)] {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            #expect(attributes[.posixPermissions] as? Int == mode)
        }
        #expect(try String(contentsOf: paths.token, encoding: .utf8) == "secret")
    }

    @Test("returns the newest events across read chunks", arguments: [1, 3, 10, 50])
    func recent(limit: Int) throws {
        let log = RawLog(url: try temporaryFolder().appending(path: "log.jsonl"))
        let events = (0..<20).map {
            RawEvent(
                receivedAt: Date(timeIntervalSince1970: Double($0)), agent: .claude,
                payload: Data(#"{"n":\#($0)}"#.utf8))
        }
        for event in events { try log.append(event) }
        #expect(log.recent(limit, chunk: 64) == Array(events.suffix(limit)))
    }

    @Test("replays complete spool files oldest first, then deletes them")
    func replay() throws {
        let folder = try temporaryFolder()
        let spool = folder.appending(path: "spool")
        try FileManager.default.createDirectory(at: spool, withIntermediateDirectories: true)
        let names = ["200.1.1.claude.event", "100.9.9.codex.event", "300.1.1.claude.tmp", "notes.txt"]
        for name in names {
            try Data(#"{"name":"\#(name)"}"#.utf8).write(to: spool.appending(path: name))
        }
        let log = RawLog(url: folder.appending(path: "log.jsonl"))

        let replayed = try Spool.replay(from: spool, into: log)

        #expect(replayed.map(\.agent) == [.codex, .claude])
        #expect(log.recent(10) == replayed)
        #expect(Spool.pending(in: spool).isEmpty)
        let left = try FileManager.default.contentsOfDirectory(atPath: spool.path).sorted()
        #expect(left == ["300.1.1.claude.tmp", "notes.txt"])
    }

    @Test("only one holder of the lock at a time")
    func lock() throws {
        let url = try temporaryFolder().appending(path: "lock")
        var first = InstanceLock.acquire(at: url)
        #expect(first != nil)
        #expect(InstanceLock.acquire(at: url) == nil)
        first = nil
        #expect(InstanceLock.acquire(at: url) != nil)
    }
}
