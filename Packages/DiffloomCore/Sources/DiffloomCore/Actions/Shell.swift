import Foundation

/// Text that is safe to hand to a shell or to AppleScript. Pure.
public enum Shell {
    /// One shell word, whatever the text holds.
    public static func quote(_ text: String) -> String {
        "'" + text.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    /// The inside of an AppleScript string literal.
    public static func appleScript(_ text: String) -> String {
        text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
    }
}
