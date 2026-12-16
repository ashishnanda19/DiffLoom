import unittest

from helpers import scan, source

COUPON = "function applyCoupon(cart) {}\n"


def references(*files):
    return scan.reference_edges(list(files))


class SymbolTests(unittest.TestCase):
    """SymbolTests.swift."""

    def test_names_another_file_could_use(self):
        cases = [
            ("a.js", "function applyCoupon(cart) {\n  const total = 1;\n}", ["applyCoupon"]),
            ("a.js", "export async function load() {}\nconst limit = 2;", ["limit", "load"]),
            ("a.ts", "export class Cart {\n  total(items) {\n    const sum = 0;\n  }\n}",
             ["Cart", "total"]),
            ("a.ts", "export interface Coupon {}\nexport type Code = string;", ["Code", "Coupon"]),
            ("a.js", "exports.findCoupon = () => null;", ["findCoupon"]),
            ("a.js", 'const { applyCoupon } = require("./coupon");', []),
            ("a.py", "LIMIT = 3\n\nclass Cart:\n    def total(self):\n        value = 1\n\n"
             "def _hidden():\n    pass", ["Cart", "LIMIT", "total"]),
            ("a.swift", "public struct Cart {\n    var total: Int\n    private func secret() {}\n"
             "    func apply() {\n        let local = 1\n    }\n}", ["Cart", "apply", "total"]),
            ("a.swift", "extension Cart {\n    static func empty() -> Cart {\n    }\n}", ["empty"]),
            ("notes.txt", "function applyCoupon() {}", []),
        ]
        for name, text, expected in cases:
            with self.subTest(text=text):
                self.assertEqual(sorted(source(name, text).symbols.defined), expected)

    def test_changing_only_a_body_changes_the_function(self):
        diff = scan.Diff()
        diff.hunks = [(1, [(" ", "function applyCoupon(cart) {"), ("-", "  return 0;"),
                           ("+", "  return cart.total - 5;"), (" ", "}")])]
        text = ("function applyCoupon(cart) {\n  return cart.total - 5;\n}\n\n"
                "function other() {}\n")
        symbols = scan.File("a.js", diff, text).symbols
        self.assertEqual(symbols.changed, {"applyCoupon"})
        self.assertEqual(symbols.defined, {"applyCoupon", "other"})

    def test_comments_and_strings_use_nothing(self):
        text = '// applyCoupon\nlog("findCoupon"); /* other */\ncart.total();'
        symbols = source("a.js", text).symbols
        self.assertEqual(symbols.words, {"log", "cart", "total"})
        self.assertEqual(symbols.dotted, {"total"})

    def test_imports(self):
        cases = [
            ("a.js", 'import { a1 as b1, c1 } from "./coupon";',
             {"b1": "./coupon", "c1": "./coupon"}),
            ("a.js", "const { d1: e1 } = require('./x');", {"e1": "./x"}),
            ("a.py", "from shop.coupon import apply, find",
             {"apply": "shop.coupon", "find": "shop.coupon"}),
            ("a.py", "import shop.coupon as c1\nimport os", {"c1": "shop.coupon", "os": "os"}),
            ("a.swift", "import Foundation", {}),
        ]
        for name, text, expected in cases:
            with self.subTest(text=text):
                self.assertEqual(source(name, text).symbols.imports, expected)

    def test_test_names(self):
        cases = [
            ("coupon.test.js", "coupon"), ("src/coupon.spec.ts", "coupon"),
            ("__tests__/coupon.js", "coupon"), ("tests/test_coupon.py", "coupon"),
            ("coupon_test.py", "coupon"), ("Tests/ShopTests/CouponTests.swift", "Coupon"),
            ("CouponTest.swift", "Coupon"), ("coupon.js", None), ("contest.py", None),
            ("Tests.swift", None), ("test.md", None)]
        for path, subject in cases:
            with self.subTest(path=path):
                self.assertEqual(scan.test_subject(path), subject)
        self.assertTrue(scan.is_in_tests("Tests/CoreTests/Support.swift"))
        self.assertFalse(scan.is_in_tests("tests.js"))


