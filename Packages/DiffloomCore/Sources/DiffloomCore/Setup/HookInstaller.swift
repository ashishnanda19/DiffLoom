import Foundation

public enum SetupError: Error, Equatable {
    /// The settings file is not a JSON object. Nothing was changed.
    case notAnObject(String)
    case cannotRead(String)
    case cannotWrite(String)
}

/// Where the agents keep their hook settings, and where the shim goes.
public struct SetupPaths: Equatable, Sendable {
    public let home: URL
    /// `CODEX_HOME`, when the user moved Codex's folder.
    public let codexHome: URL

    public init(home: URL, codexHome: URL? = nil) {
        self.home = home
        self.codexHome = codexHome ?? home.appending(path: ".codex")
    }

    public func settings(_ target: HookTarget) -> URL {
        switch target {
        case .claude: home.appending(path: ".claude/settings.json")
        case .codex: codexHome.appending(path: "hooks.json")
        }
    }

    public var shimFolder: URL { home.appending(path: ".diffloom") }
    public var shim: URL { shimFolder.appending(path: "bin/diffloom-hook") }
}

/// What one install changed.
public struct Installed: Equatable, Sendable {
    /// The copy of the settings file made first; nil when there was no file to copy.
    public let backup: URL?
    public let changed: Bool
}

/// Installs and removes Diffloom's hooks in the agents' settings files: backup first, then
/// an atomic write. The caller shows `preview` and asks before calling `install`.
public struct HookInstaller: Sendable {
    public let paths: SetupPaths
    /// The shim script to copy to `paths.shim`.
    private let shim: Data

    public init(paths: SetupPaths, shim: Data) {
        self.paths = paths
        self.shim = shim
    }

    /// What installing would change, without changing anything.
    public func preview(_ target: HookTarget) throws(SetupError) -> HookPlan {
        let url = paths.settings(target)
        do {
            return try HookEditor.install(target, into: try read(url))
        } catch let error as SetupError {
            throw error
        } catch {
            throw .notAnObject(url.path)
        }
    }

    /// True when the settings file has a Diffloom hook in it.
    public func isInstalled(_ target: HookTarget) -> Bool {
        guard let data = try? read(paths.settings(target)),
            let plan = try? HookEditor.remove(target, from: data)
        else { return false }
        return plan.changed
    }

    @discardableResult
    public func install(_ target: HookTarget, now: Date) throws(SetupError) -> Installed {
        let url = paths.settings(target)
        let existing = try read(url)
        let plan: HookPlan
        do { plan = try HookEditor.install(target, into: existing) } catch { throw .notAnObject(url.path) }
        // The script is copied even when the file is already right, so it is never stale.
        try copyShim()
        guard plan.changed else { return Installed(backup: nil, changed: false) }
        let backup = try backUp(url, existing: existing, now: now)
        try write(plan.after, to: url)
        return Installed(backup: backup, changed: true)
    }

    @discardableResult
    public func remove(_ target: HookTarget, now: Date) throws(SetupError) -> Installed {
        let url = paths.settings(target)
        guard let existing = try read(url) else { return Installed(backup: nil, changed: false) }
        let plan: HookPlan
        do { plan = try HookEditor.remove(target, from: existing) } catch { throw .notAnObject(url.path) }
        guard plan.changed else { return Installed(backup: nil, changed: false) }
        let backup = try backUp(url, existing: existing, now: now)
        try write(plan.after, to: url)
        return Installed(backup: backup, changed: true)
    }

    /// Nil when the file does not exist.
    private func read(_ url: URL) throws(SetupError) -> Data? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        guard let data = try? Data(contentsOf: url) else { throw .cannotRead(url.path) }
        return data
    }

    private func write(_ data: Data, to url: URL) throws(SetupError) {
        do { try AtomicFile.write(data, to: url.path) } catch { throw .cannotWrite(url.path) }
    }

    /// Puts the shim script in `~/.diffloom/bin`, replacing an older copy.
    public func copyShim() throws(SetupError) {
        do { try AtomicFile.write(shim, to: paths.shim.path, mode: 0o755) } catch {
            throw .cannotWrite(paths.shim.path)
        }
    }

    /// `<file>.diffloom-backup-20261209-134811`, beside the file, with the same permissions.
    private func backUp(_ url: URL, existing: Data?, now: Date) throws(SetupError) -> URL? {
        guard let existing else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let backup = URL(filePath: url.path + ".diffloom-backup-" + formatter.string(from: now))
        let mode = (try? FileManager.default.attributesOfItem(atPath: url.path))?[.posixPermissions] as? Int
        do { try AtomicFile.write(existing, to: backup.path, mode: mode ?? 0o600) } catch {
            throw .cannotWrite(backup.path)
        }
        return backup
    }
}
