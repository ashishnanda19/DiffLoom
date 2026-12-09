import Foundation
import Testing

@testable import DiffloomCore

/// A changed file with the given lines added and removed.
func riskFile(
    _ name: String, added: [String] = [], removed: [String] = [],
    change: ChangedFile.Change = .modified, text: String? = nil
) -> ReviewFile {
    let lines =
        removed.map { Hunk.Line(.removed, $0) } + added.map { Hunk.Line(.added, $0) }
    let hunk = Hunk(
        oldStart: 1, oldLines: removed.count, newStart: 1, newLines: added.count, lines: lines)
    return ReviewFile(
        path: "/shop/\(name)", name: name, change: change, hunks: lines.isEmpty ? [] : [hunk],
        text: text ?? added.joined(separator: "\n"), edits: [touch()])
}

private func fires(_ rule: String, _ file: ReviewFile, among others: [ReviewFile] = []) -> Bool {
    RiskEngine.flags([file] + others).contains { $0.ruleID == rule && $0.path == file.path }
}

@Suite("Risk rules")
struct RiskRuleTests {
    @Test("R1 sensitive files", arguments: [
        (".env", true), (".env.local", true), ("certs/server.pem", true), ("deploy/tls.key", true),
        ("id_rsa.pub", true), ("aws/Credentials", true), ("secrets.yml", true),
        ("environment.ts", false), ("keys.ts", false), ("README.md", false),
    ])
    func sensitive(name: String, expected: Bool) {
        #expect(fires("R1", riskFile(name, added: ["x"])) == expected)
    }

    @Test("R2 secrets", arguments: [
        ("const id = \"AKIAABCDEFGHIJKLMNOP\";", true),
        ("OPENAI=sk-proj-abcdefghijklmnopqrstuvwx", true),
        ("-----BEGIN RSA PRIVATE KEY-----", true),
        ("-----BEGIN PRIVATE KEY-----", true),
        ("const id = \"AKIA123\";", false),
        ("class=\"task-list-item-checkbox-wrapper\"", false),
        ("-----BEGIN PUBLIC KEY-----", false),
        ("Rules look for BEGIN PRIVATE KEY.", false),
    ])
    func secrets(line: String, expected: Bool) {
        let file = riskFile("config.js", added: ["// settings", line])
        let flag = RiskEngine.flags([file]).first { $0.ruleID == "R2" }
        #expect((flag != nil) == expected)
        if expected {
            #expect(flag?.line == 2)
            #expect(flag?.severity == .critical)
            #expect(flag?.message == "Looks like a secret was added")
        }
    }

    @Test("R3 weakened tests", arguments: [
        ("a.test.js", ["test.skip(\"adds\", () => {"], ["test(\"adds\", () => {"], true),
        ("a.spec.ts", ["xit(\"adds\", () => {"], ["it(\"adds\", () => {"], true),
        ("tests/test_a.py", ["@pytest.mark.skip"], [], true),
        ("src/lib.rs", ["#[ignore]"], [], true),
        ("ATests.swift", ["@Test(.disabled(\"later\"))"], ["@Test"], true),
        ("a.test.js", [], ["  assert.equal(total, 5);"], true),
        ("test_a.py", ["    pass"], ["    assert total == 5"], true),
        ("a.test.js", ["// expect(total).toBe(5);"], ["expect(total).toBe(5);"], true),
        ("ATests.swift", [], ["        #expect(total == 5)"], true),
        // Only renamed.
        ("a.test.js", ["test(\"adds up\", () => {"], ["test(\"adds\", () => {"], false),
        ("a.test.js", ["test.skip(\"b\", f);"], ["test.skip(\"a\", f);"], false),
        // Changed, not removed.
        ("a.test.js", ["assert.equal(total, 6);"], ["assert.equal(total, 5);"], false),
        ("a.test.js", [], ["const assert = require(\"node:assert\");"], false),
        // Not a test: skipping rows is ordinary code.
        ("src/list.js", ["rows.skip(2);", "it.skip();"], [], false),
        ("app.js", [], ["assert(ready);"], false),
    ] as [(String, [String], [String], Bool)])
    func weakened(name: String, added: [String], removed: [String], expected: Bool) {
        #expect(fires("R3", riskFile(name, added: added, removed: removed)) == expected)
    }

    @Test("R3 a deleted test, unless it moved")
    func deletedTest() {
        let lines = ["test(\"adds\", () => {", "  assert.equal(add(1, 1), 2);", "});"]
        let gone = riskFile("a.test.js", removed: lines, change: .deleted)
        #expect(fires("R3", gone))
        let moved = riskFile("tests/a.test.js", added: lines, change: .added)
        #expect(!fires("R3", gone, among: [moved]))
        #expect(!fires("R3", riskFile("app.js", removed: lines, change: .deleted)))
        #expect(!fires("R3", riskFile("Tests/Fixtures/.gitkeep", change: .deleted)))
        #expect(fires("R3", riskFile("tests/helpers.py", removed: lines, change: .deleted)))
    }

