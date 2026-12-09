import Foundation

public enum GitStatus: Equatable, Sendable {
    case found(String)
    /// The Command Line Tools are not installed; macOS's own `git` stub would start an
    /// installer instead of running.
    case needsCommandLineTools
    case broken(String)

    public var isReady: Bool {
        if case .found = self { return true }
        return false
    }
}

/// Finds out whether the `git` Diffloom runs (`/usr/bin/git`) will work.
public enum Toolchain {
    /// Runs a program and returns its exit code and output; nil when it cannot start.
    public typealias Run = @Sendable (_ path: String, _ arguments: [String]) -> (status: Int32, text: String)?

    /// Asks `xcode-select` first, so checking never makes macOS offer to install tools.
    public static func git(run: Run = Self.launch) -> GitStatus {
        guard let selected = run("/usr/bin/xcode-select", ["-p"]), selected.status == 0 else {
            return .needsCommandLineTools
        }
        guard let version = run("/usr/bin/git", ["--version"]), version.status == 0 else {
            return .broken("git did not run. Try: xcode-select --install")
        }
        return .found(version.text.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    public static let launch: Run = { path, arguments in
        let process = Process()
        process.executableURL = URL(filePath: path)
        process.arguments = arguments
        let output = Pipe()
        process.standardOutput = output
        process.standardError = output
        process.standardInput = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return nil }
        let data = (try? output.fileHandleForReading.readToEnd()) ?? Data()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self))
    }
}
