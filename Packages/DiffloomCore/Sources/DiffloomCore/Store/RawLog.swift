import Foundation

/// The append-only file of raw events. Call it from one queue at a time.
public struct RawLog: Sendable {
    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    public func append(_ event: RawEvent) throws(StoreError) {
        let files = FileManager.default
        if !files.fileExists(atPath: url.path) {
            _ = files.createFile(atPath: url.path, contents: nil, attributes: [.posixPermissions: 0o600])
        }
        do {
            let handle = try FileHandle(forWritingTo: url)
            defer { try? handle.close() }
            try handle.seekToEnd()
            try handle.write(contentsOf: event.logLine)
        } catch {
            throw .cannotWrite(url.path)
        }
    }

    /// The newest `limit` events, oldest first. Reads from the end of the file.
    public func recent(_ limit: Int, chunk: Int = 1 << 16) -> [RawEvent] {
        guard limit > 0, let handle = try? FileHandle(forReadingFrom: url) else { return [] }
        defer { try? handle.close() }
        guard var offset = try? handle.seekToEnd() else { return [] }

        var blocks: [Data] = []
        var newlines = 0
        while offset > 0, newlines <= limit {
            let size = min(UInt64(chunk), offset)
            offset -= size
            guard (try? handle.seek(toOffset: offset)) != nil,
                let block = try? handle.read(upToCount: Int(size))
            else { return [] }
            newlines += block.count { $0 == 0x0A }
            blocks.append(block)
        }

        let tail = blocks.reversed().reduce(into: Data()) { $0.append($1) }
        return tail.split(separator: 0x0A)
            .suffix(limit)
            .compactMap { RawEvent(logLine: Data($0)) }
    }
}
