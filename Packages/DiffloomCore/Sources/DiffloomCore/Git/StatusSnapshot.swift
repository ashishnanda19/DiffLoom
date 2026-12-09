import Foundation

/// Which files of a working tree differ from its last commit, and how big and old each
/// one was, so a later look can tell what a shell command touched.
public struct StatusSnapshot: Equatable, Sendable {
    public struct Stamp: Equatable, Sendable {
        let exists: Bool
        let size: Int
        let modified: Date?
    }

    public let root: String
    /// By path relative to `root`.
    public let dirty: [String: Stamp]

    /// Parses `git status --porcelain=v1 -z`.
    public static func paths(porcelain: Data) -> [String] {
        var fields = porcelain.split(separator: 0).map { String(decoding: $0, as: UTF8.self) }
        var paths: [String] = []
        while !fields.isEmpty {
            let field = fields.removeFirst()
            guard field.count > 3 else { continue }
            paths.append(String(field.dropFirst(3)))
            // A rename or copy is followed by the path it came from.
            if field.prefix(2).contains(where: { $0 == "R" || $0 == "C" }), !fields.isEmpty {
                paths.append(fields.removeFirst())
            }
        }
        return paths
    }

    /// Nil when git fails or is slower than `timeout`.
    public static func take(root: String, git: any GitRunning, timeout: TimeInterval) -> StatusSnapshot? {
        let arguments = ["status", "--porcelain=v1", "-z", "--untracked-files=all"]
        guard let result = try? git.run(arguments, in: root, timeout: timeout), result.status == 0
        else { return nil }
        var dirty: [String: Stamp] = [:]
        for path in paths(porcelain: result.output) {
            dirty[path] = stamp("\(root)/\(path)")
        }
        return StatusSnapshot(root: root, dirty: dirty)
    }

    /// Paths whose content may have changed between this snapshot and a later one.
    public func changed(to later: StatusSnapshot) -> [String] {
        let all = Set(dirty.keys).union(later.dirty.keys)
        return all.filter { path in
            // Newly different from the commit: changed. Otherwise compare the file itself,
            // so committing it does not count as changing it.
            guard let before = dirty[path] else { return true }
            return before != later.dirty[path] ?? Self.stamp("\(root)/\(path)")
        }.sorted()
    }

    private static func stamp(_ path: String) -> Stamp {
        let attributes = try? FileManager.default.attributesOfItem(atPath: path)
        return Stamp(
            exists: attributes != nil, size: attributes?[.size] as? Int ?? 0,
            modified: attributes?[.modificationDate] as? Date)
    }
}
