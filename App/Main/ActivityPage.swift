import DiffloomCore
import SwiftUI

/// The latest events the agents sent, newest first.
struct ActivityPage: View {
    let model: CaptureModel

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            PageHeader(
                title: "Activity",
                subtitle: model.rows.isEmpty ? "The events your agents send arrive here." : "The latest \(model.rows.count) events, newest first.")
            if let problem = model.problem {
                Label(problem, systemImage: "exclamationmark.triangle.fill")
                    .font(.callout)
                    .foregroundStyle(Color(.systemRed))
            }
            Card(padding: 0) {
                if model.rows.isEmpty {
                    EmptyState(
                        symbol: "list.bullet.rectangle", title: "No events yet",
                        detail: "Each prompt, edit, command and stop an agent reports shows up here as it happens.")
                } else {
                    Table(model.rows) {
                        TableColumn("Time") { row in
                            Text(row.summary.time.formatted(date: .omitted, time: .standard)).monospacedDigit()
                        }
                        .width(min: 80, ideal: 90)
                        TableColumn("Agent") { row in
                            HStack(spacing: 6) {
                                AgentMark(title: row.summary.agent.title, size: 16)
                                Text(row.summary.agent.title)
                            }
                        }
                        .width(min: 100, ideal: 120)
                        TableColumn("Event") { row in
                            Text(row.summary.eventName ?? "–")
                        }
                        .width(min: 120, ideal: 160)
                        TableColumn("Tool") { row in
                            Text(row.summary.toolName ?? "–").foregroundStyle(row.summary.toolName == nil ? .tertiary : .primary)
                        }
                        .width(min: 70, ideal: 110)
                        TableColumn("Session") { row in
                            Text(row.summary.session ?? "–").monospaced().foregroundStyle(.secondary)
                        }
                        .width(min: 70, ideal: 100)
                    }
                    .scrollContentBackground(.hidden)
                    .padding(.top, 6)
                }
            }
            .frame(maxHeight: .infinity)
        }
        .padding(.horizontal, 32)
        .padding(.top, 32)
        .padding(.bottom, 20)
    }
}
