import Foundation
import Testing
@testable import PropositionsKit

/// `propositions flow renumber-check`: the ids are put back by the mapping file and the two files
/// compared with the approval record.
struct FlowRenumberCheckTests {
    static let ok = "ok renumber-check: FLOW.md and SOURCES.md are version 3 as approved on 2026-12-02 15:40 +08:00, with 2 position ids renamed by RENUMBER_v4.tsv"

    /// A change made after the renumbering, with what the check then prints and its exit code.
    static let cases: [(name: String, output: [String], exit: Int32)] = [
        ("none", [ok], 0),
        ("a new approval of version 4", [ok], 0),
        ("a word of a position changed", ["FLOW.md, with its ids put back, is not the FLOW.md of the last approval of version 3"], 1),
        ("a source line changed", ["SOURCES.md, with its ids put back, is not the SOURCES.md of the last approval of version 3"], 1),
        ("the version line set to 5", ["SOURCES.md is at version 5; RENUMBER_v4.tsv made version 4"], 1),
        ("a mapping line written twice", [
            "RENUMBER_v4.tsv:3: the old id K3.9 is already on line 2",
            "RENUMBER_v4.tsv:3: the new id K3.2 is already on line 2",
        ], 1),
        ("a space in place of the tab", ["RENUMBER_v4.tsv:2: not two position ids with a tab between them"], 1),
        ("a carriage return before a line feed", ["RENUMBER_v4.tsv:2: not two position ids with a tab between them"], 1),
        ("the last line feed removed", ["RENUMBER_v4.tsv:3: the line does not end with a line feed"], 1),
        ("two positions exchanged", ["FLOW.md: the ids are not in order"], 1),
        ("the mapping file removed", [], 2),
    ]

