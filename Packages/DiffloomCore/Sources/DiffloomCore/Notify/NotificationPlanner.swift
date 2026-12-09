import Foundation

/// Something worth a macOS notification.
public enum Notice: Equatable, Sendable {
    case groupReady(label: String, project: String, sessions: Int, risk: RiskStatus, path: String)
    case needsYou(sessionID: String, agent: Agent, folder: String)

    /// Stable per thing, so a second notice for it replaces the first.
    public var id: String {
        switch self {
        case .groupReady(_, _, _, _, let path): "group:\(path)"
        case .needsYou(let id, _, _): "session:\(id)"
        }
    }

    public var title: String {
        switch self {
        case .groupReady(let label, _, _, _, _): "Ready for review: \(label)"
        case .needsYou(_, let agent, _): "\(agent.title) needs you"
        }
    }

    public var body: String {
        switch self {
        case .groupReady(_, let project, let count, let risk, _):
            "\(project) · \(count) session\(count == 1 ? "" : "s") · \(Self.words(risk))"
        case .needsYou(_, _, let folder):
            "It is waiting for an answer in \(folder)."
        }
    }

    private static func words(_ risk: RiskStatus) -> String {
        switch risk {
        case .red: "needs care"
        case .yellow: "worth a look"
        case .green: "no flags"
        case .inProgress: "still working"
        }
    }
}

/// What has already been announced. Kept between boards.
public struct NoticeSnapshot: Equatable, Sendable {
    /// Every file path of the groups that were ready and not approved.
    var readyPaths: Set<String>
    var needing: Set<String>
}

/// Decides which notifications a new board earns. Pure: no clock, no files.
public enum NotificationPlanner {
    /// A group's id is one of its paths and can change as files join it, so "already
    /// announced" is judged by any shared file.
    ///
    /// `previous` nil is the first board after launch: it only records what is there, so
    /// opening the app never fires a burst about old work. `quiet` (Do Not Disturb) drops
    /// the notices but still records the board, so turning it off replays nothing.
    public static func next(
        previous: NoticeSnapshot?, board: ReviewBoard, quiet: Bool
    ) -> (notices: [Notice], snapshot: NoticeSnapshot) {
        let ready = board.cards.filter { $0.isReady && !$0.isApproved }
        let needing = board.chips.filter { $0.session.state == .needsYou }
        let snapshot = NoticeSnapshot(
            readyPaths: Set(ready.flatMap { $0.group.files.map(\.path) }),
            needing: Set(needing.map(\.session.id)))
        guard let previous, !quiet else { return ([], snapshot) }

        var notices: [Notice] = []
        for card in ready where !card.group.files.contains(where: { previous.readyPaths.contains($0.path) }) {
            notices.append(
                .groupReady(
                    label: card.group.label, project: card.project, sessions: card.sessions.count,
                    risk: card.risk.status, path: card.id))
        }
        for chip in needing where !previous.needing.contains(chip.session.id) {
            notices.append(
                .needsYou(
                    sessionID: chip.session.id, agent: chip.session.agent,
                    folder: chip.session.folderName))
        }
        return (notices, snapshot)
    }
}
