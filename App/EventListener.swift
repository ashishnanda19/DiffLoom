import DiffloomCore
import Foundation
import Network
import os

/// Accepts hook events over HTTP on 127.0.0.1. What gets in is decided in Core.
final class EventListener: Sendable {
    private let listener: NWListener
    /// Set by `stop()`: a cancel that was asked for is not a failure.
    private let stopping = OSAllocatedUnfairLock(initialState: false)
    private let queue: DispatchQueue
    private let token: String
    /// Stores an accepted event. False makes the shim keep it for later.
    private let store: @Sendable (Agent, Data) -> Bool

    init(
        token: String, queue: DispatchQueue,
        store: @escaping @Sendable (Agent, Data) -> Bool
    ) throws {
        let parameters = NWParameters.tcp
        // Loopback only, on any free port.
        parameters.requiredLocalEndpoint = .hostPort(host: .ipv4(.loopback), port: .any)
        listener = try NWListener(using: parameters)
        self.queue = queue
        self.token = token
        self.store = store
    }

    func start(
        ready: @escaping @Sendable (UInt16) -> Void,
        failed: @escaping @Sendable (String) -> Void
    ) {
        listener.stateUpdateHandler = { [weak listener, weak self] state in
            switch state {
            case .ready:
                if let port = listener?.port?.rawValue { ready(port) }
            case .failed(let error):
                failed(error.localizedDescription)
            case .cancelled:
                if let self, !self.stopping.withLock({ $0 }) { failed("The listener stopped.") }
            default:
                break
            }
        }
        listener.newConnectionHandler = { [self] connection in
            connection.start(queue: queue)
            // A caller that never finishes is dropped.
            queue.asyncAfter(deadline: .now() + 5) { connection.cancel() }
            receive(on: connection, so: Data())
        }
        listener.start(queue: queue)
    }

    /// Closes the listener for good. Not reported as a failure.
    func stop() {
        stopping.withLock { $0 = true }
        listener.cancel()
    }

    /// Cancels the listener as if the system had: the app must notice and restart it.
    func simulateFailure() {
        listener.cancel()
    }

    private func receive(on connection: NWConnection, so far: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) {
            [self] data, _, isComplete, error in
            var buffer = far
            if let data { buffer.append(data) }
            do {
                if let request = try HTTPRequest.parse(buffer) {
                    answer(request, on: connection)
                } else if isComplete || error != nil {
                    connection.cancel()
                } else {
                    receive(on: connection, so: buffer)
                }
            } catch {
                respond(400, on: connection)
            }
        }
    }

    private func answer(_ request: HTTPRequest, on connection: NWConnection) {
        switch EventGate.decide(request, token: token) {
        case .accept(let agent, let payload):
            respond(store(agent, payload) ? 204 : 500, on: connection)
        case .reject(let status):
            respond(status, on: connection)
        }
    }

    private func respond(_ status: Int, on connection: NWConnection) {
        let reply = "HTTP/1.1 \(status) Diffloom\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"
        connection.send(
            content: Data(reply.utf8), isComplete: true,
            completion: .contentProcessed { _ in connection.cancel() })
    }
}
