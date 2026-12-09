import CryptoKit
import Foundation

public enum BackupError: Error, Equatable {
    case cannotWrite(String)
    case unreadable(String)
    /// The file is not as the revert left it, so undoing would lose something.
    case changedSince(String)
}

/// A copy of the files a revert may change, and what the revert left behind.
public struct Backup: Equatable, Sendable, Codable {
    public struct Entry: Equatable, Sendable, Codable {
        public let path: String
        public let existed: Bool
        public let hash: String?
        public let mode: Int?
        /// The copy, relative to the backup's folder.
        public let stored: String?
        /// The file after the revert: its hash, or nil when it is gone.
        public var after: String?
        public var afterExists: Bool?
    }

    public let id: String
    public let createdAt: Date
    public var entries: [Entry]
    /// The revert is done and `after` is filled in.
    public var finished = false
    public var undone = false
}

/// Backups under the support folder (amendment A1: copies, never `git stash`).
public struct BackupStore: Sendable {
    public let root: URL

    public init(root: URL) {
        self.root = root
    }

    public func folder(_ backup: Backup) -> URL { root.appending(path: backup.id) }

    /// Copies each file that exists; notes the ones that do not.
    public func create(paths: [String], now: Date) throws(BackupError) -> Backup {
        let files = FileManager.default
        let suffix = String(UUID().uuidString.prefix(4))
        let id = Self.stamp(now) + "-" + suffix
        var backup = Backup(id: id, createdAt: now, entries: [])
        let folder = folder(backup)
        do {
            try files.createDirectory(
                at: folder.appending(path: "files"), withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700])
            try? files.setAttributes([.posixPermissions: 0o700], ofItemAtPath: root.path)
        } catch {
            throw .cannotWrite(folder.path)
        }
        for (index, path) in paths.enumerated() {
            var isFolder: ObjCBool = false
            guard files.fileExists(atPath: path, isDirectory: &isFolder) else {
                backup.entries.append(
                    .init(path: path, existed: false, hash: nil, mode: nil, stored: nil))
                continue
            }
            guard !isFolder.boolValue, let data = files.contents(atPath: path) else {
                throw .unreadable(path)
            }
            let mode = (try? files.attributesOfItem(atPath: path))?[.posixPermissions] as? Int
            let stored = "files/\(index)"
            guard files.createFile(
                atPath: folder.appending(path: stored).path, contents: data,
                attributes: [.posixPermissions: 0o600])
            else { throw .cannotWrite(folder.appending(path: stored).path) }
            backup.entries.append(
                .init(
                    path: path, existed: true, hash: Self.hash(data), mode: mode, stored: stored))
        }
        try save(backup)
        return backup
    }

    /// Records what each file is now, so an undo can tell whether it was touched since.
    public func finish(_ backup: Backup) throws(BackupError) -> Backup {
        var done = backup
        for index in done.entries.indices {
            let data = FileManager.default.contents(atPath: done.entries[index].path)
            done.entries[index].afterExists = data != nil
            done.entries[index].after = data.map(Self.hash)
        }
        done.finished = true
        try save(done)
        return done
    }

    /// Puts every file back as the copy had it. Without `force`, a file that is not as the
    /// revert left it stops the whole restore before anything is written.
    public func restore(_ backup: Backup, force: Bool) throws(BackupError) {
        if !force {
            for entry in backup.entries {
                let data = FileManager.default.contents(atPath: entry.path)
                if data.map(Self.hash) != entry.after || (data != nil) != (entry.afterExists ?? false) {
                    throw .changedSince(entry.path)
                }
            }
        }
        for entry in backup.entries {
            if entry.existed, let stored = entry.stored {
                guard let data = FileManager.default.contents(
                    atPath: folder(backup).appending(path: stored).path)
                else { throw .unreadable(stored) }
                do {
                    try AtomicFile.write(data, to: entry.path, mode: entry.mode)
                } catch {
                    throw .cannotWrite(entry.path)
                }
            } else if FileManager.default.fileExists(atPath: entry.path) {
                do {
                    try FileManager.default.removeItem(atPath: entry.path)
                } catch {
                    throw .cannotWrite(entry.path)
                }
            }
        }
    }

    /// Removes a backup that is not needed, because nothing was changed.
    public func discard(_ backup: Backup) {
        try? FileManager.default.removeItem(at: folder(backup))
    }

    public func markUndone(_ backup: Backup) throws(BackupError) {
        var next = backup
        next.undone = true
        try save(next)
    }

    /// The newest finished revert that has not been undone.
    public func latest() -> Backup? {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: root.path)) ?? []
        return names.compactMap(load).filter { $0.finished && !$0.undone }
            .max { ($0.createdAt, $0.id) < ($1.createdAt, $1.id) }
    }

    /// Commands that put the files back by hand, for the confirmation text.
    public func restoreCommands(_ backup: Backup) -> [String] {
        backup.entries.map { entry in
            guard entry.existed, let stored = entry.stored else {
                return "rm -f \(Shell.quote(entry.path))"
            }
            return "cp -p \(Shell.quote(folder(backup).appending(path: stored).path)) \(Shell.quote(entry.path))"
        }
    }

    static func hash(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    /// 2026-12-09T10-15-00Z, in UTC.
    static func stamp(_ date: Date) -> String {
        let parts = Calendar(identifier: .gregorian).dateComponents(
            in: TimeZone(identifier: "UTC") ?? .gmt, from: date)
        return String(
            format: "%04d-%02d-%02dT%02d-%02d-%02dZ", parts.year ?? 0, parts.month ?? 0,
            parts.day ?? 0, parts.hour ?? 0, parts.minute ?? 0, parts.second ?? 0)
    }

    private func load(_ id: String) -> Backup? {
        guard let data = FileManager.default.contents(
            atPath: root.appending(path: id).appending(path: "manifest.json").path)
        else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try? decoder.decode(Backup.self, from: data)
    }

    private func save(_ backup: Backup) throws(BackupError) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let url = folder(backup).appending(path: "manifest.json")
        do {
            try AtomicFile.write(try encoder.encode(backup), to: url.path, mode: 0o600)
        } catch {
            throw .cannotWrite(url.path)
        }
    }
}
