import Foundation
import Testing

/// Round 4 of #170, part B: the eighteen points that were already in the released text, written
/// under the maintainer's word of 2026-12-03 「沒問題，照著你的方式改就好」. Every rule here is the
/// coordinator's reading. Each test names the point (B1 to B18) it holds; B16, tests that run a
/// skill, is not built, and the change log says why.
struct FlowMainFindingsTests {
    static let correctionList = "the correction of an error of fact, of mathematics or of citation, the addition of a unit that a number lacks, the removal of a clause that no source supports, and a change that answers a finding of a reading of this version"

    static func file(_ rel: String) throws -> String { try FlowPlugin.read(repositoryRoot.appendingPathComponent(rel)) }
    static func format() throws -> String { try SecondReading.formatText() }
    static func requirement(_ capability: String, _ title: String) throws -> String {
        try SecondReadingFix1.specRequirement(capability, title)
    }
    static let decisionsRequirement = "Decisions, reader reports and approvals are kept beside the flow"
    static let judgingRequirement = "Judging a flow belongs to prop-proofread and is done by agents that can only read"
    static let revisionRequirement = "A flow is revised one version at a time"
    static let approvalRequirement = "Only the author's statement in the current message approves a flow"
    static let statusRequirement = "Reporting the state runs nothing and writes nothing"

    // MARK: - B1

