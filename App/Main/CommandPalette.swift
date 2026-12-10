import DiffloomCore
import SwiftUI

/// ⌘K: one field that finds pages, groups, sessions and actions. ↑↓ move, ↩ runs, Esc closes.
struct CommandPalette: View {
    let model: CaptureModel
    let setup: SetupModel
    let nav: Navigator
    @State private var query = ""
    @State private var index = 0
    @FocusState private var focused: Bool
    @AppStorage(Notifier.quietKey) private var quiet = false
    @AppStorage(Theme.key) private var themeName = Theme.Name.classic.rawValue
    @Environment(\.theme) private var theme

    private var review: ReviewModel { model.review }

    var body: some View {
        let entries = self.entries
        let found = CommandIndex.search(query, in: entries.map(\.item))
        ZStack(alignment: .top) {
            Color.black.opacity(0.18)
                .ignoresSafeArea()
                .onTapGesture { nav.palette = false }
                .accessibilityHidden(true)
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Search pages, groups, sessions and actions", text: $query)
                        .textFieldStyle(.plain)
                        .font(.system(size: 17))
                        .focused($focused)
                        .onSubmit { run(found) }
                    KeyHint("esc")
                }
                .padding(16)
                Divider()
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 2) {
                            ForEach(Array(found.enumerated()), id: \.element.id) { offset, item in
                                ResultRow(item: item, selected: offset == index) {
                                    index = offset
                                    run(found)
                                }
                                .id(item.id)
                            }
                            if found.isEmpty {
                                Text("Nothing matches “\(query)”")
                                    .foregroundStyle(.secondary)
                                    .padding(24)
                            }
                        }
                        .padding(8)
                    }
                    // As tall as its rows, up to seven of them.
                    .frame(height: min(CGFloat(max(found.count, 1)) * 52 + 16, 380))
                    .onChange(of: index) { _, new in
                        if found.indices.contains(new) { proxy.scrollTo(found[new].id) }
                    }
                }
            }
            .frame(width: 600)
            .background(theme.card, in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(theme.line))
            .shadow(color: .black.opacity(0.25), radius: 30, y: 12)
            .padding(.top, 90)
        }
        .onAppear {
            focused = true
#if DEBUG
            query = ProcessInfo.processInfo.environment["DIFFLOOM_SEARCH"] ?? ""
#endif
        }
        .onChange(of: query) { index = 0 }
        .onKeyPress(.downArrow) {
            index = min(index + 1, max(found.count - 1, 0))
            return .handled
        }
        .onKeyPress(.upArrow) {
            index = max(index - 1, 0)
            return .handled
        }
        .onKeyPress(.escape) {
            nav.palette = false
            return .handled
        }
    }

    private func run(_ found: [CommandItem]) {
        guard found.indices.contains(index) else { return }
        let id = found[index].id
        nav.palette = false
        entries.first { $0.item.id == id }?.run()
    }

    private struct Entry {
        let item: CommandItem
        let run: () -> Void
    }

    /// Everything the palette can do right now. Actions on "the group" use the one open on
    /// the Groups page.
    private var entries: [Entry] {
        var list: [Entry] = Page.allCases.map { page in
            Entry(
                item: CommandItem(id: "page:\(page.rawValue)", kind: .page, title: page.title, subtitle: page.keyHint,
                    keywords: page == .settings ? ["preferences", "options"] : []),
                run: { nav.go(page) })
        }
        list += SettingsPane.allCases.filter { $0 != .general }.map { pane in
            Entry(
                item: CommandItem(id: "pane:\(pane.rawValue)", kind: .page, title: "Settings: \(pane.title)"),
                run: { nav.open(pane) })
        }
        for card in review.board.cards {
            list.append(Entry(
                item: CommandItem(id: "group:\(card.id)", kind: .group, title: card.group.label,
                    subtitle: GroupLine.detail(card), keywords: card.group.files.map(\.name)),
                run: { nav.open(group: card.id) }))
        }
        for chip in review.board.chips {
            let session = chip.session
            let group = review.board.cards.first { $0.sessions.contains { $0.id == session.id } }
            list.append(Entry(
                item: CommandItem(id: "session:\(session.id)", kind: .session,
                    title: session.firstPrompt?.split(whereSeparator: \.isNewline).first.map(String.init) ?? session.folderName,
                    subtitle: "\(session.agent.title) · \(session.folderName) · \(session.state.title)"),
                run: { if let group { nav.open(group: group.id) } else { nav.go(.sessions) } }))
        }
        list += actions
        return list
    }

    private var actions: [Entry] {
        var list: [Entry] = []
        if let card = nav.group.flatMap(review.board.card(containing:)) {
            list.append(Entry(
                item: CommandItem(id: "act:approve", kind: .action,
                    title: card.isApproved ? "Unapprove “\(card.group.label)”" : "Approve “\(card.group.label)”",
                    subtitle: "⇧⌘↩"),
                run: { review.toggleApproval(card) }))
            list.append(Entry(
                item: CommandItem(id: "act:sendback", kind: .action, title: "Send back “\(card.group.label)”…",
                    keywords: ["prompt", "agent"]),
                run: {
                    review.sendBackPath = card.id
                    nav.page = .groups
                    nav.sendBack = true
                }))
        }
        if review.lastRevert != nil {
            list.append(Entry(item: CommandItem(id: "act:undo", kind: .action, title: "Undo last revert"), run: { review.undoLast() }))
        }
        list.append(Entry(
            item: CommandItem(id: "act:dnd", kind: .action, title: quiet ? "Turn off Do Not Disturb" : "Turn on Do Not Disturb",
                keywords: ["notifications", "quiet", "mute"]),
            run: { quiet.toggle() }))
        list.append(Entry(
            item: CommandItem(id: "act:clear", kind: .action, title: "Clear finished sessions", keywords: ["hide"]),
            run: { review.clear() }))
        list.append(Entry(
            item: CommandItem(id: "act:test", kind: .action, title: "Send a test event", keywords: ["connection", "check"]),
            run: {
                nav.open(.agents)
                Task { await setup.sendTest() }
            }))
        let other: Theme.Name = themeName == Theme.Name.indigo.rawValue ? .classic : .indigo
        list.append(Entry(
            item: CommandItem(id: "act:theme", kind: .action, title: "Switch to the \(other.title) theme",
                keywords: ["appearance", "colour", "color"]),
            run: { themeName = other.rawValue }))
        return list
    }
}

private struct ResultRow: View {
    let item: CommandItem
    let selected: Bool
    let action: () -> Void
    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .frame(width: 26, height: 26)
                    .background(theme.well, in: .rect(cornerRadius: 7))
                    .foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 1) {
                    Text(item.title).font(.system(size: 14, weight: .medium)).lineLimit(1)
                    if !item.subtitle.isEmpty, item.kind != .page {
                        Text(item.subtitle).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
                Spacer()
                if item.kind == .page, !item.subtitle.isEmpty {
                    KeyHint(item.subtitle)
                } else {
                    Text(item.kind.rawValue.capitalized).font(.system(size: 11)).foregroundStyle(.tertiary)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(selected ? theme.well : .clear, in: .rect(cornerRadius: 10))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var symbol: String {
        switch item.kind {
        case .page: "rectangle.on.rectangle"
        case .group: "square.stack.3d.up"
        case .session: "terminal"
        case .action: "bolt"
        }
    }
}
