import Foundation
import Testing

@testable import DiffloomCore

@Suite("Symbols")
struct SymbolTests {
    @Test("names another file could use", arguments: [
        ("a.js", "function applyCoupon(cart) {\n  const total = 1;\n}", ["applyCoupon"]),
        ("a.js", "export async function load() {}\nconst limit = 2;", ["limit", "load"]),
        ("a.ts", "export class Cart {\n  total(items) {\n    const sum = 0;\n  }\n}", ["Cart", "total"]),
        ("a.ts", "export interface Coupon {}\nexport type Code = string;", ["Code", "Coupon"]),
        ("a.js", "exports.findCoupon = () => null;", ["findCoupon"]),
        ("a.js", "const { applyCoupon } = require(\"./coupon\");", []),
        ("a.py", "LIMIT = 3\n\nclass Cart:\n    def total(self):\n        value = 1\n\ndef _hidden():\n    pass", ["Cart", "LIMIT", "total"]),
        ("a.swift", "public struct Cart {\n    var total: Int\n    private func secret() {}\n    func apply() {\n        let local = 1\n    }\n}", ["Cart", "apply", "total"]),
        ("a.swift", "extension Cart {\n    static func empty() -> Cart {\n    }\n}", ["empty"]),
        ("notes.txt", "function applyCoupon() {}", []),
    ] as [(String, String, [String])])
    func defined(name: String, text: String, expected: [String]) {
        #expect(reviewFile(name, text).symbols.defined.sorted() == expected)
    }

    @Test("changing only a body changes the function")
    func body() {
        let text = "function applyCoupon(cart) {\n  return cart.total - 5;\n}\n\nfunction other() {}\n"
        let hunk = Hunk(
            oldStart: 1, oldLines: 3, newStart: 1, newLines: 3,
            lines: [
                .init(.context, "function applyCoupon(cart) {"), .init(.removed, "  return 0;"),
                .init(.added, "  return cart.total - 5;"), .init(.context, "}"),
            ])
        let symbols = SymbolExtractor.symbols(name: "a.js", text: text, hunks: [hunk])
        #expect(symbols.changed == ["applyCoupon"])
        #expect(symbols.defined == ["applyCoupon", "other"])
    }

    @Test("comments and strings use nothing")
    func words() {
        let text = "// applyCoupon\nlog(\"findCoupon\"); /* other */\ncart.total();"
        let symbols = reviewFile("a.js", text).symbols
        #expect(symbols.words == ["log", "cart", "total"])
        #expect(symbols.dotted == ["total"])
    }

    @Test("imports", arguments: [
        ("a.js", "import { a1 as b1, c1 } from \"./coupon\";", ["b1": "./coupon", "c1": "./coupon"]),
        ("a.js", "const { d1: e1 } = require('./x');", ["e1": "./x"]),
        ("a.py", "from shop.coupon import apply, find", ["apply": "shop.coupon", "find": "shop.coupon"]),
        ("a.py", "import shop.coupon as c1\nimport os", ["c1": "shop.coupon", "os": "os"]),
        ("a.swift", "import Foundation", [:]),
    ] as [(String, String, [String: String])])
    func imports(name: String, text: String, expected: [String: String]) {
        #expect(reviewFile(name, text).symbols.imports == expected)
    }

    @Test("test folders")
    func folders() {
        #expect(TestName.isInTests("Tests/CoreTests/Support.swift"))
        #expect(!TestName.isInTests("tests.js"))
        #expect(TestName.isTest("a.test.js") && !TestName.isTest("a.js"))
    }

    @Test("test names", arguments: [
        ("coupon.test.js", "coupon"), ("src/coupon.spec.ts", "coupon"),
        ("__tests__/coupon.js", "coupon"), ("tests/test_coupon.py", "coupon"),
        ("coupon_test.py", "coupon"), ("Tests/ShopTests/CouponTests.swift", "Coupon"),
        ("CouponTest.swift", "Coupon"), ("coupon.js", nil), ("contest.py", nil), ("Tests.swift", nil),
        ("test.md", nil),
    ] as [(String, String?)])
    func testNames(path: String, subject: String?) {
        #expect(TestName.subject(path) == subject)
        #expect(!TestName.stem(path).contains("/"))
    }
}
