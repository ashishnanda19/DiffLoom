#if DEBUG
    import DiffloomCore
    import SwiftUI

    /// For screenshots only (Debug builds). DIFFLOOM_OPEN=panel shows the menu bar panel as a
    /// plain window. DIFFLOOM_GROUP=N opens its Nth group (1 is the first); DIFFLOOM_DIFF=<file name> and
    /// DIFFLOOM_SENDBACK=1 then open those windows.
    struct DemoWindow: View {
        let model: CaptureModel
        let nav: Navigator
        @Environment(\.openWindow) private var openWindow

        var body: some View {
            PanelView(model: model, nav: nav).task { await drive() }
        }

        private func drive() async {
            let env = ProcessInfo.processInfo.environment
            guard env["DIFFLOOM_GROUP"] != nil || env["DIFFLOOM_DIFF"] != nil || env["DIFFLOOM_SENDBACK"] != nil
            else { return }
            let review = model.review
            // Wait for the scenario to finish: the board stays the same for four seconds.
            var steady = 0
            var last = -1
            for _ in 0..<1200 where steady < 40 {
                try? await Task.sleep(for: .milliseconds(100))
                let count = review.board.cards.reduce(0) { $0 + $1.group.files.count }
                steady = count > 0 && count == last ? steady + 1 : 0
                last = count
            }
            let cards = review.board.cards
            let index = (Int(env["DIFFLOOM_GROUP"] ?? "") ?? 1) - 1
            guard cards.indices.contains(index) else { return }
            let card = cards[index]
            try? await Task.sleep(for: .milliseconds(800))
            review.openGroup = card.id
            if let name = env["DIFFLOOM_DIFF"],
                let file = card.group.files.first(where: { $0.name == name || $0.path == name })
            {
                review.diffPath = file.path
                openWindow(id: "diff")
            }
            if env["DIFFLOOM_SENDBACK"] != nil {
                review.sendBackPath = card.id
                openWindow(id: "sendback")
            }
        }
    }
#endif
