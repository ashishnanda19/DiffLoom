import Foundation
import Testing

@testable import DiffloomCore

private let source = "function applyCoupon(cart) {}\n"

@Suite("Edges")
struct EdgeTests {
    @Test("same prompt needs the same session and prompt")
    func samePrompt() {
        let first = reviewFile("a.js", edits: [touch("a", turn: "p1")])
        let same = reviewFile("b.js", edits: [touch("a", turn: "p1")])
        let later = reviewFile("c.js", edits: [touch("a", turn: "p2")])
        let other = reviewFile("d.js", edits: [touch("b", turn: "p1")])
        let edges = Edges.samePrompt([first, same, later, other])
        #expect(edges == [
            Edge(a: "/shop/a.js", b: "/shop/b.js", weight: 4, reason: "a.js and b.js changed for the same prompt")
        ])
    }

    @Test("who references whom", arguments: [
        ("b.js", "applyCoupon(cart);", true),
        ("b.js", "const { applyCoupon } = require(\"./coupon\");", true),
        ("b.js", "import { applyCoupon } from \"@/lib/coupon\";", true),
        ("b.js", "import { applyCoupon } from \"./voucher\";\napplyCoupon();", false),
        ("b.js", "function applyCoupon() {}\napplyCoupon();", false),
        ("b.js", "// applyCoupon is elsewhere", false),
        ("b.js", "applyCouponLater();", false),
        ("b.py", "applyCoupon(cart)", false),
    ])
    func references(name: String, text: String, linked: Bool) {
        let edges = Edges.references([reviewFile("coupon.js", source), reviewFile(name, text)])
        let reason = "\(name) references applyCoupon from coupon.js"
        #expect(edges.map(\.reason) == (linked ? [reason] : []))
        #expect(edges.allSatisfy { $0.weight == 4 })
    }

    @Test("a method only counts when called on something")
    func members() {
        let type = reviewFile("cart.js", "class Cart {\n  total(items) {\n  }\n}\n")
        // The others only use names; their own text is unchanged.
        let bare = reviewFile("b.js", "const total = 1;", changed: false)
        let word = reviewFile("c.js", "send(total);", changed: false)
        let call = reviewFile("d.js", "cart.total(items);", changed: false)
        let edges = Edges.references([type, bare, word, call])
        #expect(edges.map(\.reason) == ["d.js references total from cart.js"])
    }

    @Test("a local variable links nothing")
    func locals() {
        let first = reviewFile("a.js", "function one() {\n  const total = 1;\n}\n")
        let second = reviewFile("b.js", "send(total);")
        #expect(Edges.references([first, second]).isEmpty)
    }

    @Test("a module offers only what it exports", arguments: [
        ("module.exports = { applyCoupon };", false),
        ("export { limit };", true),
        ("export const limit2 = 1;", false),
        ("exports.limit = limit;", true),
        ("", true),
    ])
    func exports(line: String, linked: Bool) {
        let source = reviewFile("a.js", "const limit = 5;\nfunction applyCoupon() {}\n\(line)\n")
        let user = reviewFile("b.js", "import * as a from \"./a\";\nsend(limit);", changed: false)
        #expect(Edges.references([source, user]).isEmpty != linked)
    }

    @Test("a module's names need an import", arguments: [
        ("og.js", "export const size = 1;", "b.js", "<Logo size={2} />", false),
        ("og.js", "export const size = 1;", "b.js", "import { size } from \"./og\";", true),
        ("og.js", "export const size = 1;", "b.js", "const og = require(\"./og\");\nog.size;", true),
        ("og.js", "export const size = 1;", "b.js", "import { size } from \"./other\";", false),
        ("coupon.py", "def apply(): pass", "b.py", "apply()", false),
        ("coupon.py", "def apply(): pass", "b.py", "from shop.coupon import apply", true),
        ("coupon.py", "def apply(): pass", "b.py", "import coupon\ncoupon.apply()", true),
        ("coupon.py", "def apply(): pass", "b.py", "from . import coupon\ncoupon.apply()", true),
    ])
    func imports(source: String, code: String, name: String, use: String, linked: Bool) {
        let files = [reviewFile(source, code), reviewFile(name, use, changed: false)]
        #expect(Edges.references(files).isEmpty != linked)
    }

    @Test("a Swift member needs its type named", arguments: [
        ("struct File {\n    let path: String\n}", "url.path", false),
        ("struct File {\n    let path: String\n}", "let file: File\nfile.path", true),
        ("extension Cart {\n    func total() {}\n}", "cart.total()", false),
        ("extension Cart {\n    func total() {}\n}", "Cart().total()", true),
    ])
    func swiftMembers(code: String, use: String, linked: Bool) {
        let files = [reviewFile("Model.swift", code), reviewFile("View.swift", use, changed: false)]
        #expect(Edges.references(files).isEmpty != linked)
    }

    @Test("tests offer nothing to the code", arguments: [
        ("tests/helpers.js", "app.js", false), ("tests/helpers.js", "tests/a.test.js", true),
        ("a.test.js", "app.js", false), ("a.test.js", "b.test.js", false),
    ])
    func fromTests(source: String, user: String, linked: Bool) {
        let files = [
            reviewFile(source, "function setUp() {}"), reviewFile(user, "setUp();", changed: false),
        ]
        #expect(Edges.references(files).isEmpty != linked)
    }

    @Test("tests pair with the closest source", arguments: [
        ("coupon.test.js", ["coupon.js"], ["coupon.js"]),
        ("tests/test_coupon.py", ["coupon.py", "tax.py"], ["coupon.py"]),
        ("Tests/CouponTests.swift", ["Sources/Coupon.swift"], ["Sources/Coupon.swift"]),
        ("web/coupon.test.ts", ["web/coupon.ts", "api/coupon.ts"], ["web/coupon.ts"]),
        ("coupon.test.js", ["coupon.py"], []),
    ])
    func testNaming(test: String, sources: [String], expected: [String]) {
        let edges = Edges.testNaming((sources + [test]).map { reviewFile($0) })
        #expect(edges.map(\.reason) == expected.map { "\(test) tests \($0)" })
        #expect(edges.allSatisfy { $0.weight == 3 })
    }

    @Test("same session weighs 2")
    func sameSession() {
        let files = [reviewFile("a.js"), reviewFile("b.js"), reviewFile("c.js", edits: [touch("z")])]
        #expect(Edges.sameSession(files).map(\.weight) == [2])
    }

    @Test("same folder within ten minutes", arguments: [
        ("b.js", 600.0, 1), ("b.js", 601.0, 0), ("sub/b.js", 0.0, 0),
    ])
    func folder(name: String, seconds: Double, count: Int) {
        let files = [reviewFile("a.js"), reviewFile(name, edits: [touch("z", at: seconds)])]
        #expect(Edges.sameFolderNearInTime(files).count == count)
    }

    @Test("one file in two worktrees")
    func worktrees() {
        let files = [reviewFile("a.js"), reviewFile("a.js", root: "/shop-2")]
        #expect(Edges.otherWorktree(files).map(\.reason) == ["a.js changed in two worktrees"])
        #expect(Edges.all(files).contains { $0.weight == 4 })
    }
}
