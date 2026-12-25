import Foundation
import Testing
@testable import PropositionsKit

/// `propositions flow renumber` without `--write`: the new ids, the report, the ids named outside
/// an id field and the approval line.
struct FlowRenumberTests {
    /// The new id of each of the seven positions, in the order of the file.
    static let sevenNewIDs = [
        ("K3.1", "K3.1"), ("K3.9", "K3.2"), ("K3.6", "K3.3"), ("K2.4", "K3.4"),
        ("K3.12", "K3.5"), ("K3.2", "K4.1"), ("K4.03", "K4.2"),
    ]

    // spec-example: flow-renumber / new ids of a flow whose positions were moved and removed
    @Test func `A position takes the prefix of its idea and the next number of that prefix`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.seven), version: 3)
        try box.approve(version: 3)
        let result = box.run(["renumber", ".", "--write"])
        #expect(result.exitCode == 0)
        let mapping = try box.text("RENUMBER_v4.tsv")
        #expect(mapping == Self.sevenNewIDs.map { "\($0.0)\t\($0.1)\n" }.joined())
        // The idea lines are as they were.
        let flow = try box.text("FLOW.md").split(separator: "\n").map(String.init)
        #expect(flow.filter { $0.hasPrefix("## ") } == FlowCase.seven.filter { $0.hasPrefix("## ") })
        #expect(flow.filter { $0.hasPrefix("- ") }.map { String($0.dropFirst(2).prefix { $0 != " " }) } == Self.sevenNewIDs.map(\.1))
    }

    @Test func `Ideas that share a prefix are numbered as one run`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text([
            "# A ferry study: the flow",
            "## K3 Why",
            "> point: P.",
            "- K3.4 | claim | One.",
            "- K3.5 | claim | Two.",
            "- K3.6 | claim | Three.",
            "## K3b The exception",
            "> point: Q.",
            "- K3.7 | claim | Four.",
            "- K3.8 | claim | Five.",
        ]), version: 1)
        let result = box.run(["renumber", ".", "--all"])
        #expect(result.stdout == [
            "flow renumber: version 1, 5 positions, 5 would change",
            "renamed, in order already: 5",
            "  K3.4 -> K3.1",
            "  K3.5 -> K3.2",
            "  K3.6 -> K3.3",
            "  K3.7 -> K3.4",
            "  K3.8 -> K3.5",
            "approval: none (no APPROVALS.md)",
            "dry run: nothing was written",
        ])
        #expect(result.exitCode == 1)
    }

    // spec-example: flow-renumber / the report of a flow at version 3 with seven positions
    @Test func `A dry run lists the positions that are out of order and writes nothing`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.seven), version: 3)
        let before = try box.snapshot()
        let result = box.run(["renumber", "."])
        #expect(result.stdout == [
            "flow renumber: version 3, 7 positions, 6 would change",
            "K3 Why the timetable changed",
            "  K3.6 -> K3.3  steps back after K3.9",
            "  K2.4 -> K3.4  created under K2",
            "K4 What replaced it",
            "  K3.2 -> K4.1  created under K3",
            "renamed, in order already: 3",
            "approval: none (no APPROVALS.md)",
            "dry run: nothing was written",
        ])
        #expect(result.stderr.isEmpty)
        #expect(result.exitCode == 1)
        #expect(try box.snapshot() == before)

        let all = box.run(["renumber", ".", "--all"])
        #expect(all.stdout == [
            "flow renumber: version 3, 7 positions, 6 would change",
            "K3 Why the timetable changed",
            "  K3.6 -> K3.3  steps back after K3.9",
            "  K2.4 -> K3.4  created under K2",
            "K4 What replaced it",
            "  K3.2 -> K4.1  created under K3",
            "renamed, in order already: 3",
            "  K3.9 -> K3.2",
            "  K3.12 -> K3.5",
            "  K4.03 -> K4.2",
            "approval: none (no APPROVALS.md)",
            "dry run: nothing was written",
        ])
        #expect(all.exitCode == 1)
        #expect(try box.snapshot() == before)
    }

    @Test func `A flow whose ids follow the order prints one line and exits with 0`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.head + [
            "- K3.1 | question | Why did it change?",
            "- K3.2 | claim | The ferry was withdrawn.",
        ]), version: 4)
        try box.approve(version: 4)
        let before = try box.snapshot()
        for arguments in [["renumber", "."], ["renumber", ".", "--write"], ["renumber", ".", "--all"]] {
            let result = box.run(arguments)
            #expect(result.stdout == ["flow renumber: version 4, 2 positions, every id is in order"])
            #expect(result.stderr.isEmpty)
            #expect(result.exitCode == 0)
        }
        #expect(try box.snapshot() == before)
    }

    @Test func `A flow whose ids are in order is reported without reading the approval record`() throws {
        // APPROVALS.md is a directory here: a command that read it would stop with exit code 2.
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.head + ["- K3.1 | question | Why did it change?", "- K3.2 | claim | The ferry was withdrawn."]), version: 3)
        try FileManager.default.createDirectory(atPath: box.path("APPROVALS.md"), withIntermediateDirectories: false)
        for arguments in [["renumber", "."], ["renumber", ".", "--write"]] {
            let result = box.run(arguments)
            #expect(result.stdout == ["flow renumber: version 3, 2 positions, every id is in order"])
            #expect(result.stderr.isEmpty)
            #expect(result.exitCode == 0)
        }
    }

    // spec-example: flow-renumber / a position that steps back and keeps its id
    @Test func `A position that steps back is listed even when its number stays`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.head + [
            "- K3.5 | question | Why did it change?",
            "- K3.2 | claim | The ferry was withdrawn.",
        ]), version: 1)
        let result = box.run(["renumber", "."])
        #expect(result.stdout == [
            "flow renumber: version 1, 2 positions, 1 would change",
            "K3 Why the timetable changed",
            "  K3.2 -> K3.2  steps back after K3.5",
            "renamed, in order already: 1",
            "approval: none (no APPROVALS.md)",
            "dry run: nothing was written",
        ])
        #expect(result.exitCode == 1)
    }

    /// Line 15 of the flow of seven positions, replaced, and the line the report then holds.
    static let mentionCases: [(name: String, line: String, printed: String?)] = [
        ("an id that would change", "- K4.03 | support | As K3.6 says, the ferry was withdrawn.",
         "  FLOW.md:15 names K3.6, which becomes K3.3"),
        ("a number and a prefix apart", "- K4.03 | support | The fare was 3.6 crowns in K3.", nil),
        ("an id inside a longer word", "- K4.03 | support | See K3.61 and XK3.6.", nil),
        ("an id no position has now", "- K4.03 | support | See K3.5.",
         "  FLOW.md:15 names K3.5, which no position has now and K3.12 would take"),
        ("an id between Chinese characters", "- K4.03 | support | 如K3.6所述，渡輪停駛。",
         "  FLOW.md:15 names K3.6, which becomes K3.3"),
        ("an id that stays", "- K4.03 | support | See K3.1.", nil),
    ]

    // spec-example: flow-renumber / where an id is and is not found outside an id field
    @Test(arguments: mentionCases.map(\.name))
    func `An id named outside an id field is reported with its file and line`(name: String) throws {
        let row = try #require(Self.mentionCases.first { $0.name == name })
        var lines = FlowCase.seven
        lines[14] = row.line
        let box = try FlowBox()
        try box.lay(FlowCase.text(lines), version: 3)
        let result = box.run(["renumber", "."])
        let named = result.stdout.filter { $0.contains(" names ") }
        if let printed = row.printed {
            #expect(named == [printed])
            #expect(result.stdout.contains("named outside an id field: 1"))
            let header = try #require(result.stdout.firstIndex(of: "named outside an id field: 1"))
            #expect(result.stdout[header + 1] == printed)
            #expect(result.stdout[header - 1] == "renamed, in order already: 3")
        } else {
            // The input was read and reported on: a refused one would print no line either.
            #expect(result.exitCode == 1)
            #expect(result.stderr.isEmpty)
            #expect(result.stdout.first?.hasSuffix(" would change") == true)
            #expect(named.isEmpty)
            #expect(!result.stdout.contains { $0.hasPrefix("named outside an id field") })
        }
    }

    // spec-example: flow-renumber / an id named twice in one line
    @Test func `Ids named in SOURCES.md and in a continuation line are reported, once for each line`() throws {
        var lines = FlowCase.three
        lines.insert("  as K3.6 says, and K3.6 again, before K3.9.", at: 6)
        let flow = FlowCase.text(lines)
        let box = try FlowBox()
        try box.write(flow, to: "FLOW.md")
        try box.write(FlowCase.text([
            "> version: 3", "# Section 1. Setting", "> note: K3.9 was moved here.",
            "- K3.1 | new", "- K3.9 | manuscript: Section 2; v2: split from K3.6 (2026-11-30, version 2)", "- K3.6 | new",
        ]), to: "SOURCES.md")
        let result = box.run(["renumber", "."])
        #expect(result.stdout.filter { $0.contains(" names ") || $0.hasPrefix("named") } == [
            "named outside an id field: 4",
            "  FLOW.md:7 names K3.6, which becomes K3.3",
            "  FLOW.md:7 names K3.9, which becomes K3.2",
            "  SOURCES.md:3 names K3.9, which becomes K3.2",
            "  SOURCES.md:5 names K3.6, which becomes K3.3",
        ])
    }

    /// How `APPROVALS.md` is left, and the approval line of the report. The flow is at version 3.
    static let approvalCases: [(name: String, line: String)] = [
        ("approved", "approval: version 3 as approved on 2026-12-02 15:40 +08:00"),
        ("no file", "approval: none (no APPROVALS.md)"),
        ("no entry", "approval: none (APPROVALS.md has no entry)"),
        ("an earlier version", "approval: none (the last approval, 2026-12-02 15:40 +08:00, is of version 2)"),
        ("another FLOW.md", "approval: none (FLOW.md is not as approved on 2026-12-02 15:40 +08:00)"),
        ("another SOURCES.md", "approval: none (SOURCES.md is not as approved on 2026-12-02 15:40 +08:00)"),
        ("both files others", "approval: none (FLOW.md and SOURCES.md are not as approved on 2026-12-02 15:40 +08:00)"),
        ("no line for SOURCES.md", "approval: none (the last entry of APPROVALS.md cannot be read)"),
    ]

    // spec-example: flow-renumber / the approval line of the report
    @Test(arguments: approvalCases.map(\.name))
    func `The approved state is read from the last entry of the approval record`(name: String) throws {
        let row = try #require(Self.approvalCases.first { $0.name == name })
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: 3)
        let flowHash = try box.sha("FLOW.md"), sourcesHash = try box.sha("SOURCES.md")
        let other = String(repeating: "0", count: 64)
        let time = "2026-12-02 15:40 +08:00"
        switch name {
        case "approved":
            // An earlier entry of another version does not count: the last entry does.
            try box.write(FlowCase.approval(version: 2, flow: other, sources: other, at: "2026-11-30 10:15 +08:00")
                + FlowCase.approval(version: 3, flow: flowHash, sources: sourcesHash, at: time), to: "APPROVALS.md")
        case "no file": break
        case "no entry": try box.write("# Approvals\n", to: "APPROVALS.md")
        case "an earlier version":
            try box.write(FlowCase.approval(version: 2, flow: flowHash, sources: sourcesHash, at: time), to: "APPROVALS.md")
        case "another FLOW.md":
            try box.write(FlowCase.approval(version: 3, flow: other, sources: sourcesHash, at: time), to: "APPROVALS.md")
        case "another SOURCES.md":
            try box.write(FlowCase.approval(version: 3, flow: flowHash, sources: other, at: time), to: "APPROVALS.md")
        case "both files others":
            try box.write(FlowCase.approval(version: 3, flow: other, sources: other, at: time), to: "APPROVALS.md")
        default:
            try box.write("## approval \(time)\n\n- version: 3\n- FLOW.md: \(flowHash)\n- Author's statement:\n  > I approve this flow.\n", to: "APPROVALS.md")
        }
        let result = box.run(["renumber", "."])
        #expect(result.stdout.filter { $0.hasPrefix("approval: ") } == [row.line])
        #expect(result.exitCode == 1)
        // Unless the flow stands as approved, --write is refused and nothing changes.
        let before = try box.snapshot()
        let write = box.run(["renumber", ".", "--write"])
        if name == "approved" {
            #expect(write.exitCode == 0)
        } else {
            #expect(write.stderr == ["flow renumber: not written: the flow does not stand as approved"])
            #expect(write.exitCode == 2)
            #expect(write.stdout.first == "flow renumber: version 3, 3 positions, 2 would change")
            #expect(write.stdout.last == row.line)
            #expect(try box.snapshot() == before)
        }
    }
}
