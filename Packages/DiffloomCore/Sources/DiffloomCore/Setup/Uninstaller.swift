import Foundation

/// What Uninstall would remove, so the app can list it before asking.
public struct UninstallPlan: Equatable, Sendable {
    /// Settings files that hold a Diffloom hook.
    public let hookFiles: [URL]
    /// The shim folder, when it exists.
    public let shim: URL?
    /// Diffloom's own folder: the database, event log, spool and revert backups.
    public let data: URL?

    public var isEmpty: Bool { hookFiles.isEmpty && shim == nil && data == nil }
}

public struct UninstallResult: Equatable, Sendable {
    /// Copies of the settings files, made before they were changed.
    public let backups: [URL]
    /// What could not be removed, in plain words.
    public let failures: [String]
}

/// Removes the hooks and Diffloom's local data. Never touches anything else.
public enum Uninstaller {
    public static func plan(installer: HookInstaller, support: SupportPaths) -> UninstallPlan {
        let files = FileManager.default
        return UninstallPlan(
            hookFiles: HookTarget.allCases.filter(installer.isInstalled)
                .map { installer.paths.settings($0) },
            shim: files.fileExists(atPath: installer.paths.shimFolder.path)
                ? installer.paths.shimFolder : nil,
            data: files.fileExists(atPath: support.root.path) ? support.root : nil)
    }

    public static func run(
        installer: HookInstaller, support: SupportPaths, now: Date
    ) -> UninstallResult {
        var backups: [URL] = []
        var failures: [String] = []
        // Hooks first: after this no new session reports to a folder about to go.
        for target in HookTarget.allCases {
            do {
                if let backup = try installer.remove(target, now: now).backup { backups.append(backup) }
            } catch {
                failures.append("\(target.title): \(installer.paths.settings(target).path) was not changed (\(error))")
            }
        }
        let files = FileManager.default
        // Only the script and the folders our install made, and only if nothing else is in them.
        try? files.removeItem(at: installer.paths.shim)
        for folder in [installer.paths.shim.deletingLastPathComponent(), installer.paths.shimFolder] {
            if (try? files.contentsOfDirectory(atPath: folder.path))?.isEmpty == true {
                try? files.removeItem(at: folder)
            }
        }
        if files.fileExists(atPath: support.root.path) {
            do { try files.removeItem(at: support.root) } catch {
                failures.append("\(support.root.path) could not be deleted")
            }
        }
        return UninstallResult(backups: backups, failures: failures)
    }
}
