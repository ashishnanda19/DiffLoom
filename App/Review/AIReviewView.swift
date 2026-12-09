import DiffloomCore
import SwiftUI

/// "Run AI review", or a spinner while it works. Shown only when the setting is on.
struct AIReviewButton: View {
    let card: GroupCard
    let review: ReviewModel
    @AppStorage(ReviewModel.aiSetting) private var enabled = false

    var body: some View {
        if enabled {
            if review.aiStates[card.id] == .running {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text("Reviewing…").font(.callout).foregroundStyle(.secondary)
                }
            } else {
                Button("Run AI review") { review.runAIReview(card) }
                    .help("Sends this group's changed lines to Claude Code, with your login, and shows what it finds. Nothing is sent until you press this.")
            }
        }
    }
}

/// What the AI found, under its own heading and never mixed with the rule flags.
struct AIReviewSection: View {
    let card: GroupCard
    let review: ReviewModel

    var body: some View {
        if let state = review.aiStates[card.id], state != .running {
            VStack(alignment: .leading, spacing: 8) {
                Text("AI suggestions: verify yourself").font(.subheadline.weight(.semibold))
                switch state {
                case .running:
                    EmptyView()
                case .failed(let message):
                    Text(message).font(.callout).foregroundStyle(Color(.systemRed))
                case .done(let result, let cached):
                    results(result, cached: cached)
                }
            }
        }
    }

    @ViewBuilder private func results(_ result: AIReviewResult, cached: Bool) -> some View {
        if !result.isCurrent(for: card.group, flags: card.risk.flags) {
            Label("The files changed since this review. Run it again.", systemImage: "arrow.triangle.2.circlepath")
                .font(.caption)
                .foregroundStyle(Color(.systemOrange))
        }
        if result.findings.isEmpty {
            Text("Claude Code found nothing to point out. That is not a guarantee.")
                .font(.callout).foregroundStyle(.secondary)
        }
        let flags = result.flags(in: card.group.files)
        ForEach(Array(result.findings.enumerated()), id: \.offset) { index, finding in
            Finding(finding: finding, flag: flags[index], review: review)
        }
        VStack(alignment: .leading, spacing: 2) {
            ForEach(result.leftOut, id: \.name) { out in
                Text("Not sent: \(out.name) (\(out.reason))")
            }
            if !result.truncated.isEmpty {
                Text("Cut short before sending: \(result.truncated.joined(separator: ", "))")
            }
            if result.skipped > 0 {
                Text("\(result.skipped) item(s) in the answer could not be read.")
            }
            Text(cached ? "Saved result from \(result.at.formatted(date: .abbreviated, time: .shortened))." : "Just now.")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}

private struct Finding: View {
    let finding: AIFinding
    let flag: Flag
    let review: ReviewModel

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Dot(colour: finding.severity.colour, label: finding.severity.title, size: 8).padding(.top, 5)
            VStack(alignment: .leading, spacing: 3) {
                Text(finding.title).font(.callout.weight(.medium))
                Text("AI suggestion, verify yourself\(place)")
                    .font(.caption).foregroundStyle(.secondary)
                if !finding.explanation.isEmpty { Text(finding.explanation).font(.callout) }
                if let fix = finding.suggestedFix {
                    Text("Suggested fix: \(fix)").font(.callout).foregroundStyle(.secondary)
                }
            }
            .textSelection(.enabled)
            Spacer(minLength: 0)
            if let path = flag.path { EditorButton { review.openInEditor(path, line: flag.line) } }
        }
    }

    private var place: String {
        guard !finding.files.isEmpty else { return "" }
        let line = flag.line.map { ":\($0)" } ?? ""
        return " · " + finding.files.joined(separator: ", ") + line
    }
}
