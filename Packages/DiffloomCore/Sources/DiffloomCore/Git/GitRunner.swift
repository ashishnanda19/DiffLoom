import Foundation

public struct GitResult: Equatable, Sendable {
    public let output: Data
    public let errorText: String
    public let status: Int32

    public init(output: Data, errorText: String = "", status: Int32 = 0) {
        self.output = output
        self.errorText = errorText
        self.status = status
    }

    public var text: String { String(decoding: output, as: UTF8.self) }
}

public enum GitError: Error, Equatable {
    case cannotLaunch(String)
    case timedOut
}

/// Runs git. A protocol, so tests can stand in for it.
public protocol GitRunning: Sendable {
    func run(_ arguments: [String], in directory: String, timeout: TimeInterval) throws(GitError)
        -> GitResult
}

/// The git binary, run so that it only reads: no index refresh, and none of the hooks or
/// file watchers a repository may configure.
public struct GitRunner: GitRunning {
    private static let safety = [
        "--no-optional-locks", "-c", "core.fsmonitor=false", "-c", "core.hooksPath=/dev/null",
        "-c", "core.quotepath=false",
    ]
    private let executable: String

    public init(executable: String = "/usr/bin/git") {
        self.executable = executable
    }

    public func run(_ arguments: [String], in directory: String, timeout: TimeInterval)
        throws(GitError) -> GitResult
    {
        let process = Process()
        process.executableURL = URL(filePath: executable)
        process.arguments = Self.safety + arguments
        process.currentDirectoryURL = URL(filePath: directory)
        var environment = ProcessInfo.processInfo.environment
        for name in ["GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE", "GIT_EXTERNAL_DIFF"] {
            environment[name] = nil
        }
        environment["GIT_OPTIONAL_LOCKS"] = "0"
        environment["GIT_TERMINAL_PROMPT"] = "0"
        process.environment = environment

        let output = Pipe()
        let errors = Pipe()
        process.standardOutput = output
        process.standardError = errors
        process.standardInput = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            throw .cannotLaunch(error.localizedDescription)
        }

        // Both pipes are drained while git runs, so a large diff cannot stall it. Each
        // reader has its own thread: borrowing from the shared pool can deadlock when
        // several callers are waiting at once.
        let collected = [Collected(), Collected()]
        let finished = DispatchSemaphore(value: 0)
        for (pipe, box) in zip([output, errors], collected) {
            let handle = pipe.fileHandleForReading
            Thread.detachNewThread {
                box.data = (try? handle.readToEnd()) ?? Data()
                finished.signal()
            }
        }
        // The pipes close when git exits.
        let deadline = DispatchTime.now() + timeout
        for _ in collected where finished.wait(timeout: deadline) != .success {
            process.terminate()
            throw .timedOut
        }
        process.waitUntilExit()
        return GitResult(
            output: collected[0].data,
            errorText: String(decoding: collected[1].data, as: UTF8.self),
            status: process.terminationStatus)
    }
}

/// Written by one reader and read only after the group has finished.
private final class Collected: @unchecked Sendable {
    var data = Data()
}
