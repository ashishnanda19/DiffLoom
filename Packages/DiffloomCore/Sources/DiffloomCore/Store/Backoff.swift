import Foundation

/// How long to wait before starting the listener again: 1 s, 2 s, 4 s ... up to 30 s.
/// A listener that then stays up for a minute starts from 1 s again. Pure.
public struct Backoff: Equatable, Sendable {
    public static let longest: TimeInterval = 30
    public static let healthy: TimeInterval = 60

    private var failures = 0
    private var readyAt: Date?

    public init() {}

    public mutating func becameReady(at time: Date) {
        readyAt = time
    }

    /// The wait before the next attempt, after a failure at `time`.
    public mutating func delayAfterFailure(at time: Date) -> TimeInterval {
        if let readyAt, time.timeIntervalSince(readyAt) >= Self.healthy { failures = 0 }
        readyAt = nil
        let delay = min(Self.longest, pow(2, Double(min(failures, 10))))
        failures += 1
        return delay
    }
}
