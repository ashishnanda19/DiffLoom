import Foundation

/// The "send a test event" step of the first run: the installed shim posts a harmless
/// payload to the running app, exactly as an agent's hook would.
public enum ConnectionTest {
    public static let eventName = "DiffloomTest"
    static let payload = #"{"hook_event_name":"\#(eventName)","session_id":"diffloom-test"}"#

    /// True for the event this test sends. It is not an agent event: the normalizer ignores it.
    public static func isTest(_ raw: RawEvent) -> Bool {
        EventSummary(raw).eventName == eventName
    }

    /// Runs the shim for `home` with the test payload on stdin. Returns when it has exited
    /// (it always exits 0, so whether the app heard it is for the app to say).
    public static func send(shim: URL, home: URL, timeout: TimeInterval = 5) {
        let process = Process()
        process.executableURL = shim
        process.arguments = ["claude"]
        process.environment = ["HOME": home.path, "PATH": "/usr/bin:/bin"]
        let input = Pipe()
        process.standardInput = input
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return }
        try? input.fileHandleForWriting.write(contentsOf: Data(payload.utf8))
        try? input.fileHandleForWriting.close()
        let deadline = Date().addingTimeInterval(timeout)
        while process.isRunning, Date() < deadline { usleep(20_000) }
        if process.isRunning { process.terminate() }
    }
}
