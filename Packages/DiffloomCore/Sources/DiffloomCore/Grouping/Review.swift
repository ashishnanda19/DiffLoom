import Foundation

/// A changed file of one project, with everything grouping needs to know about it.
public struct ReviewFile: Equatable, Sendable {
    /// Absolute: a file is its worktree plus its path (amendment A19).
    public let path: String
    /// Relative to its worktree.
    public let name: String
    public let change: ChangedFile.Change
    public let isBinary: Bool
    public let hunks: [Hunk]
    /// The file as it is now. Empty when deleted, binary or very large.
    public let text: String
    /// Every change any session made to it, oldest first.
    public let edits: [Touch]
    /// The session whose before-copy the diff is drawn against.
    public let baseSessionID: String?
    /// Names this file defines, and those its change added or altered.
    public let symbols: Symbols

    public init(
        path: String, name: String, change: ChangedFile.Change = .modified, isBinary: Bool = false,
        hunks: [Hunk] = [], text: String = "", edits: [Touch],
        baseSessionID: String? = nil
    ) {
        self.path = path
        self.name = name
        self.change = change
        self.isBinary = isBinary
        self.baseSessionID = baseSessionID
        self.hunks = hunks
        self.text = text
        self.edits = edits.sorted { $0.time < $1.time }
        symbols = SymbolExtractor.symbols(name: name, text: text, hunks: hunks)
    }

    public var sessionIDs: Set<String> { Set(edits.map(\.sessionID)) }
}

public struct Overlap: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        /// Two sessions changed one file, in different places or unknown ones.
        case sameFile
        /// A session changed lines another one wrote.
        case sameLines
        /// A session took out what another had just added.
        case undo
        /// The same file also changed in another worktree (amendment A21).
        case otherWorktree
    }

    public let path: String
    public let kind: Kind
    public let sessionIDs: [String]
    public let note: String

    public var isRed: Bool { kind == .sameLines || kind == .undo }
}

public struct ReviewGroup: Equatable, Sendable, Identifiable {
    /// The first of its paths.
    public let id: String
    public let label: String
    /// Oldest session first.
    public let sessionIDs: [String]
    public let files: [ReviewFile]
    /// Why these files are together.
    public let reasons: [String]
    public let overlaps: [Overlap]
}
