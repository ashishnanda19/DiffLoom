import Foundation

/// Decides what to do with a request. Only `POST /event` with the right token gets in.
public enum EventGate {
    public enum Decision: Equatable, Sendable {
        case accept(Agent, payload: Data)
        case reject(status: Int)
    }

    public static func decide(_ request: HTTPRequest, token: String) -> Decision {
        guard request.method == "POST", request.path == "/event" else { return .reject(status: 404) }
        guard !token.isEmpty, matches(request.headers["x-dl-token"] ?? "", token) else {
            return .reject(status: 403)
        }
        guard let agent = Agent(rawValue: request.headers["x-dl-agent"] ?? "claude"),
            !request.body.isEmpty
        else { return .reject(status: 400) }
        return .accept(agent, payload: request.body)
    }

    /// Compares every byte, so the time taken does not reveal how much matched.
    private static func matches(_ given: String, _ expected: String) -> Bool {
        let a = Array(given.utf8)
        let b = Array(expected.utf8)
        guard a.count == b.count else { return false }
        return zip(a, b).reduce(UInt8(0)) { $0 | ($1.0 ^ $1.1) } == 0
    }
}
