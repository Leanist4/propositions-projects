import Foundation
import Testing

/// Round 5 of #170, the flow side (Spectra change idd-170-round5-flow): the items a checker found
/// left open after round 4. Every rule pinned here is the coordinator's reading under the
/// maintainer's word of 2026-12-03 「沒問題，照著你的方式改就好」; none is a choice the maintainer
/// made. Each test names the item it holds (F1 to F8).
struct FlowRound5Tests {
    static let reachRequirement = "What no command checks is said in the output"
    static let judgingRequirement = "Judging a flow belongs to prop-proofread and is done by agents that can only read"
    static let revisionRequirement = "A flow is revised one version at a time"
    static let approvalRequirement = "Only the author's statement in the current message approves a flow"
    static let statusRequirement = "Reporting the state runs nothing and writes nothing"
    static let decisionsRequirement = "Decisions, reader reports and approvals are kept beside the flow"

    static func requirement(_ capability: String, _ title: String) throws -> String {
        try SecondReadingFix1.specRequirement(capability, title)
    }
    static func absent(_ phrases: [String], _ text: String) -> [String] { FlowPlugin.missing(phrases, in: text) }
    static func says(_ text: String, _ phrase: String) -> Bool { FlowPlugin.plain(text).contains(FlowPlugin.plain(phrase)) }

    /// The two rows of "what a version accepts" that this round writes.
    static let settledRow = ["the author's words \"Keep the fare out of K4.2; the later request stands.\" after a sentence check reported a conflict on `K4.2`, and `K4.2` already gives no fare",
                             "recorded in version 3; nothing applied"]
    static let unrecordedRow = ["the author's words \"Keep the fare out of K4.2; the later request stands.\" after a sentence check reported a conflict on `K4.2`, `K4.2` gives the fare, and the author does not agree to record the request to drop it",
                                "the settlement recorded in version 3, nothing applied; the request to drop the fare goes to version 4 and is not recorded"]
    static let oldSettledCell = "the author's words \"Keep the fare out of K4.2; the later request stands.\" after a sentence check reported a conflict on `K4.2`"

    // MARK: - F1

