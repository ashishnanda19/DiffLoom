import Foundation
import Testing

@testable import DiffloomCore

func aiGroup(_ files: [ReviewFile], label: String = "Coupon feature", sessions: [String] = ["a", "b"])
    -> ReviewGroup
{
    ReviewGroup(
        id: files.first?.path ?? "g", label: label, sessionIDs: sessions, files: files, reasons: [],
        overlaps: [])
}

func aiSessions() -> [Session] {
    var first = reviewSession("a", prompt: "Add coupon codes\nKeep it small")
    first.firstPrompt = "Add coupon codes\nKeep it small"
    var second = reviewSession("b", prompt: "Use the coupon at checkout")
    second = Session(
        id: "b", agent: .codex, cwd: "/shop", startedAt: second.startedAt, state: .done,
        firstPrompt: second.firstPrompt, lastEventAt: second.lastEventAt)
    return [first, second]
}

/// One file with a hunk that has context, so line numbers can be checked.
func aiFile(
    _ name: String, session: String = "a", added: [String] = ["new line"], context: [String] = [],
    binary: Bool = false, change: ChangedFile.Change = .modified
) -> ReviewFile {
    let lines =
        context.map { Hunk.Line(.context, $0) } + [Hunk.Line(.removed, "old line")]
        + added.map { Hunk.Line(.added, $0) }
    let hunk = Hunk(
        oldStart: 5, oldLines: context.count + 1, newStart: 5, newLines: context.count + added.count,
        lines: lines)
    return ReviewFile(
        path: "/shop/\(name)", name: name, change: change, isBinary: binary,
        hunks: binary ? [] : [hunk], text: "x", edits: [touch(session, path: "/shop/\(name)")])
}

@Suite("AI review prompt")
struct AIPromptTests {
    @Test("has the label, each session's intent with its agent, the diffs marked by session, and the flags")
    func content() {
        let files = [aiFile("coupon.js", session: "a"), aiFile("checkout.js", session: "b")]
        let flag = Flag(
            ruleID: "R10", severity: .review, message: "Money-related file: coupon", path: "/shop/coupon.js")
        let prompt = ReviewPromptBuilder.build(aiGroup(files), sessions: aiSessions(), flags: [flag])
        let text = prompt.text

        #expect(text.contains("Group: Coupon feature"))
        #expect(text.contains("Session 1 (Claude Code): \"Add coupon codes Keep it small\""))
        #expect(text.contains("Session 2 (Codex): \"Use the coupon at checkout\""))
        #expect(text.contains("=== coupon.js (modified) — changed by session 1 (Claude Code) ==="))
        #expect(text.contains("=== checkout.js (modified) — changed by session 2 (Codex) ==="))
        #expect(text.contains("- R10 (review) coupon.js: Money-related file: coupon"))
        #expect(text.contains("strict JSON array"))
        #expect(text.contains("Do not report style"))
        #expect(prompt.sent == ["coupon.js", "checkout.js"])
        #expect(prompt.leftOut.isEmpty && prompt.truncated.isEmpty)
    }

    @Test("lines carry their number in the file after the change")
    func numbers() {
        let file = aiFile("a.js", added: ["b", "c"], context: ["ctx"])
        let text = ReviewPromptBuilder.build(aiGroup([file], sessions: ["a"]), sessions: aiSessions(), flags: []).text
        #expect(text.contains("@@ -5,2 +5,3 @@"))
        #expect(text.contains("   5   ctx"))
        #expect(text.contains("     - old line"))
        #expect(text.contains("   6 + b"))
        #expect(text.contains("   7 + c"))
    }

