import AppKit
import DiffloomCore
import SwiftUI

/// One group: why it is a group, what was flagged, and the files by session.
struct GroupView: View {
    let card: GroupCard
    let review: ReviewModel
    let show: (String) -> Void
    @State private var showReasons = true

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                review.openGroup = nil
            } label: {
                Label("Groups", systemImage: "chevron.left")
            }
            .buttonStyle(.link)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    reasons
                    flags
                    AIReviewSection(card: card, review: review)
                    ForEach(GroupDetail.sections(card)) { section in
                        SessionSection(section: section, card: card, review: review, open: open)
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
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 8) {
                Dot(colour: card.risk.status.colour, label: card.risk.status.title, size: 12)
                    .padding(.top, 4)
                Text(card.group.label).font(.title3.weight(.semibold)).lineLimit(3)
            }
            Text("\(card.project) · \(card.risk.status.title)\(card.isReady ? "" : " · in progress")")
                .font(.callout)
                .foregroundStyle(.secondary)
            HStack(spacing: 8) {
                Button(card.isApproved ? "Unapprove" : "Approve all") { review.toggleApproval(card) }
                    .help("Mark every file in this group as reviewed. An approval lapses if a file changes.")
                Button("Send back…") {
                    review.sendBackPath = card.id
                    show("sendback")
                }
                .help("Write a prompt from the flags to give back to the agent.")
                AIReviewButton(card: card, review: review)
                if card.state != .unreviewed {
                    Text(card.state == .approved ? "approved" : "sent back")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var reasons: some View {
        DisclosureGroup(isExpanded: $showReasons) {
            VStack(alignment: .leading, spacing: 4) {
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
    }

    @ViewBuilder private var flags: some View {
        if !card.risk.flags.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Flags").font(.subheadline.weight(.semibold))
                ForEach(Array(card.risk.flags.enumerated()), id: \.offset) { _, flag in
                    HStack(alignment: .top, spacing: 8) {
                        Dot(colour: flag.severity.colour, label: flag.severity.title, size: 8)
                            .padding(.top, 5)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(flag.message)
                            Text(place(flag)).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                        if let path = flag.path {
                            EditorButton { review.openInEditor(path, line: flag.line) }
                        }
                    }
                }
            }
        }
    }

    /// "R10 · checkout.js:12", or the session for a command.
    private func place(_ flag: Flag) -> String {
        if let path = flag.path {
            return "\(flag.ruleID) · \(card.name(path))\(flag.line.map { ":\($0)" } ?? "")"
        }
        let who = card.sessions.first { $0.id == flag.sessionID }
        return "\(flag.ruleID) · \(who.map { "\($0.agent.title) in \($0.folderName)" } ?? "a session")"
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
                Text(prompt).font(.caption).foregroundStyle(.secondary).lineLimit(2)
            }
            ForEach(section.files) { entry in
                FileRow(
                    entry: entry, agent: session.agent, state: card.reviews[entry.file.path] ?? .unreviewed,
                    open: { open(entry.file.path) },
                    approve: { review.toggleApproval(entry.file, now: card.reviews[entry.file.path]?.state ?? .unreviewed) },
                    editor: { review.openInEditor(entry.file.path, line: entry.file.hunks.first?.newStart) })
            }
        }
    }
}

private struct FileRow: View {
    let entry: GroupDetail.Entry
    let agent: Agent
    let state: FileReview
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
                        Text(agent.title)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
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
                .help(state.state == .approved ? "Take the approval back" : "Approve this file")
                .accessibilityLabel(state.state == .approved ? "Unapprove" : "Approve")
                EditorButton(action: editor)
            }
            .padding(.horizontal, 6)
            .background(hovering ? Color.primary.opacity(0.07) : .clear, in: .rect(cornerRadius: 5))
            .onHover { hovering = $0 }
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
