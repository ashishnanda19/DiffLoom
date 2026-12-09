import AppKit
import SwiftUI

@main
struct DiffloomApp: App {
    var body: some Scene {
        MenuBarExtra {
            MenuContent()
        } label: {
            Image("MenuBarIcon")
                .accessibilityLabel("Diffloom")
        }
        .menuBarExtraStyle(.window)
    }
}

struct MenuContent: View {
    var body: some View {
        VStack(spacing: 12) {
            Text("Diffloom is running")
            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
        .padding(16)
        .frame(width: 220)
    }
}
