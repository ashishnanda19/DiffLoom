import DiffloomCore
import SwiftUI

/// Every session in three read-only columns: Working, Needs you, Done.
struct SessionsBoardPage: View {
    let review: ReviewModel
    let nav: Navigator

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let lanes = SessionBoard.lanes(review.board, now: context.date)
            VStack(alignment: .leading, spacing: 24) {
                PageHeader(title: "Sessions", subtitle: "Every session sorted into Working, Needs you and Done.")
                if lanes.allSatisfy({ $0.items.isEmpty }) {
                    Card {
                        EmptyState(
                            symbol: "rectangle.split.3x1", title: "No sessions yet",
                            detail: "Start a Claude Code or Codex session in any repository. It appears here as soon as it sends its first event.")
                    }
                    .frame(maxHeight: .infinity)
                } else {
                    HStack(alignment: .top, spacing: 16) {
                        ForEach(lanes) { lane in
                            LaneView(lane: lane, now: context.date) { item in
                                if let group = item.groupID { nav.open(group: group) }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 32)
            .padding(.top, 32)
            .padding(.bottom, 20)
            .frame(maxHeight: .infinity, alignment: .top)
        }
    }
}

private struct LaneView: View {
    let lane: BoardLane
    let now: Date
    let open: (BoardItem) -> Void
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 7) {
                Circle().fill(colour).frame(width: 7, height: 7)
                Text(lane.column.title.uppercased())
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .kerning(0.6)
                    .foregroundStyle(colour)
                Spacer()
                Text("\(lane.items.count)")
                    .font(.system(size: 13, weight: .medium).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
            }
            .padding(.horizontal, 6)
            .padding(.top, 4)
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(lane.items) { item in
                        SessionCard(item: item, now: now) { open(item) }
                    }
                    if lane.items.isEmpty {
                        Text("None")
                            .font(.callout)
                            .foregroundStyle(.tertiary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                    }
                }
            }
            .scrollIndicators(.never)
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(theme.well.opacity(0.6), in: .rect(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(theme.line))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(lane.column.title), \(lane.items.count)")
    }

    private var colour: Color {
        switch lane.column {
        case .working: Color(.systemGreen)
        case .needsYou: Color(.systemOrange)
        case .done: Color(.systemBlue)
        }
    }
}

private struct SessionCard: View {
    let item: BoardItem
    let now: Date
    let open: () -> Void
    @State private var hovering = false
    @Environment(\.theme) private var theme

    private var session: Session { item.session }

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 9) {
                    AgentMark(title: session.agent.title, size: 22)
                    Text(prompt)
                        .font(.system(size: 14, weight: .semibold))
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Spacer(minLength: 0)
                }
                HStack(spacing: 6) {
                    Image(systemName: stateSymbol).frame(width: 16)
                    Text(stateText)
                    Spacer()
                    Text(Ago.text(session.lastEventAt, now: now))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(stateColour)
                line("folder", item.folderGone ? "\(session.folderName) (folder deleted)" : session.folderName)
                line(
                    "doc.on.doc",
                    "\(item.files) file\(item.files == 1 ? "" : "s") changed"
                        + (item.flags > 0 ? " · \(item.flags) flag\(item.flags == 1 ? "" : "s")" : ""))
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.card, in: .rect(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(theme.line))
            .shadow(color: .black.opacity(hovering ? 0.08 : 0.03), radius: hovering ? 8 : 4, y: 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(item.groupID == nil)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
        .help(item.groupID == nil ? (session.firstPrompt ?? session.id) : "Open its group")
    }

    private var prompt: String {
        session.firstPrompt?.split(whereSeparator: \.isNewline).first.map(String.init)
            ?? "\(session.agent.title) in \(session.folderName)"
    }

    private func line(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: symbol).frame(width: 16)
            Text(text).lineLimit(1)
        }
        .font(.system(size: 12.5))
        .foregroundStyle(.secondary)
    }

    private var stateText: String {
        switch session.state {
        case .working: "Working"
        case .needsYou: "Waiting for you"
        case .done: "Session complete"
        case .ended: "Session ended"
        case .stale: "Quiet for 15 minutes"
        }
    }

    private var stateSymbol: String {
        switch session.state {
        case .working: "ellipsis"
        case .needsYou: "exclamationmark.circle"
        case .done: "checkmark"
        case .ended: "stop.circle"
        case .stale: "moon"
        }
    }

    private var stateColour: Color {
        switch session.state {
        case .working: Color(.systemGreen)
        case .needsYou: Color(.systemOrange)
        case .done: Color(.systemGreen)
        case .ended, .stale: .secondary
        }
    }
}
