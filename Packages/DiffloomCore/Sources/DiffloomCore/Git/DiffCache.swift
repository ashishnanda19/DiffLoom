import Foundation

/// Remembers each file's diff so a rebuild only reads what changed.
///
/// A diff is kept while the file keeps its size and modified time. A file found
/// unchanged is forgotten after `quiet` seconds, so a git call that failed once
/// is not believed for long.
final class DiffCache: @unchecked Sendable {
    struct Stamp: Equatable {
        let exists: Bool
        let size: Int
        let modified: Date?

        init(path: String) {
            let attributes = try? FileManager.default.attributesOfItem(atPath: path)
            exists = attributes != nil
            size = (attributes?[.size] as? Int) ?? 0
            modified = attributes?[.modificationDate] as? Date
        }
    }

    private struct Entry {
        let stamp: Stamp
        let diff: FileDiff?
        let made: Date
    }

    static let quiet: TimeInterval = 300

    private var entries: [String: Entry] = [:]
    private let lock = NSLock()
    private let clock: @Sendable () -> Date

    init(clock: @escaping @Sendable () -> Date = Date.init) {
        self.clock = clock
    }

    /// The remembered diff, or the one `compute` makes.
    func diff<E: Error>(
        session: String, path: String, root: String?, compute: () throws(E) -> FileDiff?
    ) throws(E) -> FileDiff? {
        let key = [session, path, root ?? ""].joined(separator: "\u{0}")
        let stamp = Stamp(path: path)
        let now = clock()
        lock.lock()
        let known = entries[key]
        lock.unlock()
        if let known, known.stamp == stamp,
            known.diff != nil || now.timeIntervalSince(known.made) < Self.quiet
        {
            return known.diff
        }
        let diff = try compute()
        lock.lock()
        entries[key] = Entry(stamp: stamp, diff: diff, made: now)
        lock.unlock()
        return diff
    }
}
