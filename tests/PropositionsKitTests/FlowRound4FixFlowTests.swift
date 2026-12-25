import Foundation
import Testing

/// Round 4 of #170, the corrections to the flow side after independent readers read the round
/// (Spectra change idd-170-round4-fix-flow). Every rule pinned here is the coordinator's reading
/// under the maintainer's word of 2026-12-03 「沒問題，照著你的方式改就好」; none is a choice the
/// maintainer made. Each test names the finding it holds (L1-1 to L1-7, L2-1 to L2-11).
struct FlowRound4FixFlowTests {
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

    // MARK: - L1-1

    /// L1-1: in the Example of a superseded entry, the request that stands asks for everything the
    /// sentence of the `ok` row states, so that the row agrees with the last branch of item 5.
    // spec-example: flow-skills / a superseded entry is left out
    @Test func `L1-1 the request that stands asks for what the ok row states`() throws {
        let rows = try SecondReading.specExample("flow-skills", "a superseded entry is left out")
        #expect(rows.map { $0.first ?? "" } == Array(repeating: "`2026-12-01, version 2`: add the fare; `2026-12-02, version 3`: give the second ferry's departure time without the fare", count: 3),
                "the entries of the superseded example are \(rows.map { $0.first ?? "" })")
        #expect(rows.first?.last == "`K4.2 \\| ok`" && rows.first?.dropFirst(2).first == "\"The second ferry leaves at 7:10.\"")
        let rule = try Self.requirement("flow-skills", Self.judgingRequirement)
        #expect(Self.absent(["the first for adding the fare and the second for giving the departure time without the fare, and the line Supersedes: of the entry 2026-12-03, version 3"], rule).isEmpty,
                "the scenario of a superseded entry still asks the second entry to drop the fare")
    }

    // MARK: - L1-2, L1-4

    @Test func `L1-2 and L1-4 a finding lists item 5 and an entry without words is in no group`() throws {
        let checker = try SecondReading.sentenceChecker()
        #expect(Self.absent([
            "The line then gives one of the three results below as for any sentence: cannot-tell 5 only when no item fails, and a finding lists every item that does not hold, 5 among them when item 5 does not hold; when item 5 cannot be told and another item fails, the line is the finding of the items that fail, and its note also names what the note of item 5 names",
            "An entry is among the entries that cannot all be met when it gives the author's words for the sentence and belongs to a group of such entries that no one sentence could all meet, while for each entry of the group a sentence could meet the rest; an entry without the author's words is never in such a group",
        ], checker).isEmpty, "flow-sentence-checker lacks the new wording")
        let rule = try Self.requirement("flow-skills", Self.judgingRequirement)
        #expect(Self.absent([
            "when item (5) cannot be told and another item fails, the note also names what the note of item (5) names",
            "An entry is among the entries that cannot all be met when it gives the author's words for the sentence and belongs to a group of such entries that no one sentence could all meet, while for each entry of the group a sentence could meet the rest; an entry without the author's words is never in such a group",
        ], rule).isEmpty, "the specification lacks the new wording")
    }

    // MARK: - L1-3

    /// L1-3: a sentence whose every entry is superseded has no item 5.
    // spec-example: flow-skills / a sentence whose every entry is withdrawn
    // spec-example: flow-skills / when item 5 applies
    @Test func `L1-3 a sentence whose every entry is superseded has no item 5`() throws {
        let checker = try SecondReading.sentenceChecker()
        #expect(Self.says(checker, "A sentence that no line Applied: names has no item 5 to meet, and neither has a sentence for which a later entry supersedes every entry whose line Applied: names it"),
                "flow-sentence-checker does not say that a sentence whose every entry is superseded has no item 5")
        let format = try SecondReading.formatText()
        #expect(Self.says(format, "For that position or point, item 5 of the sentence check then leaves the earlier entry out, and when no entry naming that position or point under Applied: remains, item 5 does not apply to it"),
                "docs/FLOW.md does not say when item 5 no longer applies")
        let rule = try Self.requirement("flow-skills", Self.judgingRequirement)
        #expect(Self.absent([
            "Item (5) does not apply to a sentence when every entry whose line Applied: names it is superseded for that sentence by a later line Supersedes:; such a sentence is treated as one that no line Applied: names",
            "A withdrawn request does not by itself ask the sentence to undo the change: asking for that is a new comment, recorded with its own line Applied: or To do in version <integer>:",
            "#### Scenario: A sentence whose every entry is withdrawn has no item 5",
        ], rule).isEmpty, "the specification lacks the case of a withdrawn sentence")
        let rows = try SecondReading.specExample("flow-skills", "a sentence whose every entry is withdrawn")
        #expect(rows.map { $0.last ?? "" } == ["`K4.2 \\| ok`", "`K4.2 \\| ok`"], "\(rows)")
        #expect(rows.map { $0.dropFirst(2).first ?? "" } == ["\"The fare of the second ferry is 40 crowns.\"", "\"The second ferry leaves at 7:10.\""], "\(rows)")
        let applies = try SecondReading.specExample("flow-skills", "when item 5 applies")
        #expect(applies.last == ["a line `Applied:` names `K2.3` only in entries that a later line `Supersedes:` replaces for `K2.3`", "does not apply"], "\(applies)")
    }

    // MARK: - L1-3, L1-5

    @Test func `L1-3 and L1-5 the summary of item 5 in prop-proofread names both causes and the withdrawn sentence`() throws {
        let judging = try SecondReading.judging()
        #expect(Self.says(judging, "leaving out an entry that a later entry's Supersedes: replaces for that sentence, and a sentence whose every such entry is superseded has no item 5; entries that cannot all be met, or an entry with no words of the author for its change, give cannot-tell 5 unless an item fails; the agent propositions:flow-sentence-checker gives the full order"),
                "the summary of item 5 lacks the second cause of cannot-tell 5 or the withdrawn sentence")
    }

    // MARK: - L1-6

    /// L1-6: words that settle a conflict or withdraw a request, and ask for no change, are
    /// recorded at once in an entry of the current version.
    // spec-example: flow-skills / what a version accepts
    @Test func `L1-6 a settlement is recorded in the current version`() throws {
        let revise = try SecondReading.skill("flow-revise")
        #expect(Self.absent([
            "The author's words settle a conflict that a sentence check reported, or withdraw a request that an earlier entry recorded, and ask for no change: record them at once, in an entry of the current version that carries its lines Supersedes: and Applied: none, with the reason when the position already meets the request that stands",
            "Skip step 4; no new version is started and the version line stays",
            "the change takes the branch of this list that fits it, the entry that records the words carries the lines Supersedes:",
            "Words that settle a conflict a sentence check reported, or withdraw a request, are recorded in an entry of the current version. When they ask for no change, nothing is applied",
            "The entry is the one that records those words; when they ask for no change, it is an entry of the current version, as step 3 says",
        ], revise).isEmpty, "flow-revise does not route a settlement to the current version")
        let stepThree = try LedgerSkill.section(revise, from: "### 3. A new version", to: "\n### ")
        let settle = FlowPlugin.plain(stepThree).range(of: FlowPlugin.plain("and ask for no change: record them at once"))
        let other = FlowPlugin.plain(stepThree).range(of: FlowPlugin.plain("Any other comment during a version goes to the next version"))
        #expect(settle != nil && other != nil && settle!.lowerBound < other!.lowerBound, "the branch of a settlement does not come before the branch of any other comment")
        // Round 5 (F2): the row says that K4.2 already gives no fare.
        let row = ["the author's words \"Keep the fare out of K4.2; the later request stands.\" after a sentence check reported a conflict on `K4.2`, and `K4.2` already gives no fare", "recorded in version 3; nothing applied"]
        #expect(FlowPlugin.tables(revise).flatMap { $0 }.contains(row), "flow-revise lacks the row of a settlement")
        #expect(try SecondReading.specExample("flow-skills", "what a version accepts").contains(row), "the specification lacks the row of a settlement")
        let format = try SecondReading.formatText()
        #expect(Self.says(format, "The entry that carries it is the entry that records those words; when the words ask for no change, it is an entry of the current version that records Applied: none"),
                "docs/FLOW.md does not say which entry carries the line Supersedes:")
        let rule = try Self.requirement("flow-skills", Self.revisionRequirement)
        #expect(Self.absent([
            "The author's comments on a version SHALL go to the next version unless the author says to apply one at once, or the comment settles a conflict or withdraws a request, which SHALL be recorded in an entry of the current version whether or not the same words also ask for a change",
            "flow:flow-revise SHALL record it in the entry that records those words, which for words that ask for no change is a new entry of the current version, by a line Supersedes: that names the earlier entry by its heading and the position or point, written only from the author's words, and SHALL NOT change or remove the earlier entry",
            "the new entry, headed with the current version, carries a line Supersedes: only when the author's words say which request stands or withdraw one",
        ], rule).isEmpty, "the revision requirement does not route a settlement to the current version")
    }

    // MARK: - L1-7

    // spec-example: flow-skills / lines of a sentence report
    @Test func `L1-7 the line of an entry without words names its heading`() throws {
        let line = "K3 point | cannot-tell 5 | Applied: names it as changed; 2026-12-01, version 2 gives no words of the author for that change"
        let checker = try SecondReading.sentenceChecker()
        #expect(checker.contains(line), "flow-sentence-checker does not name the heading in the K3 line")
        #expect(!Self.says(checker, "no entry gives the author's words for that change"), "flow-sentence-checker still gives the K3 line without a heading")
        let rows = try SecondReading.specExample("flow-skills", "lines of a sentence report")
        #expect(rows.last == ["a point that a line `Applied:` names as changed, when the one entry that names it gives no words of the author for that change",
                              "`K3 point \\| cannot-tell 5 \\| Applied: names it as changed; 2026-12-01, version 2 gives no words of the author for that change`"], "\(rows.last ?? [])")
    }

    // MARK: - L2-1

    // spec-example: flow-skills / the readers of a flow with an appendix that holds no idea
    // spec-example: flow-skills / the sequential reading of a flow with an appendix that holds no idea
    @Test func `L2-1 an appendix with no idea needs no reading`() throws {
        let last = try SecondReading.lastSection()
        #expect(Self.absent([
            "and a report v<version>-read-appendix-<letter>-<integer>.md for each appendix of FLOW.md that holds an idea",
            "a flow with no idea before its first appendix line needs no main report, and an appendix with no idea needs no report",
        ], last).isEmpty, "condition 2 still asks for a report of an appendix with no idea")
        let status = try SecondReading.skill("flow-status")
        #expect(Self.absent([
            "a report v<version>-read-appendix-<letter>-<integer>.md for each appendix of FLOW.md that holds an idea: <holds",
            "a flow with no idea before its first appendix line has no main sections to read, and its appendices are the whole flow; an appendix with no idea needs no reading",
            "a sequential reading of the main sections, unless the flow has none, and of each appendix that holds an idea",
        ], status).isEmpty, "flow-status still asks for a reading of an appendix with no idea")
        let judging = try SecondReading.judging()
        #expect(Self.absent([
            "When the author asks for the whole flow, the same holds for each of its parts: a part that holds no idea gets no reader, and the reply names it and says that it holds no idea",
            "The whole flow is the main sections and every appendix that holds an idea, one reader each; a flow with no idea before its first appendix line has no main sections to read, and its whole flow is its appendices that hold an idea, one reader each",
        ], judging).isEmpty, "prop-proofread dispatches a reader for an appendix with no idea")
        #expect(Self.absent(["A sequential reading of the whole flow SHALL dispatch one reader for each part that holds an idea: the main sections when an idea stands before the first appendix line, and each appendix that holds an idea; a part with no idea SHALL get no reader, and the reply SHALL name it and say that it holds no idea"],
                            try Self.requirement("flow-skills", Self.judgingRequirement)).isEmpty)
        #expect(Self.absent(["needs no reading of main sections and that an appendix with no idea needs no reading"],
                            try Self.requirement("flow-skills", Self.statusRequirement)).isEmpty)
        // Round 5 (F7): the two rows stand under scenarios of their own.
        let readers = try SecondReading.specExample("flow-skills", "the readers of a flow with an appendix that holds no idea")
        #expect(readers.contains(["main sections, Appendix A, and Appendix B with no idea", "two: the main sections, Appendix A"]), "\(readers)")
        let reading = try SecondReading.specExample("flow-skills", "the sequential reading of a flow with an appendix that holds no idea")
        #expect(reading.contains(["main sections, Appendix A, and Appendix B with no idea", "`v3-read-main-1.md`, `v3-read-appendix-A-1.md`", "holds"]), "\(reading)")
    }

    // MARK: - L2-2, L2-5

    static let threeEnds = "an idea at an end of the range leaves the flow, the last end of the range now stands before the first, or the two ends of the range now stand in different parts of the flow"
    static let owed = "A reading is owed when a line Read again in: of an entry for the version gives its name, no line Releases: of a later entry names it, and its report is not in readers/"

    // spec-example: flow-file / readings released and readings still owed
    // spec-example: flow-skills / a refused version 4
    @Test func `L2-2 and L2-5 a range across two parts is released and a released reading is not owed`() throws {
        let format = try SecondReading.formatText()
        #expect(Self.absent([Self.owed, "A line Releases: names a reading that is owed and whose range the change of this entry ends: " + Self.threeEnds],
                            format).isEmpty, "docs/FLOW.md lacks the reading owed or the third way a range ends")
        let revise = try SecondReading.skill("flow-revise")
        #expect(Self.absent([
            "no sequential reading of the whole flow, or a reading still owed, that is, one that a line Read again in: of an entry for the version gives, that no line Releases: of a later entry names, and whose report is not yet in readers/",
            "| propositions:prop-proofread for the sequential reading of version n, or for each reading still owed>",
            "When the change ends the range of a reading still owed, one that a line Read again in: of an earlier entry for this version gives, that no line Releases: of a later entry names, and whose report is not in readers/, because an idea at an end of the range leaves the flow, the last end now stands before the first, or the two ends now stand in different parts of the flow",
        ], revise).isEmpty, "flow-revise lists a released reading or misses the third way a range ends")
        let status = try SecondReading.skill("flow-status")
        #expect(Self.absent([
            "each reading named by a line Read again in: that no line Releases: of a later entry names and whose report is not in readers/",
            "does not hold: each report named by a line Read again in: that no later entry releases and that is not in readers/",
        ], status).isEmpty, "flow-status lists a released reading as missing")
        let judging = try SecondReading.judging()
        #expect(Self.says(judging, "A later entry releases such a report by a line Releases: <report name> when the change it records ends the range: " + Self.threeEnds),
                "prop-proofread does not give the three ways a range ends")
        #expect(!Self.says(judging, "when its range no longer exists in FLOW.md"), "prop-proofread still says the range no longer exists")
        let file = try Self.requirement("flow-file", Self.decisionsRequirement)
        #expect(Self.absent([
            "A reading SHALL be owed when a line Read again in: of an entry for the version gives its name, no line Releases: of a later entry names it, and its report is not in readers/",
            "When a change ends the range of a reading that is owed, because " + Self.threeEnds + ", the main sections being one part and each appendix another",
        ], file).isEmpty, "the flow-file specification lacks the reading owed or the third way")
        #expect(Self.absent(["When a change ends the range of a reading that is still owed, one that a line Read again in: of an earlier entry for the version gives, that no line Releases: of a later entry names, and whose report is not in readers/"],
                            try Self.requirement("flow-skills", Self.revisionRequirement)).isEmpty)
        let released = try SecondReading.specExample("flow-file", "readings released and readings still owed")
        #expect(released.contains(["`v3-read-K3-K5-1.md`", "moved idea `K5` into Appendix A, so that the two ends of the range stand in different parts", "`- Releases: v3-read-K3-K5-1.md`"]), "\(released)")
        #expect(released.contains(["`v3-read-K3-K5-1.md`, which an entry before the later one already released", "removed the positions of `K3`, so that `K3` left the flow", "none"]), "\(released)")
        let refused = try SecondReading.specExample("flow-skills", "a refused version 4")
        #expect(refused.last == ["an entry headed version 3 carries `- Read again in: v3-read-K3-K3-1.md`, a later entry carries `- Releases: v3-read-K3-K3-1.md` and `- Read again in: v3-read-K2-K4-1.md`, and `readers/` holds neither", "`Missing: the reading v3-read-K2-K4-1.md (propositions:prop-proofread)`"], "\(refused)")
    }

    // MARK: - L2-3, L2-6

    // spec-example: flow-file / when a finding of severity HIGH is answered
    @Test func `L2-3 and L2-6 an item is found, and an answer quotes the question`() throws {
        let format = try SecondReading.formatText()
        #expect(Self.absent([
            "An item of an entry is found by the heading of the entry and the position id, or the idea id and the word point, that it names; the item of a position includes the clause of Read as: that names that position",
            "An entry can hold more than one item for one position or point: a tag tells them apart by the description of each change before its heading, a changed point is shown by each of its items, and a finding of severity HIGH is answered by a change when any item found so names the report and quotes the question of that finding",
            "Read as:, in the clause for each position the corrections change, names the report they answer when they answer one and quotes the question of each finding of severity HIGH of that report at that position that the change answers",
            "answering v3-read-main-1.md: \"Which page gives the date of the withdrawal?\"",
        ], format).isEmpty, "docs/FLOW.md does not find items or quote the question")
        #expect(!Self.says(format, "An item of an entry is identified by"), "docs/FLOW.md still says an item is identified")
        let last = try SecondReading.lastSection()
        #expect(Self.absent([
            "that is, an item of the entry of DECISIONS.md that records the change, found by the heading of the entry and the position id, or for a point the idea id and the word point, names the report and quotes the question of that finding in the clause of Read as: for that position or point",
            "A finding whose position or point was changed after the reading for another reason is not answered by that change, and neither is a finding whose question no such clause quotes",
        ], last).isEmpty, "the last section does not answer a finding by the quoted question")
        #expect(!Self.says(last, "the tag of that change on the position's source line, or"), "the last section still lets a tag answer a finding")
        #expect(Self.says(try SecondReading.skill("flow-revise"), "When the corrections answer a reading, name its report under Read as:, in the clause for each position they change, and quote there the question of each finding of severity HIGH of that report at that position that the change answers"),
                "flow-revise does not quote the question")
        let rule = try Self.requirement("flow-file", Self.decisionsRequirement)
        #expect(Self.absent([
            "An item of an entry SHALL be found by the heading of the entry and the position id, or the idea id and the word point, that it names, and the item of a position SHALL include the clause of Read as: that names that position",
            "a finding of severity HIGH is answered by a change when any item found so names the report and quotes the question of that finding in its clause of Read as:; a finding whose question no such clause quotes is not answered by that change",
        ], rule).isEmpty, "the flow-file specification does not find items or quote the question")
        let rows = try SecondReading.specExample("flow-file", "when a finding of severity HIGH is answered")
        #expect(rows.first == ["the clause of `Read as:` for `K3.4` in the entry that records its rewording after the reading names `v3-read-main-1.md` and quotes the finding's question", "yes"], "\(rows)")
        #expect(rows.contains(["the report holds two `HIGH` findings at `K3.4`, and the clause quotes the question of one", "only that one"]), "\(rows)")
    }

    // MARK: - L2-4, L2-8

    // spec-example: flow-skills / what is computed again before recording
    // spec-example: flow-skills / a condition that no longer holds after the showing
    @Test func `L2-4 and L2-8 flow-approve reads the records again and replies to a condition that no longer holds`() throws {
        let approve = try SecondReading.skill("flow-approve")
        #expect(Self.absent([
            "Read the reports in readers/, and judge each against the DECISIONS.md read with them",
            "Read SOURCES.md, REMOVED.md, DECISIONS.md and the reports in readers/ again, and list readers/ again; what follows uses what was just read",
            "From the same reading, decide the four conditions of step 3 once more",
            "in the form of step 9: its line Approval recorded in APPROVALS.md gives no, says that approval was asked for and is not recorded because that condition no longer holds, and gives what is missing and the skill that does the next thing, with the two values as shown; do not ask again",
            "Before it records, it computes the two values and the list of those findings again, from the records read again",
        ], approve).isEmpty, "flow-approve does not read the records again before recording")
        #expect(!Self.says(approve, "Besides the two values, read the records again"), "flow-approve still reads the records after collecting the findings")
        let rule = try Self.requirement("flow-skills", Self.approvalRequirement)
        #expect(Self.absent([
            "When the version is found incomplete before the flow is shown, its reply SHALL say which conditions do not hold and that no approval was asked for",
            "Before it records, it SHALL read SOURCES.md, REMOVED.md, DECISIONS.md and the reports in readers/ again",
            "the list from what it read again, and SHALL decide the four conditions again from it",
            "when a condition no longer holds, it SHALL write no entry, ask nothing again, and say that approval was asked for and which condition no longer holds",
        ], rule).isEmpty, "the approval requirement does not read the records again or reply to a condition that no longer holds")
        let rows = try SecondReading.specExample("flow-skills", "what is computed again before recording")
        #expect(rows.contains(["the two values, and one unanswered `HIGH` finding at `K4.2`", "the same two values, and no unanswered `HIGH` finding, because a new entry of `DECISIONS.md` records the author's word on it", "no: shown again"]), "\(rows)")
        // Round 5 fix (X3): the rows of a condition that no longer holds moved under a scenario of their own.
        #expect(rows.last == ["the two values, and one unanswered `HIGH` finding at `K4.2`", "the same two values, and no unanswered `HIGH` finding, because a new entry of `DECISIONS.md` records the author's word on it", "no: shown again"], "\(rows)")
        let notShown = try SecondReading.specExample("flow-skills", "a condition that no longer holds after the showing")
        #expect(notShown.last == ["the two values, and the four conditions hold", "the same two values, and the second condition no longer holds", "no: says which condition, not shown again"], "\(notShown)")
    }

    // MARK: - L2-7

    @Test func `L2-7 an entry is begun and completed by one run`() throws {
        let format = try SecondReading.formatText()
        #expect(Self.absent([
            "An entry is written by one run of a skill: flow:flow-revise begins it, with its heading, the author's words and Read as:, before the flow is changed, and completes it, with its other fields and its lines Read again in: and Releases:, at the end of that run",
            "Once completed, an entry is never changed or removed: an earlier request stops counting only through a later line Supersedes:",
        ], format).isEmpty, "docs/FLOW.md does not say when an entry is written")
        #expect(!Self.says(format, "An entry is never changed or removed once written"), "docs/FLOW.md still says once written")
        let revise = try SecondReading.skill("flow-revise")
        #expect(Self.absent([
            "It does not change or remove a completed entry of DECISIONS.md",
            "this begins the entry, which step 8 completes",
            "The range of a line Read again in: is fixed when the entry is completed here: a correction made after that is a new entry with its own lines",
        ], revise).isEmpty, "flow-revise does not begin and complete an entry")
        #expect(!Self.says(revise, "is fixed when the entry is written here"), "flow-revise still fixes the range when the entry is written")
        #expect(Self.absent([
            "The range of a line Read again in: SHALL be fixed when its entry is completed, at the end of the run that began it",
            "flow:flow-revise SHALL NOT change or remove a completed entry",
        ], try Self.requirement("flow-skills", Self.revisionRequirement)).isEmpty)
    }

    // MARK: - L2-9

    @Test func `L2-9 condition 1 is read for version 1 as for any version`() throws {
        let last = try SecondReading.lastSection()
        #expect(Self.absent([
            "Condition 1 is read for version 1 as for any version, that item excepted: each Applied: item of a later entry headed version 1, a change made within version 1, is shown in the files unless the author has left it",
            "No entry lists an item as to do in version 1, since no entry precedes it and flow:flow-revise records each item to do under the version after the current one",
        ], last).isEmpty, "the last section reads condition 1 for version 1 apart")
        #expect(!Self.says(last, "Condition 1 holds for version 1 when nothing is listed as to do in version 1 that the files do not show"))
    }

    // MARK: - L2-10

    // spec-example: flow-skills / an item to do that the author withdrew
    @Test func `L2-10 a withdrawn item to do is not applied`() throws {
        #expect(Self.says(try SecondReading.skill("flow-revise"), "An item that the author's words withdraw by a line Supersedes:, in this run's entry or in an earlier one, is not applied: name it under Not applied, and why: with the heading of the entry that quotes the withdrawal; it counts as left, not owed"),
                "flow-revise applies a withdrawn item")
        #expect(Self.says(try SecondReading.formatText(), "When the line withdraws an item that the earlier entry recorded under To do in version <integer>:, the withdrawal is the author's word to leave that item, in the sense of conditions 1 and 4: the version does not apply it"),
                "docs/FLOW.md does not say a withdrawal leaves the item")
        let rule = try Self.requirement("flow-skills", Self.revisionRequirement)
        #expect(Self.absent([
            "A queued item that such a line withdraws SHALL NOT be applied; flow:flow-revise SHALL name it under Not applied, and why: with the heading of the entry that quotes the withdrawal, and it counts as left by the author's word",
            "#### Scenario: A withdrawn item to do is not applied",
        ], rule).isEmpty, "the revision requirement applies a withdrawn item")
        let rows = try SecondReading.specExample("flow-skills", "an item to do that the author withdrew")
        #expect(rows.map { $0.dropFirst().first ?? "" } == ["unchanged", "gives the fare"], "\(rows)")
        #expect(rows.map { $0.last ?? "" } == ["`add the fare to K4.2 (2026-12-01, version 2): withdrawn in 2026-12-02 09:10 +08:00, version 2`", "none"], "\(rows)")
    }

    // MARK: - L2-11

    @Test func `L2-11 the requirement says what the reply gives when nothing is saved`() throws {
        let rule = try Self.requirement("flow-skills", Self.judgingRequirement)
        #expect(Self.says(rule, "For a reply that examined nothing, the reply to the author SHALL give the reason the agent gave; for an empty reply or a reply that is not a finished report, it SHALL show the author what came back and say that the reading, or the check, is to be run again"),
                "the judging requirement does not say what the reply gives")
        let judging = try SecondReading.judging()
        #expect(Self.absent(["say that the reading is to be run again", "say that the check is to be run again"], judging).isEmpty)
    }
}