    /// B1: a reading whose range no longer exists is released by a line of the entry that ends the
    /// range; condition 3 counts only names that no later entry released.
    // spec-example: flow-file / readings released and readings still owed
    @Test func `B1 a reading whose range left the flow is released`() throws {
        let decisions = try Self.format()
        let absent = FlowPlugin.missing([
            "An entry may also carry lines Releases:, in the form - Releases: <report name>",
            "whose range the change of this entry ends: an idea at an end of the range leaves the flow, the last end of the range now stands before the first, or the two ends of the range now stand in different parts of the flow",
            "The ideas of the released range that are still in the flow count among the changed ideas of this entry",
            "A name that a line Releases: names stays taken: no later line Read again in: gives it again",
            "- Releases: v3-read-K3-K3-1.md",
            "- Read again in: v3-read-K2-K4-1.md",
        ], in: decisions)
        #expect(absent.isEmpty, "the decisions section lacks \(absent)")
        #expect(FlowPlugin.missing(["every report that a line Read again in: of an entry headed version N names, and that no later entry releases, is in readers/"],
                                   in: try SecondReading.lastSection()).isEmpty, "condition 3 counts released names")
        let status = try SecondReading.skill("flow-status")
        #expect(FlowPlugin.missing(["names, and that no later entry releases, is in readers/: <holds",
                                    "A report that a line Releases: of a later entry names is not missing"], in: status).isEmpty,
                "flow-status does not leave released readings out")
        #expect(FlowPlugin.missing(["add a line Releases: naming that report, and count the ideas of that range still in the flow among the changed ideas of this entry"],
                                   in: try SecondReading.skill("flow-revise")).isEmpty, "flow-revise does not write the line Releases:")
        #expect(FlowPlugin.missing(["that no line Releases: of a later entry names, and whose report is not yet in readers/"],
                                   in: try SecondReading.judging()).isEmpty, "prop-proofread reads a released report again")
        #expect(FlowPlugin.missing(["the entry that makes the change SHALL carry a line Releases: that names that report"],
                                   in: try Self.requirement("flow-file", Self.decisionsRequirement)).isEmpty, "the flow-file specification lacks the release")
        let rows = try SecondReading.specExample("flow-file", "readings released and readings still owed")
        #expect(rows.map { $0.last ?? "" } == ["`- Releases: v3-read-K3-K3-1.md`", "`- Releases: v3-read-K3-K5-1.md`", "none", "`- Releases: v3-read-K3-K5-1.md`", "none"], "\(rows)")
    }

    // MARK: - B2, B13

    /// B2: version 1 as flow-draft writes it; B13: the words of a condition end at its first colon.
    @Test func `B2 and B13 the last section reads version 1 and marks where a condition ends`() throws {
        let last = try SecondReading.lastSection()
        let absent = FlowPlugin.missing([
            "The words of each condition are the text of its numbered item below up to the first colon",
            "flow:flow-status gives each condition in its report in its words followed by the first sentence after the colon",
            "Version 1, as flow:flow-draft writes it, is read as follows",
            "that item needs no tag of version 1, and the files show it by what flow:flow-draft wrote and the marks it puts in the source lines",
            "Condition 1 is read for version 1 as for any version, that item excepted",
            "No entry lists an item as to do in version 1",
        ], in: last)
        #expect(absent.isEmpty, "the last section lacks \(absent)")
        // Each line of the report of flow-status begins with the words of its condition.
        let status = try SecondReading.skill("flow-status")
        let form = try LedgerSkill.section(status, from: "Conditions of version <n>", to: "Author to decide:")
        let lines = FlowPlugin.lines(last).filter { $0.firstMatch(of: #/^[1-4]\. /#) != nil }
        #expect(lines.count == 4, "the last section numbers \(lines.count) conditions")
        for line in lines {
            let body = String(line.dropFirst(3))
            let words = String(body[..<(body.firstIndex(of: ":") ?? body.endIndex)])
            #expect(FlowPlugin.plain(form).contains(FlowPlugin.plain(words)), "the report of flow-status does not begin a line with '\(words)'")
        }
        #expect(FlowPlugin.missing(["version 1 as flow:flow-draft writes it and the content of it that is not yet settled included, a flow in an earlier format, where the words of each condition end"],
                                   in: try Self.requirement("flow-file", "The format is written in one document")).isEmpty)
    }

    // MARK: - B3

    // spec-example: flow-skills / parts that hold no idea
    @Test func `B3 a part that holds no idea is not dispatched`() throws {
        #expect(FlowPlugin.missing(["When the part the author names holds no idea (the main sections of a flow with no idea before its first appendix line, or a section or an appendix without ideas), dispatch nothing and save nothing: tell the author that the part holds no idea"],
                                   in: try SecondReading.judging()).isEmpty, "prop-proofread dispatches a part that holds no idea")
        #expect(FlowPlugin.missing(["When the part the author names holds no idea", "no agent SHALL be dispatched and nothing saved, and the reply SHALL say that the part holds no idea"],
                                   in: try Self.requirement("flow-skills", Self.judgingRequirement)).isEmpty)
        let rows = try SecondReading.specExample("flow-skills", "parts that hold no idea")
        #expect(rows.map { $0.last ?? "" } == ["nothing: the part holds no idea", "nothing: the part holds no idea", "nothing: the part holds no idea", "one reader, over `K2` to `K4`"], "\(rows)")
    }

    // MARK: - B4

    // spec-example: flow-skills / directories whose version cannot be read
    @Test func `B4 flow-status and flow-approve stop when the version cannot be read`() throws {
        let status = try SecondReading.skill("flow-status")
        #expect(FlowPlugin.missing([
            "When it holds FLOW.md and no SOURCES.md, or a SOURCES.md whose first line is not its version line, the version cannot be read: say which of the two is lacking",
            "<directory>: the version cannot be read. <It holds FLOW.md and no SOURCES.md. | The first line of SOURCES.md is not a version line.>",
        ], in: status).isEmpty, "flow-status has no guard for a version that cannot be read")
        let approve = try SecondReading.skill("flow-approve")
        #expect(FlowPlugin.missing([
            "When the directory holds no FLOW.md, stop: there is no flow to approve",
            "When it holds FLOW.md and no SOURCES.md, or a SOURCES.md whose first line is not its version line, stop: the version cannot be read; say which of the two is lacking",
            "<directory>: no approval was asked for and none was recorded. <There is no FLOW.md; it holds <the files of a flow it holds>. | It holds FLOW.md and no SOURCES.md. | The first line of SOURCES.md is not a version line.>",
        ], in: approve).isEmpty, "flow-approve has no entry guard")
        #expect(FlowPlugin.missing(["it SHALL say which of the two is lacking, name no skill, read nothing more and report no condition"],
                                   in: try Self.requirement("flow-skills", Self.statusRequirement)).isEmpty)
        #expect(FlowPlugin.missing(["`flow:flow-approve` SHALL stop, ask for no approval, record none, and say which is lacking"],
                                   in: try Self.requirement("flow-skills", Self.approvalRequirement)).isEmpty)
        let rows = try SecondReading.specExample("flow-skills", "directories whose version cannot be read")
        #expect(rows.map { $0.last ?? "" } == ["no skill"], "\(rows)")
        // #179, point 19: each of the two directories stands under the scenario whose condition it meets.
        let line = try SecondReading.specExample("flow-skills", "a first line that is not a version line")
        #expect(line.map { $0.last ?? "" } == ["no skill"], "\(line)")
    }

    // MARK: - B5

    // spec-example: flow-skills / replies of flow:flow-draft that write nothing
    @Test func `B5 flow-draft waiting for the date has a reply of its own`() throws {
        let draft = try SecondReading.skill("flow-draft")
        #expect(FlowPlugin.missing([
            "write none of the four files and ask for it, in the form of step 9 for a draft waiting for its date",
            "When step 8 waits for the date, it has not stopped: nothing is written yet",
            "<directory>: nothing is written yet. The agreement to write the four files stands; the date for the heading of the entry of DECISIONS.md is still to come",
        ], in: draft).isEmpty, "flow-draft has no reply of its own for the wait")
        #expect(FlowPlugin.missing(["its reply SHALL say that the agreement stands and that the date is still to come, distinct from the report of a stop that wrote nothing"],
                                   in: try Self.requirement("flow-skills", "Drafting keeps every claim of the base text")).isEmpty)
        let rows = try SecondReading.specExample("flow-skills", "replies of flow:flow-draft that write nothing")
        #expect(rows.count == 2 && (rows.first?.last ?? "").contains("nothing is written yet"), "\(rows)")
    }

    // MARK: - B6

    // spec-example: flow-skills / the reply after recording the comments
    @Test func `B6 recorded comments have a reply and the range is fixed when the entry is written`() throws {
        let revise = try SecondReading.skill("flow-revise")
        #expect(FlowPlugin.missing([
            "record them only if the author says so, and then reply in the form of step 9 for recorded comments",
            "<directory>: version <n>; no version was started. The comments were recorded in DECISIONS.md, in the entry <heading>, under To do in version <n + 1>; no other file of the flow was changed.",
            "Version <n> still lacks: <each condition that does not hold, with what is missing and the skill that does it>",
            "the lines Read again in: and Releases: that step 6 calls for, taken from the files as step 7 left them",
            "The range of a line Read again in: is fixed when the entry is completed here: a correction made after that is a new entry with its own lines",
        ], in: revise).isEmpty, "flow-revise lacks the record-only reply or the fixed range")
        #expect(FlowPlugin.missing(["The range of a line `Read again in:` SHALL be fixed when its entry is completed",
                                    "it SHALL record them under `To do in version <next>`, change no other file, and reply with the entry that holds them"],
                                   in: try Self.requirement("flow-skills", Self.revisionRequirement)).isEmpty)
        let rows = try SecondReading.specExample("flow-skills", "the reply after recording the comments")
        #expect(rows.count == 2 && (rows.first?.last ?? "").contains("no version was started"), "\(rows)")
    }

    // MARK: - B7, B8

    // spec-example: flow-skills / replies of flow:flow-approve that ask for nothing
    // spec-example: flow-skills / what is computed again before recording
    // spec-example: flow-skills / a condition that no longer holds after the showing
    @Test func `B7 and B8 flow-approve replies to an incomplete version and computes the findings again`() throws {
        let approve = try SecondReading.skill("flow-approve")
        #expect(FlowPlugin.missing([
            "in the form of step 9 for an incomplete version: it says which conditions do not hold and that no approval was asked for, and it gives no SHA-256 value and no list of findings",
            "<directory>: version <n> is not complete; no approval was asked for and none was recorded.",
            "Conditions that do not hold: <each, with what is missing and the skill that does the next thing>",
            "Collect the unanswered HIGH findings again, as in step 4. When the list differs from the one step 6 showed, write no entry",
            "When both values are as shown, the list of unanswered HIGH findings is the one shown, and the four conditions still hold, append one entry",
            "Before it records, it computes the two values and the list of those findings again",
        ], in: approve).isEmpty, "flow-approve lacks the incomplete-version reply or the second collection of findings")
        let form = try LedgerSkill.section(approve, from: "<directory>: version <n> is not complete", to: "```")
        for value in ["FLOW.md: <the SHA-256", "Unanswered HIGH findings"] {
            #expect(!form.contains(value), "the reply for an incomplete version still gives \(value)")
        }
        let rule = try Self.requirement("flow-skills", Self.approvalRequirement)
        #expect(FlowPlugin.missing(["SHALL give no SHA-256 value and no list of findings",
                                    "it SHALL compute the two SHA-256 values and the list of unanswered findings of severity `HIGH` again"], in: rule).isEmpty)
        let computed = try SecondReading.specExample("flow-skills", "what is computed again before recording")
        // Round 5 (F8): a fifth row, a run sent back after the showing that finds the version incomplete.
        // Round 5 fix (X3): that row and the two after it moved under a scenario of their own.
        // #179, point 8: the row in which nothing changed has a scenario of its own.
        #expect(computed.map { $0.last ?? "" } == ["no: shown again", "no: shown again", "no: shown again"], "\(computed)")
        let notShown = try SecondReading.specExample("flow-skills", "a condition that no longer holds after the showing")
        #expect(notShown.map { $0.last ?? "" } == ["no: says that approval was asked for in this run and which condition does not hold, not shown again",
                                                   "no: says which condition, not shown again", "no: says which condition, not shown again"], "\(notShown)")
        let asks = try SecondReading.specExample("flow-skills", "replies of flow:flow-approve that ask for nothing")
        #expect(asks.count == 3, "\(asks)")
    }

    // MARK: - B9

    // spec-example: flow-skills / replies that are and are not finished reports
    @Test func `B9 a report is finished when it is whole`() throws {
        let judging = try SecondReading.judging()
        #expect(FlowPlugin.missing([
            "A sequential-reading report is finished when it ends with its line Read:",
            "A sentence report is finished when every point and every position of the range has its line",
            "When the reply is empty, or lacks the line of a point or a position of the range, it is not a finished report",
            "the section, appendix and idea lines of FLOW.md and the ids of its position lines",
        ], in: judging).isEmpty, "prop-proofread does not say when a report is finished")
        #expect(!FlowPlugin.plain(judging).contains(FlowPlugin.plain("holds no line that gives a point or a position its result")),
                "prop-proofread still saves a sentence report with one line")
        let rows = try SecondReading.specExample("flow-skills", "replies that are and are not finished reports")
        #expect(rows.map { $0.last ?? "" } == ["yes", "no", "yes", "no"], "\(rows)")
    }

    // MARK: - B10, B11

    // spec-example: flow-file / headings of entries of one minute and one version
    // spec-example: flow-file / the changes a tag names
    @Test func `B10 and B11 headings are unique and a tag names items`() throws {
        let decisions = try Self.format()
        #expect(FlowPlugin.missing([
            "Every heading names one entry: when DECISIONS.md already holds an entry with the same date, the same time of day when there is one, and the same version",
            "with a time of day or without one",
            "| ## 2026-11-30 10:15 +08:00, version 2 (2) |",
            "An item of an entry is found by the heading of the entry and the position id, or the idea id and the word point, that it names",
            "Within a tag, and joins two changes only directly after the closing parenthesis of the heading of a change, the outer one when the heading ends with a count",
            "The description of a change, the text before the parenthesis that opens its heading, holds no parenthesised heading",
        ], in: decisions).isEmpty, "the decisions section lacks the unique heading or the item")
        #expect(!FlowPlugin.plain(decisions).contains(FlowPlugin.plain("When the conversation gives no time and DECISIONS.md already holds an entry with the same date and version")),
                "the count is still limited to headings without a time")
        #expect(FlowPlugin.missing(["an item of the entry of DECISIONS.md that records the change, found by the heading of the entry and the position id, or for a point the idea id and the word point, names the report"],
                                   in: try SecondReading.lastSection()).isEmpty)
        let revise = try SecondReading.skill("flow-revise")
        #expect(FlowPlugin.missing(["When DECISIONS.md already holds an entry with the same date, the same time of day when one is given, and the same version",
                                    "The description <what changed> holds no parenthesised heading"], in: revise).isEmpty)
        let rule = try Self.requirement("flow-file", Self.decisionsRequirement)
        #expect(FlowPlugin.missing(["Every heading of `DECISIONS.md` SHALL name one entry",
                                    "An item of an entry SHALL be found by the heading of the entry and the position id",
                                    "the description of a change SHALL hold no parenthesised heading"], in: rule).isEmpty)
        let headings = try SecondReading.specExample("flow-file", "headings of entries of one minute and one version")
        #expect(headings.map { $0.last ?? "" } == ["`## 2026-11-30 10:15 +08:00, version 2`", "`## 2026-11-30 10:15 +08:00, version 2 (2)`", "`## 2026-11-30 10:15 +08:00, version 2 (3)`"])
        let tags = try SecondReading.specExample("flow-file", "the changes a tag names")
        #expect(tags.map { $0.last ?? "" } == ["one", "one: the `and` is inside the description", "two"])
    }

    // MARK: - B12

    /// B12: one list of the corrections a version accepts, the same in four places.
    @Test func `B12 one list of the corrections a version accepts`() throws {
        for (name, text) in [("docs/FLOW.md", try Self.format()),
                             ("flow-revise", try SecondReading.skill("flow-revise")),
                             ("docs/SKILLS.md", try FlowPlugin.read(FlowPlugin.skillTable)),
                             ("the revision requirement", try Self.requirement("flow-skills", Self.revisionRequirement))] {
            #expect(FlowPlugin.missing([Self.correctionList], in: text).isEmpty, "\(name) does not give the list of corrections")
            #expect(!FlowPlugin.plain(text).contains(FlowPlugin.plain("and the four items above")), "\(name) still calls the conditions items to apply")
        }
        let rows = try SecondReading.specExample("flow-skills", "what a version accepts")
        #expect(rows.contains(["a move of `K2.3` after `K2.1` that answers an `ORDER` finding of `v3-read-main-1.md`", "version 3"]), "\(rows)")
    }

    // MARK: - B14, B18

    // spec-example: article-construction / the path of sidecars that exist
    @Test func `B14 and B18 the path of annotation and the exact count`() throws {
        let annotate = try LedgerSkill.text("prop-annotate")
        #expect(FlowPlugin.missing([
            "when the sidecars exist, their tree is in place, and moves and types are the only thing they lack, the moves-only path applies, at any length",
            "Otherwise everything that is missing is done by one full annotation",
            "any other ledger is annotated in one pass",
        ], in: annotate).isEmpty, "prop-annotate does not say which path applies when")
        #expect(!FlowPlugin.plain(annotate).contains(FlowPlugin.plain("So do sidecars whose tree already exists")), "prop-annotate still sends moves to the batched path")
        let rule = try Self.requirement("article-construction", "Each construction request is its own skill")
        #expect(FlowPlugin.missing(["SHALL take its moves-only path", "otherwise it SHALL do everything that is missing by one full annotation"], in: rule).isEmpty)
        let rows = try SecondReading.specExample("article-construction", "the path of sidecars that exist")
        #expect(rows.map { $0.last ?? "" } == ["the moves-only path", "the moves-only path", "one full annotation, in batches", "one full annotation, in one pass", "one full annotation, in one pass", "one full annotation, in one pass"], "\(rows)")
        let state = try Self.file("plugins/propositions/docs/skill-setup/article-state.md")
        #expect(FlowPlugin.missing(["so it is an upper bound of the number of propositions",
                                    "count the propositions that are not retired (records without a \"retired\" key) before choosing the batched path, so that the threshold of 100 is exact"], in: state).isEmpty)
        #expect(!FlowPlugin.plain(state).contains("close enough"), "article-state.md still calls the count close enough")
    }

    // MARK: - B15

    /// B15: each scenario the readers named gets an Example of its own action. The list is closed:
    /// these twenty-one Examples and no other; the twenty-second scenario, "An earlier yes is not an
    /// approval", is rewritten to show flow-approve, below.
    static let newExamples: [(String, String, Int)] = [
        ("flow-file", "a position before and after it is reworded", 2),
        ("flow-file", "the id a new position takes", 3),
        ("flow-file", "an approval entry", 5),
        ("flow-file", "what a skill of the flow plugin holds about the format", 4),
        ("flow-file", "forms of line in the document and in an agent", 3),
        ("flow-file", "how a skill refers to an answered finding", 2),
        ("flow-skills", "the checks in a reply of flow:flow-status", 3),
        ("flow-skills", "the reply after a sequential reading", 2),
        ("flow-skills", "one reading of corrected ideas, routed from the records", 3),
        ("flow-skills", "a transition the base text does not have", 1),
        ("flow-skills", "a lemma of the base text and its position", 4),
        ("flow-skills", "a directory that already holds a flow", 2),
        ("flow-skills", "the task message of a reader", 3),
        ("flow-skills", "a finding line of a reader's report", 1),
        ("flow-skills", "the directory before and after a sequential reading of the main sections", 3),
        ("flow-skills", "one reading, dispatched and saved", 4),
        ("flow-skills", "a refused version 4", 2),
        ("flow-skills", "lines before and after a comment on K3.4", 3),
        ("flow-skills", "the last approval and the files now", 2),
        ("flow-skills", "the last line of a report of flow:flow-status", 2),
        ("article-construction", "the batch steps of a ledger of 300 propositions", 5),
    ]

    @Test(arguments: Self.newExamples.map { "\($0.0) / \($0.1) / \($0.2)" })
    func `B15 a scenario has an Example of its own action`(_ entry: String) throws {
        let parts = entry.components(separatedBy: " / ")
        let rows = try SecondReading.specExample(parts[0], parts[1])
        #expect(rows.count == Int(parts[2]), "the Example \(parts[1]) has \(rows.count) rows")
    }

    /// B15: "An earlier yes is not an approval" shows flow-approve, not flow-status.
    @Test func `B15 an earlier yes is shown with flow-approve`() throws {
        let rule = try Self.requirement("flow-skills", Self.approvalRequirement)
        #expect(FlowPlugin.missing(["and `flow:flow-approve` shows version 4 and the author replies \"continue\""], in: rule).isEmpty)
        #expect(!FlowPlugin.plain(rule).contains(FlowPlugin.plain("today asks for the status of version 4")), "the scenario still shows flow-status")
    }

    /// The forms of line of the Example agree with the document and the agent character for character.
    @Test func `B15 the forms in the Example are those of the document and the agent`() throws {
        let rows = try SecondReading.specExample("flow-file", "forms of line in the document and in an agent")
        let format = try Self.format()
        let reader = try FlowPlugin.read(FlowPlugin.agentsDirectory.appendingPathComponent("flow-reader.md"))
        for row in rows {
            let form = row[1].replacingOccurrences(of: "\\|", with: "|").replacingOccurrences(of: "`", with: "")
            #expect(format.contains(form) || format.contains(form.replacingOccurrences(of: "|", with: "\\|")), "docs/FLOW.md lacks \(form)")
            #expect(reader.contains(form), "flow-reader lacks \(form)")
            #expect(row[1] == row[2], "the two forms of \(row[0]) differ")
        }
    }

    // MARK: - B17

    @Test func `B17 a format problem is reported by a skill that checks the format`() throws {
        let format = try Self.format()
        #expect(!FlowPlugin.plain(format).contains(FlowPlugin.plain("the skill that reads the")), "docs/FLOW.md still gives the format duty to the skill that reads the file")
        #expect(FlowPlugin.missing(["a skill that checks the format of the file reports it with its line number",
                                    "a skill that checks the format of the two files reports K3.8 as having no source line"], in: format).isEmpty)
        for title in ["Ideas and positions carry identifiers that are never reused", "A position has one of nine roles", "Every idea states one point"] {
            let rule = try Self.requirement("flow-file", title)
            #expect(!FlowPlugin.plain(rule).contains(FlowPlugin.plain("the skill that reads the file")), "\(title) still says the skill that reads the file")
            #expect(FlowPlugin.missing(["a skill that checks the format of the file reports"], in: rule).isEmpty, "\(title)")
        }
    }
}
