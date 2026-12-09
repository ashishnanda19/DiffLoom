import Foundation
import GRDB

extension SessionDatabase {
    /// A consistent copy of a database another process may be writing, readable by this
    /// user only. The original is only read.
    public static func copy(from source: String, to target: String) throws(DatabaseFailure) {
        do {
            var configuration = Configuration()
            configuration.readonly = true
            configuration.busyMode = .timeout(5)
            let original = try DatabaseQueue(path: source, configuration: configuration)
            _ = FileManager.default.createFile(
                atPath: target, contents: nil, attributes: [.posixPermissions: 0o600])
            try original.backup(to: DatabaseQueue(path: target))
        } catch {
            throw .read(String(describing: error))
        }
    }
}
