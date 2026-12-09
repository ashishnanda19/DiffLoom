import Foundation

extension SessionState {
    /// Nothing more is coming from it for now.
    public var isFinished: Bool { self == .done || self == .ended || self == .stale }
}

/// Which sessions a review shows (amendment A28). Pure.
public enum ReviewScope {
    /// A session leaves the review this long after its last event.
    public static let window: TimeInterval = 24 * 60 * 60

    /// Sessions active within the window, without the finished ones the user cleared.
    /// A cleared session returns with its next event. Kept in the order given.
    public static func sessions(_ all: [Session], clearedAt: Date?, now: Date) -> [Session] {
        all.map { SessionTracker.refresh($0, now: now) }.filter { session in
            if now.timeIntervalSince(session.lastEventAt) > window { return false }
            guard let clearedAt, session.state.isFinished else { return true }
            return session.lastEventAt > clearedAt
        }
    }
}
