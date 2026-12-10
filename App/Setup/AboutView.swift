import AppKit
import SwiftUI

struct AboutView: View {
    private static let xProfile = URL(string: "https://x.com/ashish19n") ?? URL(fileURLWithPath: "/")
    private static let githubProfile = URL(string: "https://github.com/ashishnanda19") ?? URL(fileURLWithPath: "/")

    private var version: String {
        let info = Bundle.main.infoDictionary
        return "Version \(info?["CFBundleShortVersionString"] as? String ?? "0")"
    }

    var body: some View {
        VStack(spacing: 8) {
            Image(nsImage: NSApplication.shared.applicationIconImage)
                .resizable()
                .frame(width: 88, height: 88)
                .accessibilityHidden(true)
            Text("Diffloom").font(.title.weight(.semibold))
            Text(version).font(.callout).foregroundStyle(.secondary)
            Text("What Claude Code and Codex changed, grouped and flagged, in one review.")
                .multilineTextAlignment(.center)
                .font(.callout)
                .padding(.top, 4)
            Text("Everything stays on your Mac. Only an AI review you start yourself leaves it, through your own Claude Code login.")
                .multilineTextAlignment(.center)
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.top, 2)
            HStack(spacing: 14) {
                Link("X: @ashish19n", destination: Self.xProfile)
                Link("GitHub", destination: Self.githubProfile)
            }
            .font(.callout)
            .padding(.top, 8)
        }
        .padding(24)
        .frame(width: 340)
        .fixedSize(horizontal: false, vertical: true)
    }
}
