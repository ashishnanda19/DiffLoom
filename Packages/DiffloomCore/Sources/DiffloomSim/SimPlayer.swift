import DiffloomCore
import Foundation

/// Plays a scenario in a sandbox, handing each event to `send`.
public struct SimPlayer {
    private let scenario: Scenario
    private let sandbox: URL
    private let payloads: Payloads
    private let run: String

    public init(scenario: Scenario, sandbox: URL, fixtures: URL, run: String) {
        self.scenario = scenario
        self.sandbox = sandbox
        payloads = Payloads(fixtures: fixtures, cwd: sandbox.path)
        self.run = run
    }

    /// New for every run, so earlier runs are not mixed in.
    public func sessionID(_ session: String) -> String { "sim-\(run)-\(session)" }

    /// `after` is called once per step, to report it and wait.
    public func play(
        send: (Data) throws -> Void, after: (Scenario.Step) -> Void = { _ in }
    ) throws {
        for path in scenario.setup?.delete ?? [] {
            try? FileManager.default.removeItem(at: Scenario.url(path, in: sandbox))
        }
        var prompts: [String: Int] = [:]
        var before: [String: String?] = [:]
        for (index, step) in scenario.steps.enumerated() {
            if let path = step.write {
                guard let content = step.content else { throw SimError.badStep(index + 1) }
                let url = try Scenario.url(path, in: sandbox)
                try FileManager.default.createDirectory(
                    at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                try Data(Scenario.text(content).utf8).write(to: url)
            } else {
                guard let session = step.session, let event = step.event else {
                    throw SimError.badStep(index + 1)
                }
                if event == "prompt" { prompts[session, default: 0] += 1 }
                let prompt = "\(sessionID(session))-p\(prompts[session] ?? 0)"
                try send(
                    payload(step, event, at: index, prompt: prompt, before: &before))
            }
            after(step)
        }
    }

    private func payload(
        _ step: Scenario.Step, _ event: String, at index: Int, prompt: String,
        before: inout [String: String?]
    ) throws(SimError) -> Data {
        let session = sessionID(step.session ?? "")
        func make(
            _ fixture: String, tool: String? = nil, top: [String: Any] = [:],
            input: [String: Any] = [:], response: [String: Any] = [:]
        ) throws(SimError) -> Data {
            try payloads.make(
                fixture, session: session, prompt: prompt, tool: tool, top: top, input: input,
                response: response)
        }
        switch event {
        case "session_start": return try make("session_start")
        case "prompt": return try make("user_prompt_submit", top: ["prompt": step.text ?? ""])
        case "needs_input": return try make("notification_permission")
        case "stop": return try make("stop")
        case "session_end": return try make("session_end")
        case "pre_tool_use", "post_tool_use": break
        default: throw .badStep(index + 1)
        }

        let done = event == "post_tool_use"
        let stage = done ? "post" : "pre"
        // The same id before and after one use of a tool.
        let tool = "toolu_\(session)_\(step.file ?? step.command ?? "")"
        if let command = step.command {
            return try make(
                "\(stage)_tool_use_bash", tool: tool,
                input: ["command": command, "description": "Simulated"],
                response: ["stdout": "", "stderr": ""])
        }
        guard let path = step.file else { throw .badStep(index + 1) }
        let url = try Scenario.url(path, in: sandbox)
        let current = try? String(contentsOf: url, encoding: .utf8)
        let old: String?
        let new: String
        if done {
            guard let current, let remembered = before[path] else { throw .badStep(index + 1) }
            (old, new) = (remembered, current)
        } else {
            // What the file is about to become: the next write of it.
            guard let write = scenario.steps.dropFirst(index).first(where: { $0.write == path }),
                let content = write.content
            else { throw .badStep(index + 1) }
            before[path] = current
            (old, new) = (current, Scenario.text(content))
        }

        guard let old else {
            // A new file: the Write tool.
            return try make(
                "\(stage)_tool_use_write", tool: tool,
                input: ["file_path": url.path, "content": new],
                response: ["filePath": url.path, "content": new])
        }
        let strings = Payloads.strings(old, new)
        return try make(
            "\(stage)_tool_use_edit", tool: tool,
            input: ["file_path": url.path, "old_string": strings.old, "new_string": strings.new],
            response: [
                "filePath": url.path, "oldString": strings.old, "newString": strings.new,
                "originalFile": old, "structuredPatch": done ? try Payloads.patch(old, new) : [],
            ])
    }
}
