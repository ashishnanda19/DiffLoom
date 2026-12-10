import SwiftUI

/// The app menu while the main window is open: Settings… and a Go menu of pages.
struct MainCommands: Commands {
    let nav: Navigator
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(replacing: .appSettings) {
            Button("Settings…") { show { nav.go(.settings) } }
                .keyboardShortcut(",")
        }
        CommandMenu("Go") {
            ForEach(Page.allCases.filter { $0 != .settings }) { page in
                Button(page.title) { show { nav.go(page) } }
                    .keyboardShortcut(page.key)
            }
            Divider()
            Button("Search…") { show { nav.palette = true } }
                .keyboardShortcut("k")
        }
    }

    private func show(_ change: () -> Void) {
        change()
        openWindow(id: "main")
    }
}
