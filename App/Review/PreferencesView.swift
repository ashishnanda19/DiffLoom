import AppKit
import DiffloomCore
import ServiceManagement
import SwiftUI

struct PreferencesView: View {
    let model: CaptureModel
    @Environment(\.openWindow) private var openWindow
    @AppStorage(Notifier.onKey) private var notifications = true
    @AppStorage(Notifier.quietKey) private var quiet = false
    @AppStorage("editorCommand") private var editor = EditorCommand.standard
    @AppStorage(ReviewModel.aiSetting) private var aiReview = false
    @State private var enabled = SMAppService.mainApp.status == .enabled
    @State private var problem: String?

    var body: some View {
        Form {
            Toggle("Open Diffloom when I log in", isOn: $enabled)
                .onChange(of: enabled) { _, wanted in change(to: wanted) }
            if SMAppService.mainApp.status == .requiresApproval {
                Text("macOS wants your approval in System Settings, under Login Items.")
                    .font(.caption)
                Button("Open Login Items") { SMAppService.openSystemSettingsLoginItems() }
            }
            Section("Editor") {
                TextField("Command", text: $editor)
                    .font(.system(.body, design: .monospaced))
                Text("Used by the open-in-editor buttons. {path} and {line} are filled in. It runs in your login shell, so `code` or `subl` is found as in Terminal.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("Notifications") {
                Toggle("Tell me when a group is ready or a session needs me", isOn: $notifications)
                Toggle("Do Not Disturb", isOn: $quiet)
                    .disabled(!notifications)
                Text("Do Not Disturb only silences Diffloom's own banners. It is also the bell in the menu bar panel.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("AI review") {
                Toggle("Offer \"Run AI review\" on each group", isOn: $aiReview)
                Text("Off by default. When you press Run AI review on a group, Diffloom sends that group's name, what each session was asked, the changed lines of its files and the rule flags found so far to Anthropic, through your own Claude Code login. Files that look like secrets (.env, keys, credentials) and binary files are never sent. Nothing is sent automatically.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("Setup") {
                Button("Set up again…") {
                    openWindow(id: "welcome")
                    NSApplication.shared.activate()
                }
                Button("Uninstall Diffloom…", role: .destructive) { UninstallFlow.run(capture: model) }
                Text("Removes Diffloom's hooks from Claude Code and Codex and deletes its data, after you confirm.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let problem {
                Text(problem).font(.caption).foregroundStyle(.red)
            }
        }
        .formStyle(.grouped)
        .frame(width: 380)
        .fixedSize(horizontal: false, vertical: true)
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
