import AppKit
import DiffloomCore
import SwiftUI

/// The menu bar panel: the sessions, the groups, and one group in detail.
struct PanelView: View {
    let model: CaptureModel
    @Environment(\.openWindow) private var openWindow
    @AppStorage(Notifier.quietKey) private var quiet = false

    private var review: ReviewModel { model.review }

    var body: some View {
        VStack(spacing: 0) {
            if let card = review.openGroup.flatMap(review.board.card(containing:)) {
                GroupView(card: card, review: review, show: show)
            } else {
                overview
            }
            Divider()
            footer
        }
        .frame(width: 420, height: 560)
        .onAppear { review.refresh() }
    }

    private var overview: some View {
        let board = review.board
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Review").font(.headline)
                Text(summary(board)).font(.callout).foregroundStyle(.secondary)
                Spacer()
                Button("Clear") { review.clear() }
                    .disabled(board.cards.isEmpty && board.chips.isEmpty)
                    .help("Hide finished sessions. Nothing is deleted, and a session that acts again returns.")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            if let message = review.message {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 14)
                    .padding(.bottom, 6)
            }
            ForEach(problems, id: \.self) { problem in
                Text(problem)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(.horizontal, 14)
                    .padding(.bottom, 6)
            }
            if !board.chips.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(board.chips) { SessionChipView(chip: $0) }
                    }
                    .padding(.horizontal, 14)
                }
                .frame(height: 28)
                .padding(.bottom, 8)
            }
            Divider()
            if board.cards.isEmpty {
                empty
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(board.cards) { card in
                            GroupRow(card: card) { review.openGroup = card.id }
                            Divider().padding(.leading, 14)
                        }
                    }
                }
            }
        }
    }

    private var empty: some View {
        VStack(spacing: 4) {
            Spacer()
            Text("Nothing to review").font(.headline)
            Text("Changes your agents make show up here, grouped.")
                .font(.callout)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var footer: some View {
        HStack {
            Button("Preferences…") { show("preferences") }
            if review.lastRevert != nil {
                Button("Undo last revert…") { review.undoLast() }
            }
            Button {
                quiet.toggle()
            } label: {
                Image(systemName: quiet ? "bell.slash.fill" : "bell")
            }
            .buttonStyle(.borderless)
            .help(quiet ? "Do Not Disturb is on. Click to get notifications again." : "Turn on Do Not Disturb")
            .accessibilityLabel(quiet ? "Do Not Disturb, on" : "Do Not Disturb, off")
            Menu("More") {
                Button("About Diffloom") { show("about") }
                Button("Set up again…") { show("welcome") }
                Divider()
                Button("Sessions") { show("sessions") }
                Button("Event log") { show("event-log") }
                Button("Changes of selected session") {
                    model.loadChanges()
                    show("changes")
                }
                Divider()
                Button("Test: restart the listener") { model.simulateListenerFailure() }
            }
            .fixedSize()
            Spacer()
            Button("Quit") { NSApplication.shared.terminate(nil) }
                .keyboardShortcut("q")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    private var problems: [String] {
        [model.problem, review.failure, review.board.notice].compactMap { $0 }
    }

    private func summary(_ board: ReviewBoard) -> String {
        board.cards.isEmpty ? "" : "\(board.readyCount) of \(board.cards.count) ready"
    }

    private func show(_ window: String) {
        openWindow(id: window)
        NSApplication.shared.activate()
    }
}

struct SessionChipView: View {
    let chip: SessionChip

    var body: some View {
        let session = chip.session
        HStack(spacing: 5) {
            Dot(colour: session.state.colour, label: session.state.title, size: 7)
            Text("\(session.agent.title) · \(session.folderName)")
                .font(.caption)
                .lineLimit(1)
            if let prompt = session.firstPrompt?.split(whereSeparator: \.isNewline).first {
                Text(String(prompt.prefix(16)) + (prompt.count > 16 ? "…" : ""))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            if !chip.flags.isEmpty {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.caption2)
                    .foregroundStyle(chip.flags.map(\.severity).max()?.colour ?? .red)
                    .accessibilityLabel(chip.flags.map(\.message).joined(separator: ", "))
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(.quaternary, in: Capsule())
        .help(help)
    }

    private var help: String {
        let session = chip.session
        let prompt = session.firstPrompt.map { "\n\($0)" } ?? ""
        let flags = chip.flags.map { "\n\($0.message)" }.joined()
        let gone = chip.folderGone ? "\nThis folder no longer exists." : ""
        return "\(session.agent.title) in \(session.cwd): \(session.state.title)\(prompt)\(flags)\(gone)"
    }
}

struct GroupRow: View {
    let card: GroupCard
    let open: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: open) {
            HStack(alignment: .top, spacing: 10) {
                Dot(colour: card.risk.status.colour, label: card.risk.status.title, size: 10)
                    .padding(.top, 4)
                VStack(alignment: .leading, spacing: 3) {
                    Text(card.group.label)
                        .font(.system(size: 13, weight: .medium))
                        .lineLimit(1)
                    HStack(spacing: 6) {
                        Text(card.project)
                        Text("·")
                        Text("^[\(card.sessions.count) session](inflect: true)")
                        Text("·")
                        Text("^[\(card.group.files.count) file](inflect: true)")
                        if !card.isReady {
                            Text("in progress")
                                .padding(.horizontal, 5)
                                .background(Color(.systemBlue).opacity(0.2), in: Capsule())
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .contentShape(Rectangle())
            .background(hovering ? Color.primary.opacity(0.06) : .clear)
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}
