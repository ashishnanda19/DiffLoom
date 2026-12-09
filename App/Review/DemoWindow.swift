#if DEBUG
    import DiffloomCore
    import SwiftUI

    /// For screenshots only (Debug builds). DIFFLOOM_OPEN=panel shows the menu bar panel as a
    /// plain window. DIFFLOOM_GROUP=1 opens its first group; DIFFLOOM_DIFF=<file name> and
    /// DIFFLOOM_SENDBACK=1 then open those windows.
    struct DemoWindow: View {
        let model: CaptureModel
        @Environment(\.openWindow) private var openWindow

        var body: some View {
            PanelView(model: model).task { await drive() }
        }

        private func drive() async {
            let env = ProcessInfo.processInfo.environment
            guard env["DIFFLOOM_GROUP"] != nil || env["DIFFLOOM_DIFF"] != nil || env["DIFFLOOM_SENDBACK"] != nil
            else { return }
            let review = model.review
            for _ in 0..<200 where review.board.cards.isEmpty { try? await Task.sleep(for: .milliseconds(100)) }
            guard let card = review.board.cards.first else { return }
            try? await Task.sleep(for: .milliseconds(800))
            review.openGroup = card.id
            if let name = env["DIFFLOOM_DIFF"],
                let file = card.group.files.first(where: { $0.name == name })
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
