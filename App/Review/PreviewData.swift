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
            var setup: Setup?
            var steps: [Step]
        }

        private static let root = URL(filePath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

        static func board(_ name: String = "coupon", working: Bool = false) -> ReviewBoard {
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
                    id: id, agent: .claude, cwd: "/Users/me/shop", repoRoot: "/shop",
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
            return ReviewBoard.make(
                projects: ["/shop/.git": files], sessions: sessions, commands: commands)
        }

        static func model(_ name: String = "coupon", working: Bool = false) -> CaptureModel {
            CaptureModel(
                paths: SupportPaths.standard(home: URL(filePath: "/nonexistent")),
                review: ReviewModel(board: board(name, working: working)))
        }
    }
#endif
