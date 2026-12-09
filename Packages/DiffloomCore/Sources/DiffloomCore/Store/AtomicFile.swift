import Foundation

public enum FileFailure: Error, Equatable {
    case cannotWrite(String)
}

/// Replaces a file in one step: the new bytes go to a temporary name beside it, then are
/// renamed over it, so a failure leaves the old file exactly as it was.
enum AtomicFile {
    /// `mode` nil keeps the file's own, or 0644 for a new file. A link is followed.
    static func write(_ data: Data, to path: String, mode: Int? = nil) throws(FileFailure) {
        let target = URL(filePath: path).resolvingSymlinksInPath()
        let files = FileManager.default
        let kept = (try? files.attributesOfItem(atPath: target.path))?[.posixPermissions] as? Int
        let temporary = target.deletingLastPathComponent()
            .appending(path: ".diffloom-\(UUID().uuidString).tmp")
        do {
            try files.createDirectory(
                at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
            guard files.createFile(
                atPath: temporary.path, contents: data,
                attributes: [.posixPermissions: mode ?? kept ?? 0o644])
            else { throw FileFailure.cannotWrite(path) }
            if rename(temporary.path, target.path) != 0 { throw FileFailure.cannotWrite(path) }
        } catch {
            try? files.removeItem(at: temporary)
            throw .cannotWrite(path)
        }
    }
}
