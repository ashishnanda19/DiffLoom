import Foundation
import Testing

@testable import DiffloomCore

@Suite("Publishing commands")
struct CommandRuleTests {
    @Test("what a command line really runs", arguments: [
        ("git push", ["git push"]),
        ("cd api && git push origin main", ["git push"]),
        ("git -C ../shop -c a=b push --force", ["git push"]),
        ("CI=1 npm publish --access public", ["npm publish"]),
        ("sudo /usr/local/bin/terraform -chdir=infra apply -auto-approve", ["terraform apply"]),
        ("bash -lc 'npm test; git push'", ["git push"]),
        ("docker build . || docker push shop:1", ["docker push"]),
        ("gh release create v1", ["gh release create"]),
        ("git status\ngit push", ["git push"]),
        ("grep a <<< \"text\"\ngit push", ["git push"]),
        ("echo $((1<<2))\ngit push", ["git push"]),
        ("if git push; then echo done; fi", ["git push"]),
        ("echo \"git push\"", []),
        ("git commit -m \"then git push\"", []),
        ("# git push", []),
        ("git push --dry-run", []),
        ("git push -n", []),
        ("git log --grep push", []),
        ("terraform plan", []),
        ("cat > notes <<'EOF'\ngit push\nEOF\nls", []),
        ("git commit -m \"$(cat <<EOF\nnpm publish\nEOF\n)\"", []),
    ])
    func published(line: String, expected: [String]) {
        #expect(CommandRule.published(line, RiskConfig().publishCommands) == expected)
    }

    @Test("ran is critical, refused or failed is a warning")
    func severity() {
        let flags = CommandRule.flags([
            ShellCommand(sessionID: "a", command: "git push", ran: true),
            ShellCommand(sessionID: "a", command: "git push -u origin x", ran: true),
            ShellCommand(sessionID: "b", command: "npm publish", ran: false),
        ])
        #expect(flags.map(\.message) == ["Ran git push", "Tried to run npm publish"])
        #expect(flags.map(\.severity) == [.critical, .warning])
        #expect(flags.map(\.sessionID) == ["a", "b"])
    }

    @Test("commands are read from the session's events")
    func stored() throws {
        let player = try Player()
        let cwd = try temporaryFolder().path
        func send(_ name: String, _ command: String? = nil) throws {
            try player.send(
                name, cwd: cwd, file: command == nil ? nil : "",
                input: command.map { ["command": $0] } ?? [:])
        }
        try send("pre_tool_use_bash", "git push")
        try send("post_tool_use_bash", "git push")
        try send("pre_tool_use_bash", "npm publish")
        // Still waiting for an answer: not reported yet.
        #expect(try player.database.commands(sessionID: "s").map(\.command) == ["git push"])
        try send("stop")
        let commands = try player.database.commands(sessionID: "s")
        #expect(commands.map(\.command) == ["git push", "npm publish"])
        #expect(commands.map(\.ran) == [true, false])
    }
}
