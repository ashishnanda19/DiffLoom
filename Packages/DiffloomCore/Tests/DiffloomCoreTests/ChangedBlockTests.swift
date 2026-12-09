import Foundation
import Testing

@testable import DiffloomCore

/// The real edit payload with its patch lines swapped.
private func ranges(newStart: Int, _ lines: [String]) throws -> [NormalizedEvent.LineRange] {
    let data = try Data(
        contentsOf: FixtureTests.folder.appending(path: "post_tool_use_edit.json"))
    var payload = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
    var response = payload["tool_response"] as? [String: Any] ?? [:]
    response["structuredPatch"] = [["newStart": newStart, "lines": lines] as [String: Any]]
    payload["tool_response"] = response
    let raw = RawEvent(
        receivedAt: Date(timeIntervalSince1970: 0), agent: .claude,
        payload: try JSONSerialization.data(withJSONObject: payload))
    return Normalizer.claude(raw)?.edit?.ranges ?? []
}

@Suite("Changed blocks")
struct ChangedBlockTests {
    @Test("context lines are left out")
    func replacement() throws {
        let found = try ranges(newStart: 10, [" a", "-b", "+c", "+d", " e"])
        #expect(found == [.init(start: 11, count: 2, removed: 1)])
    }

    @Test("a deletion adds nothing")
    func deletion() throws {
        let found = try ranges(newStart: 3, [" a", "-b", "-c", " d"])
        #expect(found == [.init(start: 4, count: 0, removed: 2)])
    }

    @Test("two blocks in one hunk")
    func two() throws {
        let found = try ranges(
            newStart: 1, ["+a", " b", " c", "-d", "+e", "\\ No newline at end of file"])
        #expect(found == [.init(start: 1, count: 1), .init(start: 4, count: 1, removed: 1)])
    }

    @Test("records from before Phase 4 still load")
    func older() throws {
        let old = Data(#"[{"start":6,"count":10}]"#.utf8)
        let decoded = try JSONDecoder().decode([NormalizedEvent.LineRange].self, from: old)
        #expect(decoded == [.init(start: 6, count: 10, removed: nil)])
    }
}
