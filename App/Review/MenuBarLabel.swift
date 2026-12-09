import AppKit
import DiffloomCore
import SwiftUI

/// The menu bar item: the icon, a dot in the colour of the worst group, and how many
/// groups are ready.
struct MenuBarLabel: View {
    let review: ReviewModel
    @AppStorage("onboarded") private var onboarded = false
    @AppStorage(Notifier.quietKey) private var quiet = false
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let board = review.board
        HStack(spacing: 3) {
            Image(nsImage: MenuBarImage.make(dot: board.worst.map(\.menuColour)))
            if board.readyCount > 0 {
                Text("\(board.readyCount)")
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "Diffloom, \(board.readyCount) ready for review"
                + (board.worst.map { ", worst \($0.title)" } ?? "")
                + (quiet ? ", Do Not Disturb is on" : ""))
        .help(quiet ? "Diffloom: Do Not Disturb is on" : "Diffloom")
        // The label exists as soon as the app starts, so this opens the welcome window on
        // the first run.
        .task {
#if DEBUG
            // For screenshots: DIFFLOOM_OPEN=about (or preferences, ...) opens that window.
            if let id = ProcessInfo.processInfo.environment["DIFFLOOM_OPEN"], id != "uninstall" {
                openWindow(id: id)
                NSApplication.shared.activate()
                return
            }
#endif
            guard !onboarded else { return }
            openWindow(id: "welcome")
            NSApplication.shared.activate()
        }
    }
}

extension RiskStatus {
    fileprivate var menuColour: NSColor {
        switch self {
        case .red: .systemRed
        case .yellow: .systemYellow
        case .green: .systemGreen
        case .inProgress: .systemBlue
        }
    }
}

enum MenuBarImage {
    /// The template icon, or the icon with a coloured dot. The dot version is drawn
    /// each time it is shown, so the icon follows the menu bar's light or dark look.
    static func make(dot: NSColor?) -> NSImage {
        guard let icon = NSImage(named: "MenuBarIcon") else { return NSImage() }
        guard let dot else {
            icon.isTemplate = true
            return icon
        }
        return image(icon: icon, dot: dot)
    }

    static func image(icon: NSImage, dot: NSColor) -> NSImage {
        // The dot sits on the icon's lower right corner, so the image is a little larger.
        let size = NSSize(width: icon.size.width + 2, height: icon.size.height + 2)
        let image = NSImage(size: size, flipped: false) { bounds in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            // Tint the icon inside its own layer, so the colour never reaches beyond it.
            let fit = NSRect(x: 0, y: 2, width: icon.size.width, height: icon.size.height)
            context.beginTransparencyLayer(auxiliaryInfo: nil)
            icon.draw(in: fit)
            NSColor.labelColor.set()
            fit.fill(using: .sourceAtop)
            context.endTransparencyLayer()

            let spot = NSRect(x: bounds.maxX - 8, y: 0, width: 7, height: 7)
            // A thin gap around the dot keeps it apart from the icon.
            context.setBlendMode(.clear)
            context.fillEllipse(in: spot.insetBy(dx: -1.5, dy: -1.5))
            context.setBlendMode(.normal)
            dot.setFill()
            context.fillEllipse(in: spot)
            return true
        }
        image.isTemplate = false
        return image
    }
}
