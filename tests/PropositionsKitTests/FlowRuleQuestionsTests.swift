import Foundation
import Testing
@testable import PropositionsKit

/// The rules of the `flow` plugin that were left open and are now written (#178, #179, #202).
struct FlowRuleQuestionsTests {
    static func absent(_ phrases: [String], _ text: String) -> [String] { FlowPlugin.missing(phrases, in: text) }

    // MARK: - #179, words that both settle and ask

    static let undoneRow = ["the author's words \"Put the fare back into K4.2; I withdraw my request to drop it.\" after version 3 dropped the fare at that request",
                            "the withdrawal recorded in version 3; the request to put the fare back is a new comment, not an item version 3 owes, and goes to version 4"]

    // spec-example: flow-skills / what a version accepts
    @Test func `One rule covers words that both settle and ask`() throws {
        let format = try SecondReading.formatText()
        let rule = try LedgerSkill.section(format, from: "### Words that both settle and ask", to: "\n### ")
        #expect(Self.absent([
            "The settlement or the withdrawal is always recorded, in an entry of the current version",
            "The request for a change takes the branch it would take if it stood alone",
            "is read from the entries and the tags, not from the content of the flow. A request that undoes an item applied in this version is a new comment",
            "quotes the author's whole sentence under Author's words:, the request included",
            "A request is not recorded when no entry lists it as an item to do; that the sentence is quoted does not record it",
            "after the request has been given its branch, and, when a new version was asked for, after that version was refused",
        ], rule).isEmpty)
        #expect(!FlowPlugin.plain(format).contains(FlowPlugin.plain("Only the settling or withdrawing words are recorded so")))
        #expect(try SecondReading.specExample("flow-skills", "what a version accepts").last == Self.undoneRow)
        #expect(FlowPlugin.tables(try SecondReading.skill("flow-revise")).flatMap { $0 }.contains(Self.undoneRow))
    }

    // spec-example: flow-skills / the first line of a reply of flow:flow-revise
    @Test func `Each reply of flow-revise has a first line of its own`() throws {
        let rows = try SecondReading.specExample("flow-skills", "the first line of a reply of flow:flow-revise")
        #expect(rows.count == 5 && Set(rows.map { $0.last ?? "" }).count == 5, "\(rows)")
        let revise = FlowPlugin.plain(try SecondReading.skill("flow-revise"))
        // What each first line of the Example says after the version stands in the skill.
        for (row, words) in zip(rows, ["a new version", "changes within the version", "no version was started and no file of the flow was changed.",
                                       "The withdrawal> was recorded in DECISIONS.md, in the entry <heading>; no other file of the flow was changed.",
                                       "The comments were recorded in DECISIONS.md, in the entry <heading>, under To do in version"]) {
            #expect(revise.contains(FlowPlugin.plain(words)), "flow-revise lacks the first line for: \(row.first ?? "")")
        }
    }

    // spec-example: flow-skills / the item the author keeps
    @Test func `The item kept of two items for one position is recorded anew`() throws {
        #expect(Self.absent(["the line still withdraws both, and the entry that carries the line records the item the author keeps anew, under To do in version <integer>: with the same integer"],
                            try SecondReading.formatText()).isEmpty)
        #expect(try SecondReading.specExample("flow-skills", "the item the author keeps") == [
            ["add the fare", "withdrawn; left by the author's word"],
            ["name the harbour", "to do in version 3, by the new entry"],
        ])
    }

    // MARK: - #179, flow-approve and flow-status

    // spec-example: flow-skills / what is appended when nothing changed
    @Test func `A flow that did not change after the showing is recorded`() throws {
        #expect(try SecondReading.specExample("flow-skills", "what is appended when nothing changed").map { $0.last ?? "" } == ["yes"])
        let approve = try SecondReading.skill("flow-approve")
        #expect(Self.absent(["the values and the list shown earlier in the run were of the flow as it stood before it changed, and steps 4 and 5 were not run again",
                             "When the position or the point it names was changed after the reading for another reason"], approve).isEmpty)
    }

    // spec-example: flow-skills / a first line that is not a version line
    // spec-example: flow-skills / directories whose version cannot be read
    @Test func `A flow file alone is pointed to the section on earlier formats`() throws {
        #expect(try SecondReading.specExample("flow-skills", "directories whose version cannot be read").map { $0.first ?? "" } == ["`FLOW.md` and no `SOURCES.md`"])
        #expect(try SecondReading.specExample("flow-skills", "a first line that is not a version line").count == 1)
        for skill in ["flow-status", "flow-revise", "flow-draft"] {
            #expect(Self.absent(["A flow in an earlier format"], try SecondReading.skill(skill)).isEmpty, "\(skill)")
        }
        #expect(Self.absent(["it lists the directory with the Glob tool, and it counts ideas, positions and lines by reading"],
                            try SecondReading.skill("flow-status")).isEmpty)
    }

    // MARK: - #202, content of version 1 that is not yet settled

    // spec-example: flow-skills / the next step after a draft
    // spec-example: flow-skills / version 1 and the skill named
    @Test func `Content that is not yet settled is settled before the first reading`() throws {
        #expect(try SecondReading.specExample("flow-skills", "the next step after a draft").map { $0.last ?? "" }
                == ["`flow:flow-revise`, within version 1, before the flow is read", "`flow:flow-revise`, within version 1, before the flow is read", "`propositions:prop-proofread`"])
        let named = try SecondReading.specExample("flow-skills", "version 1 and the skill named").map { $0.last ?? "" }
        #expect(named.map { $0.split(separator: "`").first.map(String.init) ?? "" }
                == ["flow:flow-revise", "flow:flow-revise", "propositions:prop-proofread", "flow:flow-approve"], "\(named)")
        let draft = try LedgerSkill.section(try SecondReading.skill("flow-draft"), from: "### 9. Report")
        #expect(Self.absent(["The next step is flow:flow-revise when a position is marked author to decide or the entry lists a claim with no support given, and propositions:prop-proofread otherwise"], draft).isEmpty)
        let status = try SecondReading.skill("flow-status")
        #expect(Self.absent(["Claims with no support given, not yet settled: <ids, or none>"], status).isEmpty)
        #expect(Self.absent(["Version 1 holds content that is not yet settled while a source line holds author to decide",
                             "Content that is not yet settled is not one of the four conditions"], try SecondReading.lastSection()).isEmpty)
        let readme = try FlowPlugin.read(FlowPlugin.root.appendingPathComponent("README.md"))
        #expect(Self.absent(["flow:flow-draft and flow:flow-status name flow:flow-revise as the next step"], readme).isEmpty)
    }

    // spec-example: flow-skills / what settles content of version 1
    @Test func `The author's word settles content without a change of the flow`() throws {
        let rows = try SecondReading.specExample("flow-skills", "what settles content of version 1")
        #expect(rows.map { $0.last ?? "" } == ["`Applied: none`", "`Applied: K5.4 reworded`", "`Applied: none`"], "\(rows)")
        let revise = try SecondReading.skill("flow-revise")
        #expect(Self.absent([
            "record them at once, in an entry of version 1 that names each position under Read as: and carries Applied: none",
            "When the author's words decide it, take author to decide out of the source line in the same change; taking it out has no tag of its own",
            // The words are recorded also when a new version was asked for in the same message and is refused.
            "or that settle content of version 1, with the words author to decide then taken out of the source line",
            "name that content first, with this skill",
            "Words that settle content of version 1, recorded at once in step 3, get the same first line, as a settlement",
        ], revise).isEmpty)
        #expect(Self.absent(["first flow:flow-revise, within version 1, while version 1 has had no reading and holds content that is not yet settled"],
                            try SecondReading.skill("flow-approve")).isEmpty)
        let head = try LedgerSkill.section(revise, from: "description: >-", to: "allowed-tools:")
        #expect(Self.absent(["a comment the author says to apply at once"], head).isEmpty, "the description does not name a comment applied at once")
    }

    // MARK: - #178, a flow in an earlier format

    // spec-example: flow-file / what is carried over from an earlier flow
    @Test func `An earlier flow is a base text and is not converted`() throws {
        let format = try SecondReading.formatText()
        let part = try LedgerSkill.section(format, from: "## A flow in an earlier format", to: "\n## ")
        #expect(Self.absent([
            "No skill converts such a flow", "begins at version 1",
            "They are not asked of the versions of the earlier flow", "judged by what it says and not by where it stands",
            "are not notes and are not carried over",
            "The version tags and the marks new and author to decide of the earlier flow are not carried over", "is changed to the id its content has in the new flow",
            "It stays in the earlier file, and the first entry of the new DECISIONS.md names that file",
        ], part).isEmpty)
        let table = FlowPlugin.tables(part).flatMap { $0 }
        for row in try SecondReading.specExample("flow-file", "what is carried over from an earlier flow") {
            #expect(table.contains(row), "docs/FLOW.md lacks the row \(row)")
        }
    }
}
