import DiffloomCore
import SwiftUI

/// The left column: the wordmark, the pages under their headings, and the listener's state.
struct Sidebar: View {
    let model: CaptureModel
    let setup: SetupModel
    let nav: Navigator
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            (Text("Diffloom") + Text(".").foregroundStyle(theme.accent))
                .font(.system(size: 22, weight: .bold))
                .kerning(-0.6)
                .padding(.leading, 14)
                .padding(.top, 44)
                .padding(.bottom, 18)
                .accessibilityAddTraits(.isHeader)
            search
                .padding(.bottom, 14)
            ForEach(sections, id: \.title) { section in
                if let title = section.title {
                    SectionLabel(title)
                        .padding(.leading, 14)
                        .padding(.top, 16)
                        .padding(.bottom, 6)
                }
                ForEach(section.pages) { page in
                    SidebarRow(page: page, badge: badge(page), selected: nav.page == page) { nav.go(page) }
                }
            }
            Spacer()
            status
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 12)
    }

    private var sections: [(title: String?, pages: [Page])] {
        var result: [(title: String?, pages: [Page])] = []
        for page in Page.allCases {
            if let last = result.last, last.title == page.section {
                result[result.count - 1].pages.append(page)
            } else {
                result.append((page.section, [page]))
            }
        }
        return result
    }

    private func badge(_ page: Page) -> Int {
        let board = model.review.board
        switch page {
        case .groups: return board.readyCount
        case .sessions: return board.chips.filter { $0.session.state == .needsYou }.count
        default: return 0
        }
    }

    private var search: some View {
        Button { nav.palette = true } label: {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                Text("Search")
                Spacer()
                KeyHint("⌘K")
            }
            .font(.system(size: 13))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(theme.card.opacity(0.6), in: .rect(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(theme.line))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Search pages, groups, sessions and actions")
    }

    /// Whether Diffloom is listening, and which agents it hears.
    private var status: some View {
        let listening = model.isListening
        let hooked = Set(HookTarget.allCases.filter { setup.agents[$0]?.installed == true }.map(\.agent))
        let agents = Connection.agents(installed: hooked, board: model.review.board).map(\.title)
        return Button { nav.open(.agents) } label: {
            HStack(spacing: 10) {
                ZStack(alignment: .bottomTrailing) {
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .font(.system(size: 14, weight: .semibold))
                        .frame(width: 34, height: 34)
                        .background(theme.well, in: Circle())
                    Circle()
                        .fill(listening ? Color(.systemGreen) : Color(.systemRed))
                        .frame(width: 9, height: 9)
                        .overlay(Circle().stroke(theme.card, lineWidth: 2))
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(listening ? "Listening" : "Not listening")
                        .font(.system(size: 13, weight: .semibold))
                    Text(agents.isEmpty ? "No agents connected" : agents.joined(separator: " · "))
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(10)
            .background(theme.card, in: .rect(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(theme.line))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Agents and the connection")
        .accessibilityLabel(listening ? "Listening. \(agents.joined(separator: ", "))" : "Not listening")
    }
}

private struct SidebarRow: View {
    let page: Page
    let badge: Int
    let selected: Bool
    let action: () -> Void
    @State private var hovering = false
    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: action) {
            HStack(spacing: 11) {
                Image(systemName: page.symbol)
                    .symbolVariant(selected ? .fill : .none)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(selected ? theme.onAccent : .secondary)
                    .frame(width: 28, height: 28)
                    .background(selected ? theme.accent : .clear, in: .rect(cornerRadius: 8))
                Text(page.title)
                    .font(.system(size: 14, weight: selected ? .semibold : .regular))
                    .foregroundStyle(.primary)
                Spacer(minLength: 4)
                if badge > 0 {
                    Text("\(badge)")
                        .font(.system(size: 12, weight: .semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 1)
                        .background(selected ? theme.well : .clear, in: Capsule())
                        .contentTransition(.numericText())
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 5)
            .background(
                selected ? theme.selection : (hovering ? theme.selection.opacity(0.5) : .clear),
                in: .rect(cornerRadius: 12)
            )
            .shadow(color: .black.opacity(selected ? 0.05 : 0), radius: 4, y: 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
        .help("\(page.title) (\(page.keyHint))")
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityValue(badge > 0 ? "\(badge)" : "")
    }
}
