import DiffloomCore
import Foundation

public enum SimError: Error, Equatable, CustomStringConvertible {
    case unreadable(String)
    case badStep(Int)
    case badPath(String)
    case notSandbox(String)
    case git(String)

    public var description: String {
        switch self {
        case .unreadable(let file): "Cannot read \(file)"
        case .badStep(let number): "Step \(number) of the scenario is incomplete"
        case .badPath(let path): "A scenario may only change files inside the sandbox: \(path)"
        case .notSandbox(let why): "Refusing to reset this folder: \(why)"
        case .git(let message): "git failed: \(message)"
        }
    }
}

/// An ordered list of things fake agents do. A step is an event from a session, or a
/// file written into the sandbox.
public struct Scenario: Codable, Equatable, Sendable {
    public struct Step: Codable, Equatable, Sendable {
        public var session: String?
        /// `session_start`, `prompt`, `pre_tool_use`, `post_tool_use`, `needs_input`,
        /// `stop` or `session_end`.
        public var event: String?
        /// The prompt's text.
        public var text: String?
        /// A tool event is about a file or a command.
        public var file: String?
        public var command: String?
        /// A file action: its path, and its content line by line.
        public var write: String?
        public var content: [String]?
        /// Seconds to wait after this step, instead of the run's delay.
        public var delay: Double?
    }

    public struct Setup: Codable, Equatable, Sendable {
        /// Files removed before the sessions start, so one can create them.
        public var delete: [String]
    }

    public var about: String
    /// Which sandbox repository it plays in: `"acme"` is `sandbox-acme`, whose first commit
    /// is "Initial acme". Without it, the small `sandbox-shop`.
    public var sandbox: String?
    /// Sessions run by Codex, by letter, as `"B": "codex"`. The others are Claude Code.
    public var agents: [String: String]?
    public var setup: Setup?
    public var steps: [Step]

    public static func load(_ url: URL) throws(SimError) -> Scenario {
        guard let data = FileManager.default.contents(atPath: url.path),
            let scenario = try? JSONDecoder().decode(Scenario.self, from: data)
        else { throw .unreadable(url.path) }
        return scenario
    }

    public var sandboxName: String { sandbox ?? "shop" }

    public func agent(of session: String) -> Agent {
        agents?[session] == "codex" ? .codex : .claude
    }

    /// The session letters, in order of appearance.
    public var sessions: [String] {
        steps.compactMap(\.session).reduce(into: []) { names, name in
            if !names.contains(name) { names.append(name) }
        }
    }

    public static func text(_ lines: [String]) -> String {
        lines.map { $0 + "\n" }.joined()
    }

    /// A path inside the sandbox, refusing anything that would leave it.
    public static func url(_ path: String, in sandbox: URL) throws(SimError) -> URL {
        let parts = path.split(separator: "/", omittingEmptySubsequences: false)
        guard !path.hasPrefix("/"), !parts.contains(".."), !parts.contains(".git"), !path.isEmpty
        else { throw .badPath(path) }
        return sandbox.appending(path: path)
    }
}
