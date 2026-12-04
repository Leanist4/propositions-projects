import Foundation
import Testing
@testable import PropositionsKit

/// `propositions flow renumber --write`: what it writes, what it leaves, and when it writes nothing.
struct FlowRenumberWriteTests {
    /// The flow of three positions with a continuation line, no line ending after the last line.
    static let flowWithoutFinalLineEnding = [
        "# A ferry study: the flow",
        "# Section 1. Setting",
        "## K3 Why the timetable changed",
        "> point: The second ferry was withdrawn.",
        "- K3.1 | question | Why did it change?",
        "- K3.9 | claim | The ferry was withdrawn,",
        "  as K3.6 says.",
        "- K3.6 | support | The harbour record gives the date.",
    ].joined(separator: "\n")

    static let sourcesWithCarriageReturns = [
        "> version: 3", "# Section 1. Setting", "> hands on: To Section 2: the withdrawal date.",
        "- K3.1 | new", "- K3.9 | ledger: 0198f3a2; v3: reworded (2026-12-02, version 3)", "- K3.6 | manuscript: Section 2, second paragraph",
    ].map { $0 + "\r\n" }.joined()

    // spec-example: flow-renumber / the three files after writing
    @Test func `Writing changes the id fields and the version line and nothing else`() throws {
        let box = try FlowBox()
        try box.write(Self.flowWithoutFinalLineEnding, to: "FLOW.md")
        try box.write(Self.sourcesWithCarriageReturns, to: "SOURCES.md")
        try box.write("- K3.9 | claim | An older wording.\n", to: "REMOVED.md")
        try box.write("## 2026-12-02, version 3\n\n- Applied: K3.9 reworded.\n", to: "DECISIONS.md")
        try box.approve(version: 3)
        let approvals = try box.data("APPROVALS.md")
        let result = box.run(["renumber", ".", "--write"])
        #expect(result.stderr.isEmpty)
        #expect(result.exitCode == 0)
        #expect(result.stdout.last == "written: FLOW.md, SOURCES.md (version 4), RENUMBER_v4.tsv")
        #expect(result.stdout.first == "flow renumber: version 3, 3 positions, 2 would change")
        #expect(!result.stdout.contains("dry run: nothing was written"))

        // Byte for byte what was there, the id fields and the digits of the version apart.
        let expectedFlow = Self.flowWithoutFinalLineEnding
            .replacingOccurrences(of: "- K3.9 |", with: "- K3.2 |")
            .replacingOccurrences(of: "- K3.6 |", with: "- K3.3 |")
        #expect(try box.data("FLOW.md") == Data(expectedFlow.utf8))
        let expectedSources = Self.sourcesWithCarriageReturns
            .replacingOccurrences(of: "> version: 3", with: "> version: 4")
            .replacingOccurrences(of: "- K3.9 |", with: "- K3.2 |")
            .replacingOccurrences(of: "- K3.6 |", with: "- K3.3 |")
        #expect(try box.data("SOURCES.md") == Data(expectedSources.utf8))
        let flow = try box.text("FLOW.md")
        #expect(flow.contains("\n  as K3.6 says.\n"))
        #expect(!flow.hasSuffix("\n"))
        #expect(try box.text("SOURCES.md").hasPrefix("> version: 4\r\n"))
        #expect(try box.data("RENUMBER_v4.tsv") == Data("K3.1\tK3.1\nK3.9\tK3.2\nK3.6\tK3.3\n".utf8))

        // Nothing else was written, and the records were not touched.
        #expect(try box.names() == ["APPROVALS.md", "DECISIONS.md", "FLOW.md", "REMOVED.md", "RENUMBER_v4.tsv", "SOURCES.md"])
        #expect(try box.data("APPROVALS.md") == approvals)
        #expect(try box.text("REMOVED.md") == "- K3.9 | claim | An older wording.\n")
        #expect(try box.text("DECISIONS.md") == "## 2026-12-02, version 3\n\n- Applied: K3.9 reworded.\n")
    }

