import AppKit
import DiffloomCore
import SwiftUI

/// The menu bar panel: the sessions, the groups, and one group in detail.
struct PanelView: View {
    let model: CaptureModel
    /// The main window's place, so the panel can open a page of it. Previews get their own.
    var nav = Navigator()
    @Environment(\.openWindow) private var openWindow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(Notifier.quietKey) private var quiet = false

    private var review: ReviewModel { model.review }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                if let card = review.openGroup.flatMap(review.board.card(containing:)) {
                    GroupView(card: card, review: review, show: show)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                } else {
                    overview
                        .transition(.move(edge: .leading).combined(with: .opacity))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            Divider()
            footer
        }
        .frame(width: 420, height: 560)
        .animation(reduceMotion ? nil : .snappy(duration: 0.28), value: review.openGroup)
        .onAppear { review.refresh() }
    }

    private var overview: some View {
        let board = review.board
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("Review").font(.title3.weight(.semibold))
                if !board.cards.isEmpty {
                    Text(summary(board))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .contentTransition(.numericText())
                }
                Spacer()
                Button("Clear") { review.clear() }
                    .buttonStyle(.borderless)
                    .foregroundStyle(.secondary)
                    .disabled(board.cards.isEmpty && board.chips.isEmpty)
                    .help("Hide finished sessions. Nothing is deleted, and a session that acts again returns.")
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 10)

            if let message = review.message {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
            }
            ForEach(problems, id: \.self) { problem in
                Label(problem, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(Color(.systemRed))
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemRed).opacity(0.1), in: .rect(cornerRadius: 8))
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
            }
            if !board.chips.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(board.chips) { SessionChipView(chip: $0) }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 4)
                }
                // Fades at the right edge, so a long row of sessions shows it scrolls.
                .mask(
                    LinearGradient(
                        stops: [.init(color: .black, location: 0.9), .init(color: .clear, location: 1)],
                        startPoint: .leading, endPoint: .trailing)
                )
                .padding(.bottom, 8)
            }
            Divider()
            if board.cards.isEmpty {
                empty
            } else {
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(board.cards) { card in
                            GroupRow(card: card) { review.openGroup = card.id }
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                    .padding(6)
                }
                .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: board.cards.map(\.id))
            }
        }
    }

    private var empty: some View {
        VStack(spacing: 8) {
            Spacer()
            Image(systemName: "tray")
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(.tertiary)
            Text("Nothing to review").font(.headline)
            Text("Changes your agents make appear here, grouped.")
                .font(.callout)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .transition(.opacity)
    }

    private var footer: some View {
        HStack(spacing: 2) {
            Button {
                open(.overview)
            } label: {
                Label("Open Diffloom", systemImage: "macwindow")
                    .padding(.horizontal, 4)
            }
            .buttonStyle(.borderless)
            .keyboardShortcut("o")
            .help("Open the Diffloom window (⌘O)")
            IconButton(symbol: "gearshape", help: "Settings") { open(.settings) }
            IconButton(
                symbol: quiet ? "bell.slash.fill" : "bell",
                help: quiet ? "Do Not Disturb is on. Click to get notifications again." : "Turn on Do Not Disturb"
            ) { quiet.toggle() }
            Menu {
                Button("About Diffloom") { open(.settings, pane: .about) }
                Button("Set up again…") { show("welcome") }
                Divider()
                Menu("Diagnostics") {
                    Button("Sessions") { open(.sessions) }
                    Button("Event log") { open(.activity) }
                }
            } label: {
                Image(systemName: "ellipsis")
                    .frame(width: 26, height: 24)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("More")
            if review.lastRevert != nil {
                Button("Undo last revert") { review.undoLast() }
                    .buttonStyle(.borderless)
                    .padding(.leading, 6)
                    .transition(.opacity)
            }
            Spacer()
            Button("Quit") { NSApplication.shared.terminate(nil) }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .keyboardShortcut("q")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
    }

    private var problems: [String] {
        [model.problem, review.failure, review.board.notice].compactMap { $0 }
    }

    private func summary(_ board: ReviewBoard) -> String {
        "\(board.readyCount) of \(board.cards.count) ready"
    }

    private func show(_ window: String) {
        openWindow(id: window)
        NSApplication.shared.activate()
    }

    /// Opens the main window on a page.
    private func open(_ page: Page, pane: SettingsPane? = nil) {
        if let pane { nav.open(pane) } else { nav.go(page) }
        show("main")
    }
}

struct SessionChipView: View {
    let chip: SessionChip

    var body: some View {
        let session = chip.session
        HStack(spacing: 6) {
            Dot(colour: session.state.colour, label: session.state.title, size: 7, live: session.state == .working)
            Text("\(session.agent.title) · \(label)")
                .font(.caption)
                .lineLimit(1)
            if !chip.flags.isEmpty {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.caption2)
                    .foregroundStyle(chip.flags.map(\.severity).max()?.colour ?? .red)
                    .accessibilityLabel(chip.flags.map(\.message).joined(separator: ", "))
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(.quaternary.opacity(0.7), in: Capsule())
        .help(help)
    }

    /// What the session was asked, which tells sessions in one repository apart; else the folder.
    private var label: String {
        let session = chip.session
        guard let line = session.firstPrompt?.split(whereSeparator: \.isNewline).first else { return session.folderName }
        return line.count > 24 ? String(line.prefix(24)) + "…" : String(line)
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

    private var worst: Flag? { card.risk.flags.max { $0.severity < $1.severity } }

    var body: some View {
        Button(action: open) {
            HStack(alignment: .top, spacing: 10) {
                Dot(colour: card.risk.status.colour, label: card.risk.status.title, size: 10, live: !card.isReady)
                    .padding(.top, 5)
                VStack(alignment: .leading, spacing: 3) {
                    Text(card.group.label)
                        .font(.system(size: 13, weight: .medium))
                        .lineLimit(1)
                    HStack(spacing: 5) {
                        Text(card.project)
                        Text("·")
                        Text("^[\(card.sessions.count) session](inflect: true)")
                        Text("·")
                        Text("^[\(card.group.files.count) file](inflect: true)")
                        if !card.isReady { Pill(text: "in progress", colour: Color(.systemBlue)) }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    if let worst {
                        Text(card.risk.flags.count > 1 ? "\(worst.message) · +\(card.risk.flags.count - 1) more" : worst.message)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(hovering ? .secondary : .tertiary)
                    .offset(x: hovering ? 2 : 0)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .contentShape(Rectangle())
            .background(Color.primary.opacity(hovering ? 0.07 : 0), in: .rect(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.14), value: hovering)
    }
}
