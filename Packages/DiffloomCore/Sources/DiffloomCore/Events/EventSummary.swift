import Foundation

/// The few things the event log shows. Nothing else is read from a payload yet.
public struct EventSummary: Equatable, Sendable {
    public let time: Date
    public let agent: Agent
    public let eventName: String?
    public let toolName: String?
    /// The first 8 characters of `session_id`.
    public let session: String?

    public init(_ event: RawEvent) {
        let object = (try? JSONSerialization.jsonObject(with: event.payload)) as? [String: Any]
        time = event.receivedAt
        agent = event.agent
        eventName = object?["hook_event_name"] as? String
        toolName = object?["tool_name"] as? String
        session = (object?["session_id"] as? String).map { String($0.prefix(8)) }
    }
}
