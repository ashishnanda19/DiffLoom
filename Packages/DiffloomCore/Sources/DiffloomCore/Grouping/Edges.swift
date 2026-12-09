import Foundation

/// A reason two files belong together, with its weight from the spec's table.
public struct Edge: Equatable, Sendable {
    public let a: String
    public let b: String
    public let weight: Int
    public let reason: String
}

/// One function per signal. Pure.
public enum Edges {
    public static let near: TimeInterval = 600

    public static func all(_ files: [ReviewFile]) -> [Edge] {
        samePrompt(files) + references(files) + testNaming(files) + sameSession(files)
            + sameFolderNearInTime(files) + otherWorktree(files)
    }

    public static func samePrompt(_ files: [ReviewFile]) -> [Edge] {
        func prompts(_ file: ReviewFile) -> Set<String> {
            Set(file.edits.compactMap { edit in edit.turnID.map { "\(edit.sessionID) \($0)" } })
        }
        return pairs(files).compactMap { a, b in
            prompts(a).isDisjoint(with: prompts(b))
                ? nil : edge(a, b, 4, "\(a.name) and \(b.name) changed for the same prompt")
        }
    }

    /// "File A references a symbol added or changed in file B."
    public static func references(_ files: [ReviewFile]) -> [Edge] {
        var edges: [Edge] = []
        for source in files where !source.symbols.changed.isEmpty {
            // Nothing is taken from a test, and test helpers serve tests only.
            if TestName.subject(source.name) != nil { continue }
            for user in files where user.path != source.path {
                guard Language(name: user.name) == Language(name: source.name),
                    !TestName.isInTests(source.name) || TestName.isTest(user.name),
                    let symbol = source.symbols.changed.sorted().first(where: {
                        uses(user, $0, of: source)
                    })
                else { continue }
                edges.append(
                    edge(user, source, 4, "\(user.name) references \(symbol) from \(source.name)"))
            }
        }
        return edges
    }

    private static func uses(_ user: ReviewFile, _ symbol: String, of source: ReviewFile) -> Bool {
        // A name the file defines for itself is not the other file's.
        if user.symbols.defined.contains(symbol) { return false }
        let python = Language(name: source.name) == .python
        let imported = user.symbols.imports.contains { name, module in
            // "from . import coupon" names the module itself.
            refers(module, to: source.name) || python && name == TestName.stem(source.name)
        }
        if source.symbols.isModule && !imported { return false }
        if let module = user.symbols.imports[symbol], !imported, !refers(module, to: source.name) {
            return false
        }
        guard let type = source.symbols.owners[symbol] else {
            return user.symbols.words.contains(symbol)
        }
        // A member: called on something, and in Swift, where nothing is imported file by
        // file, the type must be named too.
        return user.symbols.dotted.contains(symbol)
            && (Language(name: source.name) != .swift || user.symbols.words.contains(type))
    }

    /// Whether `./coupon`, `shop.coupon` or `@/lib/coupon` can mean this file.
    private static func refers(_ module: String, to name: String) -> Bool {
        let parts = module.split(whereSeparator: { $0 == "/" || $0 == "." }).map(String.init)
        var path = (name as NSString).deletingPathExtension.split(separator: "/").map(String.init)
        if path.last == "index" || path.last == "__init__" { path.removeLast() }
        let written = ["js", "ts", "jsx", "tsx", "mjs", "cjs"]
        return parts.last { !written.contains($0) } == path.last
    }

    public static func testNaming(_ files: [ReviewFile]) -> [Edge] {
        files.flatMap { test -> [Edge] in
            guard let subject = TestName.subject(test.name) else { return [] }
            let candidates = files.filter {
                TestName.subject($0.name) == nil && Language(name: $0.name) == Language(name: test.name)
                    && TestName.stem($0.name) == subject
            }
            let scores = candidates.map { TestName.closeness($0.name, test.name) }
            return zip(candidates, scores).filter { $0.1 == scores.max() }.map { source, _ in
                edge(test, source, 3, "\(test.name) tests \(source.name)")
            }
        }
    }

    public static func sameSession(_ files: [ReviewFile]) -> [Edge] {
        pairs(files).compactMap { a, b in
            a.sessionIDs.isDisjoint(with: b.sessionIDs)
                ? nil : edge(a, b, 2, "\(a.name) and \(b.name) changed in the same session")
        }
    }

    public static func sameFolderNearInTime(_ files: [ReviewFile]) -> [Edge] {
        pairs(files).compactMap { a, b in
            let folder = { (file: ReviewFile) in (file.path as NSString).deletingLastPathComponent }
            guard folder(a) == folder(b),
                a.edits.contains(where: { first in
                    b.edits.contains { abs($0.time.timeIntervalSince(first.time)) <= near }
                })
            else { return nil }
            return edge(a, b, 1, "\(a.name) and \(b.name) changed in one folder within 10 minutes")
        }
    }

    /// The same file in two worktrees of the project (amendment A21).
    public static func otherWorktree(_ files: [ReviewFile]) -> [Edge] {
        pairs(files).compactMap { a, b in
            a.name == b.name && a.path != b.path
                ? edge(a, b, 4, "\(a.name) changed in two worktrees") : nil
        }
    }

    private static func edge(_ a: ReviewFile, _ b: ReviewFile, _ weight: Int, _ reason: String) -> Edge {
        Edge(a: a.path, b: b.path, weight: weight, reason: reason)
    }

    private static func pairs(_ files: [ReviewFile]) -> [(ReviewFile, ReviewFile)] {
        let sorted = files.sorted { $0.path < $1.path }
        return sorted.indices.flatMap { i in sorted[(i + 1)...].map { (sorted[i], $0) } }
    }
}
