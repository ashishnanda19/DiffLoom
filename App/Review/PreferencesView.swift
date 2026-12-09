import ServiceManagement
import SwiftUI

struct PreferencesView: View {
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
