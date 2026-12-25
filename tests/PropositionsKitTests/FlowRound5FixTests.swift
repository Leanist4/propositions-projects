import Foundation
import Testing

/// The fixes after the checker read round 5 of #170, the flow side (Spectra change
/// idd-170-round5-flow-fix). Every rule pinned here is the coordinator's reading under the
/// maintainer's word of 2026-12-03 「沒問題，照著你的方式改就好」; none is a choice the maintainer
/// made. Each test names the item it holds (X1 to X6).
struct FlowRound5FixTests {
    static let judgingRequirement = "Judging a flow belongs to prop-proofread and is done by agents that can only read"
    static let revisionRequirement = "A flow is revised one version at a time"
    static let approvalRequirement = "Only the author's statement in the current message approves a flow"
    static let statusRequirement = "Reporting the state runs nothing and writes nothing"

    static func requirement(_ title: String) throws -> String {
        try SecondReadingFix1.specRequirement("flow-skills", title)
    }
    static func absent(_ phrases: [String], _ text: String) -> [String] { FlowPlugin.missing(phrases, in: text) }
    static func says(_ text: String, _ phrase: String) -> Bool { FlowPlugin.plain(text).contains(FlowPlugin.plain(phrase)) }

    // MARK: - X1

    static let settlementLine = "<directory>: version <n>; no version was started. <The settlement | The withdrawal> was recorded in DECISIONS.md, in the entry <heading>; no other file of the flow was changed."
    static let settlementRow = ["first", "`flow/: version 3; no version was started. The settlement was recorded in DECISIONS.md, in the entry 2026-12-03 10:05 +08:00, version 3; no other file of the flow was changed.`"]

