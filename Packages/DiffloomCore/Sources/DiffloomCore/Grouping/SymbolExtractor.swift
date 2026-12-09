import Foundation

public struct Symbols: Equatable, Sendable {
    /// Names another file could use: top level, or members of a type.
    public var defined: Set<String> = []
    /// Of those, the ones the change added or altered.
    public var changed: Set<String> = []
    /// For changed names that are members: the type that holds them.
    public var owners: [String: String] = [:]
    /// A JavaScript file with exports, or any Python file: others must import it.
    public var isModule = false
    /// Words the file uses outside comments and strings, and those after a dot.
    public var words: Set<String> = []
    public var dotted: Set<String> = []
    /// Imported name to the module it comes from.
    public var imports: [String: String] = [:]
}

public enum Language: Sendable {
    case javaScript, python, swift

    public init?(name: String) {
        switch (name as NSString).pathExtension.lowercased() {
        case "js", "jsx", "mjs", "cjs", "ts", "tsx": self = .javaScript
        case "py": self = .python
        case "swift": self = .swift
        default: return nil
        }
    }
}

/// Finds definitions, uses and imports with simple regular expressions. Pure.
public enum SymbolExtractor {
    /// Names every type has, which link nothing.
    private static let ordinary: Set<String> = [
        "init", "main", "constructor", "body", "description", "render", "toString", "default",
    ]

    public static func symbols(name: String, text: String, hunks: [Hunk]) -> Symbols {
        var result = Symbols()
        guard let language = Language(name: name) else { return result }
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        let owners = Definitions.owners(lines, language: language)

        for owner in owners {
            for definition in owner where usable(definition.name) {
                result.defined.insert(definition.name)
            }
        }
        for number in changedLines(hunks) where number >= 1 && number <= owners.count {
            for definition in owners[number - 1] where usable(definition.name) {
                result.changed.insert(definition.name)
                if let type = definition.owner { result.owners[definition.name] = type }
            }
        }
        result.isModule = language == .python
        // A module offers only what it exports.
        if language == .javaScript, let exported = Imports.exported(in: text) {
            result.isModule = true
            result.changed = result.changed.filter {
                result.owners[$0] != nil || exported.contains($0)
            }
        }
        (result.words, result.dotted) = Words.used(in: text, language: language)
        result.imports = Imports.found(in: text, language: language)
        return result
    }

    private static func usable(_ name: String) -> Bool {
        name.count >= 3 && !ordinary.contains(name)
    }

    /// New-file line numbers where something was added, or just before a removal.
    private static func changedLines(_ hunks: [Hunk]) -> Set<Int> {
        var numbers: Set<Int> = []
        for hunk in hunks {
            var line = hunk.newStart
            for entry in hunk.lines {
                switch entry.kind {
                case .added:
                    numbers.insert(line)
                    line += 1
                case .removed:
                    numbers.insert(line - 1)
                case .context:
                    line += 1
                }
            }
        }
        return numbers
    }
}
