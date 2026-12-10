import Foundation

/// What the Overview page says at the top: one counts line and one status card.
public struct OverviewSummary: Equatable, Sendable {
    public enum Status: Equatable, Sendable {
        /// The listener is down: events wait in the spool.
        case notListening
        /// No agent has Diffloom's hooks yet.
        case noAgents
        /// Sessions are waiting on a permission or an answer.
        case needsYou(Int)
        /// Groups are done and not approved.
        case ready(Int)
        case allSet
    }

    public let line: String
    public let status: Status

    public var title: String {
        switch status {
        case .notListening: "Diffloom is not listening."
        case .noAgents: "Connect an agent to begin."
        case .needsYou(let count): count == 1 ? "A session needs you." : "\(count) sessions need you."
        case .ready(let count): count == 1 ? "A group is ready for review." : "\(count) groups are ready for review."
        case .allSet: "Everything is in place."
        }
    }

    public var detail: String {
        switch status {
        case .notListening: "Events are saved and arrive when it listens again."
        case .noAgents: "Diffloom hears Claude Code and Codex through a small hook in their settings."
        case .needsYou: "An agent is waiting for a permission or an answer in its terminal."
        case .ready: "Every session in it has finished."
        case .allSet: "Diffloom collects what your agents change and flags what needs a look."
        }
    }

    /// `agents` is how many agents have Diffloom's hooks installed. Sessions on the board
    /// prove an agent is heard, so they count as connected too.
    public static func make(board: ReviewBoard, agents: Int, listening: Bool, now: Date) -> OverviewSummary {
        let states = board.chips.map { SessionTracker.refresh($0.session, now: now).state }
        let waiting = states.filter { $0 == .needsYou }.count
        let working = states.filter { $0 == .working }.count
        let ready = board.readyCount

        var parts: [String] = []
        if ready > 0 { parts.append(ready == 1 ? "1 group ready" : "\(ready) groups ready") }
        if waiting > 0 { parts.append(waiting == 1 ? "1 session needs you" : "\(waiting) sessions need you") }
        if working > 0 { parts.append("\(working) working") }
        let line = parts.isEmpty ? "Nothing is waiting for you" : parts.joined(separator: " · ")

        let status: Status =
            if !listening { .notListening }
            else if agents == 0 && board.chips.isEmpty { .noAgents }
            else if waiting > 0 { .needsYou(waiting) }
            else if ready > 0 { .ready(ready) }
            else { .allSet }
        return OverviewSummary(line: line, status: status)
    }
}

/// The part of the day, for the greeting. The clock is passed in.
public enum DayPart: String, Sendable, CaseIterable {
    case morning
    case afternoon
    case evening

    public var greeting: String { "Good \(rawValue)" }

    /// Morning from 5:00, afternoon from 12:00, evening from 17:00 until 5:00.
    public static func of(_ date: Date, calendar: Calendar) -> DayPart {
        switch calendar.component(.hour, from: date) {
        case 5..<12: .morning
        case 12..<17: .afternoon
        default: .evening
        }
    }
}

/// Which agents count as connected: hooks found in their settings, or sessions heard from.
/// Hooks can also live in a project's own settings, which Diffloom does not read.
public enum Connection {
    public static func agents(installed: Set<Agent>, board: ReviewBoard) -> [Agent] {
        let heard = Set(board.chips.map(\.session.agent))
        return Agent.allCases.filter { installed.contains($0) || heard.contains($0) }
    }
}

extension HookTarget {
    /// The agent whose settings this is.
    public var agent: Agent {
        switch self {
        case .claude: .claude
        case .codex: .codex
        }
    }
}
