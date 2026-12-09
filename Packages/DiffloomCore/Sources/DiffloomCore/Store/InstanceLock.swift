import Darwin
import Foundation

/// Held for as long as the app runs, so only one copy listens for events.
public final class InstanceLock: Sendable {
    private let descriptor: Int32

    private init(descriptor: Int32) {
        self.descriptor = descriptor
    }

    /// Returns nil when another holder exists or the file cannot be opened.
    public static func acquire(at url: URL) -> InstanceLock? {
        let descriptor = open(url.path, O_CREAT | O_RDWR | O_CLOEXEC, 0o600)
        guard descriptor >= 0 else { return nil }
        guard flock(descriptor, LOCK_EX | LOCK_NB) == 0 else {
            close(descriptor)
            return nil
        }
        return InstanceLock(descriptor: descriptor)
    }

    deinit {
        close(descriptor)
    }
}
