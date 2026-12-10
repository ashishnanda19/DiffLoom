import AppKit
import DiffloomCore
import SwiftUI
import os

@main
struct DiffloomApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        MenuBarExtra {
            PanelView(model: delegate.model, nav: delegate.nav)
        } label: {
            MenuBarLabel(review: delegate.model.review)
        }
        .menuBarExtraStyle(.window)

#if DEBUG
        Window("Panel", id: "panel") {
            DemoWindow(model: delegate.model, nav: delegate.nav)
        }
        .windowResizability(.contentSize)
#endif

        Window("Diffloom", id: "main") {
            MainWindow(model: delegate.model, setup: delegate.setup, nav: delegate.nav)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1320, height: 840)
        .commands { MainCommands(nav: delegate.nav) }

        Window("Diff", id: "diff") {
            DiffView(review: delegate.model.review)
        }
        .defaultSize(width: 760, height: 560)

        Window("Send back", id: "sendback") {
            SendBackView(review: delegate.model.review)
        }
        .defaultSize(width: 480, height: 600)

        Window("Welcome to Diffloom", id: "welcome") {
            WelcomeView(setup: delegate.setup)
        }
        .windowResizability(.contentSize)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let paths = AppHome.support
    private(set) lazy var model = CaptureModel(paths: paths)
    let notifier = Notifier()
    let nav = Navigator()
    private(set) lazy var setup = SetupModel(capture: model, notifier: notifier)
    private var lock: InstanceLock?
#if DEBUG
    private var failureWatch: (any NSObjectProtocol)?
#endif

    func applicationDidFinishLaunching(_ notification: Notification) {
        Appearance.saved.apply()
#if DEBUG
        // For screenshots: DIFFLOOM_APPEARANCE=light or dark forces that look.
        // The theme can be picked the same way, without saving it: launch with `-theme indigo`.
        switch ProcessInfo.processInfo.environment["DIFFLOOM_APPEARANCE"] {
        case "light": NSApp.appearance = NSAppearance(named: .aqua)
        case "dark": NSApp.appearance = NSAppearance(named: .darkAqua)
        default: break
        }
#endif
        do { try paths.prepare() } catch { Logger(subsystem: "com.ashish.diffloom", category: "capture").error("prepare: \(String(describing: error), privacy: .public)") }
        lock = InstanceLock.acquire(at: paths.lock)
        guard lock != nil else {
            // Another copy is already listening. Leave its files alone.
            exit(0)
        }
        notifier.install()
        notifier.opened = { [model] path in model.review.openGroup = path }
        model.review.notifier = notifier
        model.start()
#if DEBUG
        // For screenshots: DIFFLOOM_PAGE=groups (or a settings pane: appearance, agents...).
        let env = ProcessInfo.processInfo.environment
        if let name = env["DIFFLOOM_PAGE"] {
            if let page = Page(rawValue: name) { nav.go(page) }
            if let pane = SettingsPane(rawValue: name) { nav.open(pane) }
        }
        if ProcessInfo.processInfo.environment["DIFFLOOM_OPEN"] == "uninstall" {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [model] in UninstallFlow.run(capture: model) }
        }
        // Lets a script make the listener fail, to check that it comes back.
        failureWatch = DistributedNotificationCenter.default().addObserver(
            forName: .init("com.ashish.diffloom.debug.failListener"), object: nil, queue: .main
        ) { [model] _ in
            MainActor.assumeIsolated { model.simulateListenerFailure() }
        }
#endif
    }

    func applicationWillTerminate(_ notification: Notification) {
        model.stop()
    }
}
