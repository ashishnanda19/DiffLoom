import Foundation

public enum EditorError: Error, Equatable, CustomStringConvertible {
    case failed(String)
    case timedOut

    public var description: String {
        switch self {
        case .failed(let why): "The editor command failed: \(why)"
        case .timedOut: "The editor command did not finish."
        }
    }
}

/// Opening a file in the user's editor at a line.
public enum EditorCommand {
    public static let standard = "code -g {path}:{line}"

    /// The command with `{path}` and `{line}` filled in, each as one safe shell word. An
    /// empty setting means the standard one. Pure.
    public static func build(_ template: String, path: String, line: Int?) -> String {
        let text = template.trimmingCharacters(in: .whitespaces).isEmpty ? standard : template
        return text.replacingOccurrences(of: "{path}", with: Shell.quote(path))
            .replacingOccurrences(of: "{line}", with: String(max(line ?? 1, 1)))
    }

    /// Runs it in a login shell: a menu bar app has no PATH of its own, so `code` would not
    /// be found otherwise.
    public static func open(
        _ template: String, path: String, line: Int?, timeout: TimeInterval = 15
    ) throws(EditorError) {
        let process = Process()
        process.executableURL = URL(filePath: "/bin/zsh")
        process.arguments = ["-lc", build(template, path: path, line: line)]
        let errors = Pipe()
        process.standardError = errors
        process.standardOutput = FileHandle.nullDevice
        process.standardInput = FileHandle.nullDevice
        let finished = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in finished.signal() }
        do {
            try process.run()
        } catch {
            throw .failed(error.localizedDescription)
        }
        guard finished.wait(timeout: .now() + timeout) == .success else {
            process.terminate()
            throw .timedOut
        }
        guard process.terminationStatus == 0 else {
            let text = String(decoding: errors.fileHandleForReading.availableData, as: UTF8.self)
            throw .failed(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(200).description)
        }
    }
}
