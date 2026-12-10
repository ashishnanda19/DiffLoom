import AppKit
import DiffloomCore
import SwiftUI

/// The ten rules, whether each is on, and how often each fired on what is shown now.
struct RulesPage: View {
    let review: ReviewModel
    @State private var config = RiskConfig()
    @State private var problem: String?
    @Environment(\.theme) private var theme

    private let file = AppHome.support.riskConfig

    var body: some View {
        let rows = RuleCatalog.rows(config: config, board: review.board)
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                PageHeader(title: "Risk rules", subtitle: "What Diffloom flags in every change.") {
                    Button {
                        // risk.json is optional: without it, show the folder it would go in.
                        if FileManager.default.fileExists(atPath: file.path) {
                            NSWorkspace.shared.activateFileViewerSelecting([file])
                        } else {
                            NSWorkspace.shared.open(file.deletingLastPathComponent())
                        }
                    } label: {
                        Label("Show risk.json", systemImage: "folder")
                    }
                    .buttonStyle(.quietCapsule)
                    .help("Rules are changed in risk.json in Diffloom's support folder. Fields you leave out keep their defaults.")
                }
                if let problem {
                    Label(problem, systemImage: "exclamationmark.triangle.fill")
                        .font(.callout)
                        .foregroundStyle(Color(.systemOrange))
                }
                Card(padding: 0) {
                    VStack(spacing: 0) {
                        header
                        ForEach(rows) { row in
                            Divider()
                            RuleLine(row: row)
                        }
                    }
                }
                Text("A group is red when a critical rule fires, yellow for warnings or money-sensitive code, and green when nothing fired and its sessions are done.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .padding(32)
        }
        .task { load() }
    }

    private var header: some View {
        HStack {
            Text("Rule").frame(maxWidth: .infinity, alignment: .leading)
            Text("Severity").frame(width: 150, alignment: .leading)
            Text("Flags now").frame(width: 80, alignment: .trailing)
            Text("Status").frame(width: 70, alignment: .trailing)
        }
        .font(.system(size: 12, weight: .medium))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(theme.well.opacity(0.6))
    }

    /// The same file the review reads. A missing file means the defaults.
    private func load() {
        guard FileManager.default.fileExists(atPath: file.path) else { return }
        do {
            config = try RiskConfig.load(from: file)
            problem = nil
        } catch {
            problem = "risk.json could not be read, so the defaults apply."
        }
    }
}

private struct RuleLine: View {
    let row: RuleRow

    var body: some View {
        HStack {
            HStack(alignment: .top, spacing: 10) {
                Text(row.id)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .frame(width: 30, alignment: .leading)
                    .padding(.top, 2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(row.title).font(.system(size: 14, weight: .semibold))
                    Text(row.detail).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 6) {
                Dot(colour: row.severity.colour, label: row.severity.title, size: 8)
                Text(row.severity.title).font(.system(size: 13))
            }
            .frame(width: 150, alignment: .leading)
            Text(row.hits == 0 ? "–" : "\(row.hits)")
                .font(.system(size: 13, weight: row.hits > 0 ? .semibold : .regular).monospacedDigit())
                .foregroundStyle(row.hits > 0 ? .primary : .tertiary)
                .frame(width: 80, alignment: .trailing)
            Text(row.enabled ? "On" : "Off")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(row.enabled ? Color(.systemGreen) : .secondary)
                .frame(width: 70, alignment: .trailing)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }
}
