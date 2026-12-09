import Foundation

/// JSON that keeps the order of keys and the text of numbers, so editing a user's settings
/// file never reorders or rewrites what is not ours.
enum JSON: Equatable, Sendable {
    struct Member: Equatable, Sendable {
        var key: String
        var value: JSON
    }

    case object([Member])
    case array([JSON])
    case string(String)
    case number(String)
    case bool(Bool)
    case null

    subscript(key: String) -> JSON? {
        guard case .object(let members) = self else { return nil }
        return members.last { $0.key == key }?.value
    }
}

enum JSONError: Error, Equatable {
    /// The byte offset where the text stopped being JSON.
    case invalid(Int)
}

extension JSON {
    static func parse(_ data: Data) throws(JSONError) -> JSON {
        var reader = Reader(bytes: Array(data))
        reader.skipSpace()
        let value = try reader.value(depth: 0)
        reader.skipSpace()
        guard reader.at == reader.bytes.count else { throw .invalid(reader.at) }
        return value
    }

    /// Two-space indent, like `jq`, and a final newline.
    func printed() -> String {
        var out = ""
        write(into: &out, level: 0)
        return out + "\n"
    }

    private func write(into out: inout String, level: Int) {
        let pad = String(repeating: "  ", count: level + 1)
        let end = String(repeating: "  ", count: level)
        switch self {
        case .null: out += "null"
        case .bool(let flag): out += flag ? "true" : "false"
        case .number(let text): out += text
        case .string(let text): out += Self.quoted(text)
        case .array(let items):
            if items.isEmpty { out += "[]"; return }
            out += "[\n"
            for (index, item) in items.enumerated() {
                out += pad
                item.write(into: &out, level: level + 1)
                out += index < items.count - 1 ? ",\n" : "\n"
            }
            out += end + "]"
        case .object(let members):
            if members.isEmpty { out += "{}"; return }
            out += "{\n"
            for (index, member) in members.enumerated() {
                out += pad + Self.quoted(member.key) + ": "
                member.value.write(into: &out, level: level + 1)
                out += index < members.count - 1 ? ",\n" : "\n"
            }
            out += end + "}"
        }
    }

    private static func quoted(_ text: String) -> String {
        var out = "\""
        for scalar in text.unicodeScalars {
            switch scalar {
            case "\"": out += "\\\""
            case "\\": out += "\\\\"
            case "\n": out += "\\n"
            case "\t": out += "\\t"
            case "\r": out += "\\r"
            case "\u{08}": out += "\\b"
            case "\u{0C}": out += "\\f"
            default:
                if scalar.value < 0x20 || scalar.value == 0x7F {
                    out += String(format: "\\u%04x", scalar.value)
                } else {
                    out.unicodeScalars.append(scalar)
                }
            }
        }
        return out + "\""
    }

    private struct Reader {
        let bytes: [UInt8]
        var at = 0

        init(bytes: [UInt8]) { self.bytes = bytes }

        mutating func skipSpace() {
            while at < bytes.count, [0x20, 0x09, 0x0A, 0x0D].contains(bytes[at]) { at += 1 }
        }

        mutating func value(depth: Int) throws(JSONError) -> JSON {
            guard depth < 64, at < bytes.count else { throw .invalid(at) }
            switch bytes[at] {
            case UInt8(ascii: "{"): return try object(depth: depth)
            case UInt8(ascii: "["): return try array(depth: depth)
            case UInt8(ascii: "\""): return .string(try string())
            case UInt8(ascii: "t"): try word("true"); return .bool(true)
            case UInt8(ascii: "f"): try word("false"); return .bool(false)
            case UInt8(ascii: "n"): try word("null"); return .null
            default: return try number()
            }
        }

        mutating func word(_ text: String) throws(JSONError) {
            let wanted = Array(text.utf8)
            guard bytes.count - at >= wanted.count, Array(bytes[at..<at + wanted.count]) == wanted
            else { throw .invalid(at) }
            at += wanted.count
        }

        mutating func number() throws(JSONError) -> JSON {
            let start = at
            while at < bytes.count, "+-0123456789.eE".utf8.contains(bytes[at]) { at += 1 }
            let text = String(decoding: bytes[start..<at], as: UTF8.self)
            guard !text.isEmpty, Double(text) != nil else { throw .invalid(start) }
            return .number(text)
        }

