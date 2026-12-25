import Foundation
import Testing
@testable import PropositionsKit

/// What a paragraph is for (issue 140), and the two kinds of finding that read it or look for the
/// question before an element (issue 141).
struct OutlinePurposeTests {
    typealias Commitments = OutlineCommitmentsTests

    static let spec = repositoryRoot.appendingPathComponent("openspec/specs")
    static let order = #"order is not "free" on a record that carries enters_with or hands_on and does not carry carry"#
    static let from = #","from":[{"file":"main.tex","label":"thm:a"}]"#

    /// What the record carries, and what is reported about it (the table of the specification).
    static let cases: [(String, String?)] = [
        (#","enters_with":"Does it last?""#, nil),
        (#","hands_on":"The reader asks why.""#, nil),
        (#","enters_with":"Does it last?","order":"free""#, nil),
        (#","enters_with":"Does it last?","carry":true"# + from, nil),
        (#","enters_with":"""#, "enters_with is not a non-empty string"),
        (#","hands_on":["The reader asks why."]"#, "hands_on is not a non-empty string"),
        (#","order":"free""#, order),
        (#","hands_on":"The reader asks why.","order":"fixed""#, order),
        (#","enters_with":"Does it last?","carry":true,"order":"free""# + from, order),
    ]

    // spec-example: article-outline / what the check says about the purpose of a paragraph
    @Test func `What the check says about the purpose of a paragraph`() throws {
        let table = try Self.table("article-outline", "what the check says about the purpose of a paragraph")
        #expect(table.count == Self.cases.count)
        for (index, (extra, expected)) in Self.cases.enumerated() {
            let found = Commitments().findings([Commitments.paragraph("p-1", extra)])
            #expect(found == (expected.map { ["\(Outline.paragraphFile) line 1: \($0)"] } ?? []), "\(extra) → \(found)")
            #expect(table[index].last == expected ?? "nothing", "row \(index + 1) of the specification: \(table[index])")
        }
    }

    /// The write check the skills run on a file reports the same records.
    @Test(.enabled(if: OutlineActionCommands.available, "no jq 1.7 or later"))
    func `The write check of the skills reports the same records`() throws {
        let outline = try Manuscript(["outline-paragraphs.jsonl": Self.cases.enumerated().map { Commitments.paragraph("p-\($0.offset)", $0.element.0) }.joined(separator: "\n") + "\n"])
        let reported = try OutlineActionCommands.writeCheck("outline-paragraphs.jsonl", in: outline.root)
        #expect(reported == [
            "line 5: enters_with or hands_on is not a non-empty string",
            "line 6: enters_with or hands_on is not a non-empty string",
            "line 7: \(Self.order)", "line 8: \(Self.order)", "line 9: \(Self.order)",
        ])
    }

    @Test func `The page to approve shows what a paragraph is for`() throws {
        let record = Commitments.paragraph("p-1", #","enters_with":"Does it last?","hands_on":"The reader asks why.","order":"free""#)
        let outline = Outline(sections: Commitments.sectionA + "\n", paragraphs: record + "\n", approvals: nil)
        let page = try OutlineShow.page(outline, ids: nil).text
        for line in ["enters_with: Does it last?", "hands_on: The reader asks why.", "order: free"] { #expect(page.contains("\n\(line)\n"), "\(line)") }
    }

    /// The rows of the table of an example of a specification, header and rule left out.
    static func table(_ capability: String, _ example: String) throws -> [[String]] {
        let text = try String(contentsOf: spec.appendingPathComponent("\(capability)/spec.md"), encoding: .utf8)
        return rows(try LedgerSkill.section(text, from: "##### Example: \(example)\n", to: "\n#"))
    }

    static func rows(_ text: String) -> [[String]] {
        text.split(separator: "\n").filter { $0.hasPrefix("|") }.dropFirst(2).map { line in
            line.split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) }
        }
    }

    static func agent(_ name: String) throws -> String {
        try String(contentsOf: repositoryRoot.appendingPathComponent("plugins/propositions/agents/\(name).md"), encoding: .utf8)
    }

    /// The reader is given the six examples the specification gives, cell for cell.
    // spec-example: article-construction / what a paragraph may add to its points
    @Test func `The reader holds the examples of the specification`() throws {
        let wanted = try Self.table("article-construction", "what a paragraph may add to its points")
        #expect(wanted.count == 6)
        #expect(Self.rows(try Self.agent("outline-point-reader")) == wanted)
        // Each of the three allowed things has a row that is allowed and one that is reported.
        #expect(wanted.map { $0[1].hasPrefix("none") } == [true, false, true, false, true, false])
    }

    /// The numbers and names of the kinds are the same in the specification, the document and the agent.
    @Test func `The kinds of the premise check are named alike`() throws {
        let requirement = try LedgerSkill.section(try String(contentsOf: Self.spec.appendingPathComponent("article-outline/spec.md"), encoding: .utf8),
                                                  from: "### Requirement: A premise check runs before an outline is shown for approval\n", to: "#### Scenario")
        let document = try LedgerSkill.section(try String(contentsOf: repositoryRoot.appendingPathComponent("plugins/propositions/docs/OUTLINE.md"), encoding: .utf8),
                                               from: "\n## The premise check\n", to: "\n## ")
        func kinds(_ text: String) -> [String] { text.matches(of: /(?m)^(\d)\. \*\*([^*]+)\*\*/).map { "\($0.output.1) \($0.output.2)" } }
        #expect(kinds(requirement).count == 8)
        #expect(kinds(document) == kinds(requirement))
        let judged = try Self.agent("outline-checker").matches(of: /(?m)^(\d)\. ([^:]+):/).map { "\($0.output.1) \($0.output.2)" }
        #expect(judged == kinds(requirement).filter { !$0.hasPrefix("6 ") })
    }

    /// The extra sentences are allowed only where the record says what its paragraph is for.
    @Test func `The writing skill allows three things and no more`() throws {
        let o2 = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-write"), from: "**O2 ", to: "**O3 "))
        #expect(o2.contains("one that carries `enters_with` or `hands_on` and not `carry`, allows three things more. The list is closed"))
        #expect(o2.contains("A record with neither key gets none of the three."))
        #expect(o2.contains("its `move` is `transition`"))
        let vocabulary = try String(contentsOf: repositoryRoot.appendingPathComponent("plugins/propositions/catalog/vocabulary.yaml"), encoding: .utf8)
        #expect(vocabulary.contains("\n  - id: transition\n"))
        let g3 = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-reorganize"), from: "**G3 ", to: "**G4 "))
        #expect(g3.contains("as O2 of `/propositions:prop-write` says and no further"))
    }
}
