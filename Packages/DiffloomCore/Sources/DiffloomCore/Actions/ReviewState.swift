import CryptoKit
import Foundation

public enum ReviewState: String, Sendable, Codable, CaseIterable {
    case unreviewed, approved, sentBack, reverted
}

/// What the screen shows for a file: its state, and a note when a state lapsed.
public struct FileReview: Equatable, Sendable {
    public let state: ReviewState
    /// Set when the file was approved or sent back and its diff has changed since.
    public let changedSince: ReviewState?

    public static let unreviewed = FileReview(state: .unreviewed, changedSince: nil)
}

/// A stored state, tied to the diff it was given for.
public struct ReviewRecord: Equatable, Sendable {
    public let path: String
    public let state: ReviewState
    public let hash: String

    public init(path: String, state: ReviewState, hash: String) {
        self.path = path
        self.state = state
        self.hash = hash
    }
}

/// A fingerprint of what a file's change says: the lines added and removed, in order.
/// Line numbers and context are left out, so moving a hunk, or git splitting one in
/// two, does not change it. Pure.
public enum DiffHash {
    public static func of(_ file: ReviewFile) -> String {
        // Nothing to read in a binary file: any further edit counts as a change.
        let stamp =
            file.isBinary
            ? "\(file.edits.count) \(file.edits.last?.time.timeIntervalSince1970 ?? 0)" : ""
        return of(hunks: file.hunks, change: file.change, binary: file.isBinary, stamp: stamp)
    }

    public static func of(
        hunks: [Hunk], change: ChangedFile.Change, binary: Bool = false, stamp: String = ""
    ) -> String {
        var text = "\(change.rawValue) \(binary) \(stamp)\n"
        for line in hunks.flatMap(\.lines) where line.kind != .context {
            text += (line.kind == .added ? "+" : "-") + line.text + (line.noNewline ? "\u{0}" : "") + "\n"
        }
        return SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

public enum ReviewStates {
    /// A state holds only while the diff it was given for is the diff now.
    public static func resolve(_ file: ReviewFile, record: ReviewRecord?) -> FileReview {
        guard let record else { return .unreviewed }
        if record.hash == DiffHash.of(file) {
            return FileReview(state: record.state, changedSince: nil)
        }
        let lapsed = record.state == .approved || record.state == .sentBack
        return FileReview(state: .unreviewed, changedSince: lapsed ? record.state : nil)
    }

    /// A group is approved or sent back only when every file is.
    public static func group(_ files: [FileReview]) -> ReviewState {
        for state in [ReviewState.approved, .sentBack] where files.allSatisfy({ $0.state == state }) {
            return files.isEmpty ? .unreviewed : state
        }
        return .unreviewed
    }
}
