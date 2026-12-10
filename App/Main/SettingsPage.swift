import DiffloomCore
import SwiftUI

/// Settings: a list of panes on the left of one card, the chosen pane on the right.
struct SettingsPage: View {
    let model: CaptureModel
    let setup: SetupModel
    @Bindable var nav: Navigator
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            PageHeader(title: "Settings", subtitle: "How Diffloom looks, listens and notifies.")
            Card(padding: 0) {
                HStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(SettingsPane.allCases) { pane in
                            PaneRow(pane: pane, selected: nav.settings == pane) { nav.settings = pane }
                        }
                        Spacer()
                    }
                    .padding(12)
                    .frame(width: 220)
                    Divider()
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            Text(nav.settings.title)
                                .font(.system(size: 24, weight: .bold))
                                .kerning(-0.4)
                            pane
                        }
                        .padding(28)
                        .frame(maxWidth: 640, alignment: .leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .frame(maxHeight: .infinity)
        }
        .padding(.horizontal, 32)
        .padding(.top, 32)
        .padding(.bottom, 20)
    }

    @ViewBuilder private var pane: some View {
        switch nav.settings {
        case .general: GeneralPane(model: model)
        case .appearance: AppearancePane()
        case .agents: AgentsPane(setup: setup)
        case .notifications: NotificationsPane(setup: setup)
        case .aiReview: AIReviewPane()
        case .about: AboutView().frame(maxWidth: .infinity)
        }
    }
}

private struct PaneRow: View {
    let pane: SettingsPane
    let selected: Bool
    let action: () -> Void
    @State private var hovering = false
    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: pane.symbol)
                    .frame(width: 20)
                    .foregroundStyle(selected ? .primary : .secondary)
                Text(pane.title)
                    .font(.system(size: 14, weight: selected ? .semibold : .regular))
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                selected ? theme.well : (hovering ? theme.well.opacity(0.5) : .clear), in: .rect(cornerRadius: 10))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Theme cards, each with a small drawing of the window in its colours.
private struct AppearancePane: View {
    @AppStorage(Theme.key) private var themeName = Theme.Name.classic.rawValue
    @AppStorage(Appearance.key) private var appearance = Appearance.fallback
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Appearance", selection: $appearance) {
                ForEach(Appearance.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(maxWidth: 360)
            .onChange(of: appearance) { _, new in new.apply() }
            HStack(spacing: 14) {
                ForEach(Theme.Name.allCases) { name in
                    ThemeCard(theme: .named(name), selected: themeName == name.rawValue) {
                        themeName = name.rawValue
                    }
                }
            }
            .padding(10)
            .background(theme.well.opacity(0.6), in: .rect(cornerRadius: 18))
            Text("Diffloom is light unless you choose Dark or Match system. Risk colours stay the same in both.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }
}

private struct ThemeCard: View {
    let theme: Theme
    let selected: Bool
    let choose: () -> Void

    var body: some View {
        Button(action: choose) {
            VStack(alignment: .leading, spacing: 10) {
                preview
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(theme.name.title).font(.system(size: 14, weight: .semibold))
                        Text(theme.name.detail).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(2)
                    }
                    Spacer()
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 18))
                        .foregroundStyle(selected ? theme.accent : Color.secondary.opacity(0.5))
                }
            }
            .padding(12)
            .frame(width: 220)
            .background(theme.card, in: .rect(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(selected ? theme.accent : theme.line, lineWidth: selected ? 2 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(theme.name.title) theme")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// A sidebar and a sheet with a card, drawn in the theme's colours.
    private var preview: some View {
        HStack(spacing: 5) {
            VStack(alignment: .leading, spacing: 5) {
                RoundedRectangle(cornerRadius: 2).fill(theme.accent).frame(width: 26, height: 4)
                RoundedRectangle(cornerRadius: 3).fill(theme.selection).frame(height: 10)
                ForEach(0..<3, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.3)).frame(width: 28, height: 4)
                }
                Spacer()
            }
            .padding(6)
            .frame(width: 50)
            VStack(alignment: .leading, spacing: 5) {
                RoundedRectangle(cornerRadius: 2).fill(Color.primary.opacity(0.8)).frame(width: 46, height: 5)
                HStack(spacing: 5) {
                    ForEach(0..<2, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 4).fill(theme.card).frame(height: 30)
                            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(theme.line))
                    }
                }
                Capsule().fill(theme.accent).frame(width: 30, height: 7)
                Spacer()
            }
            .padding(7)
            .background(theme.sheet, in: .rect(cornerRadius: 6))
            .padding([.vertical, .trailing], 5)
        }
        .frame(height: 92)
        .background(theme.canvas, in: .rect(cornerRadius: 9))
    }
}
