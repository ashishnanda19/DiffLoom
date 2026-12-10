import DiffloomCore
import SwiftUI

/// The first page: a greeting, what needs you, the groups ready for review, and whether
/// each agent is connected.
struct OverviewPage: View {
    let model: CaptureModel
    let setup: SetupModel
    let nav: Navigator
    @Environment(\.theme) private var theme

    private var review: ReviewModel { model.review }

    var body: some View {
        // Redrawn twice a minute, so quiet sessions turn stale and the greeting changes.
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let summary = OverviewSummary.make(
                board: review.board, agents: installed.count, listening: model.isListening, now: context.date)
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    PageHeader(
                        title: DayPart.of(context.date, calendar: .current).greeting,
                        subtitle: summary.line)
                    StatusCard(summary: summary, setup: setup, primary: { act(on: summary.status) })
                    ForEach(problems, id: \.self) { problem in
                        Label(problem, systemImage: "exclamationmark.triangle.fill")
                            .font(.callout)
                            .foregroundStyle(Color(.systemRed))
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(.systemRed).opacity(0.08), in: .rect(cornerRadius: 12))
                    }
                    HStack(alignment: .top, spacing: 24) {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionLabel("Ready for review")
                            ready
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        VStack(alignment: .leading, spacing: 12) {
                            SectionLabel("On this Mac")
                            connections
                            tip
                        }
                        .frame(width: 340)
                    }
                }
                .padding(36)
            }
        }
    }

    /// Hooks found, or sessions heard from.
    private var installed: [Agent] {
        Connection.agents(
            installed: Set(HookTarget.allCases.filter { setup.agents[$0]?.installed == true }.map(\.agent)),
            board: review.board)
    }

    private var problems: [String] {
        [review.failure, review.board.notice].compactMap { $0 }
    }

    private func act(on status: OverviewSummary.Status) {
        switch status {
        case .notListening: nav.go(.activity)
        case .noAgents: nav.open(.agents)
        case .needsYou: nav.go(.sessions)
        case .ready:
            if let card = review.board.cards.first(where: { $0.isReady && !$0.isApproved }) {
                nav.open(group: card.id)
            }
        case .allSet: Task { await setup.sendTest() }
        }
    }

    @ViewBuilder private var ready: some View {
        let cards = review.board.cards.filter { !$0.isApproved }
        if cards.isEmpty {
            Card {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Nothing to review yet").font(.headline)
                    Text("When an agent changes files, they show up here, grouped with related changes from other sessions.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
        } else {
            Card(padding: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(cards.prefix(6).enumerated()), id: \.element.id) { index, card in
                        if index > 0 { Divider().padding(.leading, 44) }
                        GroupLine(card: card) { nav.open(group: card.id) }
                    }
                    if cards.count > 6 {
                        Divider()
                        Button("Show all \(cards.count) groups") { nav.go(.groups) }
                            .buttonStyle(.link)
                            .padding(12)
                    }
                }
            }
        }
    }

    private var connections: some View {
        Card(padding: 0) {
            VStack(spacing: 0) {
                ForEach(Array(HookTarget.allCases.enumerated()), id: \.element) { index, target in
                    if index > 0 { Divider().padding(.leading, 52) }
                    let on = installed.contains(target.agent)
                    ConnectionLine(
                        mark: AnyView(AgentMark(title: target.title)), title: target.title, ok: on,
                        state: on ? "Ready" : "Connect"
                    ) { nav.open(.agents) }
                }
                Divider().padding(.leading, 52)
                ConnectionLine(
                    mark: AnyView(Image(systemName: "dot.radiowaves.left.and.right").frame(width: 22)),
                    title: "Listening on this Mac", ok: model.isListening,
                    state: model.isListening ? "Ready" : "Retrying"
                ) { nav.go(.activity) }
            }
        }
    }

    private var tip: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "lightbulb")
                .foregroundStyle(.secondary)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 4) {
                Text("Session not showing up?").font(.system(size: 13, weight: .semibold))
                Text("Agents read their hooks when they start. Restart any session that was open before you connected. Codex also asks you to trust new hooks once with /hooks.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.well, in: .rect(cornerRadius: 14))
    }
}

