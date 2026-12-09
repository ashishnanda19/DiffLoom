import AppKit

/// Plain alerts. Sheets are unreliable inside a menu bar panel, and an alert works from
/// anywhere.
@MainActor
enum Alerts {
    static func inform(_ title: String, _ message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        NSApplication.shared.activate()
        alert.runModal()
    }

    /// `details` is selectable text under the message, such as a command to copy.
    static func confirm(
        _ title: String, _ message: String, details: String? = nil, button: String,
        destructive: Bool = false
    ) -> Bool {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        let action = alert.addButton(withTitle: button)
        action.hasDestructiveAction = destructive
        alert.addButton(withTitle: "Cancel")
        if let details {
            let text = NSTextField(wrappingLabelWithString: details)
            text.isSelectable = true
            text.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
            text.preferredMaxLayoutWidth = 420
            text.frame = NSRect(x: 0, y: 0, width: 420, height: text.fittingSize.height)
            alert.accessoryView = text
        }
        NSApplication.shared.activate()
        return alert.runModal() == .alertFirstButtonReturn
    }
}