    /// F1: words that also ask for a change, when no entry of the run records them, still have
    /// their settling or withdrawing part recorded in an entry of the current version; the request
    /// for a change is recorded only as its own branch says.
    // spec-example: flow-skills / what a version accepts
    @Test func `F1 a settlement that no entry records is recorded in the current version`() throws {
        let revise = try SecondReading.skill("flow-revise")
        let stepThree = try LedgerSkill.section(revise, from: "### 3. A new version", to: "\n### ")
        #expect(Self.absent([
            "When the same words also ask for a change and no entry of this run records those words, the part of them that settles the conflict or withdraws the request is recorded at once in an entry of the current version, as for words that ask for no change",
            "Only the settling or withdrawing words are recorded this way: the request for a change is recorded only as its own branch says, so that a comment the author did not agree to record stays unrecorded",
        ], stepThree).isEmpty, "step 3 of flow-revise does not record a settlement that no entry records")
        let format = try SecondReading.formatText()
        #expect(Self.absent([
            "When the same words also ask for a change and no entry of the run that reads them records them, the part of them that settles the conflict or withdraws the request is recorded at once in an entry of the current version, as for words that ask for no change",
            "Only the settling or withdrawing words are recorded so: the request for a change is recorded only as flow:flow-revise records a request of its kind, so that a comment the author did not agree to record stays unrecorded",
        ], format).isEmpty, "docs/FLOW.md does not record a settlement that no entry records")
        let rule = try Self.requirement("flow-skills", Self.revisionRequirement)
        #expect(Self.absent([
            "When the same words also ask for a change and no entry of the run records those words, the part of them that settles the conflict or withdraws the request SHALL be recorded at once in an entry of the current version, as for words that ask for no change",
            "only the settling or withdrawing words SHALL be recorded so, and the request for a change SHALL be recorded only as the branch of flow:flow-revise that fits it says, so that a comment the author did not agree to record stays unrecorded",
        ], rule).isEmpty, "the revision requirement does not record a settlement that no entry records")
        let rows = try SecondReading.specExample("flow-skills", "what a version accepts")
        #expect(rows.last == Self.unrecordedRow, "the last row of what a version accepts is \(rows.last ?? [])")
        #expect(FlowPlugin.tables(revise).flatMap { $0 }.contains(Self.unrecordedRow), "flow-revise lacks the row of a settlement that no entry records")
    }

    // MARK: - F2

    /// F2: when the position does not meet the request that stands, the words ask for a change;
    /// the row with nothing applied says that K4.2 already gives no fare.
    // spec-example: flow-skills / what a version accepts
    @Test func `F2 a position that does not meet the request that stands asks for a change`() throws {
        let revise = try SecondReading.skill("flow-revise")
        let stepThree = try LedgerSkill.section(revise, from: "### 3. A new version", to: "\n### ")
        #expect(Self.says(stepThree, "When the position does not meet the request that stands, the words ask for a change and take the branch that fits it"),
                "step 3 of flow-revise does not send a position that does not meet the request that stands to a change")
        let rows = try SecondReading.specExample("flow-skills", "what a version accepts")
        #expect(rows.contains(Self.settledRow), "the specification lacks the row with K4.2 already giving no fare: \(rows)")
        #expect(!rows.contains { $0.first == Self.oldSettledCell }, "the specification still gives the settlement row without the fare")
        let table = FlowPlugin.tables(revise).flatMap { $0 }
        #expect(table.contains(Self.settledRow) && !table.contains { $0.first == Self.oldSettledCell },
                "flow-revise does not give the settlement row with K4.2 already giving no fare")
    }

    // MARK: - F3

    /// F3: a finding at a point is answered by a change in the same way as a finding at a position.
    @Test func `F3 a finding at a point is answered by a change`() throws {
        let format = try SecondReading.formatText()
        #expect(Self.says(format, "the item of a position includes the clause of Read as: that names that position, and the item of a point the clause of Read as: that names that point"),
                "docs/FLOW.md does not give the item of a point its clause of Read as:")
        let last = try SecondReading.lastSection()
        #expect(Self.says(last, "The first case holds of a point as of a position: a finding at <idea id> point is answered by a change when the point was changed after the reading in answer to it, that is, when an item of the entry that records the change, found by the heading of the entry, the idea id and the word point, names the report and quotes the question of that finding in the clause of Read as: for that point"),
                "the last section does not answer a finding at a point")
        let rule = try Self.requirement("flow-file", Self.decisionsRequirement)
        #expect(Self.says(rule, "and the item of a position SHALL include the clause of Read as: that names that position, and the item of a point the clause of Read as: that names that point"),
                "the flow-file specification does not give the item of a point its clause of Read as:")
    }

    // MARK: - F4

    /// F4: the entries that one step writes are completed when they are written.
    @Test func `F4 an entry written in one step is completed when it is written`() throws {
        let sentence = "An entry that flow:flow-draft writes, or that flow:flow-revise writes in one step to record comments, is completed when it is written"
        #expect(Self.says(try SecondReading.formatText(), sentence), "docs/FLOW.md does not say when an entry written in one step is completed")
        #expect(Self.says(try Self.requirement("flow-skills", Self.revisionRequirement), sentence),
                "the revision requirement does not say when an entry written in one step is completed")
    }

    // MARK: - F5

    /// F5: one line Supersedes: covers every item of the earlier entry for its position or point.
    @Test func `F5 a line Supersedes withdraws every item of the earlier entry for that position or point`() throws {
        let sentence = "A line Supersedes: replaces, and withdraws, every item of the earlier entry for that position or point"
        #expect(Self.says(try SecondReading.formatText(), sentence), "docs/FLOW.md does not say what one line Supersedes: covers")
        #expect(Self.says(try Self.requirement("flow-skills", Self.revisionRequirement), sentence),
                "the revision requirement does not say what one line Supersedes: covers")
    }

    // MARK: - F6

    /// F6: reading the corrected ideas again runs over the readings still owed.
    @Test func `F6 the readings of the corrections are the readings still owed`() throws {
        let judging = try Self.requirement("flow-skills", Self.judgingRequirement)
        #expect(Self.says(judging, "A request to read the corrected ideas again SHALL be taken as a sequential reading over the ranges of the readings still owed, as plugins/flow/docs/FLOW.md defines them, without asking the author for a part"),
                "the judging requirement does not route the readings of the corrections by the readings still owed")
        #expect(!Self.says(judging, "over the ranges that the lines Read again in: of the entries for the current version name, leaving out a report that a line Releases: of a later entry names"),
                "the judging requirement still routes the readings of the corrections by the lines Read again in:")
        let reach = try Self.requirement("flow-skills", Self.reachRequirement)
        #expect(Self.says(reach, "holds a line Read again in: whose report is not in readers/ and that no line Releases: of a later entry names"),
                "the scenario of routing does not leave out a released reading")
    }

    // MARK: - F7

    static let appendixRow = ["main sections, Appendix A, and Appendix B with no idea", "two: the main sections, Appendix A"]
    static let appendixStatusRow = ["main sections, Appendix A, and Appendix B with no idea", "`v3-read-main-1.md`, `v3-read-appendix-A-1.md`", "holds"]

    /// F7: the two rows about an appendix with no idea stand under scenarios whose WHEN they meet.
    // spec-example: flow-skills / the readers of a flow with an appendix that holds no idea
    // spec-example: flow-skills / the sequential reading of a flow with an appendix that holds no idea
    // spec-example: flow-skills / the readers of the whole flow
    // spec-example: flow-skills / the sequential reading of version 3
    @Test func `F7 an appendix with no idea has scenarios of its own`() throws {
        let judging = try Self.requirement("flow-skills", Self.judgingRequirement)
        #expect(Self.absent([
            "#### Scenario: An appendix with no idea gets no reader",
            "an idea of FLOW.md stands before its first appendix line, the flow has two appendices, Appendix A, which holds an idea, and Appendix B, which holds none, and the author asks for a sequential reading of the whole flow",
            "one reader is dispatched for the main sections and one for Appendix A, none for Appendix B, and the reply names Appendix B and says that it holds no idea",
        ], judging).isEmpty, "the judging requirement lacks the scenario of an appendix with no idea")
        #expect(try SecondReading.specExample("flow-skills", "the readers of a flow with an appendix that holds no idea") == [Self.appendixRow])
        #expect(!(try SecondReading.specExample("flow-skills", "the readers of the whole flow")).contains(Self.appendixRow),
                "the row of an appendix with no idea still stands under the scenario of a flow of appendices only")
        let status = try Self.requirement("flow-skills", Self.statusRequirement)
        #expect(Self.absent([
            "#### Scenario: An appendix with no idea needs no reading",
            "an idea of FLOW.md of version 3 stands before its first appendix line, the flow has two appendices, Appendix A, which holds an idea, and Appendix B, which holds none, and readers/ holds v3-read-main-1.md and v3-read-appendix-A-1.md",
            "the report gives the condition of the sequential reading as holding, and no reading of Appendix B as missing",
        ], status).isEmpty, "the status requirement lacks the scenario of an appendix with no idea")
        #expect(try SecondReading.specExample("flow-skills", "the sequential reading of a flow with an appendix that holds no idea") == [Self.appendixStatusRow])
        #expect(!(try SecondReading.specExample("flow-skills", "the sequential reading of version 3")).contains(Self.appendixStatusRow),
                "the row of an appendix with no idea still stands under the scenario of a flow of appendices only")
    }

    // MARK: - F8

    static let askedRow = ["the two values, and the four conditions hold",
                           "another value of `FLOW.md`, and the four conditions still hold; when the flow is read again to be shown again, the third condition does not hold",
                           "no: says that approval was asked for in this run and which condition does not hold, not shown again"]

    /// F8: a run that step 8 sent back to step 2 asked for approval; when step 3 then finds the
    /// version incomplete, the reply says so and does not say that no approval was asked for.
    // spec-example: flow-skills / what is computed again before recording
    // spec-example: flow-skills / a condition that no longer holds after the showing
    @Test func `F8 a run sent back after showing says that approval was asked for`() throws {
        let approve = try SecondReading.skill("flow-approve")
        let stepThree = try LedgerSkill.section(approve, from: "### 3. Is the version complete?", to: "\n### ")
        #expect(Self.says(stepThree, "When step 8 sent the run back to step 2, approval was asked for in this run: the reply then says that approval was asked for in this run and is not recorded, and which conditions do not hold, and it does not say that no approval was asked for"),
                "step 3 of flow-approve still says that no approval was asked for after step 8 sent the run back")
        let reply = try LedgerSkill.section(approve, from: "### 9. Report", to: "\n## ")
        #expect(Self.says(reply, "When step 3 found the version incomplete after step 8 sent the run back to step 2, the first line is instead"),
                "step 9 of flow-approve lacks the reply of a run sent back")
        #expect(approve.contains("<directory>: version <n> is not complete; approval was asked for in this run and is not recorded."),
                "flow-approve lacks the first line of the reply of a run sent back")
        let rule = try Self.requirement("flow-skills", Self.approvalRequirement)
        #expect(Self.says(rule, "When the flow was shown, a value or the list differed while the four conditions still held, and the version is found incomplete when the flow is read again to be shown again, its reply SHALL say that approval was asked for in this run and is not recorded, and which conditions do not hold, and SHALL NOT say that no approval was asked for"),
                "the approval requirement does not give the reply of a run sent back")
        // Round 5 fix (X3): the row moved, with the two after it, under a scenario of its own.
        let rows = try SecondReading.specExample("flow-skills", "what is computed again before recording")
        let moved = try SecondReading.specExample("flow-skills", "a condition that no longer holds after the showing")
        #expect(rows.count == 4 && !rows.contains(Self.askedRow) && moved.count == 3 && moved.first == Self.askedRow,
                "the row of a run sent back is not the first of a condition that no longer holds: \(moved)")
    }
}
