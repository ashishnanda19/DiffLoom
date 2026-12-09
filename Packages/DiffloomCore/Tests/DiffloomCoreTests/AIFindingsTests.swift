import Foundation
import Testing

@testable import DiffloomCore

@Suite("AI answer parser")
struct AIFindingsTests {
    let one = #"{"severity":"warning","files":["coupon.js","checkout.js"],"line":9,"title":"Discount can exceed the total","explanation":"applyCoupon can return more than the cart total.","suggestedFix":"Cap it at the total."}"#

    struct Row: Sendable {
        let about: String
        let text: String
        let count: Int
        var skipped = 0
    }

    @Test("readable answers", arguments: [
        Row(about: "plain array", text: "[ITEM]", count: 1),
        Row(about: "two items", text: "[ITEM, ITEM]", count: 2),
        Row(about: "empty array", text: "[]", count: 0),
        Row(about: "code fence", text: "```json\n[ITEM]\n```", count: 1),
        Row(about: "plain fence", text: "```\n[ITEM]\n```", count: 1),
        Row(about: "prose around it", text: "Here is my review:\n[ITEM]\nHope that helps [really].", count: 1),
        Row(about: "findings object", text: "{\"findings\": [ITEM]}", count: 1),
        Row(about: "brackets inside strings",
            text: #"[{"title":"Index a[0] ] is wrong","severity":"review"}]"#, count: 1),
        Row(about: "an item without a title is skipped", text: #"[ITEM, {"severity":"review"}]"#, count: 1, skipped: 1),
        Row(about: "an item that is not an object is skipped", text: "[ITEM, 5, \"x\"]", count: 1, skipped: 2),
        Row(about: "blank title is skipped", text: #"[{"title":"   "}]"#, count: 0, skipped: 1),
    ])
    func reads(row: Row) throws {
        let text = row.text.replacingOccurrences(of: "ITEM", with: one)
        let result = try AIFindings.parse(text)
        #expect(result.findings.count == row.count, "\(row.about)")
        #expect(result.skipped == row.skipped, "\(row.about)")
    }

    @Test("unreadable answers throw, they are never guessed at", arguments: [
        "", "not json at all", "{\"result\": 1}", "42", "\"just a string\"", "[unclosed", "{\"findings\": 3}",
        "I could not find any problems.",
    ])
    func rejects(text: String) {
        #expect(throws: AIReviewError.self) { _ = try AIFindings.parse(text) }
    }

    @Test("fields are read exactly")
    func fields() throws {
        let finding = try #require(try AIFindings.parse("[\(one)]").findings.first)
        #expect(finding.severity == .warning)
        #expect(finding.files == ["coupon.js", "checkout.js"])
        #expect(finding.line == 9)
        #expect(finding.title == "Discount can exceed the total")
        #expect(finding.explanation == "applyCoupon can return more than the cart total.")
        #expect(finding.suggestedFix == "Cap it at the total.")
    }

    @Test("severity is never above warning", arguments: [
        ("critical", Severity.warning), ("high", .warning), ("warning", .warning), ("medium", .warning),
        ("review", .review), ("info", .review), ("low", .review), ("nonsense", .review), ("CRITICAL", .warning),
    ])
    func severity(word: String, expected: Severity) throws {
        let text = #"[{"title":"t","severity":"\#(word)"}]"#
        #expect(try AIFindings.parse(text).findings.first?.severity == expected)
    }

    @Test("line and files in other shapes", arguments: [
        (#"{"title":"t","line":"12"}"#, 12 as Int?), (#"{"title":"t","line":null}"#, nil),
        (#"{"title":"t","line":0}"#, nil), (#"{"title":"t","line":-3}"#, nil),
        (#"{"title":"t","line":"abc"}"#, nil), (#"{"title":"t"}"#, nil),
    ])
    func line(item: String, expected: Int?) throws {
        #expect(try AIFindings.parse("[\(item)]").findings.first?.line == expected)
    }

    @Test("a single file name as a string, and missing optional fields")
    func shapes() throws {
        let finding = try #require(try AIFindings.parse(#"[{"title":"t","file":"a.js"}]"#).findings.first)
        #expect(finding.files == ["a.js"])
        #expect(finding.explanation == "")
        #expect(finding.suggestedFix == nil)
        #expect(finding.severity == .review)
    }

    @Test("a flag has rule AI1 and links only to a file of the group")
    func flags() throws {
        let group = [aiFile("coupon.js"), aiFile("src/checkout.js")]
        func flag(_ files: [String], line: Int? = 4) -> Flag {
            AIFinding(severity: .warning, files: files, line: line, title: "T", explanation: "E", suggestedFix: nil)
                .flag(in: group)
        }
        let linked = flag(["coupon.js"])
        #expect(linked.ruleID == "AI1" && linked.message == "T" && linked.severity == .warning)
        #expect(linked.path == "/shop/coupon.js" && linked.line == 4)
        #expect(flag(["checkout.js"]).path == "/shop/src/checkout.js")
        #expect(flag(["other.js", "coupon.js"]).path == "/shop/coupon.js")
        // Kept, but without a link or a line that would point at the wrong place.
        let unknown = flag(["nothing.js"])
        #expect(unknown.path == nil && unknown.line == nil && unknown.message == "T")
        #expect(flag([]).path == nil)
    }
}
