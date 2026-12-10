import Foundation

/// A column of the Sessions page. Read-only: it shows state, it plans nothing.
public enum BoardColumn: String, CaseIterable, Sendable {
    case working
    case needsYou
    case done

    public var title: String {
        switch self {
        case .working: "Working"
        case .needsYou: "Needs you"
        case .done: "Done"
        }
    }

    /// Ended and stale sessions sit with the done ones.
    public init(_ state: SessionState) {
        switch state {
        case .working: self = .working
        case .needsYou: self = .needsYou
        case .done, .ended, .stale: self = .done
        }
    }
}

/// One session on the board, with what the review knows about it.
public struct BoardItem: Equatable, Sendable, Identifiable {
    /// Already marked stale if it went quiet.
    public let session: Session
    /// The first group holding a file it changed.
    public let groupID: String?
    /// Changed files of it that are in the review.
    public let files: Int
    /// Rule flags that name it.
    public let flags: Int
    public let folderGone: Bool

    public var id: String { session.id }
}

public struct BoardLane: Equatable, Sendable, Identifiable {
    public let column: BoardColumn
    public let items: [BoardItem]

    public var id: String { column.rawValue }
}

public enum SessionBoard {
    /// Every column, always in the same order, even when empty. Needs you shows the
    /// longest wait first; the others show the latest activity first.
    public static func lanes(_ board: ReviewBoard, now: Date) -> [BoardLane] {
        let items = board.chips.map { chip in item(chip, board: board, now: now) }
        return BoardColumn.allCases.map { column in
            let mine = items.filter { BoardColumn($0.session.state) == column }
            let sorted = mine.sorted { a, b in
                let (x, y) = (a.session.lastEventAt, b.session.lastEventAt)
                if x == y { return a.id < b.id }
                return column == .needsYou ? x < y : x > y
            }
            return BoardLane(column: column, items: sorted)
        }
    }

    private static func item(_ chip: SessionChip, board: ReviewBoard, now: Date) -> BoardItem {
        let id = chip.session.id
        let cards = board.cards.filter { card in card.sessions.contains { $0.id == id } }
        let files = cards.reduce(0) { sum, card in
            sum + card.group.files.filter { $0.sessionIDs.contains(id) }.count
        }
        let flags = cards.flatMap(\.risk.flags).filter { $0.sessionID == id }.count + chip.flags.count
        return BoardItem(
            session: SessionTracker.refresh(chip.session, now: now),
            groupID: cards.first?.id, files: files, flags: flags, folderGone: chip.folderGone)
    }
}
