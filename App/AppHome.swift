import DiffloomCore
import Foundation

/// The folder everything is relative to. It is the user's home folder, unless
/// `DIFFLOOM_HOME` names another: that lets the first run be tried in a clean, empty home
/// without touching real settings.
enum AppHome {
    static let url: URL = {
        if let custom = ProcessInfo.processInfo.environment["DIFFLOOM_HOME"], !custom.isEmpty {
            return URL(filePath: custom)
        }
        return FileManager.default.homeDirectoryForCurrentUser
    }()

    static var support: SupportPaths { .standard(home: url) }

    /// Codex's folder follows `CODEX_HOME` when the user moved it (not in a clean-room home).
    static var setup: SetupPaths {
        let custom = ProcessInfo.processInfo.environment["CODEX_HOME"]
        let moved = custom.flatMap { $0.isEmpty ? nil : URL(filePath: $0) }
        return SetupPaths(home: url, codexHome: ProcessInfo.processInfo.environment["DIFFLOOM_HOME"] == nil ? moved : nil)
    }

    /// The shim script inside the app, or nil in a build that left it out.
    static var shim: Data? {
        Bundle.main.url(forResource: "diffloom-hook", withExtension: nil)
            .flatMap { try? Data(contentsOf: $0) }
    }
}
