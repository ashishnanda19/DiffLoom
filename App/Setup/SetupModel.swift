import DiffloomCore
import Foundation
import Observation
import UserNotifications
import os

/// The state of the first-run steps. The work is in Core (`HookInstaller`, `Toolchain`,
/// `ConnectionTest`); this holds what the window shows.
@MainActor
@Observable
final class SetupModel {
    struct Agent {
        var installed = false
        /// The exact diff that Install would write, or why it cannot be written.
        var preview = ""
        var problem: String?
        /// What Install just did.
        var done: String?
        var canInstall: Bool { problem == nil }
    }

    enum Test { case idle, waiting, connected, silent }

    private(set) var git: GitStatus?
    private(set) var agents: [HookTarget: Agent] = [:]
    private(set) var test = Test.idle
    private(set) var notifications: UNAuthorizationStatus?
    private let capture: CaptureModel
    private let notifier: Notifier
    private let installer: HookInstaller?

    init(capture: CaptureModel, notifier: Notifier) {
        self.capture = capture
        self.notifier = notifier
        installer = AppHome.shim.map { HookInstaller(paths: AppHome.setup, shim: $0) }
    }

    var hasShim: Bool { installer != nil }
    var anyInstalled: Bool { agents.values.contains { $0.installed } }

    func refresh() async {
        git = await Task.detached { Toolchain.git() }.value
        for target in HookTarget.allCases { loadPreview(target) }
        notifications = await notifier.status()
    }

    private func loadPreview(_ target: HookTarget) {
        var agent = agents[target] ?? Agent()
        guard let installer else {
            agent.problem = "This build does not contain the hook script."
            agents[target] = agent
            return
        }
        agent.installed = installer.isInstalled(target)
        do {
            let plan = try installer.preview(target)
            agent.preview = plan.changed ? plan.preview : ""
            agent.problem = nil
        } catch {
            agent.problem = "\(installer.paths.settings(target).path) is not a JSON object, so Diffloom will not touch it."
        }
        agents[target] = agent
    }

    func install(_ target: HookTarget) {
        guard let installer else { return }
        do {
            let result = try installer.install(target, now: Date())
            loadPreview(target)
            agents[target]?.done = result.backup.map { "Installed. Backup: \($0.path)" } ?? "Installed."
        } catch {
            agents[target]?.problem = "Could not install: \(error)"
        }
    }

    func sendTest() async {
        guard let installer else { return }
        do {
            // The shim must be in place even if the user skipped both agents.
            try installer.copyShim()
        } catch {
            test = .silent
            return
        }
        test = .waiting
        let before = capture.testEvents
        let (shim, home) = (installer.paths.shim, AppHome.url)
        await Task.detached { ConnectionTest.send(shim: shim, home: home) }.value
        for _ in 0..<30 {
            if capture.testEvents > before {
                test = .connected
                return
            }
            try? await Task.sleep(for: .milliseconds(100))
        }
        test = .silent
    }

    func askForNotifications() async {
        _ = await notifier.requestPermission()
        notifications = await notifier.status()
    }

#if DEBUG
    /// For checking the glue without clicking: with DIFFLOOM_AUTOSETUP=1 the window installs
    /// the Claude Code hook and sends the test event itself, through the same methods the
    /// buttons call, and logs what happened.
    func autoRun() async {
        guard ProcessInfo.processInfo.environment["DIFFLOOM_AUTOSETUP"] == "1" else { return }
        let logger = Logger(subsystem: "com.example.diffloom", category: "setup")
        install(.claude)
        logger.info("autosetup: claude installed \(self.agents[.claude]?.installed == true, privacy: .public)")
        await sendTest()
        logger.info("autosetup: test \(String(describing: self.test), privacy: .public)")
    }
#endif
}
