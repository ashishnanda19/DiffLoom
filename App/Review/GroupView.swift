import AppKit
import DiffloomCore
import SwiftUI

/// One group: why it is a group, what was flagged, and the files by session.
struct GroupView: View {
    let card: GroupCard
    let review: ReviewModel
    let show: (String) -> Void
    /// The panel shows a way back to its list; the main window does not need one.
    var back = true
    /// The file whose diff is showing, marked in the list.
    var selected: String?
    @State private var showReasons = false
    @State private var showAllFlags = false
    /// Past this many flags, the rest wait behind "Show more", so the files stay in view.
    private let flagLimit = 4

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if back {
                Button {
                    review.openGroup = nil
                } label: {
                    Label("Groups", systemImage: "chevron.left")
                }
                .buttonStyle(.link)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                Divider()
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    reasons
                    flags
                    AIReviewSection(card: card, review: review)
                    ForEach(GroupDetail.sections(card)) { section in
                        SessionSection(section: section, card: card, review: review, selected: selected, open: open)
                    }
                }
                .padding(14)
            }
        }
    }

    private func open(_ path: String) {
        review.diffPath = path
        show("diff")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                Dot(colour: card.risk.status.colour, label: card.risk.status.title, size: 12, live: !card.isReady)
                    .padding(.top, 5)
                Text(card.group.label).font(.title3.weight(.semibold)).lineLimit(3)
            }
            HStack(spacing: 6) {
                Text(card.project).foregroundStyle(.secondary)
                Pill(text: card.risk.status.title, colour: card.risk.status.colour)
                if !card.isReady { Pill(text: "in progress", colour: Color(.systemBlue)) }
                if card.state != .unreviewed {
                    Pill(text: card.state == .approved ? "approved" : "sent back", colour: card.state == .approved ? Color(.systemGreen) : .secondary)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .font(.callout)
            HStack(spacing: 8) {
                if card.isApproved {
                    Button("Unapprove") { review.toggleApproval(card) }
                } else {
                    Button("Approve all") { review.toggleApproval(card) }
                        .buttonStyle(.borderedProminent)
                        .help("Mark every file in this group as reviewed. An approval lapses if a file changes.")
                }
                Button("Send back…") {
                    review.sendBackPath = card.id
                    show("sendback")
                }
                .help("Write a prompt from the flags to give back to the agent.")
                AIReviewButton(card: card, review: review)
            }
            .controlSize(.regular)
        }
        .animation(.snappy(duration: 0.25), value: card.state)
    }

    private var reasons: some View {
        DisclosureGroup(isExpanded: $showReasons.animation(.snappy(duration: 0.25))) {
            VStack(alignment: .leading, spacing: 5) {
                if card.group.reasons.isEmpty {
                    Text("Nothing links these files to each other.").foregroundStyle(.secondary)
                }
                ForEach(card.group.reasons, id: \.self) { reason in
                    Label(reason, systemImage: "link").labelStyle(BulletStyle())
                }
            }
            .padding(.top, 4)
        } label: {
            Text("Why these files are grouped").font(.subheadline.weight(.semibold))
        }
        .padding(10)
        .background(.quaternary.opacity(0.4), in: .rect(cornerRadius: 10))
    }

    @ViewBuilder private var flags: some View {
        if !card.risk.flags.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Flags").font(.subheadline.weight(.semibold))
                let all = card.risk.flags
                let shown = showAllFlags || all.count <= flagLimit + 1 ? all : Array(all.prefix(flagLimit))
                ForEach(Array(shown.enumerated()), id: \.offset) { _, flag in
                    HStack(spacing: 8) {
                        Dot(colour: flag.severity.colour, label: flag.severity.title, size: 8)
                        Text(flag.message).lineLimit(1)
                        Spacer(minLength: 8)
                        Text(place(flag))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        if let path = flag.path {
                            EditorButton { review.openInEditor(path, line: flag.line) }
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(flag.severity.colour.opacity(0.1), in: .rect(cornerRadius: 8))
                    .help(flag.ruleID)
                }
                if shown.count < all.count {
                    Button("Show \(all.count - shown.count) more") {
                        withAnimation(.snappy(duration: 0.25)) { showAllFlags = true }
                    }
                    .buttonStyle(.link)
                    .font(.caption)
                }
            }
        }
    }

    /// "checkout.js:12", or the session for a command.
    private func place(_ flag: Flag) -> String {
        if let path = flag.path {
            return "\(card.name(path))\(flag.line.map { ":\($0)" } ?? "")"
        }
        let who = card.sessions.first { $0.id == flag.sessionID }
        return who.map { "\($0.agent.title) in \($0.folderName)" } ?? "a session"
    }
}

