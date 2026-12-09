import Foundation
import Testing

@testable import DiffloomCore

@Suite("Claude runner")
struct ClaudeRunnerTests {
    /// A stand-in for `claude`: a script, so nothing is sent anywhere.
    private func script(_ body: String) throws -> (runner: ClaudeRunner, folder: URL) {
        let folder = try temporaryFolder()
        let url = folder.appending(path: "fake-claude")
        try "#!/bin/sh\n\(body)\n".write(to: url, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: url.path)
        return (ClaudeRunner(command: [url.path]), folder)
    }

    @Test("the command line is harmless: print mode, JSON, no tools, no hooks, nothing saved")
    func arguments() {
        let args = ClaudeRunner.arguments
        #expect(args.first == "-p")
        #expect(args.contains("--output-format") && args[args.firstIndex(of: "--output-format")! + 1] == "json")
        #expect(args[args.firstIndex(of: "--tools")! + 1] == "")
        let settings = args[args.firstIndex(of: "--settings")! + 1]
        #expect((try? JSONSerialization.jsonObject(with: Data(settings.utf8)) as? [String: Bool])?["disableAllHooks"] == true)
        #expect(args.contains("--no-session-persistence"))
        #expect(args.contains("--disable-slash-commands"))
        #expect(args.contains("--strict-mcp-config"))
        // The login lives in the keychain, which --bare would skip.
        #expect(!args.contains("--bare"))
        #expect(!args.contains("--dangerously-skip-permissions"))
        #expect(ClaudeRunner.launcher.prefix(2) == ["/bin/zsh", "-lc"])
    }

    @Test("the prompt goes in on stdin, in a new empty folder, with exactly those arguments")
    func contract() throws {
        let (runner, folder) = try script(
            """
            pwd -P > "$(dirname "$0")/cwd"
            ls -A . > "$(dirname "$0")/listing"
            for a in "$@"; do printf '%s\\n' "$a"; done > "$(dirname "$0")/args"
            cat > "$(dirname "$0")/stdin"
            printf '%s' '{"is_error":false,"result":"[]"}'
            """)
        // Bigger than a pipe buffer, so reading and writing must overlap.
        let prompt = String(repeating: "line of the prompt\n", count: 30_000)

        let output = try runner.run(prompt: prompt, timeout: 20)

        #expect(output == #"{"is_error":false,"result":"[]"}"#)
        #expect(try String(contentsOf: folder.appending(path: "stdin"), encoding: .utf8) == prompt)
        let args = try String(contentsOf: folder.appending(path: "args"), encoding: .utf8)
            .split(separator: "\n", omittingEmptySubsequences: false).dropLast().map(String.init)
        #expect(args == ClaudeRunner.arguments)
        let cwd = try String(contentsOf: folder.appending(path: "cwd"), encoding: .utf8)
        #expect(cwd.contains("diffloom-ai-review"))
        #expect(!cwd.contains(repositoryRoot.lastPathComponent))
        #expect(try String(contentsOf: folder.appending(path: "listing"), encoding: .utf8).isEmpty)
        // The same empty folder is reused, so Claude Code keeps one record, not one per run.
        _ = try runner.run(prompt: "again", timeout: 20)
        let again = try String(contentsOf: folder.appending(path: "cwd"), encoding: .utf8)
        #expect(again == cwd)
        #expect(try FileManager.default.contentsOfDirectory(atPath: ClaudeRunner.workFolder.path).isEmpty)
    }

    @Test("a run that takes too long is stopped")
    func timeout() throws {
        let (runner, _) = try script("cat > /dev/null\nexec sleep 30")
        let start = ContinuousClock.now
        #expect(throws: AIReviewError.timedOut) { _ = try runner.run(prompt: "x", timeout: 0.5) }
        #expect(ContinuousClock.now - start < .seconds(10))
    }

    @Test("exit status 127 and a missing program mean Claude Code is not installed")
    func notInstalled() throws {
        let (runner, _) = try script("cat > /dev/null\necho 'zsh: command not found: claude' >&2\nexit 127")
        #expect(throws: AIReviewError.notInstalled) { _ = try runner.run(prompt: "x", timeout: 10) }
        let missing = ClaudeRunner(command: ["/nonexistent/claude"])
        #expect(throws: AIReviewError.notInstalled) { _ = try missing.run(prompt: "x", timeout: 10) }
    }

    @Test("a failure says why, from stderr or from claude's own JSON error")
    func failure() throws {
        let (plain, _) = try script("cat > /dev/null\necho boom >&2\nexit 3")
        #expect(throws: AIReviewError.failed("boom")) { _ = try plain.run(prompt: "x", timeout: 10) }
        let (json, _) = try script(
            "cat > /dev/null\nprintf '%s' '{\"is_error\":true,\"result\":\"Not logged in\"}'\nexit 1")
        #expect(throws: AIReviewError.failed("Not logged in")) { _ = try json.run(prompt: "x", timeout: 10) }
    }

    @Test("a program that exits without reading the prompt does not crash the app")
    func brokenPipe() throws {
        let (runner, _) = try script("printf '%s' '{\"result\":\"[]\"}'\nexit 0")
        let big = String(repeating: "x", count: 5_000_000)
        #expect(try runner.run(prompt: big, timeout: 20).contains("result"))
    }
}
