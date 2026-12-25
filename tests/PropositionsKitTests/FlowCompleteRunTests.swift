import Foundation
import Testing
@testable import PropositionsKit

/// What a run of the six flow skills on one complete made-up article, with two appendices, left without a rule (#178).
struct FlowCompleteRunTests {
    static func absent(_ phrases: [String], _ text: String) -> [String] { FlowPlugin.missing(phrases, in: text) }

    // spec-example: flow-file / contents and their roles
    @Test func `An abstract has no position, and an assumption, a method and a proof have a role`() throws {
        let format = try SecondReading.formatText()
        #expect(Self.absent(["An abstract has no section line and no positions", "A claim that only the abstract makes is not lost with it"], format).isEmpty)
        #expect(Self.absent(["An abstract is outside the flow and is not laid out", "the claims that only the abstract makes"], try SecondReading.skill("flow-draft")).isEmpty)
        let table = try #require(FlowPlugin.tables(format).first { $0.first == ["Content", "Role"] })
        #expect(table.count == 7, "\(table)")
        for row in table.dropFirst() {
            let roles = (row.last ?? "").matches(of: /`([a-z]+)`/).map { String($0.output.1) }
            #expect(row.last?.hasPrefix("none:") == true || !roles.isEmpty, "\(row)")
            #expect(roles.allSatisfy(FlowPlugin.roleNames.contains), "\(row)")
        }
        #expect(try SecondReading.specExample("flow-file", "contents and their roles").map { String(($0.last ?? "").prefix(7)) }
            == ["`claim`", "`scope`", "`claim`", "`suppor", "none: p"])
    }

    // spec-example: flow-file / a change at another place
    @Test func `A finding is answered by a position added for it`() throws {
        let rule = "names the report and the position or point of the finding and quotes its question"
        #expect(Self.absent(["A change made at another place, a position added or another position or point changed, answers the finding", rule],
                            try SecondReading.lastSection()).isEmpty)
        #expect(Self.absent(["When a change at another place answers the finding, as a position added for it does"], try SecondReading.skill("flow-revise")).isEmpty)
        #expect(try SecondReading.specExample("flow-file", "a change at another place").map { $0.last ?? "" } == ["yes", "no", "no"])
    }

    // spec-example: flow-file / a range in the order of the flow
    @Test func `A range of ideas runs in the order of the file`() throws {
        #expect(Self.absent(["A range runs from its first idea to its last in the order of FLOW.md, and not by their numbers"], try SecondReading.formatText()).isEmpty)
        let proofread = try FlowPlugin.read(repositoryRoot.appendingPathComponent("plugins/propositions/skills/prop-proofread/SKILL.md"))
        #expect(Self.absent(["A range runs in the order of FLOW.md, and not by the numbers of its ideas"], proofread).isEmpty)
        for row in try SecondReading.specExample("flow-file", "a range in the order of the flow") {
            let ids = row.map { $0.matches(of: /K[0-9]+/).map { String($0.output) } }
            let first = try #require(ids[0].firstIndex(of: ids[1][0])), last = try #require(ids[0].firstIndex(of: ids[1][1]))
            #expect(Array(ids[0][first...last]) == ids[2], "\(row)")
        }
    }

    // spec-example: flow-skills / replies and comments between two skills
    @Test func `The skills say what they do with a mixed message, a bare yes and a missing reason`() throws {
        let rows = try SecondReading.specExample("flow-skills", "replies and comments between two skills")
        #expect(rows.count == 5 && rows[0][1].hasPrefix("records nothing"), "\(rows)")
        let approve = Self.absent([
            "because a bare \"yes\" does not name the flow and is not recorded", "A bare \"yes\" is the second of them",
            "the ideas that have no paragraph note in SOURCES.md", "a note recorded after the approval ends it",
            "it is the author's choice and does not prevent the approval",
        ], try SecondReading.skill("flow-approve"))
        #expect(approve.isEmpty, "\(approve)")
        let revise = Self.absent([
            "take each comment by itself, on the branch that fits it", "is a correction, although the author does not name the report, unless the author says that it is for the next version",
            "takes over the sources that content comes from", "write the reason only when it follows from the positions or from the base text",
            "The author asks for the paragraphs of the text or the destination of a section or an appendix",
        ], try SecondReading.skill("flow-revise"))
        #expect(revise.isEmpty, "\(revise)")
    }

    @Test func `Text that is kept is kept whole, and a sync names what a change reaches`() throws {
        #expect(Self.absent(["a page or another locator that it prints stays"], try SecondReading.skill("flow-write")).isEmpty)
        let sync = try SecondReading.skill("flow-sync")
        let absent = Self.absent([
            "each other position, and the point of each other idea, that still says what the position said before",
            "an answer that names it is the author's word for it, and \"all of them\" is not",
            "add one line for it under ## Changes of environments, with the heading of the entry, as flow:flow-revise does",
            "one line of WRITING.md; it writes no other file",
        ], sync)
        #expect(absent.isEmpty, "\(absent)")
        #expect(Self.absent(["flow:flow-revise or flow:flow-sync adds the line when it makes such a change"], try SecondReading.formatText()).isEmpty)
        let checker = try FlowPlugin.read(repositoryRoot.appendingPathComponent("plugins/propositions/agents/flow-sentence-checker.md"))
        #expect(Self.absent(["nor to a position whose content begins with the name of an environment in square brackets"], checker).isEmpty)
    }
}
