import Foundation

/// One agent event in the shape of docs/SPEC.md, whichever vendor sent it.
public struct NormalizedEvent: Equatable, Sendable {
    public enum Kind: String, Sendable, Codable {
        case sessionStart = "session_start"
        case prompt
        case preToolUse = "pre_tool_use"
        case postToolUse = "post_tool_use"
        case needsInput = "needs_input"
        case stop
        case sessionEnd = "session_end"
    }

    public enum Tool: String, Sendable, Codable {
        case edit, shell, other
    }

    /// One block an edit changed (amendment A8): at line `start` of the new file,
    /// `removed` old lines gave way to `count` new ones. Untouched lines are not in it.
    public struct LineRange: Equatable, Sendable, Codable {
        public let start: Int
        public let count: Int
        /// Nil in records from before Phase 4, whose ranges include untouched lines.
        public let removed: Int?

        public init(start: Int, count: Int, removed: Int? = 0) {
            self.start = start
            self.count = count
            self.removed = removed
        }

        /// An edit whose lines are not known (a Codex patch has no line numbers). The
        /// overlap check treats it like a shell command: the file changed, where is unknown.
        public static let unknown = LineRange(start: 1, count: 0, removed: nil)
    }

    public struct Edit: Equatable, Sendable, Codable {
        public let old: String?
        public let new: String?
        public let ranges: [LineRange]

        public init(old: String?, new: String?, ranges: [LineRange] = []) {
            self.old = old
            self.new = new
            self.ranges = ranges
        }
    }

    public let agent: Agent
    public let sessionID: String
    public let turnID: String?
    public let event: Kind
    public let time: Date
    public let cwd: String
    /// Resolved by the git layer in Phase 3.
    public let repoRoot: String?
    public let tool: Tool?
    public let toolName: String?
    /// Absolute paths until the repository root is known.
    public let files: [String]
    public let command: String?
    public let prompt: String?
    public let edit: Edit?

    public init(
        agent: Agent, sessionID: String, turnID: String? = nil, event: Kind, time: Date,
        cwd: String, repoRoot: String? = nil, tool: Tool? = nil, toolName: String? = nil,
        files: [String] = [], command: String? = nil, prompt: String? = nil, edit: Edit? = nil
    ) {
        self.agent = agent
        self.sessionID = sessionID
        self.turnID = turnID
        self.event = event
        self.time = time
        self.cwd = cwd
        self.repoRoot = repoRoot
        self.tool = tool
        self.toolName = toolName
        self.files = files
        self.command = command
        self.prompt = prompt
        self.edit = edit
    }
}

extension NormalizedEvent {
    /// The same event with its file paths replaced.
    public func with(files: [String]) -> NormalizedEvent {
        NormalizedEvent(
            agent: agent, sessionID: sessionID, turnID: turnID, event: event, time: time, cwd: cwd,
            repoRoot: repoRoot, tool: tool, toolName: toolName, files: files, command: command,
            prompt: prompt, edit: edit)
    }
}

extension NormalizedEvent: Codable {
    private enum Key: String, CodingKey {
        case v, agent, event, ts, cwd, tool, files, command, prompt, edit
        case sessionID = "session_id"
        case turnID = "turn_id"
        case repoRoot = "repo_root"
        case toolName = "tool_name"
    }

    private static var timeStyle: Date.ISO8601FormatStyle {
        Date.ISO8601FormatStyle(includingFractionalSeconds: true)
    }

    /// Every key of the spec is written, with null where there is no value.
    public func encode(to encoder: any Encoder) throws {
        var box = encoder.container(keyedBy: Key.self)
        try box.encode(1, forKey: .v)
        try box.encode(agent, forKey: .agent)
        try box.encode(sessionID, forKey: .sessionID)
        try box.encode(turnID, forKey: .turnID)
        try box.encode(event, forKey: .event)
        try box.encode(time.formatted(Self.timeStyle), forKey: .ts)
        try box.encode(cwd, forKey: .cwd)
        try box.encode(repoRoot, forKey: .repoRoot)
        try box.encode(tool, forKey: .tool)
        try box.encode(toolName, forKey: .toolName)
        try box.encode(files, forKey: .files)
        try box.encode(command, forKey: .command)
        try box.encode(prompt, forKey: .prompt)
        try box.encode(edit, forKey: .edit)
    }

    public init(from decoder: any Decoder) throws {
        let box = try decoder.container(keyedBy: Key.self)
        let stamp = try box.decode(String.self, forKey: .ts)
        self.init(
            agent: try box.decode(Agent.self, forKey: .agent),
            sessionID: try box.decode(String.self, forKey: .sessionID),
            turnID: try box.decodeIfPresent(String.self, forKey: .turnID),
            event: try box.decode(Kind.self, forKey: .event),
            time: try Self.timeStyle.parse(stamp),
            cwd: try box.decode(String.self, forKey: .cwd),
            repoRoot: try box.decodeIfPresent(String.self, forKey: .repoRoot),
            tool: try box.decodeIfPresent(Tool.self, forKey: .tool),
            toolName: try box.decodeIfPresent(String.self, forKey: .toolName),
            files: try box.decode([String].self, forKey: .files),
            command: try box.decodeIfPresent(String.self, forKey: .command),
            prompt: try box.decodeIfPresent(String.self, forKey: .prompt),
            edit: try box.decodeIfPresent(Edit.self, forKey: .edit))
    }
}
