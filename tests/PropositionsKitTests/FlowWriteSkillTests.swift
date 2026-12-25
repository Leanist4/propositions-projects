import Foundation
import Testing
@testable import PropositionsKit

/// `flow:flow-write` and the record it keeps (#189).
struct FlowWriteSkillTests {
    // spec-example: flow-skills / before the first sentence
    // spec-example: flow-skills / elements of the flow in the text
    @Test func `flow-write writes after the author agrees and judges nothing it wrote`() throws {
        let text = try SecondReading.skill("flow-write")
        var problems = FlowPlugin.commonSkillProblems("flow-write", text) + FlowPlugin.toolProblems("flow-write", text)
        problems += FlowPlugin.missing([
            "by the same procedure as an article that has no text yet",
            "It follows the flow in what is claimed, under which conditions, from which sources and in which order",
            "It writes a marker before the text of each position, each position once and in the order of the flow",
            "write nothing before there is one that does, since the text is rewritten in place",
            "This table is made once. When WRITING.md already holds it, do not make it again",
            "say in the report that the style of the sentences was not checked against any list",
            "never by the key alone",
            "Write one section first",
            "an example is introduced as one, an answer says what it answers",
            "show the old text and the new one side by side; that also holds when only the wording changes",
            "Write only after the author agrees in the current message, and only what was shown",
            "name the agreement check of propositions:prop-proofread over the ideas of the section",
            "It is then a working draft", "It changes no file of the flow",
        ], in: text).map { "flow-write does not say '\($0)'" }
        #expect(problems.isEmpty, "\(problems)")
        let before = try SecondReading.specExample("flow-skills", "before the first sentence")
        #expect(before.count == 5 && before.filter { $0.last?.hasPrefix("nothing:") == true }.count == 2, "\(before)")
        let elements = try SecondReading.specExample("flow-skills", "elements of the flow in the text")
        #expect(elements.contains { $0.last == "`{PENDING: the length of the crossing}`" } && text.contains("{PENDING: <what is to be supplied>}"), "\(elements)")
        // Each of the nine roles that has a rule of its own in the text is one of the format.
        let table = try #require(FlowPlugin.tables(text).first { $0.first == ["In the flow", "In the text"] })
        let roles = table.compactMap { $0.first }.filter { $0.wholeMatch(of: /a `[a-z]+`/) != nil }.map { $0.dropFirst(2).replacingOccurrences(of: "`", with: "") }
        #expect(roles.count == 4 && roles.allSatisfy(FlowPlugin.roleNames.contains), "\(roles)")
    }

