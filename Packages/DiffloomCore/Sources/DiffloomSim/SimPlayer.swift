import DiffloomCore
import Foundation

/// Plays a scenario in a sandbox, handing each event to `send`.
public struct SimPlayer {
    private let scenario: Scenario
    private let sandbox: URL
    private let payloads: Payloads
    private let codexPayloads: Payloads
    private let run: String

    public init(scenario: Scenario, sandbox: URL, fixtures: URL, run: String) {
        self.scenario = scenario
        self.sandbox = sandbox
        payloads = Payloads(fixtures: fixtures, cwd: sandbox.path)
        // Fixtures/claude and Fixtures/codex sit side by side.
        codexPayloads = Payloads(
            fixtures: fixtures.deletingLastPathComponent().appending(path: "codex"),
            cwd: sandbox.path)
        self.run = run
    }

    /// New for every run, so earlier runs are not mixed in.
    public func sessionID(_ session: String) -> String { "sim-\(run)-\(session)" }

    /// `after` is called once per step, to report it and wait.
    public func play(
        send: (Agent, Data) throws -> Void, after: (Scenario.Step) -> Void = { _ in }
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
                    scenario.agent(of: session),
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
        let codex = scenario.agent(of: step.session ?? "") == .codex
        func make(
            _ fixture: String, tool: String? = nil, top: [String: Any] = [:],
            input: [String: Any] = [:], response: [String: Any] = [:]
        ) throws(SimError) -> Data {
            // Codex calls the prompt id `turn_id`.
            let top = codex ? top.merging(["turn_id": prompt]) { old, _ in old } : top
            return try (codex ? codexPayloads : payloads).make(
                fixture, session: session, prompt: prompt, tool: tool, top: top, input: input,
                response: response)
        }
        switch event {
        case "session_start": return try make("session_start")
        case "prompt": return try make("user_prompt_submit", top: ["prompt": step.text ?? ""])
        case "needs_input":
            // There is no real Codex permission payload yet.
            if codex { throw .badStep(index + 1) }
            return try make("notification_permission")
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
                // Codex's response is plain text; Claude's is an object.
                top: codex ? ["tool_response": ""] : [:],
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

        if codex {
            let patch = Payloads.applyPatch(path: path, old: old, new: new)
            let report = "Exit code: 0\nWall time: 0.1 seconds\nOutput:\nSuccess. Updated the following files:\n"
                + "\(old == nil ? "A" : "M") \(path)\n"
            return try make(
                "\(stage)_tool_use_apply_patch", tool: tool,
                top: done ? ["tool_response": report] : [:], input: ["command": patch])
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
