import Foundation
import Testing

@testable import DiffloomCore

/// An AI that answers from a script, and counts how often it was asked.
final class FakeAI: AIRunning, @unchecked Sendable {
    private let lock = NSLock()
    private var asked: [String] = []
    private let answer: @Sendable (String) throws -> String
    init(_ answer: @escaping @Sendable (String) throws -> String) { self.answer = answer }

    var prompts: [String] { lock.withLock { asked } }
    func run(prompt: String, timeout: TimeInterval) throws(AIReviewError) -> String {
        lock.withLock { asked.append(prompt) }
        do {
            return try answer(prompt)
        } catch let error as AIReviewError {
            throw error
        } catch {
            throw .failed("\(error)")
        }
    }
}

func envelope(_ result: String, error: Bool = false) -> String {
    let object: [String: Any] = ["type": "result", "is_error": error, "result": result]
    return String(decoding: (try? JSONSerialization.data(withJSONObject: object)) ?? Data(), as: UTF8.self)
}

let canned = #"[{"severity":"warning","files":["coupon.js"],"line":2,"title":"Discount can exceed the total","explanation":"WELCOME5 is 500 cents.","suggestedFix":"Cap it."}]"#

@Suite("AI reviewer")
struct AIReviewerTests {
    let group = aiGroup([aiFile("coupon.js"), aiFile("checkout.js", session: "b")])
    let now = Date(timeIntervalSince1970: 1_000)

    @Test("a good answer becomes findings, and is cached")
    func success() throws {
        let ai = FakeAI { _ in envelope(canned) }
        let database = try SessionDatabase(path: nil)
        let reviewer = AIReviewer(runner: ai, database: database)

        let (result, cached) = try reviewer.review(group, sessions: aiSessions(), flags: [], now: now)
        #expect(!cached)
        #expect(result.findings.map(\.title) == ["Discount can exceed the total"])
        #expect(result.at == now && result.skipped == 0)
        #expect(result.flags(in: group.files).first?.path == "/shop/coupon.js")
        #expect(ai.prompts.count == 1)
        #expect(ai.prompts[0].contains("=== coupon.js"))

        // The same diffs: the AI is not asked again.
        let again = try reviewer.review(group, sessions: aiSessions(), flags: [], now: now + 60)
        #expect(again.cached)
        #expect(again.result == result)
        #expect(ai.prompts.count == 1)
        #expect(try database.aiReview(hash: result.hash) == result)
    }

    @Test("new diffs are asked again, and the old result is out of date")
    func changed() throws {
        let ai = FakeAI { _ in envelope("[]") }
        let reviewer = AIReviewer(runner: ai, database: try SessionDatabase(path: nil))
        let first = try reviewer.review(group, sessions: aiSessions(), flags: [], now: now).result
        #expect(first.isCurrent(for: group))

        let edited = aiGroup([aiFile("coupon.js", added: ["different"]), aiFile("checkout.js", session: "b")])
        #expect(!first.isCurrent(for: edited))
        let second = try reviewer.review(edited, sessions: aiSessions(), flags: [], now: now)
        #expect(!second.cached && second.result.hash != first.hash)
        #expect(ai.prompts.count == 2)
    }

    @Test("without a database every call asks")
    func uncached() throws {
        let ai = FakeAI { _ in envelope("[]") }
        let reviewer = AIReviewer(runner: ai)
        _ = try reviewer.review(group, sessions: [], flags: [], now: now)
        _ = try reviewer.review(group, sessions: [], flags: [], now: now)
        #expect(ai.prompts.count == 2)
    }

    enum Failure: CaseIterable, Sendable {
        case malformed, notAnEnvelope, timeout, notInstalled, failed, errorResult

        func answer(_ prompt: String) throws -> String {
            switch self {
            case .malformed: envelope("I found nothing, sorry.")
            case .notAnEnvelope: "plain text"
            case .timeout: throw AIReviewError.timedOut
            case .notInstalled: throw AIReviewError.notInstalled
            case .failed: throw AIReviewError.failed("exit 1")
            case .errorResult: envelope("Not logged in", error: true)
            }
        }
    }

    @Test("failures are typed, and none is cached", arguments: Failure.allCases)
    func failures(failure: Failure) throws {
        let database = try SessionDatabase(path: nil)
        let reviewer = AIReviewer(runner: FakeAI(failure.answer), database: database)
        #expect(throws: AIReviewError.self, "\(failure)") {
            _ = try reviewer.review(group, sessions: [], flags: [], now: now)
        }
        #expect(try database.aiReview(hash: ReviewPromptBuilder.hash(group)) == nil)
    }

    @Test("the error cases say what happened")
    func messages() throws {
        let timed = FakeAI { _ in throw AIReviewError.timedOut }
        do {
            _ = try AIReviewer(runner: timed).review(group, sessions: [], flags: [], now: now)
            Issue.record("should have thrown")
        } catch {
            #expect(error == .timedOut)
            #expect(error.description.contains("too long"))
        }
        let login = FakeAI { _ in envelope("Not logged in · Please run /login", error: true) }
        do {
            _ = try AIReviewer(runner: login).review(group, sessions: [], flags: [], now: now)
            Issue.record("should have thrown")
        } catch {
            #expect(error == .failed("Not logged in · Please run /login"))
        }
    }

    @Test("nothing is asked when every file is left out")
    func nothingToSend() {
        let ai = FakeAI { _ in envelope("[]") }
        let only = aiGroup([aiFile(".env"), aiFile("logo.png", binary: true)])
        do {
            _ = try AIReviewer(runner: ai).review(only, sessions: [], flags: [], now: now)
            Issue.record("should have thrown")
        } catch {
            if case .nothingToSend(let out) = error {
                #expect(Set(out.map(\.name)) == [".env", "logo.png"])
            } else {
                Issue.record("wrong error \(error)")
            }
        }
        #expect(ai.prompts.isEmpty)
    }

    @Test("items that cannot be read are counted, the others kept")
    func skipped() throws {
        let ai = FakeAI { _ in envelope(#"[{"title":"ok"}, {"nothing":1}]"#) }
        let result = try AIReviewer(runner: ai).review(group, sessions: [], flags: [], now: now).result
        #expect(result.findings.count == 1 && result.skipped == 1)
    }

    @Test("the left-out files and truncation travel with the result")
    func notes() throws {
        let many = (1...3000).map { "padding line number \($0) xxxxxxxxxxxxxxxxxxxx" }
        let big = aiGroup([aiFile("big.js", added: many), aiFile(".env")])
        let result = try AIReviewer(runner: FakeAI { _ in envelope("[]") })
            .review(big, sessions: [], flags: [], now: now).result
        #expect(result.truncated == ["big.js"])
        #expect(result.leftOut.map(\.name) == [".env"])
    }
}
