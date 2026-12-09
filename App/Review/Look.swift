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
        case .red: "Red"
        case .yellow: "Yellow"
        case .green: "Green"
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

/// A coloured dot that also says its colour to VoiceOver.
struct Dot: View {
    let colour: Color
    let label: String
    var size: CGFloat = 9

    var body: some View {
        Circle()
            .fill(colour)
            .frame(width: size, height: size)
            .accessibilityLabel(label)
    }
}
