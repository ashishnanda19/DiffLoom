import DiffloomCore
import SwiftUI

/// The main window: a sidebar of pages and a rounded sheet that holds the open one.
struct MainWindow: View {
    let model: CaptureModel
    let setup: SetupModel
    @Bindable var nav: Navigator
    @AppStorage(Theme.key) private var themeName = Theme.Name.classic.rawValue
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var theme: Theme { .named(Theme.Name(rawValue: themeName) ?? .classic) }

    var body: some View {
        HStack(spacing: 0) {
            Sidebar(model: model, setup: setup, nav: nav)
                .frame(width: 236)
            page
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(theme.sheet, in: .rect(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(theme.line))
                .clipShape(.rect(cornerRadius: 18))
                .shadow(color: .black.opacity(0.05), radius: 10, y: 2)
                .padding([.top, .bottom, .trailing], 10)
        }
        .background(theme.canvas)
        .overlay {
            if nav.palette {
                CommandPalette(model: model, setup: setup, nav: nav)
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
            }
        }
        .animation(reduceMotion ? nil : .snappy(duration: 0.18), value: nav.palette)
        .sheet(isPresented: $nav.sendBack) {
            VStack(spacing: 0) {
                SendBackView(review: model.review)
                Divider()
                HStack {
                    Spacer()
                    Button("Done") { nav.sendBack = false }
                        .keyboardShortcut(.cancelAction)
                }
                .padding(12)
            }
            .frame(width: 500, height: 620)
        }
        .environment(\.theme, theme)
        .tint(theme.accent)
        .frame(minWidth: 1080, minHeight: 680)
        .onAppear {
            DockPolicy.windowOpened()
            model.review.refresh()
        }
        .onDisappear { DockPolicy.windowClosed() }
        .task { await setup.refresh() }
#if DEBUG
        .modifier(MainDemo(review: model.review, nav: nav))
#endif
    }

    @ViewBuilder private var page: some View {
        switch nav.page {
        case .overview: OverviewPage(model: model, setup: setup, nav: nav)
        case .groups: GroupsPage(review: model.review, nav: nav)
        case .sessions: SessionsBoardPage(review: model.review, nav: nav)
        case .rules: RulesPage(review: model.review)
        case .activity: ActivityPage(model: model)
        case .settings: SettingsPage(model: model, setup: setup, nav: nav)
        }
    }
}
