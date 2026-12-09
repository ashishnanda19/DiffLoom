import AppKit
import DiffloomCore
import SwiftUI
import UserNotifications

/// The first-run window: four steps, nothing changes until a button is pressed.
struct WelcomeView: View {
    let setup: SetupModel
    @AppStorage("onboarded") private var onboarded = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Welcome to Diffloom").font(.title2.weight(.semibold))
                Text("Connect your coding agents. Everything stays on this Mac.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .padding(20)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    gitStep
                    hooksStep
                    testStep
                    notificationsStep
                }
                .padding(20)
            }
            Divider()
            HStack {
                Text("Then start a Claude Code or Codex session in any repo. Its first group appears in the menu bar.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Done") {
                    onboarded = true
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding(14)
        }
        .frame(width: 540, height: 660)
        .task {
            await setup.refresh()
#if DEBUG
            await setup.autoRun()
#endif
        }
    }

    // MARK: Steps

    private var gitStep: some View {
        Step(number: 1, title: "Git", status: setup.git.map { $0.isReady ? .good : .bad } ?? .waiting) {
            switch setup.git {
            case .found(let version)?:
                Text("Found: \(version).")
            case .needsCommandLineTools?:
                Text("Diffloom runs the git that comes with Apple's Command Line Tools, and they are not installed.")
                HStack {
                    Button("Install Command Line Tools") { runInstaller() }
                    Button("Check again") { Task { await setup.refresh() } }
                }
            case .broken(let message)?:
                Text(message)
                Button("Check again") { Task { await setup.refresh() } }
            case nil:
                Text("Checking…")
            }
        }
    }

    private var hooksStep: some View {
        Step(
            number: 2, title: "Connect your agents",
            status: setup.anyInstalled ? .good : .waiting
        ) {
            Text("Diffloom listens through hooks in each agent's settings. A backup is made first and your other settings are kept.")
            ForEach(HookTarget.allCases, id: \.self) { target in
                AgentCard(target: target, state: setup.agents[target] ?? .init()) {
                    setup.install(target)
                }
            }
            Text("Codex asks you to trust new hooks: run /hooks in Codex once and approve Diffloom's.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var testStep: some View {
        Step(number: 3, title: "Test the connection", status: testStatus) {
            Text("Sends a harmless test event the way an agent's hook would.")
            HStack {
                Button("Send test event") { Task { await setup.sendTest() } }
                    .disabled(!setup.hasShim || setup.test == .waiting)
                switch setup.test {
                case .idle: EmptyView()
                case .waiting: ProgressView().controlSize(.small)
                case .connected: Label("Connected", systemImage: "checkmark").foregroundStyle(.green).fontWeight(.medium).transition(.scale.combined(with: .opacity))
                case .silent:
                    Text("Diffloom did not hear it. Events are saved and arrive when the app listens again.")
                        .foregroundStyle(.red)
                        .font(.caption)
                }
            }
        }
    }

    private var notificationsStep: some View {
        Step(number: 4, title: "Notifications", status: notificationStatus) {
            Text("A banner when a group is ready or a session needs you.")
            switch setup.notifications {
            case .authorized?, .provisional?:
                Text("Allowed.")
            case .denied?:
                Text("Blocked in System Settings, under Notifications.")
                    .foregroundStyle(.secondary)
            default:
                Button("Allow notifications") { Task { await setup.askForNotifications() } }
            }
        }
    }

    private var testStatus: StepStatus {
        switch setup.test {
        case .connected: .good
        case .silent: .bad
        default: .waiting
        }
    }

    private var notificationStatus: StepStatus {
        switch setup.notifications {
        case .authorized?, .provisional?: .good
        case .denied?: .bad
        default: .waiting
        }
    }

    private func runInstaller() {
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/xcode-select")
        process.arguments = ["--install"]
        try? process.run()
    }
}

private struct AgentCard: View {
    let target: HookTarget
    let state: SetupModel.Agent
    let install: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(target.title).fontWeight(.medium)
                Spacer()
                if let problem = state.problem {
                    Text(problem).font(.caption).foregroundStyle(.red)
                } else if state.installed, state.preview.isEmpty {
                    Label("Installed", systemImage: "checkmark").foregroundStyle(.green)
                } else {
                    Button(state.installed ? "Update" : "Install", action: install)
                }
            }
            if let done = state.done {
                Text(done).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
            }
            if !state.preview.isEmpty {
                DisclosureGroup("Show the exact change") {
                    ScrollView {
                        Text(state.preview)
                            .font(.system(size: 11, design: .monospaced))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                    }
                    .frame(height: 150)
                    .padding(6)
                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 6))
                }
            }
        }
        .padding(10)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
    }
}

private enum StepStatus { case good, bad, waiting }

/// One numbered step with a status mark.
private struct Step<Content: View>: View {
    let number: Int
    let title: String
    let status: StepStatus
    @ViewBuilder let content: Content

    init(number: Int, title: String, status: StepStatus, @ViewBuilder content: () -> Content) {
        self.number = number
        self.title = title
        self.status = status
        self.content = content()
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .foregroundStyle(colour)
                .font(.title3)
                .frame(width: 24)
                .contentTransition(.symbolEffect(.replace))
                .animation(.snappy(duration: 0.3), value: status)
                .accessibilityLabel(label)
            VStack(alignment: .leading, spacing: 8) {
                Text("\(number). \(title)").font(.headline)
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var symbol: String {
        switch status {
        case .good: "checkmark.circle.fill"
        case .bad: "exclamationmark.triangle.fill"
        case .waiting: "circle"
        }
    }

    private var colour: Color {
        switch status {
        case .good: .green
        case .bad: .orange
        case .waiting: .secondary
        }
    }

    private var label: String {
        switch status {
        case .good: "Done"
        case .bad: "Needs attention"
        case .waiting: "Not done yet"
        }
    }
}
