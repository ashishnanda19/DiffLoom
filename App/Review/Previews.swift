#if DEBUG
    import DiffloomCore
    import SwiftUI

    #Preview("Panel: coupon") {
        PanelView(model: PreviewData.model())
    }

    #Preview("Panel: one still working") {
        PanelView(model: PreviewData.model(working: true))
    }

    #Preview("Panel: overlap") {
        PanelView(model: PreviewData.model("overlap"))
    }

    #Preview("Panel: nothing yet") {
        PanelView(
            model: CaptureModel(
                paths: SupportPaths.standard(home: URL(filePath: "/nonexistent"))))
    }

    #Preview("Group: coupon") {
        let model = PreviewData.model()
        model.review.openGroup = model.review.board.cards.first?.id
        return PanelView(model: model)
    }

    #Preview("Group: approved and changed since") {
        let model = PreviewData.model(approved: ["coupon.js"], lapsed: ["checkout.js"])
        model.review.openGroup = model.review.board.cards.first?.id
        return PanelView(model: model)
    }

    #Preview("Group: Claude Code and Codex") {
        let model = PreviewData.model("mixed")
        model.review.openGroup = model.review.board.cards.first?.id
        return PanelView(model: model)
    }

    #Preview("Group: AI review") {
        let model = PreviewData.model()
        if let card = model.review.board.cards.first {
            model.review.openGroup = card.id
            model.review.aiStates[card.id] = PreviewData.aiState(for: card)
        }
        return PanelView(model: model)
    }

    #Preview("Send back") {
        let review = ReviewModel(board: PreviewData.board("risky"))
        review.sendBackPath = review.board.cards.first?.id
        return SendBackView(review: review).frame(width: 480, height: 600)
    }

    #Preview("Group: risky") {
        let model = PreviewData.model("risky")
        model.review.openGroup = model.review.board.cards.first?.id
        return PanelView(model: model)
    }

    #Preview("Diff: coupon.js") {
        let review = ReviewModel(board: PreviewData.board())
        let card = review.board.cards.first
        review.diffPath = card?.group.files.first { $0.name == "coupon.js" }?.path
        return DiffView(review: review).frame(width: 760, height: 520)
    }

    #Preview("Diff: nothing open") {
        DiffView(review: ReviewModel()).frame(width: 520, height: 320)
    }

    #Preview("Menu bar") {
        VStack(alignment: .leading, spacing: 8) {
            MenuBarLabel(review: ReviewModel(board: PreviewData.board()))
            MenuBarLabel(review: ReviewModel(board: PreviewData.board("risky")))
            MenuBarLabel(review: ReviewModel())
        }
        .padding()
    }
#endif