        mutating func array(depth: Int) throws(JSONError) -> JSON {
            at += 1
            var items: [JSON] = []
            skipSpace()
            if at < bytes.count, bytes[at] == UInt8(ascii: "]") { at += 1; return .array([]) }
            while true {
                skipSpace()
                items.append(try value(depth: depth + 1))
                skipSpace()
                guard at < bytes.count else { throw .invalid(at) }
                if bytes[at] == UInt8(ascii: ",") { at += 1; continue }
                if bytes[at] == UInt8(ascii: "]") { at += 1; return .array(items) }
                throw .invalid(at)
            }
        }

        mutating func object(depth: Int) throws(JSONError) -> JSON {
            at += 1
            var members: [Member] = []
            skipSpace()
            if at < bytes.count, bytes[at] == UInt8(ascii: "}") { at += 1; return .object([]) }
            while true {
                skipSpace()
                guard at < bytes.count, bytes[at] == UInt8(ascii: "\"") else { throw .invalid(at) }
                let key = try string()
                skipSpace()
                guard at < bytes.count, bytes[at] == UInt8(ascii: ":") else { throw .invalid(at) }
                at += 1
                skipSpace()
                let item = try value(depth: depth + 1)
                // A repeated key keeps its first place and its last value, as `jq` does.
                if let index = members.firstIndex(where: { $0.key == key }) {
                    members[index].value = item
                } else {
                    members.append(Member(key: key, value: item))
                }
                skipSpace()
                guard at < bytes.count else { throw .invalid(at) }
                if bytes[at] == UInt8(ascii: ",") { at += 1; continue }
                if bytes[at] == UInt8(ascii: "}") { at += 1; return .object(members) }
                throw .invalid(at)
            }
        }

        mutating func string() throws(JSONError) -> String {
            at += 1
            var out: [UInt8] = []
            while at < bytes.count {
                let byte = bytes[at]
                at += 1
                switch byte {
                case UInt8(ascii: "\""):
                    // Invalid UTF-8 would be silently repaired, so it is refused instead.
                    guard let text = String(bytes: out, encoding: .utf8) else { throw .invalid(at) }
                    return text
                case UInt8(ascii: "\\"):
                    try escape(into: &out)
                case 0..<0x20:
                    throw .invalid(at - 1)
                default:
                    out.append(byte)
                }
            }
            throw .invalid(at)
        }

        mutating func escape(into out: inout [UInt8]) throws(JSONError) {
            guard at < bytes.count else { throw .invalid(at) }
            let code = bytes[at]
            at += 1
            let simple: [UInt8: UInt8] = [
                UInt8(ascii: "\""): 0x22, UInt8(ascii: "\\"): 0x5C, UInt8(ascii: "/"): 0x2F,
                UInt8(ascii: "b"): 0x08, UInt8(ascii: "f"): 0x0C, UInt8(ascii: "n"): 0x0A,
                UInt8(ascii: "r"): 0x0D, UInt8(ascii: "t"): 0x09,
            ]
            if let byte = simple[code] { out.append(byte); return }
            guard code == UInt8(ascii: "u") else { throw .invalid(at - 1) }
            var unit = try hex4()
            if (0xD800..<0xDC00).contains(unit) {
                // A high surrogate must be followed by \uDC00-\uDFFF.
                guard at + 1 < bytes.count, bytes[at] == UInt8(ascii: "\\"),
                    bytes[at + 1] == UInt8(ascii: "u")
                else { throw .invalid(at) }
                at += 2
                let low = try hex4()
                guard (0xDC00..<0xE000).contains(low) else { throw .invalid(at) }
                unit = 0x10000 + ((unit - 0xD800) << 10) + (low - 0xDC00)
            }
            guard let scalar = Unicode.Scalar(unit) else { throw .invalid(at) }
            out.append(contentsOf: Array(String(Character(scalar)).utf8))
        }

        mutating func hex4() throws(JSONError) -> UInt32 {
            guard bytes.count - at >= 4,
                let value = UInt32(String(decoding: bytes[at..<at + 4], as: UTF8.self), radix: 16)
            else { throw .invalid(at) }
            at += 4
            return value
        }
    }
}
