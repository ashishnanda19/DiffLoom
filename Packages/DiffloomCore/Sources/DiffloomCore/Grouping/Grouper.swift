import Foundation

/// Joins one project's changed files into review groups. Pure.
public enum Grouper {
    public static let threshold = 3
    public static let otherLabel = "Other changes"
    public static let labelLength = 60

    /// Linked groups oldest first, then "Other changes".
    public static func groups(files: [ReviewFile], sessions: [Session]) -> [ReviewGroup] {
        let edges = Edges.all(files)
        // Weights for the same pair add up (amendment A7).
        var totals: [Set<String>: Int] = [:]
        for edge in edges { totals[[edge.a, edge.b], default: 0] += edge.weight }

        var parent = Dictionary(files.map { ($0.path, $0.path) }) { first, _ in first }
        func root(_ path: String) -> String {
            var current = path
            while let next = parent[current], next != current { current = next }
            return current
        }
        let strong = edges.filter { totals[[$0.a, $0.b], default: 0] >= threshold }
        for edge in strong {
            let (a, b) = (root(edge.a), root(edge.b))
            if a != b { parent[max(a, b)] = min(a, b) }
        }

        let clusters = Dictionary(grouping: files) { root($0.path) }.values
        let linked = clusters.filter { $0.count > 1 }
        let alone = clusters.filter { $0.count == 1 }.flatMap { $0 }

        let started = { (group: ReviewGroup) in
            group.files.compactMap { $0.edits.first?.time }.min() ?? .distantFuture
        }
        var groups = linked.map { make($0, edges: strong, sessions: sessions, label: nil) }
            .sorted { (started($0), $0.id) < (started($1), $1.id) }
        if !alone.isEmpty {
            groups.append(make(alone, edges: [], sessions: sessions, label: otherLabel))
        }
        return groups
    }

    private static func make(
        _ members: [ReviewFile], edges: [Edge], sessions: [Session], label: String?
    ) -> ReviewGroup {
        let files = members.sorted { $0.path < $1.path }
        let paths = Set(files.map(\.path))
        let ids = files.reduce(into: Set<String>()) { $0.formUnion($1.sessionIDs) }
        let involved = sessions.filter { ids.contains($0.id) }
            .sorted { ($0.startedAt, $0.id) < ($1.startedAt, $1.id) }

        // Strongest reasons first, each once.
        var reasons: [String] = []
        for edge in edges.filter({ paths.contains($0.a) })
            .sorted(by: { ($1.weight, $0.reason) < ($0.weight, $1.reason) })
        where !reasons.contains(edge.reason) {
            reasons.append(edge.reason)
        }

        var overlaps = files.compactMap(OverlapDetector.overlap)
        for file in files where files.contains(where: { $0.name == file.name && $0.path != file.path }) {
            overlaps.append(
                Overlap(
                    path: file.path, kind: .otherWorktree, sessionIDs: file.sessionIDs.sorted(),
                    note: "\(file.name) was also changed in another worktree"))
        }

        let known = involved.map(\.id)
        return ReviewGroup(
            id: files.first?.path ?? "", label: label ?? title(involved, files),
            sessionIDs: known + ids.subtracting(known).sorted(), files: files, reasons: reasons,
            overlaps: overlaps)
    }

    /// The first line of the earliest prompt, else the file names.
    private static func title(_ sessions: [Session], _ files: [ReviewFile]) -> String {
        let prompt = sessions.lazy
            .compactMap { session in
                session.firstPrompt?.split(whereSeparator: \.isNewline)
                    .map { $0.trimmingCharacters(in: .whitespaces) }.first { !$0.isEmpty }
            }.first
        let text = prompt ?? files.map(\.name).joined(separator: ", ")
        return String(text.prefix(labelLength)).trimmingCharacters(in: .whitespaces)
    }
}
