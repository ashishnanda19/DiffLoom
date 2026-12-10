import Foundation

/// Something the command palette can find: a page, a group, a session or an action.
public struct CommandItem: Equatable, Sendable, Identifiable {
    public enum Kind: String, Sendable {
        case page
        case group
        case session
        case action
    }

    public let id: String
    public let kind: Kind
    public let title: String
    public let subtitle: String
    /// Other words that should find it, such as "preferences" for Settings.
    public let keywords: [String]

    public init(id: String, kind: Kind, title: String, subtitle: String = "", keywords: [String] = []) {
        self.id = id
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.keywords = keywords
    }
}

public enum CommandIndex {
    /// Matches, best first: the title starts with the query, then a word of the title does,
    /// then the title contains it, then the subtitle or a keyword does, then every word of
    /// the query is found somewhere. Case and accents are ignored. Ties keep their order.
    /// An empty query returns the items as given.
    public static func search(_ query: String, in items: [CommandItem], limit: Int = 40) -> [CommandItem] {
        let needle = fold(query).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return Array(items.prefix(limit)) }
        let scored = items.enumerated().compactMap { index, item in
            score(needle, item).map { (score: $0, index: index, item: item) }
        }
        return scored.sorted { ($0.score, $0.index) < ($1.score, $1.index) }
            .prefix(limit).map(\.item)
    }

    private static func score(_ needle: String, _ item: CommandItem) -> Int? {
        let title = fold(item.title)
        if title.hasPrefix(needle) { return 0 }
        if words(title).contains(where: { $0.hasPrefix(needle) }) { return 1 }
        if title.contains(needle) { return 2 }
        let rest = ([item.subtitle] + item.keywords).map(fold)
        if rest.contains(where: { $0.contains(needle) }) { return 3 }
        let all = ([title] + rest).joined(separator: " ")
        let parts = needle.split(separator: " ").map(String.init)
        if parts.count > 1, parts.allSatisfy({ all.contains($0) }) { return 4 }
        return nil
    }

    private static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    private static func words(_ text: String) -> [Substring] {
        text.split { !$0.isLetter && !$0.isNumber }
    }
}
