#if DEBUG
    import AppKit
    import DiffloomCore
    import SwiftUI

    /// For screenshots and recordings only (Debug builds):
    /// - DIFFLOOM_DIFF=<file name> opens that file's diff on the Groups page, in whichever group
    ///   holds it, once the board has it.
    /// - DIFFLOOM_SCRIPT="1 file coupon.js; 2.5 approve; 4 page sessions" runs steps at seconds
    ///   after the window opens. Steps: `page <name>`, `file <name>`, `group <file name>`,
    ///   `approve` (the open file), `close` (the diff).
    /// - DIFFLOOM_SEARCH=<text> opens ⌘K.
    /// - DIFFLOOM_CLOSE_AFTER=<seconds> closes the window, to check the Dock icon goes away.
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
                if let script = env["DIFFLOOM_SCRIPT"] {
                    // Recordings leave focus with whatever the person is using, so every
                    // clip shows the same (inactive) window.
                    NSApp.deactivate()
                    await run(script)
                    return
                }
                guard let name = env["DIFFLOOM_DIFF"] else { return }
                for _ in 0..<100 {
                    if open(name, showDiff: true) { return }
                    try? await Task.sleep(for: .milliseconds(100))
                }
            }
        }

        private func run(_ script: String) async {
            let start = ContinuousClock.now
            for line in script.split(separator: ";") {
                let words = line.split(separator: " ").map(String.init)
                guard let at = words.first.flatMap(Double.init), words.count > 1 else { continue }
                try? await Task.sleep(until: start + .milliseconds(Int(at * 1000)), clock: .continuous)
                let argument = words.dropFirst(2).joined(separator: " ")
                withAnimation(.easeInOut(duration: 0.25)) {
                    switch words[1] {
                    case "page": if let page = Page(rawValue: argument) { nav.go(page) }
                    case "file": _ = open(argument, showDiff: true)
                    case "group": _ = open(argument, showDiff: false)
                    case "close": nav.file = nil
                    case "approve": approveOpenFile()
                    default: break
                    }
                }
            }
        }

        /// Selects the group holding the named file, and opens its diff if asked.
        private func open(_ name: String, showDiff: Bool) -> Bool {
            guard let card = review.board.cards.first(where: { $0.group.files.contains { $0.name == name } }),
                let file = card.group.files.first(where: { $0.name == name })
            else { return false }
            nav.open(group: card.id, file: showDiff ? file.path : nil)
            return true
        }

        private func approveOpenFile() {
            guard let id = nav.group, let card = review.board.card(containing: id), let path = nav.file,
                let file = card.group.files.first(where: { $0.path == path })
            else { return }
            review.toggleApproval(file, now: card.reviews[path]?.state ?? .unreviewed)
        }
    }
#endif
