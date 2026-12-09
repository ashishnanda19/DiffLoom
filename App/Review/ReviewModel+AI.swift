import DiffloomCore
import Foundation

/// Where one group's AI review stands.
enum AIState: Equatable {
    case running
    case done(AIReviewResult, cached: Bool)
    case failed(String)
}

/// The optional AI review (amendment A31). Off unless the user turned it on in Preferences,
/// and only ever started by the button of one group.
extension ReviewModel {
    nonisolated static let aiSetting = "aiReview"

    func runAIReview(_ card: GroupCard) {
        guard let database, UserDefaults.standard.bool(forKey: Self.aiSetting),
            aiStates[card.id] != .running
        else { return }
        aiStates[card.id] = .running
        let (group, sessions, flags, id) = (card.group, card.sessions, card.risk.flags, card.id)
        aiQueue.async { [weak self] in
            let state: AIState
            do {
                let (result, cached) = try AIReviewer(runner: ClaudeRunner(), database: database)
                    .review(group, sessions: sessions, flags: flags, now: Date())
                state = .done(result, cached: cached)
            } catch {
                state = .failed(Self.describe(error))
            }
            Task { @MainActor in self?.aiStates[id] = state }
        }
    }
}