/// The big card at the top: one sentence about where things stand, and the next step.
private struct StatusCard: View {
    let summary: OverviewSummary
    let setup: SetupModel
    let primary: () -> Void
    @Environment(\.theme) private var theme

    var body: some View {
        Card {
            HStack(spacing: 16) {
                Image(systemName: symbol)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(good ? theme.onAccent : .white)
                    .frame(width: 46, height: 46)
                    .background(good ? theme.accent : colour, in: Circle())
                    .contentTransition(.symbolEffect(.replace))
                VStack(alignment: .leading, spacing: 3) {
                    Text(summary.title).font(.system(size: 18, weight: .bold))
                    Text(summary.detail).font(.callout).foregroundStyle(.secondary)
                }
                Spacer(minLength: 12)
                if summary.status == .allSet, setup.test != .idle {
                    testResult
                }
                Button(action: primary) {
                    Label(button, systemImage: buttonSymbol)
                }
                .buttonStyle(.capsule)
                .disabled(summary.status == .allSet && (!setup.hasShim || setup.test == .waiting))
            }
        }
    }

    @ViewBuilder private var testResult: some View {
        switch setup.test {
        case .waiting: ProgressView().controlSize(.small)
        case .connected: Label("Heard it", systemImage: "checkmark").foregroundStyle(Color(.systemGreen)).font(.callout.weight(.medium))
        case .silent: Text("Not heard").foregroundStyle(Color(.systemRed)).font(.callout)
        case .idle: EmptyView()
        }
    }

    private var good: Bool { summary.status == .allSet }

    private var symbol: String {
        switch summary.status {
        case .allSet: "checkmark"
        case .ready: "tray.full.fill"
        case .needsYou: "hand.raised.fill"
        case .noAgents: "powerplug.fill"
        case .notListening: "exclamationmark"
        }
    }

    private var colour: Color {
        switch summary.status {
        case .needsYou: Color(.systemOrange)
        case .notListening: Color(.systemRed)
        default: theme.accent
        }
    }

    private var button: String {
        switch summary.status {
        case .allSet: "Send a test event"
        case .ready: "Review now"
        case .needsYou: "Show sessions"
        case .noAgents: "Connect agents"
        case .notListening: "Open activity"
        }
    }

    private var buttonSymbol: String {
        summary.status == .allSet ? "play.fill" : "arrow.right"
    }
}

/// A group in a list: its colour, name, and what it holds.
struct GroupLine: View {
    let card: GroupCard
    let open: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: open) {
            HStack(spacing: 12) {
                Dot(colour: card.risk.status.colour, label: card.risk.status.title, size: 10, live: !card.isReady)
                    .frame(width: 20)
                VStack(alignment: .leading, spacing: 2) {
                    Text(card.group.label).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                    Text(GroupLine.detail(card)).font(.system(size: 12)).foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Text(card.risk.status.title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(card.risk.status.colour)
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(Color.primary.opacity(hovering ? 0.04 : 0))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }

    /// "shop · 3 sessions · 7 files".
    static func detail(_ card: GroupCard) -> String {
        let sessions = card.sessions.count
        let files = card.group.files.count
        return "\(card.project) · \(sessions) session\(sessions == 1 ? "" : "s") · \(files) file\(files == 1 ? "" : "s")"
    }
}

private struct ConnectionLine: View {
    let mark: AnyView
    let title: String
    let ok: Bool
    let state: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: ok ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(ok ? Color(.systemGreen) : Color(.systemOrange))
                Text(title).font(.system(size: 14, weight: .medium))
                mark
                Spacer()
                Text(state)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(ok ? Color(.systemGreen) : Color(.systemOrange))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
