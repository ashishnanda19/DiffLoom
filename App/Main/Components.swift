import SwiftUI

/// A page's big title, its one-line subtitle, and anything to the right of them.
struct PageHeader<Trailing: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 30, weight: .bold))
                    .kerning(-0.6)
                Text(subtitle)
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
            }
            Spacer(minLength: 16)
            trailing
        }
    }
}

extension PageHeader where Trailing == EmptyView {
    init(title: String, subtitle: String) {
        self.init(title: title, subtitle: subtitle) { EmptyView() }
    }
}

/// A white card with a hairline rim.
struct Card<Content: View>: View {
    var padding: CGFloat = 20
    @ViewBuilder var content: Content
    @Environment(\.theme) private var theme

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.card, in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(theme.line))
            .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
    }
}

/// "ON THIS MAC": small, spaced capitals above a block.
struct SectionLabel: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .semibold))
            .kerning(1.1)
            .foregroundStyle(.secondary)
            .accessibilityAddTraits(.isHeader)
    }
}

/// A key combination drawn as a small grey chip: "⌘K".
struct KeyHint: View {
    let keys: String

    init(_ keys: String) { self.keys = keys }
    @Environment(\.theme) private var theme

    var body: some View {
        Text(keys)
            .font(.system(size: 11, weight: .medium, design: .rounded))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(theme.well, in: .rect(cornerRadius: 5))
            .accessibilityLabel("Shortcut \(keys)")
    }
}

/// The main window's buttons: a filled capsule in the accent, or a quiet outlined one.
struct CapsuleButtonStyle: ButtonStyle {
    var prominent = true
    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .foregroundStyle(prominent ? theme.onAccent : Color.primary)
            .background(prominent ? theme.accent : theme.card, in: Capsule())
            .overlay(Capsule().strokeBorder(prominent ? Color.clear : theme.line))
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
            .contentShape(Capsule())
    }
}

extension ButtonStyle where Self == CapsuleButtonStyle {
    static var capsule: CapsuleButtonStyle { CapsuleButtonStyle() }
    static var quietCapsule: CapsuleButtonStyle { CapsuleButtonStyle(prominent: false) }
}

/// An empty page: a symbol, a line, and what will fill it.
struct EmptyState: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(.tertiary)
            Text(title).font(.headline)
            Text(detail)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 320)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(40)
    }
}

/// The agent's mark: a rounded square with its initial, in its own colour.
struct AgentMark: View {
    let title: String
    var size: CGFloat = 22

    var body: some View {
        let isCodex = title == "Codex"
        Text(isCodex ? "Cx" : "C")
            .font(.system(size: size * 0.48, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(
                isCodex ? Color(nsColor: NSColor(hex: 0x5A6CF0)) : Color(nsColor: NSColor(hex: 0xD9774B)),
                in: .rect(cornerRadius: size * 0.27))
            .accessibilityLabel(title)
    }
}
