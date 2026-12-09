import DiffloomCore
import Foundation

/// What Diffloom made of a scenario, in the shape of its expected file.
public struct Outcome: Codable, Equatable, Sendable {
    public struct Group: Codable, Equatable, Sendable {
        public var files: [String]
        public var sessions: [String]
        public var status: String
        /// "R10 review coupon.js", or "R4 critical A" for a session's command.
        public var flags: [String]
        /// "sameLines coupon.js".
        public var overlaps: [String]
        /// In an expected file: reasons that must be among those given.
        public var reasons: [String]
    }

    public var sessions: [String: String]
    public var groups: [Group]

    public static func load(_ url: URL) throws(SimError) -> Outcome {
        guard let data = FileManager.default.contents(atPath: url.path),
            let outcome = try? JSONDecoder().decode(Outcome.self, from: data)
        else { throw .unreadable(url.path) }
        return outcome
    }

    /// Groups and judges the run's sessions. `names` maps session id to letter.
    public static func of(
        _ database: SessionDatabase, names: [String: String], now: Date
    ) throws(DatabaseFailure) -> Outcome {
        let sessions = try database.sessions(now: now).filter { names[$0.id] != nil }
        var commands: [ShellCommand] = []
        for session in sessions { commands += try database.commands(sessionID: session.id) }
        let letter = { (id: String) in names[id] ?? id }

        var groups: [Group] = []
        for (_, files) in try ReviewLoader(database: database).files(sessions) {
            let flags = RiskEngine.flags(files)
            let name = Dictionary(files.map { ($0.path, $0.name) }) { first, _ in first }
            for group in Grouper.groups(files: files, sessions: sessions) {
                let risk = RiskEngine.assess(
                    group, flags: flags, commands: commands, sessions: sessions)
                groups.append(
                    Group(
                        files: group.files.map(\.name).sorted(),
                        sessions: group.sessionIDs.map(letter).sorted(),
                        status: risk.status.rawValue,
                        flags: risk.flags.map { flag in
                            let subject =
                                flag.path.flatMap { name[$0] } ?? flag.sessionID.map(letter) ?? ""
                            return "\(flag.ruleID) \(flag.severity.rawValue) \(subject)"
                        }.sorted(),
                        overlaps: group.overlaps.map { "\($0.kind) \(name[$0.path] ?? $0.path)" }
                            .sorted(),
                        reasons: group.reasons))
            }
        }
        return Outcome(
            sessions: Dictionary(sessions.map { (letter($0.id), $0.state.rawValue) }) { a, _ in a },
            groups: groups.sorted { $0.files.joined() < $1.files.joined() })
    }

    /// Where this differs from what was expected; empty when it matches.
    public func differences(from expected: Outcome) -> [String] {
        var found: [String] = []
        func check<T: Equatable>(_ what: String, _ actual: T, _ wanted: T) {
            if actual != wanted { found.append("\(what): expected \(wanted), got \(actual)") }
        }
        check("sessions", sessions.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" },
            expected.sessions.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" })
        check("groups", groups.map(\.files), expected.groups.map(\.files))
        for wanted in expected.groups {
            guard let group = groups.first(where: { $0.files == wanted.files }) else { continue }
            let title = wanted.files.joined(separator: ", ")
            check("\(title) sessions", group.sessions, wanted.sessions)
            check("\(title) status", group.status, wanted.status)
            check("\(title) flags", group.flags, wanted.flags)
            check("\(title) overlaps", group.overlaps, wanted.overlaps)
            for reason in wanted.reasons where !group.reasons.contains(reason) {
                found.append("\(title): missing reason \"\(reason)\"")
            }
        }
        return found
    }
}