    @Test func `A version of several digits and a file mode are kept`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: 99)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: box.url.appendingPathComponent("FLOW.md").path)
        try box.approve(version: 99)
        let result = box.run(["renumber", ".", "--write"])
        #expect(result.exitCode == 0)
        #expect(try box.text("SOURCES.md").hasPrefix("> version: 100\n"))
        #expect(try box.names().contains("RENUMBER_v100.tsv"))
        let mode = try FileManager.default.attributesOfItem(atPath: box.url.appendingPathComponent("FLOW.md").path)[.posixPermissions] as? NSNumber
        #expect(mode?.intValue == 0o600)
    }

    @Test func `A version that has no next version is not renumbered`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: Int.max)
        try box.approve(version: Int.max)
        let before = try box.snapshot()
        let result = box.run(["renumber", ".", "--write"])
        #expect(result.stderr == ["flow renumber: not written: the version \(Int.max) has no next version"])
        #expect(result.exitCode == 2)
        #expect(try box.snapshot() == before)
    }

    static let nothingWrittenCases = ["approved and out of order", "approved and in order", "not approved", "the mapping file is there", "the directory cannot be written to"]

    // spec-example: flow-renumber / when --write writes nothing
    @Test(arguments: nothingWrittenCases)
    func `Writing is refused, or has nothing to do, without changing a file`(name: String) throws {
        let box = try FlowBox()
        let inOrder = FlowCase.head + ["- K3.1 | question | Why did it change?", "- K3.2 | claim | The ferry was withdrawn."]
        try box.lay(FlowCase.text(name == "approved and in order" ? inOrder : FlowCase.three), version: 3)
        if name != "not approved" { try box.approve(version: 3) }
        if name == "the mapping file is there" { try box.write("left by an earlier run\n", to: "RENUMBER_v4.tsv") }
        if name == "the directory cannot be written to" {
            try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: box.url.path)
        }
        let before = try box.snapshot()
        let result = box.run(["renumber", ".", "--write"])
        switch name {
        case "approved and out of order":
            #expect(result.stderr.isEmpty)
            #expect(result.exitCode == 0)
            var after = try box.snapshot()
            #expect(after.removeValue(forKey: "RENUMBER_v4.tsv") != nil)
            #expect(after.keys.sorted() == before.keys.sorted())
            #expect(after["FLOW.md"] != before["FLOW.md"])
            #expect(after["SOURCES.md"] != before["SOURCES.md"])
            #expect(after["APPROVALS.md"] == before["APPROVALS.md"])
        case "approved and in order":
            #expect(result.stderr.isEmpty)
            #expect(result.exitCode == 0)
            #expect(try box.snapshot() == before)
        case "not approved":
            #expect(result.stderr == ["flow renumber: not written: the flow does not stand as approved"])
            #expect(result.exitCode == 2)
            #expect(try box.snapshot() == before)
        case "the mapping file is there":
            #expect(result.stderr == ["flow renumber: not written: RENUMBER_v4.tsv is already there"])
            #expect(result.exitCode == 2)
            #expect(result.stdout.last == "approval: version 3 as approved on 2026-12-02 15:40 +08:00")
            #expect(try box.snapshot() == before)
        default:
            #expect(result.stderr.count == 1)
            #expect(result.stderr.first?.hasPrefix("flow renumber: not written: ") == true)
            #expect(result.exitCode == 2)
            #expect(try box.snapshot() == before)
        }
    }

    @Test func `What was replaced is put back when a later file cannot be written`() throws {
        // FLOW.md, the last file to be replaced, cannot be: the system refuses to replace a file
        // that is marked immutable. The mapping file and SOURCES.md were written before it.
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: 3)
        try box.approve(version: 3)
        let before = try box.snapshot()
        try FileManager.default.setAttributes([.immutable: true], ofItemAtPath: box.url.appendingPathComponent("FLOW.md").path)
        let result = box.run(["renumber", ".", "--write"])
        #expect(result.exitCode == 2)
        #expect(result.stderr.count == 1)
        #expect(result.stderr.first?.hasPrefix("flow renumber: not written: ") == true)
        #expect(result.stderr.first?.contains("put back") == true)
        #expect(try box.snapshot() == before)
    }
}
