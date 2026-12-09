import Foundation

/// Runs headless Claude Code with the user's own login (amendment A31). The prompt goes in on
/// stdin; the answer is `claude`'s JSON object.
public struct ClaudeRunner: AIRunning {
    /// Everything that keeps the run harmless: no tools, no hooks (so Diffloom's own hooks do
    /// not report the review as a session), no MCP servers, no skills, nothing saved. Not
    /// `--bare`, which would skip the keychain that holds the login.
    public static let arguments = [
        "-p", "--output-format", "json", "--tools", "",
        "--settings", #"{"disableAllHooks": true}"#,
        "--no-session-persistence", "--disable-slash-commands", "--strict-mcp-config",
    ]

    /// A login shell finds `claude` as Terminal does (a menu bar app has no PATH of its own).
    public static let launcher = ["/bin/zsh", "-lc", #"exec claude "$@""#, "claude"]

    public static var workFolder: URL {
        FileManager.default.temporaryDirectory.appending(path: "diffloom-ai-review")
    }

    private let command: [String]

    /// `command` is the launcher; tests give a script instead.
    public init(command: [String] = Self.launcher) { self.command = command }

    /// Writing to a process that has already exited must fail, not end the app.
    private static let ignoreBrokenPipe: Void = { signal(SIGPIPE, SIG_IGN) }()

    public func run(prompt: String, timeout: TimeInterval) throws(AIReviewError) -> String {
        _ = Self.ignoreBrokenPipe
        // An empty folder of its own, so no repository settings, instructions or hooks are
        // picked up. The same one every time: Claude Code keeps a record per folder, and a
        // new folder per review would leave a new record each time.
        let folder = Self.workFolder
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        } catch {
            throw .failed("no working folder")
        }

        let process = Process()
        process.executableURL = URL(filePath: command[0])
        process.arguments = Array(command.dropFirst()) + Self.arguments
        process.currentDirectoryURL = folder
        let input = Pipe(), output = Pipe(), errors = Pipe()
        process.standardInput = input
        process.standardOutput = output
        process.standardError = errors
        let finished = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in finished.signal() }
        do {
            try process.run()
        } catch {
            throw .notInstalled
        }

        // Read while it runs, or a full pipe would stop it.
        let out = Collected(), err = Collected()
        let group = DispatchGroup()
        for (pipe, box) in [(output, out), (errors, err)] {
            group.enter()
            DispatchQueue.global().async {
                box.data = (try? pipe.fileHandleForReading.readToEnd()) ?? Data()
                group.leave()
            }
        }
        DispatchQueue.global().async {
            try? input.fileHandleForWriting.write(contentsOf: Data(prompt.utf8))
            try? input.fileHandleForWriting.close()
        }

        guard finished.wait(timeout: .now() + timeout) == .success else {
            process.terminate()
            if finished.wait(timeout: .now() + 2) != .success { kill(process.processIdentifier, SIGKILL) }
            throw .timedOut
        }
        group.wait()
        let text = String(decoding: out.data, as: UTF8.self)
        guard process.terminationStatus == 0 else {
            let why = String(decoding: err.data, as: UTF8.self)
            if process.terminationStatus == 127 { throw .notInstalled }
            // `claude` reports a failure as JSON too, with the reason in `result`.
            do { _ = try Envelope.text(of: text) } catch .failed(let reason) { throw .failed(reason) } catch {}
            throw .failed(String(
                (why.isEmpty ? text : why).trimmingCharacters(in: .whitespacesAndNewlines).prefix(200)))
        }
        return text
    }
}

private final class Collected: @unchecked Sendable {
    var data = Data()
}
