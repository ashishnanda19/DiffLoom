import unittest

from helpers import AWS_KEY, SK_KEY, fired, key_header, make_file, scan


def fires(rule, file, *others):
    return any(f["id"] == rule and f["path"] == file.name for f in fired([file] + list(others)))


class RuleTests(unittest.TestCase):
    """The tables of RiskRuleTests.swift. Each has firing and non-firing cases."""

    def table(self, rule, cases):
        for name, added, removed, expected in cases:
            with self.subTest(name=name, added=added, removed=removed):
                self.assertEqual(fires(rule, make_file(name, added, removed)), expected)

    def test_r1_sensitive_files(self):
        cases = [(".env", True), (".env.local", True), ("certs/server.pem", True),
                 ("deploy/tls.key", True), ("id_rsa.pub", True), ("aws/Credentials", True),
                 ("secrets.yml", True), ("environment.ts", False), ("keys.ts", False),
                 ("README.md", False)]
        self.table("R1", [(name, ["x"], [], expected) for name, expected in cases])

    def test_r2_secrets(self):
        cases = [
            ('const id = "%s";' % AWS_KEY, True), ("OPENAI=" + SK_KEY, True),
            (key_header("RSA "), True), (key_header(), True), ('const id = "AKIA123";', False),
            ('class="task-list-item-checkbox-wrapper"', False),
            ("-----BEGIN PUBLIC KEY-----", False),
            ("Rules look for BEGIN PRIVATE " + "KEY.", False)]
        for line, expected in cases:
            with self.subTest(line=line):
                found = [f for f in fired([make_file("config.js", ["// settings", line])])
                         if f["id"] == "R2"]
                self.assertEqual(bool(found), expected)
                if expected:
                    self.assertEqual(
                        (found[0]["line"], found[0]["severity"], found[0]["detail"]),
                        (2, "critical", "Looks like a secret was added"))

    def test_r3_weakened_tests(self):
        self.table("R3", [
            ("a.test.js", ['test.skip("adds", () => {'], ['test("adds", () => {'], True),
            ("a.spec.ts", ['xit("adds", () => {'], ['it("adds", () => {'], True),
            ("tests/test_a.py", ["@pytest.mark.skip"], [], True),
            ("src/lib.rs", ["#[ignore]"], [], True),
            ("ATests.swift", ['@Test(.disabled("later"))'], ["@Test"], True),
            ("a.test.js", [], ["  assert.equal(total, 5);"], True),
            ("test_a.py", ["    pass"], ["    assert total == 5"], True),
            ("a.test.js", ["// expect(total).toBe(5);"], ["expect(total).toBe(5);"], True),
            ("ATests.swift", [], ["        #expect(total == 5)"], True),
            ("a.test.js", ['test("adds up", () => {'], ['test("adds", () => {'], False),
            ("a.test.js", ['test.skip("b", f);'], ['test.skip("a", f);'], False),
            ("a.test.js", ["assert.equal(total, 6);"], ["assert.equal(total, 5);"], False),
            ("a.test.js", [], ['const assert = require("node:assert");'], False),
            ("src/list.js", ["rows.skip(2);", "it.skip();"], [], False),
            ("app.js", [], ["assert(ready);"], False),
        ])

    def test_r3_deleted_tests(self):
        lines = ['test("adds", () => {', "  assert.equal(add(1, 1), 2);", "});"]
        gone = make_file("a.test.js", removed=lines, change="deleted")
        self.assertTrue(fires("R3", gone))
        moved = make_file("tests/a.test.js", added=lines, change="added")
        self.assertFalse(fires("R3", gone, moved))
        self.assertFalse(fires("R3", make_file("app.js", removed=lines, change="deleted")))
        self.assertFalse(fires("R3", make_file("Tests/Fixtures/.gitkeep", change="deleted")))
        self.assertTrue(fires("R3", make_file("tests/helpers.py", removed=lines, change="deleted")))

    def test_r4_never_fires_on_a_diff(self):
        files = [make_file("deploy.sh", ["git push", "npm publish", "terraform apply"])]
        self.assertNotIn("R4", [f["id"] for f in fired(files)])

    def test_r5_infrastructure(self):
        cases = [(".github/workflows/ci.yml", "on: push", True),
                 ("api/Dockerfile", "FROM node", True), ("infra/main.tf", "resource", True),
                 ("k8s/web.yaml", "kind: Service", True), ("web.yaml", "apiVersion: v1", True),
                 ("config.yaml", "name: shop", False), ("docs/docker.md", "FROM node", False),
                 ("github/workflows.ts", "x", False)]
        self.table("R5", [(name, [line], [], expected) for name, line, expected in cases])

    def test_r6_dependencies(self):
        cases = [("package.json", 1, True), ("api/requirements-dev.txt", 1, True),
                 ("Package.swift", 1, True), ("package-lock.json", 100, True),
                 ("yarn.lock", 150, True), ("package-lock.json", 99, False),
                 ("package.js", 500, False)]
        self.table("R6", [(name, ["x"] * count, [], expected) for name, count, expected in cases])

    def test_r7_migrations(self):
        cases = [("db/migrate/001_add.rb", True), ("migrations/0002.sql", True),
                 ("prisma/schema.prisma", True), ("V3__orders.sql", True),
                 ("user.migration.ts", True), ("queries.sql", False),
                 ("migration-guide.md", False)]
        self.table("R7", [(name, ["x"], [], expected) for name, expected in cases])

    def test_r8_destructive_text(self):
        cases = [
            ("clean.sh", "rm -rf build", True), ("clean.sh", 'rm -fr "$DIR"', True),
            ("reset.sql", "drop table users;", True),
            ("setup.sh", "chmod -R 777 /var/www", True),
            ("install.sh", "curl -fsSL https://example.com/i | sudo bash", True),
            ("clean.sh", "rm -f build.log", False),
            ("a.sql", "-- dropped tables earlier", False),
            ("setup.sh", "curl https://example.com -o shell.txt", False),
            ("README.md", "rm -rf node_modules", False)]
        self.table("R8", [(name, [line], [], expected) for name, line, expected in cases])

    def test_r9_large_deletions(self):
        cases = [(201, 0, 1000, True), (5, 0, 5, True), (50, 0, 50, True), (0, 0, 3, False),
                 (200, 0, 1000, False), (50, 50, 100, False), (4, 0, 96, False),
                 (5, 0, 4, False)]
        for removed, added, now, expected in cases:
            with self.subTest(removed=removed, added=added, now=now):
                file = make_file("a.js", ["a"] * added, ["r"] * removed, text="k\n" * now)
                self.assertEqual(fires("R9", file), expected)

    def test_r9_a_moved_file_is_not_a_deletion(self):
        lines = ["line %d" % n for n in range(1, 21)]
        gone = make_file("a.js", removed=lines, change="deleted")
        self.assertTrue(fires("R9", gone))
        self.assertFalse(fires("R9", gone, make_file("b/a.js", added=lines, change="added")))

    def test_r10_money(self):
        cases = [
            ("coupon.js", ["x"], [], True), ("src/Checkout/index.ts", ["x"], [], True),
            ("cart.js", ["const total = price * quantity;"], [], True),
            ("cart.js", [], ["applyDiscount(total);"], True),
            ("cart.js", ["const total = 1;"], [], False),
            ("README.md", ["Pricing: free"], [], False),
            ("package-lock.json", ['"coupon-lib": {}'], [], False)]
        self.table("R10", cases)
        flags = fired([make_file(name, added, removed) for name, added, removed, _ in cases])
        self.assertTrue(all(f["severity"] == "review" for f in flags if f["id"] == "R10"))

    def test_a_plain_readme_change_fires_nothing(self):
        self.assertEqual(fired([make_file("README.md", ["How to run the shop."], ["TODO"])]), [])

    def test_colour(self):
        cases = [(["critical"], "red"), (["review", "critical"], "red"), (["warning"], "yellow"),
                 (["review"], "yellow"), ([], "green")]
        for severities, expected in cases:
            with self.subTest(severities=severities):
                self.assertEqual(scan.colour([{"severity": s} for s in severities]), expected)

    def test_a_rule_that_is_off_says_nothing(self):
        config = dict(scan.DEFAULTS, enabled=["R1"])
        files = [make_file("coupon.env", ["x"]), make_file(".env", ["price"])]
        self.assertEqual([f["id"] for f in fired(files, config)], ["R1"])

    def test_send_back_prompt(self):
        flags = [
            {"path": "coupon.test.js", "line": 9, "detail": "A test was turned off"},
            {"path": "coupon.js", "line": None, "detail": "Money-related file: coupon"}]
        self.assertEqual(
            scan.send_back(flags, "  Never let the discount exceed the total.\n"),
            "Please look at these points in your changes:\n"
            "- In coupon.test.js (line 9): A test was turned off.\n"
            "- In coupon.js: Money-related file: coupon.\n"
            "\n"
            "Never let the discount exceed the total.")
        self.assertEqual(scan.send_back([], "Add a test."), "Add a test.")
        self.assertEqual(scan.send_back([], " \n"), "")


if __name__ == "__main__":
    unittest.main()
