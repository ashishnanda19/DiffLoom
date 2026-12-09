import Foundation
import Testing

@testable import DiffloomCore

/// The coupon scenario's group, as the AI would be shown it.
@Suite("AI review, coupon scenario")
struct AIGoldenTests {
    /// The group the simulator's coupon scenario makes, with its sessions and rule flags.
    static func coupon() throws -> (group: ReviewGroup, sessions: [Session], flags: [Flag]) {
        let (database, _) = try play("coupon")
        let sessions = try database.sessions(now: Date(timeIntervalSince1970: 200))
        let files = try ReviewLoader(database: database).files(sessions).values.first ?? []
        let group = try #require(Grouper.groups(files: files, sessions: sessions).first)
        return (group, sessions, RiskEngine.flags(files))
    }

    @Test("the prompt shows the function, its caller and the missing check")
    func prompt() throws {
        let (group, sessions, flags) = try Self.coupon()
        let prompt = ReviewPromptBuilder.build(group, sessions: sessions, flags: flags)

        #expect(Set(prompt.sent) == ["checkout.js", "coupon.js", "coupon.test.js"])
        #expect(prompt.leftOut.isEmpty)
        let text = prompt.text
        #expect(text.contains("function applyCoupon(cart, code)"))
        #expect(text.contains("return coupon.amount ?? Math.round"))
        #expect(text.contains("const total = cartTotal(cart) - applyCoupon(cart, code);"))
        #expect(text.contains("WELCOME5: { amount: 500 }"))
        #expect(text.contains("Add coupon codes to the shop"))
        #expect(text.contains("R10"))
    }
}

/// Sends the coupon group to the real `claude`. Skipped unless asked for: it uses the
/// developer's own Claude login. Run with `DIFFLOOM_LIVE_AI=1 swift test --filter AILive`.
@Suite("AI review live (needs DIFFLOOM_LIVE_AI=1)")
struct AILiveTests {
    @Test(
        "the coupon scenario's negative-total bug is reported",
        .enabled(if: ProcessInfo.processInfo.environment["DIFFLOOM_LIVE_AI"] == "1"))
    func coupon() throws {
        let (group, sessions, flags) = try AIGoldenTests.coupon()
        let (result, _) = try AIReviewer(runner: ClaudeRunner()).review(
            group, sessions: sessions, flags: flags, now: Date())

        let report = result.findings.map {
            "[\($0.severity.rawValue)] \($0.title) (\($0.files.joined(separator: ", ")):\($0.line.map(String.init) ?? "-"))\n  \($0.explanation)\n  fix: \($0.suggestedFix ?? "-")"
        }.joined(separator: "\n")
        print("AI REVIEW FINDINGS (\(result.findings.count), skipped \(result.skipped)):\n\(report)")

        let said = result.findings.map { "\($0.title) \($0.explanation)".lowercased() }
        let words = ["negative", "exceed", "below zero", "more than the", "greater than", "larger than", "less than zero"]
        #expect(said.contains { text in words.contains { text.contains($0) } })
        #expect(result.findings.contains { $0.files.contains("coupon.js") || $0.files.contains("checkout.js") })
    }
}
