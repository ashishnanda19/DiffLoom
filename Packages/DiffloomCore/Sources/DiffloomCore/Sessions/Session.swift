import Foundation

public enum SessionState: String, Sendable, Codable, CaseIterable {
    case working
    case needsYou
    case done
    case ended
    case stale
}

/// One agent run in one folder.
public struct Session: Equatable, Sendable, Identifiable {
    public let id: String
    public let agent: Agent
    public let cwd: String
    /// The top of the working tree, and the git folder its project shares.
    public var repoRoot: String?
    public var commonDir: String?
    public var baselineCommit: String?
    public var startedAt: Date
    public var endedAt: Date?
    public var state: SessionState
    public var firstPrompt: String?
    public var lastEventAt: Date

    public init(
        id: String, agent: Agent, cwd: String, repoRoot: String? = nil,
        baselineCommit: String? = nil, startedAt: Date, endedAt: Date? = nil,
        state: SessionState, firstPrompt: String? = nil, lastEventAt: Date
    ) {
        self.commonDir = nil
        self.id = id
        self.agent = agent
        self.cwd = cwd
        self.repoRoot = repoRoot
        self.baselineCommit = baselineCommit
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.state = state
        self.firstPrompt = firstPrompt
        self.lastEventAt = lastEventAt
    }

    public var folderName: String {
        cwd.split(separator: "/").last.map(String.init) ?? cwd
    }
}
