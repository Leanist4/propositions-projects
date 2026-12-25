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
        let destinations = ["E6": "A finding goes to the prop that says more than the Results do.",
                            "E8": "A finding goes to every prop that uses the variable in one of the roles that do not fit together.",
                            "E10": "A finding goes to every prop that treats the two as separable."]
        for item in LedgerSkill.flat(String(modeB[second.lowerBound...])).components(separatedBy: " - ").dropFirst() {
            let name = String(item.prefix { $0 != " " })
            #expect(item.contains(try #require(destinations[name])), "\(name) does not say where its finding goes")
        }
        let flat = LedgerSkill.flat(try Self.step3())
        #expect(flat.contains("no line is marked before the second is done"))
        #expect(flat.contains("in Mode B, CLEAN on E1 to E10 and location"))
        #expect(flat.contains("needs L1, L2, L3 and L5 as well"))
        #expect(flat.contains("`.proofread/ledger/<file>.md`") && flat.contains("without L4"))
    }

    // spec-example: proposition-walk / tables of two exposures and whether they are separable
    @Test func `E10 names the tables in which two exposures are not separable, on the sample of the model`() throws {
        let flat = LedgerSkill.flat(try Self.step3())
        #expect(flat.contains("on the sample the model used. The two are not separable when nobody has the first without the second, or the second without the first"))
        #expect(flat.contains("or when everybody has exactly one of the two (each is what the other is not)"))
        #expect(flat.contains("Two groups that exclude each other, with others in neither, are separable."))
        #expect(flat.contains("compare the rank of the model matrix with its number of columns"))
    }

    // spec-example: proposition-walk / a line that says whether E6 compared
    @Test func `A line says whether E6 compared, and a command is read before it is run`() throws {
        let flat = LedgerSkill.flat(try Self.step3())
        #expect(flat.contains("`[E6: compared]`, or `[E6: not restated]` when the walk found no other place that makes the claim"))
        #expect(flat.contains("Read the command, and the project files it loads, before running it."))
        #expect(flat.contains("or when you cannot tell, ask the user first"))
        #expect(flat.contains("leave the line `[ ]` and write the reason"))
    }

    // spec-example: proposition-walk / claims that are made once
    @Test func `E6 compares each proposition with its own test, also a claim made once`() throws {
        let modeB = try LedgerSkill.section(try Self.step3(), from: "**Mode B.**", to: "\nA Mode B walk reads none")
        let item = LedgerSkill.flat(try LedgerSkill.section(modeB, from: "\n- E6 — ", to: "\n- E8"))
        #expect(item.contains("also when no other place makes the claim: it says no more than the test it rests on returned."))
        #expect(item.contains("states as established an effect whose `p` is above the level the paper sets"))
        #expect(item.contains("reads such a result as showing that there is no effect"))
        #expect(item.contains("A prop that rests on no test claims nothing that only a test could show. A finding goes to that prop."))
        #expect(item.contains("the first comparison is made for every prop"))
    }

    // spec-example: proposition-walk / a line break in the text
    @Test func `A checklist line holds the text with its white space joined before it is cut`() throws {
        let step1 = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-proofread"), from: "### Step 1:", to: "\n### "))
        #expect(step1.contains("each run of white space in it, line breaks included, becomes one space"))
        #expect(step1.contains("Only then count the 80 characters"))
        #expect(step1.contains("`proofread-to-verification.py` reads the text in the same way"))
    }

    // spec-example: proposition-walk / a finding beside a layer that could not be checked
    @Test func `A finding is marked also when another layer could not be checked`() throws {
        let modeB = LedgerSkill.flat(try LedgerSkill.section(try Self.step3(), from: "**Mode B.**", to: "**First pass, prop by prop.**"))
        let open = try #require(modeB.range(of: "leave the line `[ ]` and write the reason"))
        #expect(modeB[open.upperBound...].contains("When another layer of the same prop has a finding, mark the line `[~]` instead and write both"))
    }

    // spec-example: proposition-walk / the second checklist is not converted
    @Test func `The second checklist is named with the output, taken by prop-fix and not converted`() throws {
        let second = "`.proofread/ledger/<file>.md`"
        let output = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-proofread"),
                                                              from: "1. **The per-proposition semantic walk**", to: "\n2. "))
        #expect(output.contains(second) && output.contains("is not converted to verdicts"), "\(output)")
        #expect(LedgerSkill.flat(try Self.step3()).contains("Do not convert its checklist to verification records"))
        let source = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-fix"), from: "\n1. Findings of the per-proposition walk", to: "\n2. "))
        #expect(source.contains(second), "\(source)")

        let document = try String(contentsOf: repositoryRoot.appending(path: "plugins/propositions/docs/VERIFICATION.md"), encoding: .utf8)
        let conversion = LedgerSkill.flat(try LedgerSkill.section(document, from: "\n### proofread\n", to: "\n### "))
        #expect(conversion.contains(second) && conversion.contains("do not convert it"), "\(conversion)")
        let supported = LedgerSkill.flat(try LedgerSkill.section(document, from: "\n### What proofread's `supported` means", to: "\n## "))
        #expect(supported.contains("After the empirical walk, `supported` means that the proposition passed the layers E1 to E10"), "\(supported)")
    }

    // spec-example: proposition-walk / the classes with a test
    @Test func `L5 has one test for each evidence class of the schema`() throws {
        let schema = try String(contentsOf: repositoryRoot.appending(path: "docs/SCHEMA.md"), encoding: .utf8)
        let taxonomy = try LedgerSkill.section(schema, from: "\n### `evidence_class` taxonomy", to: "|\n\n")
        let classes = Self.items(taxonomy, #/\n\| `([a-z_]+)`/#)
        #expect(!classes.isEmpty)
        let modeA = try LedgerSkill.section(try Self.step3(), from: "- L5 — ", to: "\n- location")
        #expect(Self.items(modeA, #/\n  - `([a-z_]+)`: /#) == classes)
    }
}