private struct BulletStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            configuration.icon.font(.caption2).foregroundStyle(.secondary)
            configuration.title
        }
    }
}

/// Opens the file in the user's editor.
struct EditorButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "arrow.up.forward.square")
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .help("Open in your editor")
        .accessibilityLabel("Open in editor")
    }
}

/// "approved", "changed since approval", and the like.
struct ReviewTag: View {
    let review: FileReview

    var body: some View {
        if let text {
            Text(text)
                .font(.caption2)
                .padding(.horizontal, 5)
                .background(colour.opacity(0.2), in: Capsule())
                .foregroundStyle(.secondary)
        }
    }

    private var text: String? {
        if review.changedSince == .approved { return "changed since approval" }
        if review.changedSince == .sentBack { return "changed since sent back" }
        switch review.state {
        case .approved: return "approved"
        case .sentBack: return "sent back"
        case .reverted: return "partly reverted"
        case .unreviewed: return nil
        }
    }

    private var colour: Color {
        if review.changedSince != nil { return Color(.systemOrange) }
        return review.state == .approved ? Color(.systemGreen) : Color(.systemGray)
    }
}

private struct SessionSection: View {
    let section: GroupDetail.Section
    let card: GroupCard
    let review: ReviewModel
    let selected: String?
    let open: (String) -> Void

    var body: some View {
        let session = section.session
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Dot(colour: session.state.colour, label: session.state.title, size: 8)
                Text("\(session.agent.title) · \(session.folderName)")
                    .font(.subheadline.weight(.semibold))
                Text(session.state.title).font(.caption).foregroundStyle(.secondary)
            }
            if let prompt = session.firstPrompt {
                Text("“\(prompt)”").font(.caption).foregroundStyle(.secondary).lineLimit(2)
            }
            ForEach(section.files) { entry in
                FileRow(
                    entry: entry, state: card.reviews[entry.file.path] ?? .unreviewed,
                    selected: entry.file.path == selected,
                    open: { open(entry.file.path) },
                    approve: { review.toggleApproval(entry.file, now: card.reviews[entry.file.path]?.state ?? .unreviewed) },
                    editor: { review.openInEditor(entry.file.path, line: entry.file.hunks.first?.newStart) })
            }
        }
    }
}

private struct FileRow: View {
    let entry: GroupDetail.Entry
    let state: FileReview
    let selected: Bool
    let open: () -> Void
    let approve: () -> Void
    let editor: () -> Void
    @State private var hovering = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 8) {
                Button(action: open) {
                    HStack(spacing: 8) {
                        Text(letter)
                            .font(.system(.caption, design: .monospaced).weight(.bold))
                            .foregroundStyle(colour)
                            .frame(width: 14)
                            .accessibilityLabel(entry.file.change.rawValue)
                        Text(entry.file.name)
                            .font(.system(.callout, design: .monospaced))
                            .lineLimit(1)
                            .truncationMode(.middle)
                        ReviewTag(review: state)
                        Spacer(minLength: 0)
                        Dot(colour: entry.status.colour, label: entry.status.title, size: 8)
                    }
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Button(action: approve) {
                    Image(systemName: state.state == .approved ? "checkmark.circle.fill" : "checkmark.circle")
                        .foregroundStyle(state.state == .approved ? Color(.systemGreen) : .secondary)
                }
                .buttonStyle(.plain)
                .symbolEffect(.bounce, value: state.state == .approved)
                .help(state.state == .approved ? "Take the approval back" : "Approve this file")
                .accessibilityLabel(state.state == .approved ? "Unapprove" : "Approve")
                EditorButton(action: editor)
            }
            .padding(.horizontal, 6)
            .background(Color.primary.opacity(selected ? 0.1 : hovering ? 0.07 : 0), in: .rect(cornerRadius: 6))
            .onHover { hovering = $0 }
            .animation(.easeOut(duration: 0.12), value: hovering)
            ForEach(Array(entry.overlaps.enumerated()), id: \.offset) { _, overlap in
                Label(overlap.note, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(overlap.isRed ? Color(.systemRed) : Color(.systemOrange))
                    .padding(.leading, 28)
            }
        }
    }

    private var letter: String {
        switch entry.file.change {
        case .added: "A"
        case .modified: "M"
        case .deleted: "D"
        }
    }

    private var colour: Color {
        switch entry.file.change {
        case .added: Color(.systemGreen)
        case .modified: Color(.systemOrange)
        case .deleted: Color(.systemRed)
        }
    }
}
