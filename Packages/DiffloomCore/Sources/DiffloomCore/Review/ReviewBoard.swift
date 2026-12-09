import Foundation

/// One group with everything the list and the detail show about it.
public struct GroupCard: Equatable, Sendable, Identifiable {
    /// The folder name of the project.
    public let project: String
    public let group: ReviewGroup
    public let risk: GroupRisk
    /// The sessions that changed its files, oldest first.
    public let sessions: [Session]
    /// The state of each file, by path.
    public let reviews: [String: FileReview]

    public var id: String { group.id }
    /// Approved or sent back only when every file is (derived, never stored).
    public var state: ReviewState {
        ReviewStates.group(group.files.map { reviews[$0.path] ?? .unreviewed })
    }
    public var isApproved: Bool { state == .approved }
    /// Every session is done, ended or stale.
    public var isReady: Bool { sessions.allSatisfy(\.state.isFinished) }

    /// A file's name inside its project, for a flag or an overlap.
    public func name(_ path: String) -> String {
        group.files.first { $0.path == path }?.name ?? path
    }
}

public struct SessionChip: Equatable, Sendable, Identifiable {
    public let session: Session
    /// Flags about commands, for a session that is in no group.
    public let flags: [Flag]
    /// The session's folder was deleted. Set by `BoardLoader`, which may look at the disk.
    public var folderGone = false

    public var id: String { session.id }
}

/// What the menu bar and its panel show. Pure.
public struct ReviewBoard: Equatable, Sendable {
    /// Worst first, then the most recently changed.
    public let cards: [GroupCard]
    public let chips: [SessionChip]
    /// Something the user should know, such as a settings file that cannot be read.
    public var notice: String?

    public static let empty = ReviewBoard(cards: [], chips: [])

    public init(cards: [GroupCard], chips: [SessionChip], notice: String? = nil) {
        self.cards = cards
        self.chips = chips
        self.notice = notice
    }

    /// Groups waiting for a look: done, and not approved yet.
    public var readyCount: Int { cards.filter { $0.isReady && !$0.isApproved }.count }

    /// The colour of the menu bar's dot: nil when there is nothing to colour.
    public var worst: RiskStatus? {
        let flags = chips.flatMap(\.flags)
        let colours =
            cards.filter { !$0.isApproved }.map(\.risk.status)
            + (flags.isEmpty ? [] : [RiskEngine.status(flags, [], working: false)])
        return colours.filter { $0 != .inProgress }.min { Self.rank($0) < Self.rank($1) }
    }

    /// The group holding this file. A group's id is one of its paths, so a selection
    /// survives files joining the group.
    public func card(containing path: String) -> GroupCard? {
        cards.first { card in card.group.files.contains { $0.path == path } }
    }

    public static func make(
        projects: [String: [ReviewFile]], sessions: [Session], commands: [ShellCommand],
        config: RiskConfig = RiskConfig(), reviews: [String: ReviewRecord] = [:]
    ) -> ReviewBoard {
        var cards: [GroupCard] = []
        for (project, files) in projects {
            let flags = RiskEngine.flags(files, config: config)
            for group in Grouper.groups(files: files, sessions: sessions) {
                let ids = Set(group.sessionIDs)
                cards.append(
                    GroupCard(
                        project: name(project), group: group,
                        risk: RiskEngine.assess(
                            group, flags: flags, commands: commands, sessions: sessions,
                            config: config),
                        sessions: sessions.filter { ids.contains($0.id) }
                            .sorted { ($0.startedAt, $0.id) < ($1.startedAt, $1.id) },
                        reviews: Dictionary(
                            uniqueKeysWithValues: group.files.map {
                                ($0.path, ReviewStates.resolve($0, record: reviews[$0.path]))
                            })))
            }
        }
        let latest = { (card: GroupCard) in
            card.group.files.compactMap { $0.edits.last?.time }.max() ?? .distantPast
        }
        cards.sort { a, b in
            // Approved groups go last.
            let (x, y) = (
                a.isApproved ? 4 : rank(a.risk.status), b.isApproved ? 4 : rank(b.risk.status)
            )
            if x != y { return x < y }
            let (first, second) = (latest(a), latest(b))
            return first != second ? first > second : a.id < b.id
        }

        let grouped = cards.reduce(into: Set<String>()) { $0.formUnion($1.group.sessionIDs) }
        let chips = sessions.map { session in
            SessionChip(
                session: session,
                flags: grouped.contains(session.id)
                    ? []
                    : CommandRule.flags(
                        commands.filter { $0.sessionID == session.id }, config: config))
        }
        return ReviewBoard(cards: cards, chips: chips)
    }

    private static func rank(_ status: RiskStatus) -> Int {
        switch status {
        case .red: 0
        case .yellow: 1
        case .green: 2
        case .inProgress: 3
        }
    }

    /// A project is its shared git folder, or a plain folder.
    private static func name(_ project: String) -> String {
        var parts = project.split(separator: "/")
        if parts.last == ".git" { parts.removeLast() }
        return parts.last.map(String.init) ?? project
    }
}
