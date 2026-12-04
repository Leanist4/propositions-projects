import Foundation
import Testing
@testable import PropositionsKit

/// Entries of `APPROVALS.md` that cannot be read: they approve nothing, and no earlier entry is
/// used in their place.
struct FlowApprovalTests {
    static let unreadable = "approval: none (the last entry of APPROVALS.md cannot be read)"
    static let rows = [
        "the version line twice", "a second line for FLOW.md", "a heading that is not UTF-8",
        "a version with a leading zero", "63 digits for SOURCES.md",
    ]

    /// The last entry of the row: an entry that would record the two files but for what the row says.
    static func entry(_ name: String, flow: String, sources: String) -> Data {
        let other = String(repeating: "0", count: 64)
        var heading = Data("## approval 2026-12-03 09:00 +08:00".utf8)
        var fields = ["- version: 3", "- FLOW.md: \(flow)", "- SOURCES.md: \(sources)"]
        switch name {
        case "the version line twice": fields.insert("- version: 3", at: 1)
        case "a second line for FLOW.md": fields.insert("- FLOW.md: \(other)", at: 2)
        case "a heading that is not UTF-8": heading.append(contentsOf: [0x20, 0xFF])
        case "a version with a leading zero": fields[0] = "- version: 03"
        default: fields[2] = "- SOURCES.md: \(sources.dropLast())"
        }
        var data = heading
        data.append(Data(("\n\n" + fields.joined(separator: "\n") + "\n- Author's statement:\n  > I approve this flow.\n").utf8))
        return data
    }

    // spec-example: flow-renumber / a last entry that cannot be read
    @Test(arguments: rows)
    func `A last entry that cannot be read approves nothing, and the entry before it is not used`(name: String) throws {
        let box = try FlowBox.approvedThree()
        // The entry before the last one records the two files as they are.
        #expect(box.run(["renumber", "."]).stdout.contains("approval: version 3 as approved on 2026-12-02 15:40 +08:00"))
        var approvals = try box.data("APPROVALS.md")
        approvals.append(Self.entry(name, flow: try box.sha("FLOW.md"), sources: try box.sha("SOURCES.md")))
        try box.write(approvals, to: "APPROVALS.md")

        let dry = box.run(["renumber", "."])
        #expect(dry.stdout.filter { $0.hasPrefix("approval: ") } == [Self.unreadable])
        #expect(dry.exitCode == 1)
        let before = try box.snapshot()
        let write = box.run(["renumber", ".", "--write"])
        #expect(write.stderr == ["flow renumber: not written: the flow does not stand as approved"])
        #expect(write.exitCode == 2)
        #expect(try box.snapshot() == before)
    }

    // spec-example: flow-renumber / an approval record whose lines end with a carriage return
    @Test func `An entry is read by its bytes: a carriage return ends a line, and letters of either case are digits`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: 3)
        let entry = FlowCase.approval(version: 3, flow: try box.sha("FLOW.md").uppercased(), sources: try box.sha("SOURCES.md"), at: "2026-12-02 15:40 +08:00")
        try box.write(entry.replacingOccurrences(of: "\n", with: "\r\n"), to: "APPROVALS.md")
        // The carriage return that ends the heading is not part of the time.
        #expect(box.run(["renumber", "."]).stdout.filter { $0.hasPrefix("approval: ") } == ["approval: version 3 as approved on 2026-12-02 15:40 +08:00"])
    }

    @Test func `A value followed by anything is not a value`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: 3)
        let entry = FlowCase.approval(version: 3, flow: try box.sha("FLOW.md") + " ", sources: try box.sha("SOURCES.md"), at: "2026-12-02 15:40 +08:00")
        try box.write(entry, to: "APPROVALS.md")
        #expect(box.run(["renumber", "."]).stdout.contains(Self.unreadable))
    }

    // spec-example: flow-renumber / the time of an entry is printed as it is written
    @Test func `The time of an entry is printed as it is written, a tab at its end included`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: 3)
        try box.write(FlowCase.approval(version: 3, flow: try box.sha("FLOW.md"), sources: try box.sha("SOURCES.md"), at: "2026-12-02 15:40 +08:00\t"), to: "APPROVALS.md")
        let result = box.run(["renumber", "."])
        #expect(result.stdout.filter { $0.hasPrefix("approval: ") } == ["approval: version 3 as approved on 2026-12-02 15:40 +08:00\\u{9}"])
    }
}
