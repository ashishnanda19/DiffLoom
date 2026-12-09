import Foundation

/// Reads the database, the working trees and the settings into a board.
public struct BoardLoader: Sendable {
    private let database: SessionDatabase
    private let files: ReviewLoader
    private let settings: URL?

    /// `settings` is the user's `risk.json`.
    public init(database: SessionDatabase, settings: URL? = nil, git: any GitRunning = GitRunner()) {
        self.database = database
        self.settings = settings
        files = ReviewLoader(database: database, git: git)
    }

    public func board(now: Date) throws(DatabaseFailure) -> ReviewBoard {
        var config = RiskConfig()
        var notice: String?
        if let settings {
            do {
                config = try RiskConfig.load(from: settings)
            } catch {
                notice = "\(settings.lastPathComponent) cannot be read, so the usual rules apply."
            }
        }
        let sessions = ReviewScope.sessions(
            try database.sessions(now: now), clearedAt: try database.clearedAt(), now: now)
        var commands: [ShellCommand] = []
        for session in sessions { commands += try database.commands(sessionID: session.id) }

        var board = ReviewBoard.make(
            projects: try files.files(sessions), sessions: sessions, commands: commands,
            config: config, reviews: try database.reviews())
        board.notice = notice
        let chips = board.chips.map { chip in
            var chip = chip
            chip.folderGone = !FolderCheck.exists(chip.session.cwd)
            return chip
        }
        return ReviewBoard(cards: board.cards, chips: chips, notice: notice)
    }
}
