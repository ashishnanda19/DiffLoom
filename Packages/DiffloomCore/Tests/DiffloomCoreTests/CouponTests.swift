import Foundation
import Testing

@testable import DiffloomCore

private let coupon = """
    const coupons = { SAVE10: { amount: 1000 } };

    function applyCoupon(cart, code) {
      const total = cart.total - coupons[code].amount;
      return total;
    }

    module.exports = { applyCoupon };

    """
private let checkout = """
    function checkout(cart) {
      return { total: cart.total };
    }

    module.exports = { checkout };

    """
private let checkoutAfter = """
    const { applyCoupon } = require("./coupon");

    function checkout(cart) {
      return { total: applyCoupon(cart, cart.code) };
    }

    module.exports = { checkout };

    """
private let couponTest = """
    const test = require("node:test");
    const { applyCoupon } = require("./coupon");

    test("takes a coupon off", () => {
      applyCoupon({ total: 2000 }, "SAVE10");
    });

    """

/// The worked example of the spec: three agents, one feature.
@Suite("Golden coupon")
struct CouponTests {
    @Test("coupon")
    func coupon_() throws {
        let repo = try TempRepo(commit: ["checkout.js": checkout])
        let player = try Player()
        let cwd = repo.folder.path
        let prompts = [
            ("A", "Add coupon support\nKeep it small."), ("B", "Add a coupon box to checkout"),
            ("C", "Test the coupons"),
        ]
        for (id, prompt) in prompts {
            try player.send("session_start", session: id, cwd: cwd)
            try player.send("user_prompt_submit", session: id, cwd: cwd, prompt: prompt)
        }
        func create(_ name: String, _ text: String, by session: String) throws {
            let input = ["content": text]
            try player.send(
                "pre_tool_use_write", session: session, cwd: cwd, file: repo.path(name), input: input)
            try repo.write(name, text)
            try player.send(
                "post_tool_use_write", session: session, cwd: cwd, file: repo.path(name), input: input)
        }
        try create("coupon.js", coupon, by: "A")
        let input = [
            "old_string": "return { total: cart.total };",
            "new_string": "return { total: applyCoupon(cart, cart.code) };",
        ]
        try player.send(
            "pre_tool_use_edit", session: "B", cwd: cwd, file: repo.path("checkout.js"), input: input)
        try repo.write("checkout.js", checkoutAfter)
        try player.send(
            "post_tool_use_edit", session: "B", cwd: cwd, file: repo.path("checkout.js"),
            original: .some(checkout), input: input, patch: [])
        try create("coupon.test.js", couponTest, by: "C")
        for (id, _) in prompts { try player.send("stop", session: id, cwd: cwd) }

        let sessions = try player.database.sessions(now: Date(timeIntervalSince1970: 200))
        let projects = try ReviewLoader(database: player.database).files(sessions)
        #expect(Array(projects.keys) == [repo.root + "/.git"])
        let groups = Grouper.groups(files: projects.values.first ?? [], sessions: sessions)

        #expect(groups.count == 1)
        let group = try #require(groups.first)
        #expect(group.label == "Add coupon support")
        #expect(group.sessionIDs == ["A", "B", "C"])
        #expect(group.files.map(\.name) == ["checkout.js", "coupon.js", "coupon.test.js"])
        #expect(group.reasons.contains("checkout.js references applyCoupon from coupon.js"))
        #expect(group.reasons.contains("coupon.test.js tests coupon.js"))
        #expect(group.overlaps.isEmpty)

        // Phase 5: money-related files, so the group asks for a careful look.
        let all = projects.values.first ?? []
        let commands = try sessions.flatMap { try player.database.commands(sessionID: $0.id) }
        let risk = RiskEngine.assess(
            group, flags: RiskEngine.flags(all), commands: commands, sessions: sessions)
        let money = risk.flags.filter { $0.ruleID == "R10" }.compactMap(\.path)
        #expect(money.contains(repo.root + "/checkout.js"))
        #expect(money.contains(repo.root + "/coupon.js"))
        #expect(risk.flags.allSatisfy { $0.ruleID == "R10" })
        #expect(risk.status == .yellow)
    }

    @Test("a session recorded without its repository stays in the project")
    func withoutRepository() throws {
        let repo = try TempRepo(commit: ["a.js": "one\n"])
        let player = try Player()
        try player.send(
            "post_tool_use_edit", session: "old", cwd: repo.folder.path, file: repo.root + "/a.js",
            withoutGit: true)
        try player.edit(repo, "a.js", to: "two\n", session: "new")

        let sessions = try player.database.sessions(now: Date(timeIntervalSince1970: 200))
        let projects = try ReviewLoader(database: player.database).files(sessions)
        #expect(Array(projects.keys) == [repo.root + "/.git"])
        #expect(projects.values.first?.map(\.name) == ["a.js"])
        #expect(projects.values.first?.first?.sessionIDs == ["old", "new"])
    }

    @Test("an exact undo by another session is still seen")
    func undoneInWorktree() throws {
        let repo = try TempRepo(commit: ["a.js": "one\n"])
        let player = try Player()
        let cwd = repo.folder.path
        func change(_ session: String, _ from: String, _ to: String, old: String, new: String) throws {
            let input = ["old_string": old, "new_string": new]
            try player.send(
                "pre_tool_use_edit", session: session, cwd: cwd, file: repo.path("a.js"), input: input)
            try repo.write("a.js", to)
            try player.send(
                "post_tool_use_edit", session: session, cwd: cwd, file: repo.path("a.js"),
                original: .some(from), input: input, patch: [])
        }
        try change("A", "one\n", "one\nadded here\n", old: "one", new: "one\nadded here")
        try change("B", "one\nadded here\n", "one\n", old: "one\nadded here", new: "one")

        let sessions = try player.database.sessions(now: Date(timeIntervalSince1970: 200))
        let files = try ReviewLoader(database: player.database).files(sessions).values.flatMap { $0 }
        #expect(files.map(\.name) == ["a.js"])
        #expect(files.first?.sessionIDs == ["A", "B"])
        #expect(files.compactMap(OverlapDetector.overlap).map(\.kind) == [.undo])
    }
}
