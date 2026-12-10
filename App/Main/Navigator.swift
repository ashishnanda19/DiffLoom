import AppKit
import Observation
import SwiftUI

/// A page of the main window.
enum Page: String, CaseIterable, Identifiable {
    case overview
    case groups
    case sessions
    case rules
    case activity
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: "Overview"
        case .groups: "Groups"
        case .sessions: "Sessions"
        case .rules: "Risk rules"
        case .activity: "Activity"
        case .settings: "Settings"
        }
    }

    var symbol: String {
        switch self {
        case .overview: "house"
        case .groups: "square.stack.3d.up"
        case .sessions: "rectangle.split.3x1"
        case .rules: "flag"
        case .activity: "list.bullet.rectangle"
        case .settings: "gearshape"
        }
    }

    /// The sidebar heading the page sits under.
    var section: String? {
        switch self {
        case .overview: nil
        case .groups, .sessions: "Review"
        case .rules: "Rules"
        case .activity, .settings: "Workspace"
        }
    }

    /// ⌘1 to ⌘5; Settings is ⌘,.
    var key: KeyEquivalent {
        switch self {
        case .overview: "1"
        case .groups: "2"
        case .sessions: "3"
        case .rules: "4"
        case .activity: "5"
        case .settings: ","
        }
    }

    var keyHint: String { "⌘" + String(key.character) }
}

enum SettingsPane: String, CaseIterable, Identifiable {
    case general, appearance, agents, notifications, aiReview, about

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: "General"
        case .appearance: "Appearance"
        case .agents: "Agents"
        case .notifications: "Notifications"
        case .aiReview: "AI review"
        case .about: "About"
        }
    }

    var symbol: String {
        switch self {
        case .general: "gearshape"
        case .appearance: "paintbrush"
        case .agents: "point.3.connected.trianglepath.dotted"
        case .notifications: "bell"
        case .aiReview: "sparkles"
        case .about: "info.circle"
        }
    }
}

/// Where the main window is: its page, the open group and file, and what floats on top.
/// Shared with the menu bar panel and the app menu, so they can open a page.
@MainActor
@Observable
final class Navigator {
    var page = Page.overview
    var settings = SettingsPane.general
    /// The group selected on the Groups page (a path inside it).
    var group: String?
    /// The file whose diff shows next to the group.
    var file: String?
    var palette = false
    var sendBack = false

    func go(_ page: Page) {
        self.page = page
        palette = false
    }

    func open(group id: String, file: String? = nil) {
        page = .groups
        group = id
        self.file = file
        palette = false
    }

    func open(_ pane: SettingsPane) {
        page = .settings
        settings = pane
        palette = false
    }
}

/// A Dock icon only while the main window is open; the menu bar stays the app's home.
enum DockPolicy {
    @MainActor static func windowOpened() {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
        // A window macOS restores at launch appears before launch finishes, and the
        // menu-bar-only setting is applied after it. Apply ours again once launch is done.
        DispatchQueue.main.async {
            if NSApp.windows.contains(where: isMain) { NSApp.setActivationPolicy(.regular) }
        }
    }

    @MainActor private static func isMain(_ window: NSWindow) -> Bool {
        window.isVisible && window.identifier?.rawValue.hasPrefix("main") == true
    }

    @MainActor static func windowClosed() {
        NSApp.setActivationPolicy(.accessory)
    }
}
