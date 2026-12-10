import DiffloomCore
import SwiftUI

/// The diff window: one file of the open group, drawn lazily.
struct DiffView: View {
    let review: ReviewModel

    var body: some View {
        if let path = review.diffPath, let card = review.board.card(containing: path),
            let file = card.group.files.first(where: { $0.path == path })
        {
            DiffPageView(
                file: file, page: DiffPage.make(file, flags: card.risk.flags), card: card,
                review: review)
            .frame(minWidth: 520, minHeight: 320)
        } else {
            VStack(spacing: 4) {
                Text("No file open").font(.headline)
                Text("Pick a file in a group in the menu bar panel.").foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct DiffPageView: View {
    let file: ReviewFile
    let page: DiffPage
    let card: GroupCard
    let review: ReviewModel

    private var state: FileReview { card.reviews[file.path] ?? .unreviewed }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(page.notes.enumerated()), id: \.offset) { index, flag in
                        MessageBar(flag: flag, prefix: flag.line.map { "Line \($0): " } ?? "")
                            .id("note \(index)")
                    }
                    if let message = page.message {
                        Text(message).foregroundStyle(.secondary).padding(14)
                    }
                    ForEach(page.rows) { row in
                        DiffRowView(
                            row: row,
                            revertHunk: row.kind == .hunk && !file.isBinary
                                ? { review.revert(file, hunk: file.hunks[row.hunk], in: card) } : nil,
                            openLine: { line in review.openInEditor(file.path, line: line) })
                    }
                }
            }
        }
    }

    /// Who changed the file: "Claude Code · Codex".
    private var agents: String {
        let who = card.sessions.filter { file.sessionIDs.contains($0.id) }.map(\.agent)
        return Agent.allCases.filter(who.contains).map(\.title).joined(separator: " · ")
    }

    private var header: some View {
        HStack(spacing: 8) {
            Text(file.name)
                .font(.system(.headline, design: .monospaced))
                .lineLimit(1)
                .truncationMode(.middle)
            if !file.isBinary {
                Text("+\(page.rows.filter { $0.kind == .added }.count)")
                    .foregroundStyle(Color(.systemGreen))
                Text("−\(page.rows.filter { $0.kind == .removed }.count)")
                    .foregroundStyle(Color(.systemRed))
            }
            if !agents.isEmpty {
                Text(agents).font(.caption).foregroundStyle(.secondary)
            }
            ReviewTag(review: state)
            Spacer()
            Button(state.state == .approved ? "Unapprove" : "Approve") {
                review.toggleApproval(file, now: state.state)
            }
            .buttonStyle(.borderedProminent)
            .tint(state.state == .approved ? .gray : .accentColor)
            Button("Revert file…") { review.revert(file, in: card) }
                .help("Put the file back as it was before the agent changed it. A copy is kept.")
            EditorButton { review.openInEditor(file.path, line: file.hunks.first?.newStart) }
        }
        .font(.callout.monospacedDigit())
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .animation(.snappy(duration: 0.2), value: state.state)
    }
}

private struct MessageBar: View {
    let flag: Flag
    let prefix: String

    var body: some View {
        HStack(spacing: 8) {
            Dot(colour: flag.severity.colour, label: flag.severity.title, size: 8)
            Text("\(prefix)\(flag.message)").font(.callout)
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background(flag.severity.colour.opacity(0.15))
    }
}

struct DiffRowView: View {
    let row: DiffPage.Row
    var revertHunk: (() -> Void)?
    var openLine: ((Int) -> Void)?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            if row.kind == .hunk {
                Text(row.text)
                    .foregroundStyle(.secondary)
                    .padding(.leading, 10)
                    .padding(.vertical, 2)
                Spacer(minLength: 0)
                if let revertHunk {
                    Button("Revert hunk…", action: revertHunk)
                        .buttonStyle(.link)
                        .font(.caption)
                        .padding(.trailing, 10)
                        .help("Undo just this change. A copy of the file is kept.")
                }
            } else {
                number(row.old)
                number(row.new)
                Text(mark).foregroundStyle(.secondary).frame(width: 18)
                Text(row.text.isEmpty ? " " : row.text)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let flag = row.flags.max(by: { $0.severity < $1.severity }) {
                    Text(flag.message)
                        .font(.caption)
                        .lineLimit(1)
                        .padding(.horizontal, 6)
                        .background(flag.severity.colour.opacity(0.3), in: Capsule())
                        .padding(.leading, 8)
                    if let line = row.new, let openLine {
                        EditorButton { openLine(line) }
                    }
                    Color.clear.frame(width: 8)
                }
            }
        }
        .font(.system(size: 12, design: .monospaced))
        .padding(.leading, 3)
        .background(background)
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(row.flags.map(\.severity).max()?.colour ?? .clear)
                .frame(width: 3)
        }
        .accessibilityElement(children: .combine)
    }

    private func number(_ value: Int?) -> some View {
        Text(value.map(String.init) ?? "")
            .foregroundStyle(.tertiary)
            .frame(width: 40, alignment: .trailing)
            .padding(.trailing, 6)
    }

    private var mark: String {
        switch row.kind {
        case .added: "+"
        case .removed: "−"
        case .context, .hunk: ""
        }
    }

    private var background: Color {
        switch row.kind {
        case .added: Color(.systemGreen).opacity(0.18)
        case .removed: Color(.systemRed).opacity(0.18)
        case .hunk: Color(.systemBlue).opacity(0.12)
        case .context: .clear
        }
    }
}
