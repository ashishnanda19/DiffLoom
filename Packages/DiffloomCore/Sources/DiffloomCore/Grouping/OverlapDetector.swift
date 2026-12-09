import Foundation

/// Where sessions stepped on each other inside one file. Pure.
public enum OverlapDetector {
    /// Lines of the file as it stood after the latest edit, and who wrote them.
    private struct Written {
        var start: Int
        var count: Int
        let session: String
        var end: Int { start + count }
    }

    public static func overlap(_ file: ReviewFile) -> Overlap? {
        let sessions = file.sessionIDs.sorted()
        guard sessions.count > 1 else { return nil }
        func found(_ kind: Overlap.Kind, _ note: String) -> Overlap {
            Overlap(path: file.path, kind: kind, sessionIDs: sessions, note: note)
        }
        if undone(file.edits) {
            return found(.undo, "One session undid another's change in \(file.name)")
        }
        let (clash, unknown) = replay(file.edits)
        if clash {
            return found(.sameLines, "Two sessions changed the same lines of \(file.name)")
        }
        return found(
            .sameFile,
            unknown
                ? "\(sessions.count) sessions changed \(file.name); which lines is not known"
                : "\(sessions.count) sessions changed \(file.name), in different places")
    }

    /// Follows the edits in order, moving earlier line numbers as later ones shift them.
    private static func replay(_ edits: [Touch]) -> (clash: Bool, unknown: Bool) {
        var written: [Written] = []
        var unknown = false
        for edit in edits {
            // A shell command, or an old record: line numbers cannot be followed past it.
            if edit.tool == "Bash" || edit.ranges.contains(where: { $0.removed == nil }) {
                unknown = true
                written = []
                continue
            }
            for change in edit.ranges {
                let removed = change.removed ?? 0
                let (from, to) = (change.start, change.start + removed)
                let clash = written.contains { lines in
                    lines.session != edit.sessionID
                        && (removed > 0
                            ? lines.start < to && from < lines.end
                            : lines.start < from && from < lines.end)
                }
                if clash { return (true, unknown) }

                let shift = change.count - removed
                written = written.flatMap { lines -> [Written] in
                    var parts: [Written] = []
                    if lines.start < from {
                        parts.append(
                            Written(start: lines.start, count: min(lines.end, from) - lines.start,
                                session: lines.session))
                    }
                    if lines.end > to {
                        let start = max(lines.start, to)
                        parts.append(
                            Written(start: start + shift, count: lines.end - start, session: lines.session))
                    }
                    return parts
                }
                if change.count > 0 {
                    written.append(Written(start: from, count: change.count, session: edit.sessionID))
                }
            }
        }
        return (false, unknown)
    }

    /// A later session's old text holds what an earlier one added, and its new text
    /// has lost most of those lines.
    private static func undone(_ edits: [Touch]) -> Bool {
        for (index, earlier) in edits.enumerated() {
            guard let added = earlier.newString?.trimmingCharacters(in: .newlines), !added.isEmpty
            else { continue }
            let fresh = lines(added).subtracting(lines(earlier.oldString ?? ""))
            if fresh.isEmpty { continue }
            for later in edits.dropFirst(index + 1) where later.sessionID != earlier.sessionID {
                guard let old = later.oldString, let new = later.newString, old.contains(added),
                    !new.contains(added)
                else { continue }
                if fresh.subtracting(lines(new)).count * 2 > fresh.count { return true }
            }
        }
        return false
    }

    /// The distinct lines that say something.
    private static func lines(_ text: String) -> Set<String> {
        Set(
            text.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { $0.count > 1 })
    }
}
