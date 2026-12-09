import DiffloomCore
import SwiftUI

struct SessionsView: View {
    @Bindable var model: CaptureModel

    var body: some View {
        // Redrawn twice a minute, so quiet sessions turn stale on screen.
        TimelineView(.periodic(from: .now, by: 30)) { context in
            Table(
                model.sessions.map { SessionTracker.refresh($0, now: context.date) },
                selection: $model.selection
            ) {
                TableColumn("Agent") { (session: Session) in
                    Text(session.agent.rawValue)
                }
                .width(min: 50, ideal: 60)
                TableColumn("Folder") { (session: Session) in
                    Text(session.folderName)
                        .help(session.cwd)
                }
                .width(min: 120, ideal: 200)
                TableColumn("Status") { (session: Session) in
                    StatusLabel(state: session.state)
                }
                .width(min: 90, ideal: 110)
                TableColumn("Last event") { (session: Session) in
                    Text(session.lastEventAt.formatted(date: .omitted, time: .standard))
                        .monospacedDigit()
                }
                .width(min: 80, ideal: 100)
            }
        }
        .overlay {
            if model.sessions.isEmpty {
                Text(model.problem ?? "No sessions yet")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(minWidth: 460, minHeight: 220)
    }
}

struct StatusLabel: View {
    let state: SessionState

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(colour)
                .frame(width: 8, height: 8)
            Text(name)
        }
    }

    private var name: String {
        switch state {
        case .working: "working"
        case .needsYou: "needs you"
        case .done: "done"
        case .ended: "ended"
        case .stale: "stale"
        }
    }

    private var colour: Color {
        switch state {
        case .working: .blue
        case .needsYou: .orange
        case .done: .green
        case .ended, .stale: .gray
        }
    }
}
