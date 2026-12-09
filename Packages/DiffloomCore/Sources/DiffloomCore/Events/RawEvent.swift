import Foundation

/// One hook payload exactly as it arrived, with when and from which agent.
public struct RawEvent: Equatable, Sendable {
    public let receivedAt: Date
    public let agent: Agent
    public let payload: Data

    public init(receivedAt: Date, agent: Agent, payload: Data) {
        self.receivedAt = receivedAt
        self.agent = agent
        self.payload = payload
    }

    private static var timeStyle: Date.ISO8601FormatStyle {
        Date.ISO8601FormatStyle(includingFractionalSeconds: true)
    }

    /// One line of the raw log, newline included. A JSON payload is embedded byte for
    /// byte (line breaks between its tokens removed); anything else is kept as text.
    public var logLine: Data {
        let head = "{\"ts\":\"\(receivedAt.formatted(Self.timeStyle))\",\"agent\":\"\(agent.rawValue)\","
        var line = Data(head.utf8)
        if (try? JSONSerialization.jsonObject(with: payload)) != nil {
            line.append(Data("\"payload\":".utf8))
            line.append(contentsOf: payload.filter { $0 != 0x0A && $0 != 0x0D })
        } else {
            let text = String(decoding: payload, as: UTF8.self)
            let quoted = try? JSONSerialization.data(withJSONObject: text, options: .fragmentsAllowed)
            line.append(Data("\"text\":".utf8))
            line.append(quoted ?? Data("\"\"".utf8))
        }
        line.append(Data("}\n".utf8))
        return line
    }

    /// Reads a line written by `logLine`. Returns nil for anything else.
    public init?(logLine: Data) {
        var line = logLine
        if line.last == 0x0A { line.removeLast() }
        guard let object = try? JSONSerialization.jsonObject(with: line) as? [String: Any],
            let stamp = object["ts"] as? String,
            let date = try? Self.timeStyle.parse(stamp),
            let agent = (object["agent"] as? String).flatMap(Agent.init(rawValue:))
        else { return nil }

        if let text = object["text"] as? String {
            self.init(receivedAt: date, agent: agent, payload: Data(text.utf8))
        } else if let marker = line.range(of: Data("\"payload\":".utf8)) {
            let payload = line[marker.upperBound..<line.index(before: line.endIndex)]
            self.init(receivedAt: date, agent: agent, payload: Data(payload))
        } else {
            return nil
        }
    }
}
