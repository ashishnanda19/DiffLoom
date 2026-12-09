import Foundation
import Testing

@testable import DiffloomCore

private func flag(_ severity: Severity) -> Flag {
    Flag(ruleID: "R0", severity: severity, message: "m", path: "/shop/a.js")
}

private func overlap(_ kind: Overlap.Kind) -> Overlap {
    Overlap(path: "/shop/a.js", kind: kind, sessionIDs: [], note: "")
}

@Suite("Group colour")
struct GroupRiskTests {
    @Test("flags, overlaps and whether anyone is still working", arguments: [
        ([Severity.critical], [], false, RiskStatus.red),
        ([.review, .critical], [], true, .red),
        ([], [Overlap.Kind.sameLines], false, .red),
        ([], [.undo], false, .red),
        ([.warning], [], false, .yellow),
        ([.review], [], false, .yellow),
        ([], [.sameFile], false, .yellow),
        ([], [.otherWorktree], true, .yellow),
        ([], [], false, .green),
        ([], [], true, .inProgress),
    ] as [([Severity], [Overlap.Kind], Bool, RiskStatus)])
    func colour(flags: [Severity], overlaps: [Overlap.Kind], working: Bool, expected: RiskStatus) {
        #expect(RiskEngine.status(flags.map(flag), overlaps.map(overlap), working: working) == expected)
    }

    @Test("a group gets its own files' and sessions' flags, worst first")
    func assess() {
        let files = [riskFile("coupon.js", added: ["x"]), riskFile(".env", added: ["K=1"])]
        let groups = Grouper.groups(files: [files[0]], sessions: [])
        let commands = [
            ShellCommand(sessionID: "a", command: "git push", ran: true),
            ShellCommand(sessionID: "z", command: "npm publish", ran: true),
        ]
        var session = reviewSession("a")
        session.state = .stale
        let risk = RiskEngine.assess(
            groups[0], flags: RiskEngine.flags(files), commands: commands, sessions: [session])
        #expect(risk.flags.map(\.ruleID) == ["R4", "R10"])
        #expect(risk.status == .red)
        #expect(risk.files == ["/shop/coupon.js": .yellow])
    }

    @Test("a rule that is off says nothing")
    func disabled() {
        var config = RiskConfig()
        config.enabled = ["R1"]
        let files = [riskFile("coupon.env", added: ["x"]), riskFile(".env", added: ["price"])]
        #expect(RiskEngine.flags(files, config: config).map(\.ruleID) == ["R1"])
        let push = [ShellCommand(sessionID: "a", command: "git push", ran: true)]
        #expect(CommandRule.flags(push, config: config).isEmpty)
    }

    @Test("settings from JSON change only what they name")
    func json() throws {
        let data = Data(#"{"moneyWords": ["invoice"], "largeDeletionLines": 5}"#.utf8)
        let config = try RiskConfig.parse(data)
        #expect(config.moneyWords == ["invoice"])
        #expect(config.largeDeletionLines == 5)
        #expect(config.sensitiveFiles == RiskConfig().sensitiveFiles)
        let encoded = try JSONEncoder().encode(RiskConfig())
        #expect(try RiskConfig.parse(encoded) == RiskConfig())
    }

    @Test("a broken file or pattern is refused")
    func broken() {
        #expect(throws: RiskConfigError.self) { try RiskConfig.parse(Data("{".utf8)) }
        #expect(throws: RiskConfigError.badPattern("(")) {
            try RiskConfig.parse(Data(#"{"secretPatterns": ["("]}"#.utf8))
        }
    }

    @Test("no file means the defaults")
    func load() throws {
        let paths = SupportPaths(root: try temporaryFolder())
        #expect(try RiskConfig.load(from: paths.riskConfig) == RiskConfig())
        try Data(#"{"enabled": []}"#.utf8).write(to: paths.riskConfig)
        #expect(try RiskConfig.load(from: paths.riskConfig).enabled.isEmpty)
    }
}
