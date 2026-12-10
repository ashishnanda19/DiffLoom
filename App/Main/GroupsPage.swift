import DiffloomCore
import SwiftUI

/// The review: groups on the left, the chosen group in the middle, a file's diff on the right.
struct GroupsPage: View {
    let review: ReviewModel
    @Bindable var nav: Navigator
    @Environment(\.theme) private var theme

    private var board: ReviewBoard { review.board }
    private var card: GroupCard? { nav.group.flatMap(board.card(containing:)) }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            PageHeader(title: "Groups", subtitle: subtitle) {
                HStack(spacing: 8) {
                    if review.lastRevert != nil {
                        Button("Undo last revert") { review.undoLast() }
                            .buttonStyle(.quietCapsule)
                    }
                    Button("Clear finished") { review.clear() }
                        .buttonStyle(.quietCapsule)
                        .disabled(board.cards.isEmpty && board.chips.isEmpty)
                        .help("Hide finished sessions. Nothing is deleted, and a session that acts again returns.")
                }
            }
            if let message = review.message {
                Text(message).font(.callout).foregroundStyle(.secondary)
            }
            Card(padding: 0) {
                if board.cards.isEmpty {
                    EmptyState(
                        symbol: "tray", title: "Nothing to review",
                        detail: "Changes your agents make appear here, grouped with related changes from other sessions.")
                } else {
                    panes
                }
            }
            .frame(maxHeight: .infinity)
            hints
        }
        .padding(.horizontal, 32)
        .padding(.top, 32)
        .padding(.bottom, 20)
        .onAppear(perform: keepSelection)
        .onChange(of: board) { keepSelection() }
        .background { keys }
    }

    private var subtitle: String {
        board.cards.isEmpty
            ? "Related changes from every session, in one list with the reason."
            : "\(board.readyCount) of \(board.cards.count) ready for review"
    }

    private var panes: some View {
        HStack(spacing: 0) {
            list.frame(width: 260)
            Divider()
            if let card {
                GroupView(card: card, review: review, show: show, back: false, selected: nav.file)
                    .frame(minWidth: 300, idealWidth: 340, maxWidth: nav.file == nil ? .infinity : 340)
                    .id(card.id)
                if let path = nav.file, let file = card.group.files.first(where: { $0.path == path }) {
                    Divider()
                    DiffPageView(
                        file: file, page: DiffPage.make(file, flags: card.risk.flags), card: card, review: review,
                        close: { nav.file = nil })
                        .frame(maxWidth: .infinity)
                }
            } else {
                EmptyState(symbol: "square.stack.3d.up", title: "Pick a group", detail: "Its files, flags and sessions show here.")
            }
        }
    }

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: 2) {
                ForEach(board.cards) { card in
                    Button { nav.group = card.id } label: {
                        GroupListRow(card: card)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(nav.group == card.id ? theme.accent.opacity(0.1) : .clear))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(8)
        }
        .focusable()
        .focusEffectDisabled()
        .onKeyPress(.upArrow) { step(-1) }
        .onKeyPress(.downArrow) { step(1) }
        .onChange(of: nav.group) { keepSelection() }
    }

    /// Moves the group selection up or down by one.
    private func step(_ by: Int) -> KeyPress.Result {
        let ids = board.cards.map(\.id)
        guard !ids.isEmpty else { return .ignored }
        let now = nav.group.flatMap { ids.firstIndex(of: $0) } ?? -by
        nav.group = ids[min(max(now + by, 0), ids.count - 1)]
        return .handled
    }

    /// The panel's group view asks for windows by name; here they open in place.
    private func show(_ id: String) {
        switch id {
        case "diff": nav.file = review.diffPath
        case "sendback": nav.sendBack = true
        default: break
        }
    }

    /// Keeps a group selected, and drops a file that left it.
    private func keepSelection() {
        if card == nil { nav.group = board.cards.first?.id }
        if let path = nav.file, card?.group.files.contains(where: { $0.path == path }) != true { nav.file = nil }
    }

    private var hints: some View {
        HStack(spacing: 16) {
            hint("↑↓", "Move")
            hint("⇧⌘↩", "Approve group")
            hint("⌘↩", "Approve file")
            hint("⌘E", "Open in editor")
            hint("⌘K", "Search")
            Spacer()
        }
        .font(.system(size: 12))
        .foregroundStyle(.secondary)
    }

    private func hint(_ keys: String, _ label: String) -> some View {
        HStack(spacing: 6) {
            KeyHint(keys)
            Text(label)
        }
    }

    /// The group and file shortcuts, as hidden buttons so they work without the app menu.
    private var keys: some View {
        ZStack {
            Button("Approve group") { if let card { review.toggleApproval(card) } }
                .keyboardShortcut(.return, modifiers: [.command, .shift])
            Button("Approve file") {
                if let card, let path = nav.file, let file = card.group.files.first(where: { $0.path == path }) {
                    review.toggleApproval(file, now: card.reviews[path]?.state ?? .unreviewed)
                }
            }
            .keyboardShortcut(.return, modifiers: .command)
            Button("Open in editor") {
                if let card, let path = nav.file ?? card.group.files.first?.path {
                    let line = card.group.files.first { $0.path == path }?.hunks.first?.newStart
                    review.openInEditor(path, line: line)
                }
            }
            .keyboardShortcut("e", modifiers: .command)
        }
        .opacity(0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct GroupListRow: View {
    let card: GroupCard

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Dot(colour: card.risk.status.colour, label: card.risk.status.title, size: 9, live: !card.isReady)
                .padding(.top, 5)
            VStack(alignment: .leading, spacing: 3) {
                Text(card.group.label).font(.system(size: 13, weight: .semibold)).lineLimit(2)
                Text(GroupLine.detail(card)).font(.system(size: 11.5)).foregroundStyle(.secondary).lineLimit(1)
                if card.state != .unreviewed || !card.isReady {
                    Pill(
                        text: !card.isReady ? "in progress" : card.state == .approved ? "approved" : "sent back",
                        colour: !card.isReady ? Color(.systemBlue) : card.state == .approved ? Color(.systemGreen) : .secondary)
                }
            }
        }
        .padding(.vertical, 5)
    }
}