    @Test("a file R1 or R2 flags is never sent, named or quoted, whatever the caller passed")
    func secrets() {
        let env = aiFile(".env", added: ["API=abc"])
        let key = aiFile("config.js", added: ["const id = \"AKIAABCDEFGHIJKLMNOP\";"])
        let fine = aiFile("coupon.js")
        let prompt = ReviewPromptBuilder.build(
            aiGroup([env, key, fine]), sessions: aiSessions(), flags: [])

        #expect(prompt.sent == ["coupon.js"])
        #expect(Set(prompt.leftOut.map(\.name)) == [".env", "config.js"])
        #expect(prompt.leftOut.allSatisfy { $0.reason.contains("secret") })
        #expect(!prompt.text.contains("AKIA"))
        #expect(!prompt.text.contains("API=abc"))
        #expect(!prompt.text.contains(".env"))
        #expect(!prompt.text.contains("config.js"))
        #expect(prompt.text.contains("2 file(s) that look like they hold secrets were left out"))
    }

    @Test("binary files and files with no changed lines are left out")
    func others() {
        let files = [aiFile("logo.png", binary: true), aiFile("coupon.js")]
        let prompt = ReviewPromptBuilder.build(aiGroup(files), sessions: aiSessions(), flags: [])
        #expect(prompt.sent == ["coupon.js"])
        #expect(prompt.leftOut == [AILeftOut(name: "logo.png", reason: "binary file")])
        #expect(prompt.text.contains("1 other file(s) were left out"))
    }

    @Test("a long diff is cut with a visible note, in the prompt and in the result")
    func truncation() {
        let many = (1...3000).map { "line number \($0) of a very long generated file" }
        let prompt = ReviewPromptBuilder.build(
            aiGroup([aiFile("big.js", added: many)]), sessions: aiSessions(), flags: [])
        #expect(prompt.truncated == ["big.js"])
        #expect(prompt.text.contains("[diff truncated:"))
        #expect(prompt.text.contains("These diffs were cut short: big.js"))
        #expect(prompt.text.count < ReviewPromptBuilder.totalLimit + 5_000)
    }

    @Test("past the total size, later files are left out, not silently cut")
    func total() {
        let many = (1...400).map { "some padding text to make this line long enough \($0) xxxxxxxxxxxx" }
        let files = (1...8).map { aiFile("f\($0).js", added: many) }
        let prompt = ReviewPromptBuilder.build(aiGroup(files), sessions: aiSessions(), flags: [])
        #expect(prompt.sent.count < 8)
        #expect(prompt.leftOut.contains { $0.reason == "over the size limit" })
        #expect(prompt.text.count < ReviewPromptBuilder.totalLimit + 5_000)
    }

    @Test("the cache key follows the sent diffs, not the label or left-out files")
    func hash() {
        let coupon = aiFile("coupon.js", added: ["one"])
        let base = ReviewPromptBuilder.hash(aiGroup([coupon]))
        #expect(base == ReviewPromptBuilder.hash(aiGroup([coupon])))
        #expect(base == ReviewPromptBuilder.hash(aiGroup([coupon], label: "Another name")))
        #expect(base == ReviewPromptBuilder.hash(aiGroup([coupon, aiFile(".env")])))
        #expect(base != ReviewPromptBuilder.hash(aiGroup([aiFile("coupon.js", added: ["two"])])))
        #expect(base != ReviewPromptBuilder.hash(aiGroup([coupon, aiFile("b.js")])))
        #expect(ReviewPromptBuilder.build(aiGroup([coupon]), sessions: [], flags: []).hash == base)
    }

    @Test("a session with no prompt and a very long prompt are both handled")
    func intents() {
        let long = String(repeating: "x", count: 2000)
        var a = reviewSession("a", prompt: long)
        a.firstPrompt = long
        var b = reviewSession("b")
        b.firstPrompt = nil
        let text = ReviewPromptBuilder.build(
            aiGroup([aiFile("a.js")]), sessions: [a, b], flags: []).text
        #expect(text.contains("(no prompt recorded)"))
        #expect(!text.contains(String(repeating: "x", count: ReviewPromptBuilder.intentLimit + 1)))
    }
}