    // spec-example: flow-skills / what an update takes
    @Test func `flow-write finds what changed within a version, and writes over no edit it has not read`() throws {
        let text = try SecondReading.skill("flow-write")
        let absent = FlowPlugin.missing([
            // What changed since a section was written is read from the entries, not from the version.
            "The version alone does not say it", "read every entry of DECISIONS.md that stands after that heading",
            "whose source line no longer says author to decide",
            "with the version, the two values and the heading of the last entry of DECISIONS.md, all as they were when its text was prepared",
            // Each section has a yes of its own, given after it was shown.
            "No answer agrees to a section that has not been shown", "a yes given for all sections before they were shown",
            "each section is shown, and each is written after its own yes",
            // The author's edits and wording.
            "those not committed yet included", "when a file of that name is there already, it is a manuscript that exists",
            "Directly before writing, read each file again that the section changes",
            "every line outside it with the text read directly before writing",
            "For each position that a marker of the manuscript already names",
            "keep that text as it stands, the author's own wording included",
            // It writes no entry of the decisions, and no ledger.
            "since this skill writes no entry of DECISIONS.md", "This skill does not change a ledger",
            "propositions:prop-sync brings it up to the new text",
            // A declined change is not lost, and nothing is written that was not shown.
            "every position listed there as a change the author declined at an earlier update",
            "with each change of the flow the author declined for the text, by its position",
            "no line of the main file is written that was not shown",
            // What is there already is used and kept, and a note ends an approval too.
            "When WRITING.md holds a list from an earlier run, use it and do not ask again",
            "Read it again directly before writing it, and keep every line in it that this step does not change",
            "it no longer stands as approved afterwards, a note included",
        ], in: text)
        #expect(absent.isEmpty, "flow-write does not say \(absent)")
        let update = try SecondReading.specExample("flow-skills", "what an update takes")
        #expect(update.count == 5 && update.filter { $0.last == "none" }.count == 1, "\(update)")
        let record = try LedgerSkill.section(try SecondReading.formatText(), from: "## The record of the writing, WRITING.md", to: "\n## A flow in an earlier format")
        #expect(FlowPlugin.missing(["one line for each section written so far", "the heading of the last entry of DECISIONS.md",
                                    "read from the entries after that heading, and not from the version",
                                    "each change of the flow that the author declined for the text",
                                    "the author's words with the date, since flow:flow-write writes no entry"], in: record).isEmpty)
    }

    @Test func `A placeholder and a topic sentence are no differences, and the paragraph notes follow the flow`() throws {
        let placeholder = "{PENDING: <what is to be supplied>}"
        let agent = try FlowPlugin.read(FlowPlugin.agentsDirectory.appendingPathComponent("flow-agreement-checker.md"))
        for (name, text) in [("the format document", try SecondReading.formatText()), ("the agent", agent), ("flow-write", try SecondReading.skill("flow-write"))] {
            #expect(text.contains(placeholder) && text.contains("topic sentence"), "\(name)")
        }
        #expect(FlowPlugin.missing(["the result is cannot-tell and the note is placeholder", "such as the topic sentence of a paragraph, adds nothing"], in: agent).isEmpty)
        #expect(FlowPlugin.missing(["no change is proposed because of it", "bring those notes into line",
                                    "A topic sentence is not reworded"], in: try SecondReading.skill("flow-sync")).isEmpty)
    }

    // spec-example: flow-file / where a change begins
    // spec-example: flow-file / notes for the text
    @Test func `The format document gives the record of the writing and what follows what`() throws {
        let format = try SecondReading.formatText()
        let part = try LedgerSkill.section(format, from: "## The record of the writing, WRITING.md", to: "\n## A flow in an earlier format")
        for section in ["## Written from", "## Style rules", "## Environments", "## Changes of environments", "## Placeholders and open places", "## Read by the author"] {
            #expect(part.contains("- `\(section)`:"), "the record lacks \(section)")
        }
        #expect(FlowPlugin.missing(["What is done is one of these six", "The table itself is not made again", "only from the author's words"], in: part).isEmpty)
        let rows = try SecondReading.specExample("flow-file", "where a change begins")
        let follows = try LedgerSkill.section(format, from: "### What follows the flow, and what follows the manuscript", to: "\n## ")
        let table = try #require(FlowPlugin.tables(follows).first)
        #expect(rows.count == 3 && Array(table.dropFirst()) == rows, "\(rows)")
        #expect(try SecondReading.specExample("flow-file", "notes for the text").map { String($0.last?.prefix(3) ?? "") } == ["yes", "no:", "yes"])
        #expect(FlowPlugin.missing(["prints a locator in three cases only", "a fact, what a source says, or a definition stands at one position"], in: format).isEmpty)
    }

    @Test func `The notes for the text are lines of the sources file as it is`() throws {
        let box = try FlowBox()
        try box.write(FlowCase.text(["# Study: the flow", "", "# Section 1. Setting", "## K3 The crossings", "> point: One ferry runs two crossings.",
                                     "- K3.1 | context | Two ferries ran.", "- K3.2 | claim | One ferry runs two crossings."]), to: "FLOW.md")
        try box.write(FlowCase.text(["> version: 1", "", "# Section 1. Setting", "> note: destination: main text",
                                     "> note: paragraph: K3.1, K3.2: Until March two ferries ran the crossings.", "- K3.1 | new", "- K3.2 | new"]), to: "SOURCES.md")
        let check = box.run(["check", "."])
        #expect(check.stdout.allSatisfy { !$0.hasPrefix("SOURCES.md") && !$0.hasPrefix("FLOW.md") }, "\(check.stdout)")
    }

    @Test func `Every document that lists the flow skills names flow-write, and a change of an environment is recorded`() throws {
        for rel in ["README.md", "CLAUDE.md", "plugins/flow/README.md", "plugins/flow/docs/SKILLS.md", "plugins/propositions/docs/SKILLS.md"] {
            let text = try FlowPlugin.read(repositoryRoot.appendingPathComponent(rel))
            #expect(text.contains("flow:flow-write"), "\(rel)")
        }
        #expect(FlowPlugin.missing(["add one line for it under ## Changes of environments, with the heading of the entry"], in: try SecondReading.skill("flow-revise")).isEmpty)
        for skill in FlowPlugin.skills where skill != "flow-write" {
            let text = try SecondReading.skill(skill)
            #expect(text.contains("`flow:flow-write` |"), "\(skill) does not send the request to flow-write")
        }
    }
}
