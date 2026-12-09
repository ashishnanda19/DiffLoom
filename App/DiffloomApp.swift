import AppKit
import DiffloomCore
import SwiftUI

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
            PreferencesView()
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
    private let paths = SupportPaths.standard(home: FileManager.default.homeDirectoryForCurrentUser)
    private(set) lazy var model = CaptureModel(paths: paths)
    private var lock: InstanceLock?

    func applicationDidFinishLaunching(_ notification: Notification) {
        try? paths.prepare()
        lock = InstanceLock.acquire(at: paths.lock)
        guard lock != nil else {
            // Another copy is already listening. Leave its files alone.
            exit(0)
        }
        model.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        model.stop()
    }
}
