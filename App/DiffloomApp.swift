import AppKit
import DiffloomCore
import SwiftUI
import os

@main
struct DiffloomApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        MenuBarExtra {
            PanelView(model: delegate.model)
        } label: {
            MenuBarLabel(review: delegate.model.review)
        }
        .menuBarExtraStyle(.window)

        Window("Diff", id: "diff") {
            DiffView(review: delegate.model.review)
        }
        .defaultSize(width: 760, height: 560)

        Window("Send back", id: "sendback") {
            SendBackView(review: delegate.model.review)
        }
        .defaultSize(width: 480, height: 600)

        Window("Preferences", id: "preferences") {
            PreferencesView(model: delegate.model)
        }
        .windowResizability(.contentSize)

        Window("Welcome to Diffloom", id: "welcome") {
            WelcomeView(setup: delegate.setup)
        }
        .windowResizability(.contentSize)

        Window("About Diffloom", id: "about") {
            AboutView()
        }
        .windowResizability(.contentSize)

        Window("Sessions", id: "sessions") {
            SessionsView(model: delegate.model)
        }
        .defaultSize(width: 560, height: 320)

        Window("Event log", id: "event-log") {
            EventLogView(model: delegate.model)
        }
        .defaultSize(width: 640, height: 420)

        Window("Changes", id: "changes") {
            ChangesView(model: delegate.model)
        }
        .defaultSize(width: 680, height: 480)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let paths = AppHome.support
    private(set) lazy var model = CaptureModel(paths: paths)
    let notifier = Notifier()
    private(set) lazy var setup = SetupModel(capture: model, notifier: notifier)
    private var lock: InstanceLock?
#if DEBUG
    private var failureWatch: (any NSObjectProtocol)?
#endif

    func applicationDidFinishLaunching(_ notification: Notification) {
        do { try paths.prepare() } catch { Logger(subsystem: "com.example.diffloom", category: "capture").error("prepare: \(String(describing: error), privacy: .public)") }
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
        if ProcessInfo.processInfo.environment["DIFFLOOM_OPEN"] == "uninstall" {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [model] in UninstallFlow.run(capture: model) }
        }
        // Lets a script make the listener fail, to check that it comes back.
        failureWatch = DistributedNotificationCenter.default().addObserver(
            forName: .init("com.example.diffloom.debug.failListener"), object: nil, queue: .main
        ) { [model] _ in
            MainActor.assumeIsolated { model.simulateListenerFailure() }
        }
#endif
    }

    func applicationWillTerminate(_ notification: Notification) {
        model.stop()
    }
}
