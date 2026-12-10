import AppKit
import SwiftUI

/// The main window's colours. Each theme has a light and a dark side; which one shows is
/// the app's `Appearance`, light by default. Status colours (red, amber, green, blue) are not part of a theme.
struct Theme: Equatable {
    enum Name: String, CaseIterable, Identifiable {
        case classic
        case indigo

        var id: String { rawValue }
        var title: String { self == .classic ? "Classic" : "Indigo" }
        var detail: String { self == .classic ? "Black and white, with grey panels." : "Cool greys with an indigo accent." }
    }

    static let key = "theme"

    let name: Name
    /// Behind the sidebar and around the sheet.
    let canvas: Color
    /// The rounded panel that holds each page.
    let sheet: Color
    let card: Color
    /// Wells inside cards: the tip card, table headers, key hints.
    let well: Color
    let line: Color
    /// The selected sidebar row.
    let selection: Color
    let accent: Color
    /// Text and icons on the accent.
    let onAccent: Color

    static func named(_ name: Name) -> Theme {
        switch name {
        case .classic:
            Theme(
                name: name,
                canvas: Color(light: 0xE6E6E8, dark: 0x1B1B1D),
                sheet: Color(light: 0xF7F7F7, dark: 0x232325),
                card: Color(light: 0xFFFFFF, dark: 0x2C2C2F),
                well: Color(light: 0xEFEFF0, dark: 0x343437),
                line: Color(light: 0xE3E3E5, dark: 0x3A3A3D),
                selection: Color(light: 0xFFFFFF, dark: 0x343437),
                accent: Color(light: 0x111113, dark: 0xF4F4F5),
                onAccent: Color(light: 0xFFFFFF, dark: 0x111113))
        case .indigo:
            Theme(
                name: name,
                canvas: Color(light: 0xE5E6F0, dark: 0x17171F),
                sheet: Color(light: 0xF7F7FB, dark: 0x1F2029),
                card: Color(light: 0xFFFFFF, dark: 0x282A35),
                well: Color(light: 0xEEEFF7, dark: 0x30323F),
                line: Color(light: 0xE1E2EE, dark: 0x383A48),
                selection: Color(light: 0xFFFFFF, dark: 0x30323F),
                accent: Color(light: 0x4F46E5, dark: 0x8B85FF),
                onAccent: Color(light: 0xFFFFFF, dark: 0x111113))
        }
    }
}

extension Color {
    /// A colour that follows the window's light or dark appearance.
    init(light: UInt32, dark: UInt32) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(hex: isDark ? dark : light)
        })
    }
}

extension NSColor {
    convenience init(hex: UInt32) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

private struct ThemeKey: EnvironmentKey {
    static let defaultValue = Theme.named(.classic)
}

extension EnvironmentValues {
    var theme: Theme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

/// Light or dark for the whole app. Light unless the person picks otherwise.
enum Appearance: String, CaseIterable, Identifiable {
    case light
    case dark
    case system

    static let key = "appearance"
    static let fallback = Appearance.light

    var id: String { rawValue }
    var title: String {
        switch self {
        case .light: "Light"
        case .dark: "Dark"
        case .system: "Match system"
        }
    }

    /// The saved choice, or Light.
    static var saved: Appearance {
        UserDefaults.standard.string(forKey: key).flatMap(Appearance.init) ?? fallback
    }

    /// Sets it on every window and the menu bar panel.
    func apply() {
        switch self {
        case .light: NSApp.appearance = NSAppearance(named: .aqua)
        case .dark: NSApp.appearance = NSAppearance(named: .darkAqua)
        case .system: NSApp.appearance = nil
        }
    }
}
