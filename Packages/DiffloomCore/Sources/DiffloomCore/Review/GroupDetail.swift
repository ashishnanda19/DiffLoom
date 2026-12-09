import Foundation

/// A group's files under the sessions that changed them. Pure.
public enum GroupDetail {
    public struct Entry: Equatable, Sendable, Identifiable {
        public let file: ReviewFile
        public let status: RiskStatus
        public let overlaps: [Overlap]

        public var id: String { file.path }
    }

    public struct Section: Equatable, Sendable, Identifiable {
        public let session: Session
        public let files: [Entry]

        public var id: String { session.id }
    }

    /// A file two sessions changed is listed under both.
    public static func sections(_ card: GroupCard) -> [Section] {
        card.sessions.map { session in
            Section(
                session: session,
                files: card.group.files
                    .filter { $0.sessionIDs.contains(session.id) }
                    .map { file in
                        Entry(
                            file: file, status: card.risk.files[file.path] ?? card.risk.status,
                            overlaps: card.group.overlaps.filter { $0.path == file.path })
                    })
        }
    }
}
