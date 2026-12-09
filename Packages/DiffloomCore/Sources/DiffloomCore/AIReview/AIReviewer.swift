import Foundation

/// Something that can answer a prompt. The real one is `ClaudeRunner`; tests use a fake.
public protocol AIRunning: Sendable {
    /// The answer's text. Throws `.timedOut`, `.notInstalled` or `.failed`.
    func run(prompt: String, timeout: TimeInterval) throws(AIReviewError) -> String
}

/// What one review found, as it is saved in the cache.
public struct AIReviewResult: Equatable, Sendable, Codable {
    /// Of the diffs that were sent (`AIPrompt.hash`).
    public let hash: String
    public let findings: [AIFinding]
    public let leftOut: [AILeftOut]
    public let truncated: [String]
    /// Items in the answer that could not be read.
    public let skipped: Int
    public let at: Date

    public func flags(in group: [ReviewFile]) -> [Flag] { findings.map { $0.flag(in: group) } }

    /// False once the group's diffs have changed since the review.
    public func isCurrent(for group: ReviewGroup, flags: [Flag] = []) -> Bool {
        hash == ReviewPromptBuilder.hash(group, flags: flags)
    }
}

/// Asks the AI to review one group (amendment A31).
public struct AIReviewer: Sendable {
    public static let timeout: TimeInterval = 120

    private let runner: any AIRunning
    private let database: SessionDatabase?

    public init(runner: any AIRunning, database: SessionDatabase? = nil) {
        self.runner = runner
        self.database = database
    }

    /// The cached answer for these diffs if there is one, else a new one (which is then cached).
    /// `cached` says which. A failure is never cached.
    public func review(
        _ group: ReviewGroup, sessions: [Session], flags: [Flag], now: Date
    ) throws(AIReviewError) -> (result: AIReviewResult, cached: Bool) {
        let prompt = ReviewPromptBuilder.build(group, sessions: sessions, flags: flags)
        guard !prompt.sent.isEmpty else { throw .nothingToSend(prompt.leftOut) }
        if let saved = try cached(prompt.hash) { return (saved, true) }

        let answer = try Envelope.text(of: runner.run(prompt: prompt.text, timeout: Self.timeout))
        let (findings, skipped) = try AIFindings.parse(answer)
        let result = AIReviewResult(
            hash: prompt.hash, findings: findings, leftOut: prompt.leftOut,
            truncated: prompt.truncated, skipped: skipped, at: now)
        try store(result)
        return (result, false)
    }

    private func cached(_ hash: String) throws(AIReviewError) -> AIReviewResult? {
        guard let database else { return nil }
        do { return try database.aiReview(hash: hash) } catch { throw .cache("\(error)") }
    }

    private func store(_ result: AIReviewResult) throws(AIReviewError) {
        guard let database else { return }
        do { try database.saveAIReview(result) } catch { throw .cache("\(error)") }
    }
}

/// `claude -p --output-format json` prints one JSON object: the answer is its `result`.
enum Envelope {
    static func text(of output: String) throws(AIReviewError) -> String {
        guard let object = (try? JSONSerialization.jsonObject(with: Data(output.utf8))) as? [String: Any]
        else { throw .badAnswer(String(output.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))) }
        let result = object["result"] as? String ?? ""
        if object["is_error"] as? Bool == true {
            throw .failed(String(result.trimmingCharacters(in: .whitespacesAndNewlines).prefix(200)))
        }
        return result
    }
}
