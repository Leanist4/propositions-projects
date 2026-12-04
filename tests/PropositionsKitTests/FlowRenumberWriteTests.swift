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

    static let nothingWrittenCases = [
        "approved and out of order", "approved and in order", "not approved", "the mapping file is there",
        "a later mapping file is there", "no next version", "FLOW.md is read-only", "SOURCES.md is read-only",
        "the directory cannot be written to",
    ]

    // spec-example: flow-renumber / when --write writes nothing
    @Test(arguments: nothingWrittenCases)
    func `Writing is refused, or has nothing to do, without changing a file`(name: String) throws {
        let box = try FlowBox()
        let inOrder = FlowCase.head + ["- K3.1 | question | Why did it change?", "- K3.2 | claim | The ferry was withdrawn."]
        let version = name == "no next version" ? 999_999_999_999_999_999 : 3
        try box.lay(FlowCase.text(name == "approved and in order" ? inOrder : FlowCase.three), version: version)
        if name != "not approved" { try box.approve(version: version) }
        switch name {
        case "the mapping file is there": try box.write("left by an earlier run\n", to: "RENUMBER_v4.tsv")
        case "a later mapping file is there": try box.write("left by an earlier run\n", to: "RENUMBER_v9.tsv")
        case "FLOW.md is read-only": try box.setMode(0o444, of: "FLOW.md")
        case "SOURCES.md is read-only": try box.setMode(0o444, of: "SOURCES.md")
        case "the directory cannot be written to":
            // A process that the permission bits do not bind writes to the directory all the same.
            guard geteuid() != 0 else { return }
            try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: box.url.path)
        default: break
        }
        let before = try box.snapshot()
        let result = box.run(["renumber", ".", "--write"])
        let refusal: String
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
            return
        case "approved and in order":
            #expect(result.stderr.isEmpty)
            #expect(result.exitCode == 0)
            #expect(try box.snapshot() == before)
            return
        case "not approved": refusal = "the flow does not stand as approved"
        case "the mapping file is there": refusal = "RENUMBER_v4.tsv is already there"
        case "a later mapping file is there": refusal = "RENUMBER_v9.tsv is already there"
        case "no next version": refusal = "the version 999999999999999999 has no next version"
        case "FLOW.md is read-only": refusal = "FLOW.md is read-only"
        case "SOURCES.md is read-only": refusal = "SOURCES.md is read-only"
        default: refusal = "the directory cannot be written to"
        }
        #expect(result.stderr == ["flow renumber: not written: \(refusal)"])
        #expect(result.exitCode == 2)
        // The report is printed without its last line.
        #expect(result.stdout.last?.hasPrefix("approval: ") == true)
        #expect(try box.snapshot() == before)
        #expect(try box.mode("FLOW.md") == (name == "FLOW.md is read-only" ? 0o444 : 0o644))
    }

    @Test func `What was replaced is put back when a later file cannot be written`() throws {
        // FLOW.md, the last file to be replaced, cannot be: the system refuses to replace a file
        // that is marked immutable. The mapping file and SOURCES.md were put in place before it.
        let box = try FlowBox.approvedThree()
        let before = try box.snapshot()
        let inode = try box.inode("SOURCES.md")
        try FileManager.default.setAttributes([.immutable: true], ofItemAtPath: box.path("FLOW.md"))
        let result = box.run(["renumber", ".", "--write"])
        #expect(result.stderr == ["flow renumber: not written: FLOW.md cannot be written; SOURCES.md was put back"])
        #expect(result.exitCode == 2)
        #expect(try box.snapshot() == before)
        #expect(try box.inode("SOURCES.md") == inode)
    }
}
