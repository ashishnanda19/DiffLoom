import Foundation
import Testing

@testable import DiffloomCore

private let checkout = "function checkout(cart) {\n  return { total: cart.total };\n}\n\nmodule.exports = { checkout };\n"
private let checkoutByClaude =
    "const { applyCoupon } = require(\"./coupon\");\n\nfunction checkout(cart) {\n  return { total: applyCoupon(cart, cart.code) };\n}\n\nmodule.exports = { checkout };\n"
private let checkoutByCodex = checkoutByClaude + "// tested with the coupon\n"
private let coupon = "function applyCoupon(cart, code) {\n  return cart.total;\n}\n\nmodule.exports = { applyCoupon };\n"
private let couponTest =
    "const test = require(\"node:test\");\nconst { applyCoupon } = require(\"./coupon\");\n\ntest(\"coupon\", () => {\n  applyCoupon({ total: 1 }, \"X\");\n});\n"

/// Phase 8: a Codex session and a Claude Code session in one repository.
@Suite("Claude and Codex together")
struct CodexMixedTests {
    private func addPatch(_ name: String, _ text: String) -> String {
        let body = text.split(separator: "\n", omittingEmptySubsequences: false).dropLast()
            .map { "+\($0)" }.joined(separator: "\n")
        return "*** Begin Patch\n*** Add File: \(name)\n\(body)\n*** End Patch"
    }

    @Test("one Claude session and one Codex session land in one group, with one overlapping file")
    func oneGroup() throws {
        let repo = try TempRepo(commit: ["checkout.js": checkout])
        let player = try Player()
        let cwd = repo.folder.path

        try player.send("session_start", session: "A", cwd: cwd)
        try player.send("user_prompt_submit", session: "A", cwd: cwd, prompt: "Add coupon support")
        try player.codex("session_start", session: "X", cwd: cwd)
        try player.codex("user_prompt_submit", session: "X", cwd: cwd, prompt: "Test the coupons")

        // Claude Code writes coupon.js and uses it in checkout.js.
        try player.change(repo, "coupon.js", bytes: Data(coupon.utf8), session: "A")
        try player.edit(repo, "checkout.js", to: checkoutByClaude, session: "A")
        // Codex edits checkout.js too, and adds the test, both with apply_patch.
        let update = "*** Begin Patch\n*** Update File: checkout.js\n@@\n+// tested with the coupon\n*** End Patch"
        try player.patch(repo, update, session: "X") {
            try repo.write("checkout.js", checkoutByCodex)
        }
        try player.patch(repo, addPatch("coupon.test.js", couponTest), session: "X") {
            try repo.write("coupon.test.js", couponTest)
        }
        try player.finish(repo, session: "A")
        try player.codex("stop", session: "X", cwd: cwd)

        let sessions = try player.database.sessions(now: Date(timeIntervalSince1970: 200))
        #expect(sessions.map(\.agent).sorted { $0.rawValue < $1.rawValue } == [.claude, .codex])
        let projects = try ReviewLoader(database: player.database).files(sessions)
        #expect(Array(projects.keys) == [repo.root + "/.git"])
        let all = projects.values.first ?? []
        let groups = Grouper.groups(files: all, sessions: sessions)

        #expect(groups.count == 1)
        let group = try #require(groups.first)
        #expect(group.sessionIDs == ["A", "X"])
        #expect(group.files.map(\.name) == ["checkout.js", "coupon.js", "coupon.test.js"])
        #expect(group.reasons.contains("coupon.test.js tests coupon.js"))

        // The overlap is real, but a Codex patch has no line numbers: it says so.
        let overlap = try #require(group.overlaps.first)
        #expect(group.overlaps.count == 1)
        #expect(overlap.path == repo.root + "/checkout.js")
        #expect(overlap.kind == .sameFile)
        #expect(overlap.sessionIDs == ["A", "X"])
        #expect(overlap.note.contains("which lines is not known"))

        // Each file remembers which tool of which session changed it.
        let file = try #require(all.first { $0.name == "checkout.js" })
        #expect(file.edits.map(\.tool) == ["Edit", "apply_patch"])
        #expect(file.edits.map(\.sessionID) == ["A", "X"])
    }

    @Test("a Codex shell command that writes a file is credited to its session")
    func shellWrite() throws {
        let repo = try TempRepo(commit: ["a.js": "one\n"])
        let player = try Player()
        let cwd = repo.folder.path
        try player.codex("session_start", session: "X", cwd: cwd)
        try player.codex("user_prompt_submit", session: "X", cwd: cwd, prompt: "Write a file")

        try player.shell(repo, "printf 'made\\n' > made.txt", session: "X") {
            try repo.write("made.txt", "made\n")
        }
        try player.codex("stop", session: "X", cwd: cwd)

        let (files, sessions) = try player.review()
        #expect(files.map(\.name) == ["made.txt"])
        #expect(files.first?.sessionIDs == ["X"])
        #expect(sessions.map(\.agent) == [.codex])
    }

    @Test("a Codex session working or asking blocks a revert, like any session")
    func working() throws {
        let repo = try TempRepo(commit: ["a.js": "one\n"])
        let player = try Player()
        let cwd = repo.folder.path
        try player.codex("session_start", session: "X", cwd: cwd)
        try player.patch(repo, addPatch("n.txt", "hi\n"), session: "X") {
            try repo.write("n.txt", "hi\n")
        }
        let (files, sessions) = try player.review()
        let file = try #require(files.first { $0.name == "n.txt" })
        #expect(sessions.first?.state == .working)
        #expect(throws: RevertError.self) {
            _ = try Rig(player).revert(file, sessions: sessions)
        }
    }

    @Test("reverting a file Codex added, and one it renamed, goes back byte for byte")
    func revertPatch() throws {
        let repo = try TempRepo(commit: ["README.md": "# shop\n", "a.js": "one\n"])
        let player = try Player()
        let cwd = repo.folder.path
        try player.codex("session_start", session: "X", cwd: cwd)

        try player.patch(repo, addPatch("notes.txt", "hello\n"), session: "X") {
            try repo.write("notes.txt", "hello\n")
        }
        let rename = "*** Begin Patch\n*** Update File: README.md\n*** Move to: GUIDE.md\n@@\n+more\n*** End Patch"
        try player.patch(repo, rename, session: "X") {
            try FileManager.default.removeItem(atPath: repo.path("README.md"))
            try repo.write("GUIDE.md", "# shop\nmore\n")
        }
        try player.codex("stop", session: "X", cwd: cwd)

        let (files, sessions) = try player.review()
        #expect(files.map(\.name) == ["GUIDE.md", "README.md", "notes.txt"])
        let rig = try Rig(player)

        // The added file is deleted, then undo brings it back.
        let notes = try #require(files.first { $0.name == "notes.txt" })
        _ = try rig.revert(notes, sessions: sessions)
        #expect(!FileManager.default.fileExists(atPath: repo.path("notes.txt")))
        _ = try rig.actions.undo()
        #expect(bytes(repo.path("notes.txt")) == Data("hello\n".utf8))

        // The rename is put back by reverting both names.
        _ = try rig.revert(try #require(files.first { $0.name == "GUIDE.md" }), sessions: sessions, at: 400)
        _ = try rig.revert(try #require(files.first { $0.name == "README.md" }), sessions: sessions, at: 500)
        #expect(!FileManager.default.fileExists(atPath: repo.path("GUIDE.md")))
        #expect(bytes(repo.path("README.md")) == Data("# shop\n".utf8))
    }
}
