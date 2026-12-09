import Foundation

/// Where Diffloom keeps its files. The hook shim uses the same names.
public struct SupportPaths: Equatable, Sendable {
    public let root: URL

    public init(root: URL) {
        self.root = root
    }

    public static func standard(home: URL) -> SupportPaths {
        SupportPaths(root: home.appending(path: "Library/Application Support/Diffloom"))
    }

    public var port: URL { root.appending(path: "port") }
    public var token: URL { root.appending(path: "token") }
    public var spool: URL { root.appending(path: "spool") }
    public var rawLog: URL { root.appending(path: "events-raw.jsonl") }
    public var lock: URL { root.appending(path: "lock") }
    public var database: URL { root.appending(path: "diffloom.sqlite") }
    /// Copies of files made before each revert.
    public var backups: URL { root.appending(path: "backups") }
    /// Optional: the user's changes to the risk rules.
    public var riskConfig: URL { root.appending(path: "risk.json") }

    /// Creates the folder, readable by this user only.
    public func prepare() throws(StoreError) {
        do {
            try FileManager.default.createDirectory(
                at: root, withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700])
        } catch {
            throw .cannotWrite(root.path)
        }
    }

    /// Writes a small file readable by this user only.
    public func writePrivate(_ text: String, to url: URL) throws(StoreError) {
        let files = FileManager.default
        try? files.removeItem(at: url)
        guard files.createFile(
            atPath: url.path, contents: Data(text.utf8), attributes: [.posixPermissions: 0o600])
        else { throw .cannotWrite(url.path) }
    }
}

public enum StoreError: Error, Equatable {
    case cannotWrite(String)
}
