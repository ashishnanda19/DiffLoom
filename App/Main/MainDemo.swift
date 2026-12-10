#if DEBUG
    import AppKit
    import SwiftUI

    /// For screenshots only (Debug builds): DIFFLOOM_DIFF=<file name> opens that file's diff on
    /// the Groups page, in whichever group holds it, once the board has it; DIFFLOOM_SEARCH=<text> opens ⌘K;
    /// DIFFLOOM_CLOSE_AFTER=<seconds> closes the window, to check the Dock icon goes away.
    struct MainDemo: ViewModifier {
        let review: ReviewModel
        let nav: Navigator

        func body(content: Content) -> some View {
            content.task {
                let env = ProcessInfo.processInfo.environment
                if env["DIFFLOOM_SEARCH"] != nil { nav.palette = true }
                if let seconds = env["DIFFLOOM_CLOSE_AFTER"].flatMap(Double.init) {
                    try? await Task.sleep(for: .seconds(seconds))
                    NSApp.windows.first { $0.identifier?.rawValue.hasPrefix("main") == true }?.performClose(nil)
                    return
                }
                guard let name = env["DIFFLOOM_DIFF"] else { return }
                for _ in 0..<100 {
                    if let card = review.board.cards.first(where: { $0.group.files.contains { $0.name == name } }),
                        let file = card.group.files.first(where: { $0.name == name })
                    {
                        nav.open(group: card.id, file: file.path)
                        return
                    }
                    try? await Task.sleep(for: .milliseconds(100))
                }
            }
        }
    }
#endif
