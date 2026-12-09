import Foundation

/// The session status table of docs/SPEC.md. Pure: the clock is passed in.
public enum SessionTracker {
    /// No event for this long, and not ended: stale.
    public static let staleAfter: TimeInterval = 15 * 60

    /// The session after `event`, as it looks at `now`. Pass nil for a new session.
    public static func reduce(_ session: Session?, _ event: NormalizedEvent, now: Date) -> Session {
        var next =
            session
            ?? Session(
                id: event.sessionID, agent: event.agent, cwd: event.cwd,
                startedAt: event.time, state: .done, lastEventAt: event.time)

        if event.event == .prompt, next.firstPrompt == nil {
            next.firstPrompt = event.prompt
        }
        // A late arrival must not undo something newer.
        guard event.time >= next.lastEventAt else { return refresh(next, now: now) }
        // Once ended, only a restart or a new prompt brings a session back.
        if next.state == .ended, event.event != .sessionStart, event.event != .prompt {
            return next
        }
        next.lastEventAt = event.time
        next.endedAt = nil

        switch event.event {
        case .sessionStart:
            // Also fires on compact and clear, in the middle of work (amendment A3).
            if next.state == .ended || next.state == .stale { next.state = .done }
        case .prompt, .preToolUse, .postToolUse:
            next.state = .working
        case .needsInput:
            next.state = .needsYou
        case .stop:
            next.state = .done
        case .sessionEnd:
            next.state = .ended
            next.endedAt = event.time
        }
        return refresh(next, now: now)
    }

    /// Marks a quiet session stale.
    public static func refresh(_ session: Session, now: Date) -> Session {
        var next = session
        if next.state != .ended, now.timeIntervalSince(next.lastEventAt) >= staleAfter {
            next.state = .stale
        }
        return next
    }
}
