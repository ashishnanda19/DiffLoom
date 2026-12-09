import Foundation

/// A database that opened, and whether an unreadable one had to be set aside first.
public struct OpenedDatabase: Sendable {
    public let database: SessionDatabase
    /// Where the unreadable file went; nil when nothing was wrong.
    public let setAside: URL?
}

extension SessionDatabase {
    /// Opens the database. A file SQLite cannot read is not deleted: it is renamed to
    /// `<name>.broken-<time>` (with its `-wal` and `-shm` files), and a new database is
    /// started, so one bad file never stops Diffloom from running.
    public static func openOrRecover(
        path: String, now: Date
    ) throws(DatabaseFailure) -> OpenedDatabase {
        do {
            return OpenedDatabase(database: try SessionDatabase(path: path), setAside: nil)
        } catch {
            let files = FileManager.default
            guard files.fileExists(atPath: path) else { throw error }
            let stamp = Int(now.timeIntervalSince1970)
            let aside = URL(filePath: "\(path).broken-\(stamp)")
            do {
                try files.moveItem(atPath: path, toPath: aside.path)
                for suffix in ["-wal", "-shm"] where files.fileExists(atPath: path + suffix) {
                    try? files.moveItem(atPath: path + suffix, toPath: aside.path + suffix)
                }
            } catch {
                throw .open("The database could not be opened or moved aside: \(path)")
            }
            return OpenedDatabase(database: try SessionDatabase(path: path), setAside: aside)
        }
    }
}
