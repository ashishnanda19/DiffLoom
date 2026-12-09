import AppKit
import DiffloomCore
import SwiftUI

@main
struct DiffloomApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuContent(model: delegate.model)
        } label: {
            Image("MenuBarIcon")
                .accessibilityLabel("Diffloom")
        }
        .menuBarExtraStyle(.window)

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

struct MenuContent: View {
    let model: CaptureModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(spacing: 12) {
            Text("Diffloom is running")
            if let problem = model.problem {
                Text(problem)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }
            Button("Sessions") {
                show("sessions")
            }
            Menu("Debug") {
                Button("Event log") {
                    show("event-log")
                }
                Button("Changes of selected session") {
                    model.loadChanges()
                    show("changes")
                }
            }
            .fixedSize()
            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
        .padding(16)
        .frame(width: 220)
    }

    private func show(_ window: String) {
        openWindow(id: window)
        NSApplication.shared.activate()
    }
}
