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
            "write nothing before there is one, since the text is rewritten in place",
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
