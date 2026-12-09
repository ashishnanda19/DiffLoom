import Foundation

/// The little of HTTP the listener needs. Pure: bytes in, request out.
public struct HTTPRequest: Equatable, Sendable {
    public let method: String
    public let path: String
    /// Header names are lowercased.
    public let headers: [String: String]
    public let body: Data

    public enum ParseError: Error, Equatable {
        case malformed
        case tooLarge
    }

    public init(method: String, path: String, headers: [String: String], body: Data) {
        self.method = method
        self.path = path
        self.headers = headers
        self.body = body
    }

    /// Returns nil while more bytes are still to come.
    public static func parse(_ data: Data, limit: Int = 16 << 20) throws(ParseError) -> HTTPRequest? {
        guard data.count <= limit else { throw .tooLarge }
        guard let end = data.range(of: Data("\r\n\r\n".utf8)) else { return nil }
        guard let head = String(data: data[data.startIndex..<end.lowerBound], encoding: .utf8) else {
            throw .malformed
        }
        var lines = head.components(separatedBy: "\r\n")
        let first = lines.removeFirst().split(separator: " ")
        guard first.count == 3, first[2].hasPrefix("HTTP/") else { throw .malformed }

        var headers: [String: String] = [:]
        for line in lines {
            guard let colon = line.firstIndex(of: ":") else { throw .malformed }
            headers[line[..<colon].lowercased()] =
                line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
        }

        guard let length = Int(headers["content-length"] ?? "0"), length >= 0 else { throw .malformed }
        guard length <= limit else { throw .tooLarge }
        let body = data[end.upperBound...]
        guard body.count >= length else { return nil }

        return HTTPRequest(
            method: String(first[0]), path: String(first[1]),
            headers: headers, body: Data(body.prefix(length)))
    }
}
