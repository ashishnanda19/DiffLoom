import SwiftUI

struct EventLogView: View {
    let model: CaptureModel

    var body: some View {
        Table(model.rows) {
            TableColumn("Time") { row in
                Text(row.summary.time.formatted(date: .omitted, time: .standard))
                    .monospacedDigit()
            }
            .width(min: 80, ideal: 90)
            TableColumn("Agent") { row in
                Text(row.summary.agent.rawValue)
            }
            .width(min: 50, ideal: 60)
            TableColumn("Event") { row in
                Text(row.summary.eventName ?? "–")
            }
            .width(min: 120, ideal: 150)
            TableColumn("Tool") { row in
                Text(row.summary.toolName ?? "–")
            }
            .width(min: 70, ideal: 100)
            TableColumn("Session") { row in
                Text(row.summary.session ?? "–")
                    .monospaced()
            }
            .width(min: 70, ideal: 90)
        }
        .overlay {
            if model.rows.isEmpty {
                Text(model.problem ?? "No events yet")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(minWidth: 520, minHeight: 300)
    }
}
