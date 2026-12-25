import Foundation
import Testing
@testable import PropositionsKit

/// The order of a flow, the tables beside it and the notes of an appendix (#144, #148, #149).
struct FlowOrderTests {
    static func format(_ from: String, to: String) throws -> String {
        try LedgerSkill.section(try SecondReading.formatText(), from: from, to: to)
    }

    // spec-example: flow-file / whether an order has a property
    // spec-example: flow-file / the operations that leave the argument as it is
    @Test func `The format document gives six properties and three operations`() throws {
        let part = try Self.format("## The order of a flow", to: "\n## ")
        let numbered = part.split(separator: "\n").filter { $0.firstMatch(of: /^[0-9]\. \*\*/) != nil }
        #expect(numbered.count == 6, "\(numbered)")
        let tables = FlowPlugin.tables(part)
        let properties = try SecondReading.specExample("flow-file", "whether an order has a property")
        let firstTable = try #require(tables.first), lastTable = try #require(tables.last)
        #expect(Array(firstTable.dropFirst()) == properties)
        #expect(Set(properties.map { $0[1] }) == ["1", "2", "3", "5", "6"])
        let operations = try SecondReading.specExample("flow-file", "the operations that leave the argument as it is")
        #expect(operations.count == 3 && Array(lastTable.dropFirst()) == operations)
        #expect(FlowPlugin.missing(["This is a kind of road map", "is not a return", "it is made only on the author's word for that move"], in: part).isEmpty)
    }

    // spec-example: flow-file / what the check of the contributions lists
    @Test func `Two tables stand beside the flow and are no part of it`() throws {
        let part = try Self.format("## The tables beside the flow", to: "\n## ")
        #expect(FlowPlugin.missing([
            "neither is above the flow or made from it", "A reader of the flow is given neither, they are not covered by an approval",
            "`proved here`, `computed here`, `shown by the data here`, `published elsewhere`", "`from another manuscript`",
            "The state is `exists`, `to be made` or `to be redrawn`",
            "Publication Manual of the American Psychological Association", "is named here and not quoted",
        ], in: part).isEmpty)
        let rows = try SecondReading.specExample("flow-file", "what the check of the contributions lists")
        #expect(rows.count == 6 && rows.last?.last == "nothing", "\(rows)")
        // The files that stop flow-draft are the files of a flow, and the two tables are not among them.
        let stop = try LedgerSkill.section(try SecondReading.skill("flow-draft"), from: "### 2. Settle the base text", to: "\n### ")
        #expect(!stop.contains("CONTRIBUTIONS.md") && !stop.contains("DISPLAYS.md"))
    }

    // spec-example: flow-file / notes of an appendix
    @Test func `The notes of an appendix are lines of the sources file as it is`() throws {
        let rows = try SecondReading.specExample("flow-file", "notes of an appendix")
        #expect(rows.map { String($0.last?.prefix(3) ?? "") } == ["yes", "yes", "no:"])
        let sources = try Self.format("## The sources file, SOURCES.md", to: "\n## ")
        #expect(FlowPlugin.missing(["every appendix has at least one such note", "An appendix without one is not a format problem",
                                    "displays which figure or table serves the section"], in: sources).isEmpty)
        let box = try FlowBox()
        try box.write(FlowCase.text(["# Study: the flow", "", "# Section 1. Setting", "## K3 The crossings", "> point: One ferry runs two crossings.",
                                     "- K3.1 | claim | One ferry runs two crossings.", "", "# Appendix B. Proofs", "## B1 The most crossings",
                                     "> point: Two crossings are the most.", "- B1.1 | claim | Two crossings are the most."]), to: "FLOW.md")
        try box.write(FlowCase.text(["> version: 1", "", "# Section 1. Setting", "- K3.1 | new", "", "# Appendix B. Proofs",
                                     "> note: takes over: K3: the proof that two crossings a day are the most one ferry can run", "- B1.1 | new"]), to: "SOURCES.md")
        let check = box.run(["check", "."])
        #expect(check.stdout.allSatisfy { !$0.hasPrefix("SOURCES.md") && !$0.hasPrefix("FLOW.md") }, "\(check.stdout)")
    }

    // spec-example: flow-skills / the order and the kind of finding
    @Test func `The reader reports the order with the kinds it has`() throws {
        let rows = try SecondReading.specExample("flow-skills", "the order and the kind of finding")
        #expect(rows.map { $0.last ?? "" } == ["`GAP`", "`ORDER`", "`ORDER`", "`RETURN`", "none", "none", "`FORWARD`"])
        let reader = try FlowPlugin.read(repositoryRoot.appendingPathComponent("plugins/propositions/agents/flow-reader.md"))
        func line(_ kind: String) -> String { FlowPlugin.lines(reader).first { $0.hasPrefix("- `\(kind)`:") } ?? "" }
        #expect(FlowPlugin.missing(["the cases are not named before the first one is treated", "a case that was named is not treated",
                                    "a named case that the range does not treat is no finding", "list it among the questions still open at the end"], in: line("GAP")).isEmpty)
        #expect(FlowPlugin.missing(["another order than the one they were named in", "a simple case treated before the general case"], in: line("ORDER")).isEmpty)
        #expect(FlowPlugin.missing(["A discussion section that recalls a result", "is not a return"], in: line("RETURN")).isEmpty)
        #expect(FlowPlugin.missing(["announces a worked example or a full analysis of data that comes later", "is not a finding"], in: line("FORWARD")).isEmpty)
    }

    @Test func `The skills arrange by the operations and check the tables`() throws {
        #expect(FlowPlugin.missing(["Move an idea of the base text only by one of the three operations", "Write either file only when the author asks for it"],
                                   in: try SecondReading.skill("flow-draft")).isEmpty)
        #expect(FlowPlugin.missing(["make it only when the author's words name that move", "The author's request to correct a finding that asks for a move names that move",
                                    "write the table only after the author agrees to what was shown", "a table is no part of the flow"],
                                   in: try SecondReading.skill("flow-revise")).isEmpty)
        #expect(FlowPlugin.missing(["Tables beside the flow: <what does not agree with the flow, or none, or no table>"], in: try SecondReading.skill("flow-status")).isEmpty)
    }

    /// The analogy with Schenker's analysis is an explanation in the README and changes no format.
    @Test func `The analogy stands in the README and in no other text of the plugin`() throws {
        let readme = try FlowPlugin.read(FlowPlugin.root.appendingPathComponent("README.md"))
        #expect(FlowPlugin.missing(["In Schenker's analysis of tonal music", "It adds nothing to the format either"], in: readme).isEmpty)
        for file in FlowPlugin.files(FlowPlugin.root) where file.hasSuffix(".md") && file != "README.md" {
            let text = try FlowPlugin.read(FlowPlugin.root.appendingPathComponent(file))
            #expect(!text.contains("Schenker"), "\(file)")
        }
    }
}