class EdgeTests(unittest.TestCase):
    """EdgeTests.swift, for the signals a diff can show."""

    def test_who_references_whom(self):
        cases = [
            ("b.js", "applyCoupon(cart);", True),
            ("b.js", 'const { applyCoupon } = require("./coupon");', True),
            ("b.js", 'import { applyCoupon } from "@/lib/coupon";', True),
            ("b.js", 'import { applyCoupon } from "./voucher";\napplyCoupon();', False),
            ("b.js", "function applyCoupon() {}\napplyCoupon();", False),
            ("b.js", "// applyCoupon is elsewhere", False),
            ("b.js", "applyCouponLater();", False),
            ("b.py", "applyCoupon(cart)", False)]
        for name, text, linked in cases:
            with self.subTest(text=text):
                edges = references(source("coupon.js", COUPON), source(name, text))
                reason = "%s references applyCoupon from coupon.js" % name
                self.assertEqual([e[3] for e in edges], [reason] if linked else [])
                self.assertTrue(all(e[2] == 4 for e in edges))

    def test_a_method_only_counts_when_called_on_something(self):
        edges = references(
            source("cart.js", "class Cart {\n  total(items) {\n  }\n}\n"),
            source("b.js", "const total = 1;", changed=False),
            source("c.js", "send(total);", changed=False),
            source("d.js", "cart.total(items);", changed=False))
        self.assertEqual([e[3] for e in edges], ["d.js references total from cart.js"])

    def test_a_local_variable_links_nothing(self):
        first = source("a.js", "function one() {\n  const total = 1;\n}\n")
        self.assertEqual(references(first, source("b.js", "send(total);")), [])

    def test_a_module_offers_only_what_it_exports(self):
        cases = [("module.exports = { applyCoupon };", False), ("export { limit };", True),
                 ("export const limit2 = 1;", False), ("exports.limit = limit;", True), ("", True)]
        for line, linked in cases:
            with self.subTest(line=line):
                first = source("a.js", "const limit = 5;\nfunction applyCoupon() {}\n%s\n" % line)
                user = source("b.js", 'import * as a from "./a";\nsend(limit);', changed=False)
                self.assertEqual(bool(references(first, user)), linked)

    def test_a_modules_names_need_an_import(self):
        size = "export const size = 1;"
        apply = "def apply(): pass"
        cases = [
            ("og.js", size, "b.js", "<Logo size={2} />", False),
            ("og.js", size, "b.js", 'import { size } from "./og";', True),
            ("og.js", size, "b.js", 'const og = require("./og");\nog.size;', True),
            ("og.js", size, "b.js", 'import { size } from "./other";', False),
            ("coupon.py", apply, "b.py", "apply()", False),
            ("coupon.py", apply, "b.py", "from shop.coupon import apply", True),
            ("coupon.py", apply, "b.py", "import coupon\ncoupon.apply()", True),
            ("coupon.py", apply, "b.py", "from . import coupon\ncoupon.apply()", True)]
        for name, code, user, use, linked in cases:
            with self.subTest(use=use):
                edges = references(source(name, code), source(user, use, changed=False))
                self.assertEqual(bool(edges), linked)

    def test_a_swift_member_needs_its_type_named(self):
        record = "struct File {\n    let path: String\n}"
        cart = "extension Cart {\n    func total() {}\n}"
        cases = [(record, "url.path", False), (record, "let file: File\nfile.path", True),
                 (cart, "cart.total()", False), (cart, "Cart().total()", True)]
        for code, use, linked in cases:
            with self.subTest(use=use):
                edges = references(
                    source("Model.swift", code), source("View.swift", use, changed=False))
                self.assertEqual(bool(edges), linked)

    def test_tests_offer_nothing_to_the_code(self):
        cases = [("tests/helpers.js", "app.js", False),
                 ("tests/helpers.js", "tests/a.test.js", True),
                 ("a.test.js", "app.js", False), ("a.test.js", "b.test.js", False)]
        for name, user, linked in cases:
            with self.subTest(name=name, user=user):
                edges = references(
                    source(name, "function setUp() {}"), source(user, "setUp();", changed=False))
                self.assertEqual(bool(edges), linked)

    def test_tests_pair_with_the_closest_source(self):
        cases = [
            ("coupon.test.js", ["coupon.js"], ["coupon.js"]),
            ("tests/test_coupon.py", ["coupon.py", "tax.py"], ["coupon.py"]),
            ("Tests/CouponTests.swift", ["Sources/Coupon.swift"], ["Sources/Coupon.swift"]),
            ("web/coupon.test.ts", ["web/coupon.ts", "api/coupon.ts"], ["web/coupon.ts"]),
            ("coupon.test.js", ["coupon.py"], [])]
        for test, sources, expected in cases:
            with self.subTest(test=test):
                edges = scan.test_edges([source(name) for name in sources + [test]])
                self.assertEqual(
                    [e[3] for e in edges], ["%s tests %s" % (test, name) for name in expected])
                self.assertTrue(all(e[2] == 3 for e in edges))

    def test_same_folder_within_ten_minutes(self):
        for name, seconds, count in [("b.js", 600, 1), ("b.js", 601, 0), ("sub/b.js", 0, 0)]:
            with self.subTest(name=name, seconds=seconds):
                files = [source("a.js"), source(name, mtime=seconds)]
                self.assertEqual(len(scan.folder_edges(files)), count)
        self.assertEqual(scan.folder_edges([source("a.js"), source("b.js", mtime=None)]), [])


class GrouperTests(unittest.TestCase):
    def test_unrelated_files_stay_apart(self):
        groups = scan.group_files([source("a.js"), source("docs/b.md")])
        self.assertEqual([(g[0], g[2]) for g in groups], [("Other changes", [])])

    def test_one_folder_alone_does_not_join(self):
        groups = scan.group_files([source("a.js"), source("b.js")])
        self.assertEqual([g[0] for g in groups], ["Other changes"])

    def test_a_test_and_its_source_join_and_say_why(self):
        groups = scan.group_files(
            [source("coupon.js"), source("coupon.test.js"), source("z.md", mtime=5000)])
        self.assertEqual([g[0] for g in groups], ["coupon.js, coupon.test.js", "Other changes"])
        self.assertEqual(groups[0][2], [
            "coupon.test.js tests coupon.js",
            "coupon.js and coupon.test.js changed in one folder within 10 minutes"])

    def test_the_label_is_cut_to_sixty(self):
        long = "a" * 70
        groups = scan.group_files([source(long + ".js"), source(long + ".test.js")])
        self.assertEqual(groups[0][0], "a" * 60)

    def test_nothing_changed_no_groups(self):
        self.assertEqual(scan.group_files([]), [])


if __name__ == "__main__":
    unittest.main()