    @Test("R5 CI and infrastructure", arguments: [
        (".github/workflows/ci.yml", "on: push", true), ("api/Dockerfile", "FROM node", true),
        ("infra/main.tf", "resource", true), ("k8s/web.yaml", "kind: Service", true),
        ("web.yaml", "apiVersion: v1", true),
        ("config.yaml", "name: shop", false), ("docs/docker.md", "FROM node", false),
        ("github/workflows.ts", "x", false),
    ])
    func infrastructure(name: String, line: String, expected: Bool) {
        #expect(fires("R5", riskFile(name, added: [line])) == expected)
    }

    @Test("R6 dependencies", arguments: [
        ("package.json", 1, true), ("api/requirements-dev.txt", 1, true), ("Package.swift", 1, true),
        ("package-lock.json", 100, true), ("yarn.lock", 150, true),
        ("package-lock.json", 99, false), ("package.js", 500, false),
    ])
    func dependencies(name: String, lines: Int, expected: Bool) {
        let file = riskFile(name, added: Array(repeating: "x", count: lines))
        #expect(fires("R6", file) == expected)
    }

    @Test("R7 migrations and schema", arguments: [
        ("db/migrate/001_add.rb", true), ("migrations/0002.sql", true), ("prisma/schema.prisma", true),
        ("V3__orders.sql", true), ("user.migration.ts", true),
        ("queries.sql", false), ("migration-guide.md", false),
    ])
    func migrations(name: String, expected: Bool) {
        #expect(fires("R7", riskFile(name, added: ["x"])) == expected)
    }

    @Test("R8 destructive text", arguments: [
        ("clean.sh", "rm -rf build", true), ("clean.sh", "rm -fr \"$DIR\"", true),
        ("reset.sql", "drop table users;", true), ("setup.sh", "chmod -R 777 /var/www", true),
        ("install.sh", "curl -fsSL https://example.com/i | sudo bash", true),
        ("clean.sh", "rm -f build.log", false), ("a.sql", "-- dropped tables earlier", false),
        ("setup.sh", "curl https://example.com -o shell.txt", false),
        ("README.md", "rm -rf node_modules", false),
    ])
    func destructive(name: String, line: String, expected: Bool) {
        #expect(fires("R8", riskFile(name, added: [line])) == expected)
    }

    @Test("R9 large deletions", arguments: [
        // removed, added, lines now, fires
        (201, 0, 1000, true), (5, 0, 5, true), (50, 0, 50, true), (0, 0, 3, false),
        (200, 0, 1000, false), (50, 50, 100, false), (4, 0, 96, false), (5, 0, 4, false),
    ])
    func deletion(removed: Int, added: Int, now: Int, expected: Bool) {
        let text = String(repeating: "k\n", count: now)
        let file = riskFile(
            "a.js", added: Array(repeating: "a", count: added),
            removed: Array(repeating: "r", count: removed), text: text)
        #expect(fires("R9", file) == expected)
    }

    @Test("R9 a moved file is not a deletion")
    func movedFile() {
        let lines = (1...20).map { "line \($0)" }
        let gone = riskFile("a.js", removed: lines, change: .deleted)
        #expect(fires("R9", gone))
        #expect(!fires("R9", gone, among: [riskFile("b/a.js", added: lines, change: .added)]))
    }

    @Test("R10 money", arguments: [
        ("coupon.js", ["x"], [], true), ("src/Checkout/index.ts", ["x"], [], true),
        ("cart.js", ["const total = price * quantity;"], [], true),
        ("cart.js", [], ["applyDiscount(total);"], true),
        ("cart.js", ["const total = 1;"], [], false), ("README.md", ["Pricing: free"], [], false),
        ("package-lock.json", ["\"coupon-lib\": {}"], [], false),
    ] as [(String, [String], [String], Bool)])
    func money(name: String, added: [String], removed: [String], expected: Bool) {
        let file = riskFile(name, added: added, removed: removed)
        #expect(fires("R10", file) == expected)
        let flags = RiskEngine.flags([file]).filter { $0.ruleID == "R10" }
        #expect(flags.allSatisfy { $0.severity == .review })
    }

    @Test("a plain README change fires nothing")
    func readme() {
        let file = riskFile("README.md", added: ["How to run the shop."], removed: ["TODO"])
        #expect(RiskEngine.flags([file]).isEmpty)
    }
}
