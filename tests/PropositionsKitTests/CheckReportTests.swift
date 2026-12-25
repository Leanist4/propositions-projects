import Foundation
import Testing
@testable import PropositionsKit

/// The report of what a check looked at (issue 68, `CheckReport`).
struct CheckReportTests {
    private var report: CheckReport {
        var rule = CheckReport.Rule("R9", unit: .proposition)
        rule.examined = ["a"]
        rule.nothingToCompare = ["b"]
        rule.skipped = [.init("c", "its location cannot be read")]
        rule.findings = [.init("a", "error", "the text is \"outside\" its block")]
        var off = CheckReport.Rule("R7", unit: .proposition)
        off.notRun = "the ledger is of schema 1.4"
        return CheckReport(command: "ledger check", mode: ["partial": "true"],
                           inputs: [.init(path: "main.jsonl", bytes: Data("x".utf8))], rules: [rule, off])
    }

    @Test func `A report is JSON with its keys in a fixed order`() throws {
        let text = report.json.joined(separator: "\n")
        let value = try JSONValue.parse(text)
        #expect(value.members?.map(\.key) == ["report", "tool", "version", "command", "mode", "inputs", "rules"])
        #expect(value["mode"]?["partial"]?.string == "true")
        #expect(value["inputs"]?.array?.first?["sha256"]?.string == "2d711642b726b04401627ca9fbac32f5c8530fb1903cc4db02258717921a4881")
        let rules = try #require(value["rules"]?.array)
        #expect(rules[0]["skipped"]?.array?.first?["reason"]?.string == "its location cannot be read")
        #expect(rules[0]["findings"]?.array?.first?["message"]?.string == "the text is \"outside\" its block")
        #expect(rules[1]["not_run"]?.string == "the ledger is of schema 1.4")
        #expect(try JSONValue.parse(CheckReport(command: "x").json.joined(separator: "\n"))["rules"]?.array?.isEmpty == true)
    }

    @Test func `A report that contradicts itself says so`() {
        #expect(report.problems.isEmpty)
        var broken = report
        broken.rules[0].examined = ["a", "b"]
        broken.rules[0].findings.append(.init("c", "error", "x"))
        broken.rules[1].examined = ["a"]
        #expect(broken.problems == ["R9: b is listed twice", "R9: a finding on c, which was not examined", "R7: did not run and names units"])
    }
}
