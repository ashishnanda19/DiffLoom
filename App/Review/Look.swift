import DiffloomCore
import SwiftUI

extension RiskStatus {
    var colour: Color {
        switch self {
        case .red: Color(.systemRed)
        case .yellow: Color(.systemYellow)
        case .green: Color(.systemGreen)
        case .inProgress: Color(.systemBlue)
        }
    }

    var title: String {
        switch self {
        case .red: "Critical"
        case .yellow: "Warning"
        case .green: "Clear"
        case .inProgress: "In progress"
        }
    }
}

extension Severity {
    var colour: Color {
        switch self {
        case .critical: Color(.systemRed)
        case .warning: Color(.systemYellow)
        case .review: Color(.systemBlue)
        }
    }

    var title: String {
        switch self {
        case .critical: "Critical"
        case .warning: "Warning"
        case .review: "Review carefully"
        }
    }
}

extension SessionState {
    var colour: Color {
        switch self {
        case .working: Color(.systemBlue)
        case .needsYou: Color(.systemOrange)
        case .done: Color(.systemGreen)
        case .ended, .stale: Color(.systemGray)
        }
    }

    var title: String {
        switch self {
        case .working: "working"
        case .needsYou: "needs you"
        case .done: "done"
        case .ended: "ended"
        case .stale: "stale"
        }
    }
}

/// A coloured dot that also says its colour to VoiceOver. `live` adds a slow ring for
/// something that is still working; it is still when Reduce Motion is on.
struct Dot: View {
    let colour: Color
    let label: String
    var size: CGFloat = 9
    var live = false
    @State private var ring = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Circle()
            .fill(colour)
            .frame(width: size, height: size)
            .overlay {
                if live && !reduceMotion {
                    Circle()
                        .stroke(colour, lineWidth: 1.5)
                        .scaleEffect(ring ? 2.4 : 1)
                        .opacity(ring ? 0 : 0.7)
                        .animation(.easeOut(duration: 1.6).repeatForever(autoreverses: false), value: ring)
                }
            }
            .onAppear { ring = true }
            .accessibilityLabel(label)
    }
}

/// A small status label: a tinted capsule.
struct Pill: View {
    let text: String
    var colour: Color = .secondary

    var body: some View {
        Text(text)
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .foregroundStyle(colour == .secondary ? Color.secondary : colour)
            .background(colour.opacity(0.14), in: Capsule())
    }
}

/// A quiet icon button that lights up under the pointer.
struct IconButton: View {
    let symbol: String
    let help: String
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .frame(width: 26, height: 24)
                .contentShape(Rectangle())
                .background(Color.primary.opacity(hovering ? 0.1 : 0), in: .rect(cornerRadius: 6))
        }
        .buttonStyle(.plain)
        .foregroundStyle(hovering ? .primary : .secondary)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
        .help(help)
        .accessibilityLabel(help)
    }
}
