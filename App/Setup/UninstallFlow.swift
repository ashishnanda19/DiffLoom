import AppKit
import DiffloomCore
import ServiceManagement

/// Preferences, "Uninstall Diffloom…": lists everything it will remove, asks once, then
/// removes the hooks and the local data and quits.
@MainActor
enum UninstallFlow {
    static func run(capture: CaptureModel) {
        let installer = HookInstaller(paths: AppHome.setup, shim: AppHome.shim ?? Data())
        let support = AppHome.support
        let plan = Uninstaller.plan(installer: installer, support: support)
        guard !plan.isEmpty else {
            Alerts.inform("Nothing to remove", "Diffloom has no hooks installed and no data on this Mac.")
            return
        }
        var lines = plan.hookFiles.map { "• Diffloom's hooks in \(display($0))" }
        if let shim = plan.shim { lines.append("• the hook script folder \(display(shim))") }
        if let data = plan.data {
            lines.append("• Diffloom's data: \(display(data))")
            lines.append("   (events, sessions, review marks and the backups that Undo last revert uses)")
        }
        let proceed = Alerts.confirm(
            "Remove Diffloom's hooks and delete its data?",
            "Your other settings are kept, and a copy of each settings file is saved next to it. "
                + "Agent sessions that are already running may report a missing hook script until they restart. "
                + "Afterwards Diffloom quits; drag it from Applications to the Trash to finish.",
            details: lines.joined(separator: "\n"), button: "Remove hooks and delete data",
            destructive: true)
        guard proceed else { return }

        capture.stop()
        try? SMAppService.mainApp.unregister()
        let result = Uninstaller.run(installer: installer, support: support, now: Date())
        if let id = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: id)
        }
        if result.failures.isEmpty {
            let kept = result.backups.map { "Kept: \(display($0))" }.joined(separator: "\n")
            Alerts.inform("Diffloom was removed", "Drag Diffloom to the Trash to finish.\n\n\(kept)")
        } else {
            Alerts.inform("Some things could not be removed", result.failures.joined(separator: "\n"))
        }
        NSApplication.shared.terminate(nil)
    }

    private static func display(_ url: URL) -> String {
        let home = AppHome.url.path
        return url.path.hasPrefix(home) ? "~" + url.path.dropFirst(home.count) : url.path
    }
}
