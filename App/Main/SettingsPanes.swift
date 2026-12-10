import AppKit
import DiffloomCore
import ServiceManagement
import SwiftUI

/// Login item, editor command, setup and uninstall.
struct GeneralPane: View {
    let model: CaptureModel
    @Environment(\.openWindow) private var openWindow
    @AppStorage("editorCommand") private var editor = EditorCommand.standard
    @State private var enabled = SMAppService.mainApp.status == .enabled
    @State private var problem: String?

    var body: some View {
        Form {
            Section {
                Toggle("Open Diffloom when I log in", isOn: $enabled)
                    .onChange(of: enabled) { _, wanted in change(to: wanted) }
                if SMAppService.mainApp.status == .requiresApproval {
                    Text("macOS wants your approval in System Settings, under Login Items.").font(.caption)
                    Button("Open Login Items") { SMAppService.openSystemSettingsLoginItems() }
                }
                if let problem {
                    Text(problem).font(.caption).foregroundStyle(.red)
                }
            }
            Section("Editor") {
                TextField("Command", text: $editor)
                    .font(.system(.body, design: .monospaced))
                Text("Used by the open-in-editor buttons. {path} and {line} are filled in. Runs in your login shell, so `code` or `subl` work as in Terminal.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("Setup") {
                Button("Run the first-run setup again…") {
                    openWindow(id: "welcome")
                    NSApplication.shared.activate()
                }
                Button("Uninstall Diffloom…", role: .destructive) { UninstallFlow.run(capture: model) }
                Text("Removes Diffloom's hooks from Claude Code and Codex and deletes its data, after you confirm.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .scrollContentBackground(.hidden)
        .padding(.horizontal, -20)
        .onAppear { enabled = SMAppService.mainApp.status == .enabled }
    }

    private func change(to wanted: Bool) {
        do {
            if wanted {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            problem = nil
        } catch {
            problem = "Could not change it: \(error.localizedDescription)"
            enabled = SMAppService.mainApp.status == .enabled
        }
    }
}

/// Connect each agent, and check the connection with a test event.
struct AgentsPane: View {
    let setup: SetupModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Diffloom listens through hooks in each agent's settings. Nothing changes until you press Install; a backup is made first and your other settings are kept.")
                .font(.callout)
                .foregroundStyle(.secondary)
            ForEach(HookTarget.allCases, id: \.self) { target in
                AgentCard(target: target, state: setup.agents[target] ?? .init()) { setup.install(target) }
            }
            Text("Codex asks you to trust new hooks: run /hooks in Codex once and approve Diffloom's.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Divider().padding(.vertical, 4)
            HStack(spacing: 12) {
                Button {
                    Task { await setup.sendTest() }
                } label: {
                    Label("Send a test event", systemImage: "play.fill")
                }
                .buttonStyle(.capsule)
                .disabled(!setup.hasShim || setup.test == .waiting)
                switch setup.test {
                case .idle: Text("Sends a harmless event the way an agent's hook would.").font(.callout).foregroundStyle(.secondary)
                case .waiting: ProgressView().controlSize(.small)
                case .connected: Label("Connected", systemImage: "checkmark").foregroundStyle(.green).fontWeight(.medium)
                case .silent:
                    Text("Diffloom did not hear it. Events are saved and arrive when the app listens again.")
                        .foregroundStyle(.red)
                        .font(.callout)
                }
            }
        }
    }
}

/// Banners, Do Not Disturb, and macOS's permission for them.
struct NotificationsPane: View {
    let setup: SetupModel
    @AppStorage(Notifier.onKey) private var notifications = true
    @AppStorage(Notifier.quietKey) private var quiet = false

    var body: some View {
        Form {
            Section {
                Toggle("Notify me when a group is ready or a session needs me", isOn: $notifications)
                Toggle("Do Not Disturb", isOn: $quiet)
                    .disabled(!notifications)
                Text("Silences Diffloom's own banners. Also the bell in the menu bar panel.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("macOS permission") {
                switch setup.notifications {
                case .authorized?, .provisional?:
                    Label("Allowed", systemImage: "checkmark").foregroundStyle(.green)
                case .denied?:
                    Text("Blocked in System Settings, under Notifications.").foregroundStyle(.secondary)
                default:
                    Button("Allow notifications") { Task { await setup.askForNotifications() } }
                }
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .scrollContentBackground(.hidden)
        .padding(.horizontal, -20)
    }
}

/// The optional AI review switch, and what it sends.
struct AIReviewPane: View {
    @AppStorage(ReviewModel.aiSetting) private var aiReview = false

    var body: some View {
        Form {
            Section {
                Toggle("Show \"Run AI review\" on each group", isOn: $aiReview)
                Text("Off by default. Pressing Run AI review sends that group's changed lines, session prompts and flags to Anthropic through your Claude Code login. Secret-looking files and binaries are left out. Nothing is sent automatically.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .scrollContentBackground(.hidden)
        .padding(.horizontal, -20)
    }
}
