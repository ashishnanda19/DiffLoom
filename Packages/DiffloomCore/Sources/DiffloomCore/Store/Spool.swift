import Foundation

/// Events the shim saved while the app was closed: one file each, named
/// `<epoch seconds>.<pid>.<random>.<agent>.event`.
public enum Spool {
    public struct Entry: Equatable, Sendable {
        public let url: URL
        public let time: Date
        public let agent: Agent
        let modified: Date
    }

    /// Complete events waiting, oldest first. Files still being written end in `.tmp`.
    public static func pending(in folder: URL) -> [Entry] {
        let key = URLResourceKey.contentModificationDateKey
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: [key])) ?? []
        let entries = urls.compactMap { url -> Entry? in
            let parts = url.lastPathComponent.split(separator: ".")
            guard parts.count == 5, parts[4] == "event",
                let seconds = TimeInterval(parts[0]),
                let agent = Agent(rawValue: String(parts[3]))
            else { return nil }
            let modified = (try? url.resourceValues(forKeys: [key]))?.contentModificationDate
            return Entry(
                url: url, time: Date(timeIntervalSince1970: seconds), agent: agent,
                modified: modified ?? .distantPast)
        }
        // The name has whole seconds; the file time orders events within one second.
        return entries.sorted { ($0.time, $0.modified) < ($1.time, $1.modified) }
    }

    /// Moves every waiting event into the log. A file is deleted only once it is logged.
    public static func replay(from folder: URL, into log: RawLog) throws(StoreError) -> [RawEvent] {
        var replayed: [RawEvent] = []
        for entry in pending(in: folder) {
            guard let payload = try? Data(contentsOf: entry.url) else { continue }
            let event = RawEvent(receivedAt: entry.time, agent: entry.agent, payload: payload)
            try log.append(event)
            try? FileManager.default.removeItem(at: entry.url)
            replayed.append(event)
        }
        return replayed
    }
}