    /// The flow of three positions, approved at version 3 and renumbered to version 4.
    static func renumbered() throws -> FlowBox {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: 3)
        try box.approve(version: 3)
        let result = box.run(["renumber", ".", "--write"])
        try #require(result.exitCode == 0)
        return box
    }

    // spec-example: flow-renumber / what the check reports
    @Test(arguments: cases.map(\.name))
    func `The check puts the ids back and compares with the approval record`(name: String) throws {
        let row = try #require(Self.cases.first { $0.name == name })
        let box = try Self.renumbered()
        switch name {
        case "a new approval of version 4": try box.approve(version: 4, at: "2026-12-04 09:00 +08:00")
        case "a word of a position changed":
            try box.write(try box.text("FLOW.md").replacingOccurrences(of: "harbour record", with: "harbour log"), to: "FLOW.md")
        case "a source line changed":
            try box.write(try box.text("SOURCES.md").replacingOccurrences(of: "- K3.2 | new", with: "- K3.2 | manuscript: Section 2"), to: "SOURCES.md")
        case "the version line set to 5":
            try box.write(try box.text("SOURCES.md").replacingOccurrences(of: "> version: 4", with: "> version: 5"), to: "SOURCES.md")
        case "a mapping line written twice": try box.write("K3.1\tK3.1\nK3.9\tK3.2\nK3.9\tK3.2\nK3.6\tK3.3\n", to: "RENUMBER_v4.tsv")
        case "a space in place of the tab": try box.write("K3.1\tK3.1\nK3.9 K3.2\nK3.6\tK3.3\n", to: "RENUMBER_v4.tsv")
        case "a carriage return before a line feed": try box.write("K3.1\tK3.1\nK3.9\tK3.2\r\nK3.6\tK3.3\n", to: "RENUMBER_v4.tsv")
        case "the last line feed removed": try box.write("K3.1\tK3.1\nK3.9\tK3.2\nK3.6\tK3.3", to: "RENUMBER_v4.tsv")
        case "two positions exchanged":
            var flow = try box.text("FLOW.md").split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
            flow.swapAt(5, 6)
            try box.write(flow.joined(separator: "\n"), to: "FLOW.md")
            var sources = try box.text("SOURCES.md").split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
            sources.swapAt(3, 4)
            try box.write(sources.joined(separator: "\n"), to: "SOURCES.md")
        case "the mapping file removed": try FileManager.default.removeItem(at: box.url.appendingPathComponent("RENUMBER_v4.tsv"))
        default: break
        }
        let before = try box.snapshot()
        let result = box.run(["renumber-check", "."])
        #expect(result.stdout == row.output)
        #expect(result.exitCode == row.exit)
        if name == "the mapping file removed" {
            #expect(result.stderr == ["flow renumber-check: no RENUMBER_v<integer>.tsv in the directory"])
        } else {
            #expect(result.stderr.isEmpty)
        }
        #expect(try box.snapshot() == before)
    }

    @Test func `The mapping of the largest version is the one checked`() throws {
        let box = try Self.renumbered()
        // Renumber a second time: add a position out of order, approve version 4 again as changed, and write.
        var flow = try box.text("FLOW.md")
        flow += "- K3.7 | scope | Only on weekdays.\n"
        let lines = flow.split(separator: "\n").map(String.init)
        let moved = Array(lines[0..<4]) + [lines[7]] + Array(lines[4..<7])
        try box.lay(FlowCase.text(moved), version: 9)
        try box.approve(version: 9, at: "2026-12-05 10:00 +08:00")
        #expect(box.run(["renumber", ".", "--write"]).exitCode == 0)
        let result = box.run(["renumber-check", "."])
        #expect(result.stdout == ["ok renumber-check: FLOW.md and SOURCES.md are version 9 as approved on 2026-12-05 10:00 +08:00, with 4 position ids renamed by RENUMBER_v10.tsv"])
        #expect(result.exitCode == 0)
    }

    @Test func `A wrong version and ids out of order are both reported`() throws {
        let box = try Self.renumbered()
        var flow = try box.text("FLOW.md").split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        flow.swapAt(5, 6)
        try box.write(flow.joined(separator: "\n"), to: "FLOW.md")
        var sources = try box.text("SOURCES.md").split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        sources.swapAt(3, 4)
        sources[0] = "> version: 5"
        try box.write(sources.joined(separator: "\n"), to: "SOURCES.md")
        let result = box.run(["renumber-check", "."])
        #expect(result.stdout == [
            "SOURCES.md is at version 5; RENUMBER_v4.tsv made version 4",
            "FLOW.md: the ids are not in order",
        ])
        #expect(result.exitCode == 1)
    }

    @Test func `A mapping file under a symbolic link cannot be read, by the check or by the lookup`() throws {
        let box = try Self.renumbered()
        let real = box.url.appendingPathComponent("mapping-elsewhere.tsv")
        try FileManager.default.moveItem(at: box.url.appendingPathComponent("RENUMBER_v4.tsv"), to: real)
        try FileManager.default.createSymbolicLink(at: box.url.appendingPathComponent("RENUMBER_v4.tsv"), withDestinationURL: real)
        let check = box.run(["renumber-check", "."])
        #expect(check.stderr == ["flow renumber-check: cannot read RENUMBER_v4.tsv"])
        #expect(check.exitCode == 2)
        let id = box.run(["id", ".", "K3.2"])
        #expect(id.stderr == ["flow id: cannot read RENUMBER_v4.tsv"])
        #expect(id.exitCode == 2)
    }

    @Test func `A file whose name is not the one the command writes is not a mapping file`() throws {
        let box = try Self.renumbered()
        try box.write("K3.1\tK3.1\n", to: "RENUMBER_v0099.tsv")
        try box.write("K3.1\tK3.1\n", to: "RENUMBER_v9.tsv.bak")
        let result = box.run(["renumber-check", "."])
        #expect(result.stdout == [Self.ok])
        #expect(result.exitCode == 0)
    }

    @Test func `Ids the mapping and the flow do not share are reported, and of two approvals the last is the one compared`() throws {
        let box = try Self.renumbered()
        try box.write("K3.1\tK3.1\nK3.9\tK3.2\nK3.6\tK3.8\n", to: "RENUMBER_v4.tsv")
        let unshared = box.run(["renumber-check", "."])
        #expect(unshared.stdout == [
            "FLOW.md: K3.3 is not a new id of RENUMBER_v4.tsv",
            "RENUMBER_v4.tsv names K3.8, which FLOW.md lacks",
        ])
        #expect(unshared.exitCode == 1)

        // Two entries of version 3 that each hold one file: only the last one is the approval.
        let split = try Self.renumbered()
        let entry = try split.text("APPROVALS.md")
        let flowHash = try #require(entry.split(separator: "\n").first { $0.hasPrefix("- FLOW.md: ") }).dropFirst("- FLOW.md: ".count)
        let sourcesHash = try #require(entry.split(separator: "\n").first { $0.hasPrefix("- SOURCES.md: ") }).dropFirst("- SOURCES.md: ".count)
        let other = String(repeating: "0", count: 64)
        try split.write(FlowCase.approval(version: 3, flow: String(flowHash), sources: other, at: "2026-12-01 09:00 +08:00")
            + FlowCase.approval(version: 3, flow: other, sources: String(sourcesHash), at: "2026-12-02 09:00 +08:00"), to: "APPROVALS.md")
        let result = split.run(["renumber-check", "."])
        #expect(result.stdout == ["FLOW.md, with its ids put back, is not the FLOW.md of the last approval of version 3"])
        #expect(result.exitCode == 1)
    }

    static let entryCases: [(name: String, output: [String], exit: Int32)] = [
        ("none", [ok], 0),
        ("the content set back to the earlier approval", ["FLOW.md, with its ids put back, is not the FLOW.md of the last approval of version 3"], 1),
        ("an entry whose version line is written twice", ["APPROVALS.md: the last entry that could be the approval of version 3 cannot be read"], 1),
        ("an entry of version 4 with 63 digits", [ok], 0),
        ("both entries rewritten as version 2", ["APPROVALS.md has no approval of version 3"], 1),
    ]

    // spec-example: flow-renumber / which entry of the approval record the check takes
    @Test(arguments: entryCases.map(\.name))
    func `The check takes the last entry that is of the earlier version or cannot be read`(name: String) throws {
        let row = try #require(Self.entryCases.first { $0.name == name })
        // Approved at version 3 twice, with one sentence of K3.9 changed between the two.
        let box = try FlowBox()
        let earlier = FlowCase.text(FlowCase.three).replacingOccurrences(of: "The ferry was withdrawn.", with: "The ferry was NOT withdrawn.")
        try box.lay(earlier, version: 3)
        try box.approve(version: 3, at: "2026-12-01 10:00 +08:00")
        try box.lay(FlowCase.text(FlowCase.three), version: 3)
        try box.approve(version: 3)
        try #require(box.run(["renumber", ".", "--write"]).exitCode == 0)
        let zeros = String(repeating: "0", count: 64)
        switch name {
        case "the content set back to the earlier approval":
            try box.write(try box.text("FLOW.md").replacingOccurrences(of: "The ferry was withdrawn.", with: "The ferry was NOT withdrawn."), to: "FLOW.md")
        case "an entry whose version line is written twice":
            try box.write(try box.text("APPROVALS.md") + "## approval 2026-12-04 09:00 +08:00\n\n- version: 3\n- version: 4\n- FLOW.md: \(zeros)\n- SOURCES.md: \(zeros)\n", to: "APPROVALS.md")
        case "an entry of version 4 with 63 digits":
            try box.write(try box.text("APPROVALS.md") + "## approval 2026-12-04 09:00 +08:00\n\n- version: 4\n- FLOW.md: \(zeros.dropLast())\n- SOURCES.md: \(zeros)\n", to: "APPROVALS.md")
        case "both entries rewritten as version 2":
            try box.write(try box.text("APPROVALS.md").replacingOccurrences(of: "- version: 3", with: "- version: 2"), to: "APPROVALS.md")
        default: break
        }
        let result = box.run(["renumber-check", "."])
        #expect(result.stdout == row.output)
        #expect(result.stderr.isEmpty)
        #expect(result.exitCode == row.exit)
    }

    @Test func `A mapping file of a version after that of the flow is reported by the check`() throws {
        let box = try Self.renumbered()
        try box.write("K3.1\tK3.1\nK3.2\tK3.2\nK3.3\tK3.3\n", to: "RENUMBER_v9.tsv")
        let result = box.run(["renumber-check", "."])
        #expect(result.stdout == ["SOURCES.md is at version 4; RENUMBER_v9.tsv made version 9"])
        #expect(result.exitCode == 1)
    }

    @Test func `An approval record that cannot be read comes before the lines of the mapping file`() throws {
        // The mapping file has a line that is not in its form, and APPROVALS.md is not there.
        let box = try Self.renumbered()
        try box.write("K3.1\tK3.1\nK3.9 K3.2\nK3.6\tK3.3\n", to: "RENUMBER_v4.tsv")
        try FileManager.default.removeItem(atPath: box.path("APPROVALS.md"))
        let result = box.run(["renumber-check", "."])
        #expect(result.stderr == ["flow renumber-check: cannot read APPROVALS.md"])
        #expect(result.stdout.isEmpty)
        #expect(result.exitCode == 2)
    }
}
