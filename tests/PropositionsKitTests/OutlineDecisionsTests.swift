import Foundation
import Testing
@testable import PropositionsKit

/// The points of issue 89 that the outline skills and their documents have to say alike.
struct OutlineDecisionsTests {
    static func document() throws -> String {
        LedgerSkill.flat(try String(contentsOf: repositoryRoot.appendingPathComponent("plugins/propositions/docs/OUTLINE.md"), encoding: .utf8))
    }
    static func requirement() throws -> String {
        LedgerSkill.flat(try String(contentsOf: repositoryRoot.appendingPathComponent("openspec/specs/article-outline/spec.md"), encoding: .utf8))
    }

    /// Each point as the shared file, the document and the specification write it.
    @Test(arguments: [
        ("(for an abstract without one, \"Abstract\", in every language", "it names the record and is not printed", "it names the record and is not printed"),
        ("This holds also when only one section is without text that was read.", "be it one section or all, derive asks the author", "one or several, is in included files that were not read"),
        ("a section that is a heading with nothing under it", "a section that is a heading with nothing under it", "a section that is a heading with nothing under it"),
        ("is not one: state its `says` from what they say", "has its `says` stated from what they say", "its `says` is stated from what they say"),
        ("When it has no caption that was read, there is nothing to state the point from", "when there is no caption that was read, derive asks the author for the sentence and stops", "when the block has no caption that was read"),
        ("No finding stops an approval", "None of them stops an approval", "No finding stops an approval."),
        ("is the section record whose `heading` holds those words, letter case aside", "is the section record whose `heading` holds those words, letter case aside", "the section record whose `heading` holds those words, letter case aside"),
        ("Steps 5 to 9 do not run it again", "It is not run again when the author's reply arrives", "it does not run the check again when the author's reply arrives"),
        ("When a section has no paragraph record", "A section without a paragraph record is said to have none", "for a section without a paragraph record it SHALL say that there is none"),
        ("show nothing for approval and record none", "nothing is shown and nothing is recorded", "the skill SHALL show nothing for approval and record none"),
        ("take the names of all of them from `ROOT`", "the names of all of them are taken from the root", "from that root for all of them"),
    ])
    func `The three texts say it alike`(shared: String, document: String, specification: String) throws {
        #expect(LedgerSkill.flat(try OutlineSkill.sharedText()).contains(shared), "outline-actions.md: \(shared)")
        #expect(try Self.document().contains(document), "OUTLINE.md: \(document)")
        #expect(try Self.requirement().contains(specification), "spec: \(specification)")
    }

    /// A string without an end is read once and not again from each quotation mark inside it. Before,
    /// this line of 80 KB took more than ten seconds.
    @Test(.enabled(if: OutlineActionCommands.available, "no jq 1.7 or later"), .timeLimit(.minutes(1)))
    func `A line whose string has no end is refused at once`() throws {
        let outline = try Manuscript([
            Outline.sectionFile: OutlineCommitmentsTests.sectionA + "\n",
            Outline.paragraphFile: OutlineCommitmentsTests.paragraph("p-1") + "\n",
            Outline.approvalFile: "\"" + String(repeating: "\\\"", count: 160_000) + "\n",
        ])
        let start = Date()
        let printed = try OutlineActionCommands.status(in: outline.root)
        #expect(!printed.contains("ok status"))
        // The old pattern needed minutes for four times the text.
        #expect(Date().timeIntervalSince(start) < 20)
        // The same outline without that line is read to its end, so it is the line that is refused.
        let sound = try Manuscript([
            Outline.sectionFile: OutlineCommitmentsTests.sectionA + "\n",
            Outline.paragraphFile: OutlineCommitmentsTests.paragraph("p-1") + "\n",
        ])
        #expect(try OutlineActionCommands.status(in: sound.root).contains("ok status"))
    }
}