    /// X1: a refused version changes no file of the flow other than the entry that records a
    /// settlement or a withdrawal at once, and its reply says so.
    // spec-example: flow-skills / the reply of a refused version after a settlement recorded at once
    @Test func `X1 a refused version changes no file but the entry recorded at once`() throws {
        let revise = try SecondReading.skill("flow-revise")
        let stepFour = try LedgerSkill.section(revise, from: "### 4. Is the previous version complete?", to: "\n### ")
        #expect(Self.says(stepFour, "When any of them does not hold, start no version and change no file of the flow other than the entry that step 3 records at once for words that settle a conflict or withdraw a request"),
                "step 4 of flow-revise still changes no file of the flow at all")
        let report = try LedgerSkill.section(revise, from: "### 9. Report", to: "\n## ")
        #expect(Self.absent([
            "and says that no version was started and no file of the flow was changed; when step 3 recorded at once words that settle a conflict or withdraw a request, it names that entry and says that no other file of the flow was changed",
            "When step 3 recorded at once, in this run, words that settle a conflict or withdraw a request, the first line is instead",
        ], report).isEmpty, "step 9 of flow-revise lacks the reply of a refused version after a settlement recorded at once")
        #expect(revise.contains(Self.settlementLine), "flow-revise lacks the first line of that reply")
        let variant = try LedgerSkill.section(report, from: "When step 3 recorded at once, in this run")
        #expect(Self.says(variant, "and the lines after it are those of the reply above"), "the variant of the stop reply does not keep the other lines")

        let rule = try Self.requirement(Self.revisionRequirement)
        #expect(Self.absent([
            "When it refuses a new version, its reply SHALL say that no version was started and that no file of the flow was changed; when the run has recorded at once, in an entry of the current version, words that settle a conflict or withdraw a request, the reply SHALL instead name that entry and say that no other file of the flow was changed",
            "#### Scenario: A refused version after a settlement recorded at once",
            "**WHEN** `flow:flow-revise` refused version 4 because version 3 has had no reading of its corrections, and the run has recorded at once, in the entry `2026-12-03 10:05 +08:00, version 3`, the author's words that settle the conflict a sentence check reported on `K4.2`",
            "**THEN** no other file of the flow is changed, and the first line of the reply says that no version was started, names that entry, and says that no other file of the flow was changed",
        ], rule).isEmpty, "the revision requirement does not give the reply of a refused version after a settlement recorded at once")
        #expect(try SecondReading.specExample("flow-skills", "the reply of a refused version after a settlement recorded at once") == [Self.settlementRow])
    }

    // MARK: - X2

    /// X2: the reply of step 3 says that no approval was asked for, and gives its reason, only
    /// when step 8 did not send the run back; a run sent back keeps the checks and gives no value.
    @Test func `X2 step 3 of flow-approve says no approval was asked for only when it was not`() throws {
        let approve = try SecondReading.skill("flow-approve")
        let stepThree = try LedgerSkill.section(approve, from: "### 3. Is the version complete?", to: "\n### ")
        #expect(Self.absent([
            "Unless step 8 sent the run back to step 2, the reply still gives the checks made by reading in step 2, each with its clause that no command checked it, in the form of step 9 for an incomplete version: it says which conditions do not hold and that no approval was asked for, and it gives no SHA-256 value and no list of findings, since steps 4 and 5 were not run",
            "its first line is the one step 9 gives for that case, and the lines after it are those of the reply for an incomplete version, so that it too gives the checks made by reading in step 2, each with its clause that no command checked it, and no SHA-256 value and no list of findings",
        ], stepThree).isEmpty, "step 3 of flow-approve does not limit its first reply to a run that was not sent back")
        #expect(!Self.says(stepThree, "and stop. The reply still gives the checks made by reading in step 2"),
                "step 3 of flow-approve still says, for every run, that no approval was asked for")
    }

    // MARK: - X3

    static let sentBackRow = ["the two values, and the four conditions hold",
                              "another value of `FLOW.md`, and the four conditions still hold; when the flow is read again to be shown again, a new entry of `DECISIONS.md` carries a line `Read again in:` whose report is not in `readers/`, so the third condition does not hold",
                              "no: says that approval was asked for in this run and which condition does not hold, not shown again"]
    static let thirdRow = ["the two values, and the four conditions hold", "another value of `FLOW.md`, and the third condition no longer holds", "no: says which condition, not shown again"]
    static let secondRow = ["the two values, and the four conditions hold", "the same two values, and the second condition no longer holds", "no: says which condition, not shown again"]

    /// X3: a version found incomplete when the flow is read again to be shown again is neither
    /// shown nor asked again; the three rows of a condition that no longer holds have a scenario of
    /// their own.
    // spec-example: flow-skills / what is computed again before recording
    // spec-example: flow-skills / a condition that no longer holds after the showing
    @Test func `X3 a condition that no longer holds shows nothing again`() throws {
        let rule = try Self.requirement(Self.approvalRequirement)
        #expect(Self.absent([
            "when the four conditions still hold and either value or the list differs from what was shown, it SHALL write no entry, show the flow again and ask again, unless the version is found incomplete when the flow is read again to be shown again, when it shows nothing and asks nothing again",
            "and SHALL NOT say that no approval was asked for, and SHALL give no SHA-256 value and no list of findings",
            "#### Scenario: A condition that no longer holds after the showing is said, and nothing is shown again",
            "**WHEN** `flow:flow-approve` showed version 4 with the four conditions holding and the author replies \"I approve this flow.\", and a condition no longer holds when the records are read again before recording, or holds then and no longer holds when the flow is read again to be shown again because a value or the list differs",
            "**THEN** no entry is appended, the flow is not shown again and the author is not asked again, and the reply says that approval was asked for and which condition does not hold",
        ], rule).isEmpty, "the approval requirement still shows the flow again when the version is found incomplete")
        let approve = try SecondReading.skill("flow-approve")
        #expect(Self.says(approve, "otherwise, when either differs from what was shown, it shows the flow again and asks again, unless the version is found incomplete when the flow is read again to be shown again, when it shows nothing and asks nothing again"),
                "the guarantee of flow-approve still shows the flow again when the version is found incomplete")
        let computed = try SecondReading.specExample("flow-skills", "what is computed again before recording")
        #expect(computed.count == 3 && !computed.contains(Self.sentBackRow) && !computed.contains(Self.thirdRow) && !computed.contains(Self.secondRow),
                "the rows of a condition that no longer holds still stand under the scenario of findings shown again: \(computed)")
        let moved = try SecondReading.specExample("flow-skills", "a condition that no longer holds after the showing")
        #expect(moved == [Self.sentBackRow, Self.thirdRow, Self.secondRow], "\(moved)")
    }

    // MARK: - X4

    /// X4: the scenario of reading the corrections again leaves out a released report.
    @Test func `X4 the readings of the corrections leave out a released report`() throws {
        let judging = try Self.requirement(Self.judgingRequirement)
        #expect(Self.says(judging, "runs one sequential reading for each report named by a line Read again in: of an entry for the current version that is not yet in readers/ and that no line Releases: of a later entry names, and runs none when there is no such report"),
                "the scenario of reading the corrections again still runs a released reading")
    }

    // MARK: - X5

    /// X5: the writing side names a point as well as a position.
    @Test func `X5 a correction of a point quotes the findings at that point`() throws {
        let format = try SecondReading.formatText()
        #expect(Self.says(format, "at that position that the change answers; the clause for the point of an idea that the corrections change does the same for each finding of severity HIGH of that report at <idea id> point that the change answers"),
                "docs/FLOW.md writes the clause of Read as: for corrections only for positions")
        let last = try SecondReading.lastSection()
        #expect(Self.says(last, "A finding whose position or point was changed after the reading for another reason is not answered by that change, and neither is a finding whose question no such clause quotes"),
                "the last section of docs/FLOW.md leaves a point changed for another reason unsaid")
        let revise = try SecondReading.skill("flow-revise")
        let stepFive = try LedgerSkill.section(revise, from: "### 5. Record the author's words first", to: "\n### ")
        #expect(Self.says(stepFive, "at that position that the change answers; do the same in the clause for the point of an idea when they change its point, for each finding of severity HIGH of that report at <idea id> point that the change answers"),
                "step 5 of flow-revise writes the clause of Read as: for corrections only for positions")
    }

    // MARK: - X6

    static let wholeFlowRows = [["main sections and Appendices A and B", "three: the main sections, Appendix A, Appendix B"],
                                ["main sections and no appendix", "one: the main sections"]]
    static let appendicesOnlyRow = ["Appendix A only, with no idea before it", "one: Appendix A"]
    static let mainStatusRows = [["main sections and Appendix A", "`v3-read-main-1.md`, `v3-read-appendix-A-1.md`", "holds"],
                                 ["main sections and Appendix A", "`v3-read-appendix-A-1.md`", "does not hold: no reading of the main sections"]]
    static let appendicesOnlyStatusRow = ["Appendix A only, with no idea before it", "`v3-read-appendix-A-1.md`", "holds"]

    /// X6: the rows of a flow with main sections stand under scenarios whose WHEN they meet.
    // spec-example: flow-skills / the readers of a flow with main sections
    // spec-example: flow-skills / the readers of the whole flow
    // spec-example: flow-skills / the sequential reading of a flow with main sections
    // spec-example: flow-skills / the sequential reading of version 3
    @Test func `X6 a flow with main sections has scenarios of its own`() throws {
        let judging = try Self.requirement(Self.judgingRequirement)
        #expect(Self.absent([
            "#### Scenario: A flow with main sections is read by one reader for each part",
            "**WHEN** an idea of `FLOW.md` stands in its main sections, every appendix of the flow holds an idea, and the author asks for a sequential reading of the whole flow",
            "**THEN** one reader is dispatched for the main sections and one for each appendix",
        ], judging).isEmpty, "the judging requirement lacks the scenario of a flow with main sections")
        #expect(try SecondReading.specExample("flow-skills", "the readers of a flow with main sections") == Self.wholeFlowRows)
        #expect(try SecondReading.specExample("flow-skills", "the readers of the whole flow") == [Self.appendicesOnlyRow],
                "the rows of a flow with main sections still stand under the scenario of a flow of appendices only")

        let status = try Self.requirement(Self.statusRequirement)
        #expect(Self.absent([
            "#### Scenario: A flow with main sections needs a reading of the main sections",
            "**WHEN** an idea of `FLOW.md` of version 3 stands in its main sections, the flow has one appendix, Appendix A, which holds an idea, and `readers/` holds `v3-read-appendix-A-1.md`",
            "**THEN** the report gives the condition of the sequential reading as holding when `readers/` also holds `v3-read-main-1.md`, and otherwise as not holding, because there is no reading of the main sections",
        ], status).isEmpty, "the status requirement lacks the scenario of a flow with main sections")
        #expect(try SecondReading.specExample("flow-skills", "the sequential reading of a flow with main sections") == Self.mainStatusRows)
        #expect(try SecondReading.specExample("flow-skills", "the sequential reading of version 3") == [Self.appendicesOnlyStatusRow],
                "the rows of a flow with main sections still stand under the scenario of a flow of appendices only")
    }
}
