#if DEBUG
    import DiffloomCore
    import Foundation

    /// Boards for SwiftUI previews, made from the simulator's scenario files with the real
    /// grouping and risk code. The files are only read in debug builds.
    @MainActor
    enum PreviewData {
        private struct Scenario: Decodable {
            struct Setup: Decodable { var delete: [String] }
            struct Step: Decodable {
                var session: String?
                var event: String?
                var text: String?
                var file: String?
                var command: String?
                var write: String?
                var content: [String]?
            }
            var agents: [String: String]?
            var setup: Setup?
            var steps: [Step]
        }

        private static let root = URL(filePath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

        /// `approved` and `lapsed` name files: the first are approved, the second were
        /// approved before their diff changed.
        static func board(
            _ name: String = "coupon", working: Bool = false, approved: Set<String> = [],
            lapsed: Set<String> = []
        ) -> ReviewBoard {
            let url = root.appending(path: "tools/sim/scenarios/\(name).json")
            guard let data = try? Data(contentsOf: url),
                let scenario = try? JSONDecoder().decode(Scenario.self, from: data)
            else { return .empty }

            let created = Set(scenario.setup?.delete ?? [])
            var prompts: [String: String] = [:]
            var edits: [String: [Touch]] = [:]
            var content: [String: [String]] = [:]
            var commands: [ShellCommand] = []
            var current = "A"
            for (index, step) in scenario.steps.enumerated() {
                if let session = step.session { current = session }
                if step.event == "prompt", let text = step.text { prompts[current] = text }
                if let command = step.command, step.event == "post_tool_use" {
                    commands.append(ShellCommand(sessionID: current, command: command, ran: true))
                }
                if let file = step.write, let lines = step.content {
                    content[file] = lines
                    let replaces = edits[file] != nil
                    edits[file, default: []].append(
                        Touch(
                            sessionID: current, path: "/shop/\(file)",
                            time: Date(timeIntervalSince1970: Double(index)), tool: "Write",
                            ranges: [
                                .init(
                                    start: 1, count: lines.count,
                                    removed: replaces ? lines.count : 0)
                            ]))
                }
            }

            let sessions = prompts.keys.sorted().enumerated().map { index, id in
                Session(
                    id: id, agent: scenario.agents?[id] == "codex" ? .codex : .claude, cwd: "/Users/me/shop", repoRoot: "/shop",
                    startedAt: Date(timeIntervalSince1970: Double(index)),
                    state: working && id == "B" ? .working : .done, firstPrompt: prompts[id],
                    lastEventAt: Date(timeIntervalSince1970: 100))
            }
            let files = content.keys.sorted().map { file in
                let lines = content[file] ?? []
                let added = created.contains(file)
                return ReviewFile(
                    path: "/shop/\(file)", name: file, change: added ? .added : .modified,
                    hunks: [
                        Hunk(
                            oldStart: added ? 0 : 1, oldLines: 0, newStart: 1, newLines: lines.count,
                            lines: lines.map { .init(.added, $0) })
                    ], text: lines.joined(separator: "\n"), edits: edits[file] ?? [])
            }
            let records = Dictionary(
                uniqueKeysWithValues: files.compactMap { file -> (String, ReviewRecord)? in
                    if approved.contains(file.name) {
                        return (file.path, ReviewRecord(path: file.path, state: .approved, hash: DiffHash.of(file)))
                    }
                    if lapsed.contains(file.name) {
                        return (file.path, ReviewRecord(path: file.path, state: .approved, hash: "an older diff"))
                    }
                    return nil
                })
            return ReviewBoard.make(
                projects: ["/shop/.git": files], sessions: sessions, commands: commands,
                reviews: records)
        }

        /// A review result as the AI could have given it for this group, for previews.
        static func aiState(for card: GroupCard, stale: Bool = false) -> AIState {
            let json = """
                {"hash": "\(stale ? "an older diff" : ReviewPromptBuilder.hash(card.group, flags: card.risk.flags))",
                 "at": 0, "skipped": 0, "truncated": [],
                 "leftOut": [{"name": ".env", "reason": "looks like it holds a secret"}],
                 "findings": [
                   {"severity": "warning", "files": ["checkout.js", "coupon.js"], "line": 9,
                    "title": "Fixed coupon can make the total negative",
                    "explanation": "applyCoupon returns 500 for WELCOME5 without capping it at the cart total, and checkout subtracts it unchecked, so a 300-cent cart ends at -200.",
                    "suggestedFix": "Return Math.min(discount, total) from applyCoupon."},
                   {"severity": "review", "files": ["coupon.test.js"], "line": null,
                    "title": "No test covers the over-discount case",
                    "explanation": "The tests use a 2000-cent cart, so WELCOME5 never exceeds the total.",
                    "suggestedFix": null}]}
                """
            guard let result = try? JSONDecoder().decode(AIReviewResult.self, from: Data(json.utf8)) else {
                return .failed("preview data could not be read")
            }
            return .done(result, cached: false)
        }

        static func model(
            _ name: String = "coupon", working: Bool = false, approved: Set<String> = [],
            lapsed: Set<String> = []
        ) -> CaptureModel {
            CaptureModel(
                paths: SupportPaths.standard(home: URL(filePath: "/nonexistent")),
                review: ReviewModel(
                    board: board(name, working: working, approved: approved, lapsed: lapsed)))
        }
    }
#endif
