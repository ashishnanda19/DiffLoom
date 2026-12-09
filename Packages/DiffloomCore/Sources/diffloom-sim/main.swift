import DiffloomCore
import DiffloomSim
import Foundation

func stop(_ message: String, code: Int32 = 1) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(code)
}

func take(_ name: String, from list: inout [String]) -> String? {
    guard let index = list.firstIndex(of: name), index + 1 < list.count else { return nil }
    let value = list[index + 1]
    list.removeSubrange(index...(index + 1))
    return value
}
var arguments = Array(CommandLine.arguments.dropFirst())
let repo = URL(
    filePath: take("--repo", from: &arguments) ?? FileManager.default.currentDirectoryPath)
let delay = take("--delay", from: &arguments).flatMap(Double.init) ?? 0.8
let confirmed = arguments.contains("--yes")
let names = arguments.filter { !$0.hasPrefix("--") }
let scenarios = repo.appending(path: "tools/sim/scenarios")
guard names.count == 1, let name = names.first else {
    stop("Usage: tools/sim/run-scenario.sh <coupon|overlap|risky|single|stuck> [--yes] [--delay seconds]", code: 2)
}

// DIFFLOOM_HOME points the simulator at an app running in a clean, empty home.
let home = ProcessInfo.processInfo.environment["DIFFLOOM_HOME"].map { URL(filePath: $0) }
    ?? FileManager.default.homeDirectoryForCurrentUser
let paths = SupportPaths.standard(home: home)
guard FileManager.default.fileExists(atPath: paths.port.path) else {
    stop("Diffloom is not running. Open it first.")
}

do {
    let scenario = try Scenario.load(scenarios.appending(path: "\(name).json"))
    let expected = try Outcome.load(scenarios.appending(path: "\(name).expected.json"))

    let box = "sandbox-\(scenario.sandboxName)"
    let folder = repo.appending(path: box)
    if !FileManager.default.fileExists(atPath: folder.path) {
        stop("There is no \(box). Create it with tools/sim/make-sandbox.sh (shop) or make-prod-sandbox.sh (acme)")
    }
    let sandbox = Sandbox(folder: folder, firstCommit: "Initial \(scenario.sandboxName)")
    let pending = try sandbox.pending()
    if !pending.isEmpty && !confirmed {
        print("\(box) will return to its first commit. This is discarded:")
        pending.forEach { print("  \($0)") }
        print("A copy is kept in \(box)-backups/. Continue? [y/N] ", terminator: "")
        // Shown before waiting for the answer.
        fflush(stdout)
        guard readLine()?.lowercased() == "y" else { stop("Nothing changed.") }
    }
    if let backup = try sandbox.reset(backups: repo.appending(path: "\(box)-backups"), now: Date()) {
        print("Kept a copy: \(backup.path)")
    }

    let run = String(UUID().uuidString.prefix(6)).lowercased()
    let player = SimPlayer(
        scenario: scenario, sandbox: folder,
        fixtures: repo.appending(path: "Packages/DiffloomCore/Tests/DiffloomCoreTests/Fixtures/claude"),
        run: run)
    print("\n\(name): \(scenario.about)\n")

    // Through the same shim a real agent uses.
    let shim = repo.appending(path: "scripts/diffloom-hook")
    try player.play(
        send: { agent, payload in
            let process = Process()
            process.executableURL = shim
            process.arguments = [agent.rawValue]
            process.environment = ProcessInfo.processInfo.environment.merging(["HOME": home.path]) { _, new in new }
            let input = Pipe()
            process.standardInput = input
            try process.run()
            try input.fileHandleForWriting.write(contentsOf: payload)
            try input.fileHandleForWriting.close()
            process.waitUntilExit()
        },
        after: { step in
            if let path = step.write {
                print("      writes \(path)")
            } else {
                let detail = step.file ?? step.command ?? step.text ?? ""
                print("  \(step.session ?? "")   \(step.event ?? "")  \(detail)")
            }
            Thread.sleep(forTimeInterval: step.delay ?? delay)
        })

    // Check what the running app recorded, from a copy of its database.
    Thread.sleep(forTimeInterval: 1)
    let copy = FileManager.default.temporaryDirectory.appending(path: "diffloom-sim-\(run).sqlite")
    defer { try? FileManager.default.removeItem(at: copy) }
    try SessionDatabase.copy(from: paths.database.path, to: copy.path)
    let ids = Dictionary(uniqueKeysWithValues: scenario.sessions.map { (player.sessionID($0), $0) })
    let outcome = try Outcome.of(SessionDatabase(path: copy.path), names: ids, now: Date())

    print("")
    for group in outcome.groups {
        print("\(group.status.uppercased())  \(group.files.joined(separator: ", "))  (sessions \(group.sessions.joined(separator: " ")))")
        group.reasons.forEach { print("    why: \($0)") }
        group.flags.forEach { print("    flag: \($0)") }
        group.overlaps.forEach { print("    overlap: \($0)") }
    }
    let differences = outcome.differences(from: expected)
    if differences.isEmpty {
        print("\nPASS: \(name) matches \(name).expected.json")
    } else {
        print("\nFAIL:")
        differences.forEach { print("  \($0)") }
        exit(1)
    }
} catch {
    stop("\(error)")
}
