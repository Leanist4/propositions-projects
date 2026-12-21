import Foundation
import Testing

/// What the per-proposition walk of `prop-proofread` reads (specification proposition-walk).
struct PropositionWalkTests {
    static func step3() throws -> String {
        try LedgerSkill.section(try LedgerSkill.text("prop-proofread"), from: "### Step 3: Per-prop walk", to: "\n### ")
    }

    /// The names that start the list items (`- E1 — …`) of a passage.
    static func items(_ passage: String, _ pattern: Regex<(Substring, Substring)>) -> [String] {
        passage.matches(of: pattern).map { String($0.1) }
    }

    // spec-example: proposition-walk / layers and the pass that reads them
    @Test func `The empirical walk lists every layer of its table once, in the pass that reads it`() throws {
        let text = try LedgerSkill.text("prop-proofread")
        let table = try LedgerSkill.section(text, from: "\n## Mode B — empirical claims (E1-E10)", to: "\n### ")
        let defined = Self.items(table, #/\n\| \*\*(E\d+)\*\* \|/#)
        #expect(defined == (1...10).map { "E\($0)" })

        let modeB = try LedgerSkill.section(try Self.step3(), from: "**Mode B.**", to: "\nA Mode B walk reads none")
        let second = try #require(modeB.range(of: "**Second pass, across props.**"))
        let layer = #/\n- (E\d+|location) — /#
        #expect(Self.items(String(modeB[..<second.lowerBound]), layer) == ["E1", "E2", "E3", "E4", "E5", "E7", "E9", "location"])
        #expect(Self.items(String(modeB[second.lowerBound...]), layer) == ["E6", "E8", "E10"])
        #expect(LedgerSkill.flat(String(modeB[second.lowerBound...])).components(separatedBy: "A finding goes to").count == 4,
                "each layer of the second pass says which proposition a finding goes to")
        let flat = LedgerSkill.flat(try Self.step3())
        #expect(flat.contains("no line is marked before the second is done"))
        #expect(flat.contains("in Mode B, CLEAN on E1 to E10 and location"))
        #expect(flat.contains("needs L1, L2, L3 and L5 as well"))
    }

    // spec-example: proposition-walk / the classes with a test
    @Test func `L5 has one test for each evidence class of the schema`() throws {
        let schema = try String(contentsOf: repositoryRoot.appending(path: "docs/SCHEMA.md"), encoding: .utf8)
        let taxonomy = try LedgerSkill.section(schema, from: "\n### `evidence_class` taxonomy", to: "\nThe five `empirical` values")
        let classes = Self.items(taxonomy, #/\n\| `([a-z_]+)`/#)
        #expect(classes.count == 10)
        let modeA = try LedgerSkill.section(try Self.step3(), from: "- L5 — ", to: "\n- location")
        #expect(Self.items(modeA, #/\n  - `([a-z_]+)`: /#) == classes)
    }
}
