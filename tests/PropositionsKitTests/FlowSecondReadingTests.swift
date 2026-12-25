import Foundation
import Testing

/// The second reading of the `flow` plugin and of judging a flow (#170): the nine decisions of the
/// maintainer and the seventeen findings of an independent reader. Each test says which decision
/// or finding it holds; the phrases are compared with `FlowPlugin.plain`, so rewrapping a line or
/// marking a name as code does not change whether a phrase is found.
enum SecondReading {
    static let format = FlowPlugin.formatDocument
    static let lastHeading = "## What the records say about a version"

    static func skill(_ name: String) throws -> String {
        try FlowPlugin.read(FlowPlugin.skillsDirectory.appendingPathComponent(name).appendingPathComponent("SKILL.md"))
    }

    static func formatText() throws -> String { try FlowPlugin.read(format) }

    /// The last section of the format document, where the records of a version are described.
    static func lastSection() throws -> String {
        try LedgerSkill.section(try formatText(), from: lastHeading)
    }

    static func judging() throws -> String {
        try LedgerSkill.section(try FlowPlugin.read(FlowPlugin.proofread), from: "\n## Judging a flow\n", to: "\n## ")
    }

    static func sentenceChecker() throws -> String {
        try FlowPlugin.read(FlowPlugin.agentsDirectory.appendingPathComponent("flow-sentence-checker.md"))
    }

    /// The rows, header left out, of the table that follows `##### Example: <title>` in the
    /// specification of `capability`. The delta of an active change is read before the main
    /// specification, so that a change that is not archived yet is compared with what it states.
    static func specExample(_ capability: String, _ title: String) throws -> [[String]] {
        let changes = repositoryRoot.appendingPathComponent("openspec/changes")
        let names = ((try? FileManager.default.contentsOfDirectory(atPath: changes.path)) ?? [])
            .filter { $0 != "archive" && !$0.hasPrefix(".") }.sorted()
        var files = names.map { changes.appendingPathComponent($0).appendingPathComponent("specs/\(capability)/spec.md") }
        files.append(repositoryRoot.appendingPathComponent("openspec/specs/\(capability)/spec.md"))
        for file in files {
            guard let text = try? FlowPlugin.read(file) else { continue }
            let lines = FlowPlugin.lines(text)
            guard let start = lines.firstIndex(of: "##### Example: \(title)") else { continue }
            var table: [String] = []
            for line in lines[(start + 1)...] {
                if line.trimmed.hasPrefix("|") {
                    table.append(line)
                } else if !table.isEmpty || line.hasPrefix("#") {
                    break
                }
            }
            guard let rows = FlowPlugin.tables(table.joined(separator: "\n")).first else { continue }
            return Array(rows.dropFirst())
        }
        throw SpecExampleMissing(capability: capability, title: title)
    }

    struct SpecExampleMissing: Error, CustomStringConvertible {
        let capability: String
        let title: String
        var description: String { "no table follows the Example '\(title)' of the specification \(capability)" }
    }

    /// Whether `text` holds a table whose rows are the rows of the Example, compared cell by cell.
    static func carries(_ text: String, _ capability: String, _ title: String) throws -> Bool {
        let expected = try specExample(capability, title)
        return FlowPlugin.table(in: text, firstColumn: expected.map { $0.first ?? "" }) == expected
    }
}

// MARK: - Decisions of the maintainer

struct FlowSecondReadingDecisionTests {
    /// Decision 2-1: a ledger of 100 propositions or more, or one not in reading order, is
    /// annotated in batches; the skill says 100, not about 100, and the state table says so too.
    @Test func `The batching threshold is 100 or a ledger out of reading order`() throws {
        let annotate = LedgerSkill.flat(try LedgerSkill.text("prop-annotate"))
        #expect(!annotate.contains("about 100"), "prop-annotate still says about 100")
        for phrase in ["A ledger of 100 propositions or more, or one not in reading order, is annotated in batches",
                       "A ledger not in TeX reading order, or one of 100 propositions or more, goes through"] {
            #expect(annotate.contains(phrase), "prop-annotate does not say '\(phrase)'")
        }
        let state = LedgerSkill.flat(try CompositionSkill.sharedText())
        #expect(state.contains("annotates 100 propositions or more, or a ledger not in reading order, in batches"),
                "article-state.md does not give the order of the ledger")
        let guide = try String(contentsOf: repositoryRoot.appendingPathComponent("CLAUDE.md"), encoding: .utf8)
        #expect(!guide.contains("約 100"), "CLAUDE.md still says 約 100")
    }

    // spec-example: article-construction / which path a ledger takes
    // spec-example: article-analysis / short ledgers without sidecars
    @Test func `The specifications give the batching threshold with the order of the ledger`() throws {
        let construction = try SecondReading.specExample("article-construction", "which path a ledger takes")
        #expect(construction.contains(["40 propositions, two of them out of reading order", "in batches, after the ledger is put in reading order"]))
        #expect(construction.contains(["99 propositions in reading order", "in one pass"]))
        let analysis = try SecondReading.specExample("article-analysis", "short ledgers without sidecars")
        #expect(analysis.contains(["40 propositions, two of them out of reading order", "in batches"]))
    }

    /// Decisions 3-1 and 3-2: each line of the report of flow-status gives its condition in the
    /// words of the last section of the format document, and the second gives the exception of a
    /// flow with appendices only.
    @Test func `The report of flow-status gives each condition in the words of the format document`() throws {
        let status = try SecondReading.skill("flow-status")
        let last = FlowPlugin.plain(try SecondReading.lastSection())
        let form = try LedgerSkill.section(status, from: "Conditions of version <n>", to: "Author to decide:")
        var conditions: [String] = []
        for line in FlowPlugin.lines(form) {
            guard let match = line.firstMatch(of: /^([1-4])\. (.+): <holds/) else { continue }
            conditions.append(String(match.output.2))
        }
        #expect(conditions.count == 4, "the report form of flow-status gives \(conditions.count) conditions")
        for condition in conditions {
            let words = FlowPlugin.plain(condition.replacingOccurrences(of: "<n>", with: "N"))
            #expect(last.contains(words), "the last section of docs/FLOW.md does not give the condition '\(condition)'")
        }
        #expect(conditions.count == 4 && FlowPlugin.plain(conditions[1]).contains("a flow with no idea before its first appendix line does not need"),
                "the second line of the report does not give the exception of a flow with appendices only")
        let reports = try LedgerSkill.section(status, from: "## What it reports", to: "## What it guarantees")
        #expect(FlowPlugin.plain(reports).contains(FlowPlugin.plain("a flow with no idea before its first appendix line has no main sections to read")),
                "the second item of What it reports does not give the exception")
    }

    /// Decision 3-2: the sentence of prop-proofread that says what the whole flow is gives the
    /// exception of a flow with appendices only.
    @Test func `The whole flow of prop-proofread allows a flow of appendices only`() throws {
        let reading = try LedgerSkill.section(try SecondReading.judging(), from: "### The sequential reading", to: "\n### ")
        let absent = FlowPlugin.missing([
            "The whole flow is the main sections and every appendix that holds an idea, one reader each; a flow with no idea before its first appendix line has no main sections to read, and its whole flow is its appendices that hold an idea, one reader each",
        ], in: reading)
        #expect(absent.isEmpty, "the sequential reading of prop-proofread lacks \(absent)")
    }

    /// Decision 3-3 (finding 14): the integer of a new report is one more than the largest, in the
    /// three places that name reports, and a gap is shown in an example.
    @Test func `A new report takes one more than the largest integer of its scope`() throws {
        let texts = [("docs/FLOW.md", try SecondReading.formatText()),
                     ("flow-revise", try SecondReading.skill("flow-revise")),
                     ("prop-proofread", try SecondReading.judging())]
        for (name, text) in texts {
            let plain = FlowPlugin.plain(text)
            #expect(plain.contains(FlowPlugin.plain("one more than the largest integer of the reports of that")),
                    "\(name) does not take one more than the largest integer")
            for old in ["one more than the reports of that scope already in readers/",
                        "one more than the reports of that kind and scope already there",
                        "counts the readings of that kind and scope"] {
                #expect(!plain.contains(FlowPlugin.plain(old)), "\(name) still says '\(old)'")
            }
        }
        // A name already given is no longer given again (#170 correction round, item 3):
        // FlowSecondReadingFix1Tests checks that it is taken instead.
    }

    // spec-example: flow-file / the integer of the next report
    @Test func `The format document carries the example of a missing number`() throws {
        let rows = try SecondReading.specExample("flow-file", "the integer of the next report")
        #expect(rows.contains(["`v3-read-K3-K3-2.md` only", "`v3-read-K3-K3-3.md`"]))
        #expect(try SecondReading.carries(try SecondReading.formatText(), "flow-file", "the integer of the next report"),
                "docs/FLOW.md does not carry the example of the integer of the next report")
    }

    /// Decision 3-4: the general rule of judging a flow says that nothing is saved in the cases the
    /// two procedures list.
    @Test func `The general rule of judging names the cases that save nothing`() throws {
        let common = try LedgerSkill.section(try SecondReading.judging(), from: "## Judging a flow", to: "\n### The sequential reading")
        let absent = FlowPlugin.missing([
            "save it and report on it, except in the cases the procedures below list in which nothing is saved",
        ], in: common)
        #expect(absent.isEmpty, "the common part of judging a flow lacks \(absent)")
    }

    /// Decision 3-5: when a finding of severity HIGH counts as answered is written in the last
    /// section of the format document; flow-approve and flow-status refer to it and do not state it.
    /// These phrases were asserted of flow-approve before the decision.
    @Test func `When a finding of severity HIGH is answered is written once, in the format document`() throws {
        let last = try SecondReading.lastSection()
        let absent = FlowPlugin.missing([
            "A finding of severity HIGH in a report under readers/ is answered in two cases only",
            "the position or the point it names was changed after the reading in answer to it",
            "names the report",
            "an entry of DECISIONS.md records the author's word on it",
            "A finding whose position or point was changed after the reading for another reason is not answered by that change",
        ], in: last)
        #expect(absent.isEmpty, "the last section of docs/FLOW.md lacks \(absent)")
        let approve = try SecondReading.skill("flow-approve")
        let stepFour = try LedgerSkill.section(approve, from: "### 4. Collect", to: "\n### ")
        #expect(FlowPlugin.plain(stepFour).contains(FlowPlugin.plain("that is not answered, as the last section of the format document says")),
                "flow-approve does not refer to the format document for an answered finding")
        #expect(!FlowPlugin.plain(approve).contains(FlowPlugin.plain("is answered in two cases only")),
                "flow-approve still states the two cases itself")
        let status = try SecondReading.skill("flow-status")
        #expect(FlowPlugin.plain(status).contains(FlowPlugin.plain("the findings of severity HIGH that are not answered, as the last section of the format document defines it")),
                "flow-status does not refer to the format document for an answered finding")
    }

    // spec-example: flow-file / when a finding of severity HIGH is answered
    @Test func `The specification gives when a finding of severity HIGH is answered`() throws {
        let rows = try SecondReading.specExample("flow-file", "when a finding of severity HIGH is answered")
        #expect(rows.count == 5 && rows.filter { $0.last == "yes" }.count == 2)
    }

    /// Decision 4-1: a missing unit and an unsourced clause are corrections within the version, and
    /// they still give the entry its lines Read again in:.
    // spec-example: flow-skills / what a version accepts
    @Test func `A missing unit and an unsourced clause are corrections within the version`() throws {
        let revise = try SecondReading.skill("flow-revise")
        #expect(try SecondReading.carries(revise, "flow-skills", "what a version accepts"),
                "flow-revise does not carry the table of what a version accepts")
        let absent = FlowPlugin.missing([
            // Round 4 (B12) gives the two kinds a place in the one list of corrections.
            "the addition of a unit that a number lacks, the removal of a clause that no source supports",
            "A correction made after the version's sequential reading gives the entry its lines Read again in: like any other change",
        ], in: revise)
        #expect(absent.isEmpty, "flow-revise lacks \(absent)")
        let format = FlowPlugin.missing([
            "Adding 2 hours for a bare 2 and removing because the harbour was closed from a position whose sources do not give it are corrections of the second and third kinds; they are made within the version, and they give the entry its lines Read again in: like any other change",
        ], in: try SecondReading.formatText())
        #expect(format.isEmpty, "docs/FLOW.md lacks \(format)")
    }

    /// Decision 4-2: both procedures dispatch in the foreground and wait; no wake-up is scheduled.
    @Test(arguments: ["### The sequential reading", "### The sentence check"])
    func `Each judging procedure dispatches in the foreground and waits`(heading: String) throws {
        let part = try LedgerSkill.section(try SecondReading.judging(), from: heading, to: "\n### ")
        let absent = FlowPlugin.missing([
            "Dispatch it in the foreground and wait for it to return before saving what it returns; do not schedule a wake-up for it",
        ], in: part)
        #expect(absent.isEmpty, "\(heading) of prop-proofread lacks \(absent)")
    }

    /// Decision 4-3: an approval stated when the skill is asked for is a row of the table, and the
    /// reply says why the author is asked again.
    // spec-example: flow-skills / replies and whether they approve
    @Test func `An approval stated when the skill is asked for is not recorded`() throws {
        let approve = try SecondReading.skill("flow-approve")
        let rows = try SecondReading.specExample("flow-skills", "replies and whether they approve")
        #expect(rows.count == 6 && rows.last == ["\"I approve this flow.\", in the message that asked for this skill, before version 4 was shown", "no"])
        #expect(try SecondReading.carries(approve, "flow-skills", "replies and whether they approve"),
                "flow-approve does not carry the table of replies of the specification")
        let absent = FlowPlugin.missing([
            "In the first five rows the message is the author's reply after version 4 was shown",
            "The last row shows the first of the five exclusions",
            "When the message that asked for this skill already states approval, say in the same reply that no entry is written for it",
        ], in: approve)
        #expect(absent.isEmpty, "flow-approve lacks \(absent)")
    }
}

// MARK: - Findings of the independent reader

struct FlowSecondReadingFindingTests {
    /// Finding 1: the format document is read first, then the directory is asked for, before any
    /// file of the flow; a directory without FLOW.md stops the skill, which reports in its own form.
    @Test func `flow-status stops at a directory without a flow and reports it`() throws {
        let status = try SecondReading.skill("flow-status")
        let stepOne = try LedgerSkill.section(status, from: "### 1. Read the format", to: "\n### ")
        let absent = FlowPlugin.missing([
            "Step 0 above: the format document is read first",
            "ask for it before reading any file of the flow",
            "Stop here: steps 2 to 5 do not apply, and the report takes the form for a directory without a flow in step 6",
            "Stop here as in the case above",
        ], in: stepOne)
        #expect(absent.isEmpty, "step 1 of flow-status lacks \(absent)")
        let stepSix = try LedgerSkill.section(status, from: "### 6. The next skill", to: "## What this skill is not for")
        #expect(FlowPlugin.missing(["<directory>: there is no flow to report on."], in: stepSix).isEmpty,
                "step 6 of flow-status has no report for a directory without a flow")
    }

    /// Finding 15: one skill is named, the first row that holds, in the order of the table; a
    /// complete version that is not approved names flow:flow-approve alone; a format problem is a
    /// row of its own that the author's word does not leave.
    // spec-example: flow-skills / what is missing and the skill named
    @Test func `flow-status names the skill of the first row that holds`() throws {
        let status = try SecondReading.skill("flow-status")
        let stepSix = try LedgerSkill.section(status, from: "### 6. The next skill", to: "## What this skill is not for")
        #expect(FlowPlugin.missing(["When more than one row holds, name the skill of the first row that holds, in the order of the table"], in: stepSix).isEmpty,
                "flow-status does not say which skill to name when several rows hold")
        let rows = try #require(FlowPlugin.tables(stepSix).first).dropFirst().map { $0.map(FlowPlugin.plain) }
        let order = rows.map { $0.first ?? "" }
        let expected = ["no file of a flow in the directory",
                        "no FLOW.md in the directory, but another file of a flow",
                        "FLOW.md, but no SOURCES.md or no version line as its first line",
                        "a change or an item to do still owed in the files",
                        "version 1 has had no reading, and a source line holds author to decide or a claim with no support given is not yet settled",
                        "no sequential reading of the whole flow for the version",
                        "a reading of the corrections still missing",
                        "a format problem in the files",
                        "the version is complete and does not stand as approved",
                        "the version is complete and stands as approved"].map(FlowPlugin.plain)
        #expect(order == expected, "the rows of the next step are \(order)")
        let approve = rows.first { $0.first == FlowPlugin.plain("the version is complete and does not stand as approved") }
        #expect(approve?.last == FlowPlugin.plain("`flow:flow-approve`"), "a complete version names \(approve?.last ?? "nothing")")
        let format = rows.first { $0.first == FlowPlugin.plain("a format problem in the files") }
        #expect(format != nil && !(format?.last ?? "").contains("author's word"), "a format problem can be left by the author's word: \(format ?? [])")
        let spec = try SecondReading.specExample("flow-skills", "what is missing and the skill named")
        #expect(spec.first == ["an item owed, and the sequential reading", "`flow:flow-revise`"])
    }

    // spec-example: flow-skills / directories without a flow
    // spec-example: flow-skills / the sequential reading of version 3
    @Test func `The specification gives the directories without a flow and a flow of appendices only`() throws {
        let directories = try SecondReading.specExample("flow-skills", "directories without a flow")
        #expect(directories.map { $0.last } == ["`flow:flow-draft`", "no skill"])
        let reading = try SecondReading.specExample("flow-skills", "the sequential reading of version 3")
        #expect(reading.last == ["Appendix A only, with no idea before it", "`v3-read-appendix-A-1.md`", "holds"])
    }

    /// Findings 2, 10 and 11: a reply with the date only keeps the agreement; the files that appear
    /// before writing are named all together; a stop writes nothing and reports so.
    // spec-example: flow-skills / what appeared before writing
    @Test func `flow-draft stops before writing in its own report`() throws {
        let draft = try SecondReading.skill("flow-draft")
        let absent = FlowPlugin.missing([
            "When the author's next reply gives the date and nothing else, the agreement already given stands",
            "has appeared there since step 2, stop: write nothing, say which of them appeared, and name a skill or none as step 2 says, from all the files of a flow the directory then holds",
            "<directory>: nothing was written.",
            "When it stopped in step 2 or step 8, nothing was written",
        ], in: draft)
        #expect(absent.isEmpty, "flow-draft lacks \(absent)")
        for retired in ["say which one appeared, and name a skill or none as step 2 says for a directory that holds it"]
        where FlowPlugin.plain(draft).contains(FlowPlugin.plain(retired)) {
            Issue.record("flow-draft still says '\(retired)'")
        }
        let rows = try SecondReading.specExample("flow-skills", "what appeared before writing")
        #expect(rows.contains(["`FLOW.md` and `SOURCES.md`", "none", "`flow:flow-revise`"]))
    }

    /// Finding 3: the shorter forms of an environment, which the specification now gives, are the
    /// forms of flow-draft.
    // spec-example: flow-skills / the beginning of the position of an environment
    @Test func `The forms of an environment are those of the specification`() throws {
        let draft = try SecondReading.skill("flow-draft")
        let rows = try SecondReading.specExample("flow-skills", "the beginning of the position of an environment")
        #expect(rows.count == 4)
        for row in rows {
            let form = (row.last ?? "").replacingOccurrences(of: "lemma", with: "<environment>")
            #expect(FlowPlugin.missing([form], in: draft).isEmpty, "flow-draft does not give the form \(form)")
        }
        #expect(FlowPlugin.missing(["each further line of the body is a continuation line, two spaces followed by that line as it stands"], in: draft).isEmpty)
    }

    /// Findings 4 and 9: one tag of a version names every change of that version with its entry,
    /// and the rule for the entry a tag names is stated once, for every kind of change.
    @Test func `A tag names every change of its version, each with its entry`() throws {
        let format = try SecondReading.formatText()
        #expect(FlowPlugin.missing(["v3: reworded (2026-12-02, version 3) and moved to K4 (2026-12-02, version 3 (2))",
                                    "A semicolon separates the parts of a source line and is not used inside a tag"], in: format).isEmpty,
                "docs/FLOW.md does not show a tag of two changes")
        let revise = try SecondReading.skill("flow-revise")
        let absent = FlowPlugin.missing([
            "Every tag this skill writes is v<version>: <what changed> (<the heading of the entry that holds the comment>)",
            "when the author repeats in this run an item that an earlier entry recorded, the tag names the earlier entry",
            "extended with and <the later change> (<the heading of its entry>), as the format document shows",
        ], in: revise)
        #expect(absent.isEmpty, "flow-revise lacks \(absent)")
        #expect(!FlowPlugin.plain(revise).contains(FlowPlugin.plain("extended with the later change and its entry")),
                "flow-revise still says 'extended with the later change and its entry'")
    }

    /// Finding 6: two items on one position, and a changed point, are shown in the records.
    @Test func `The records show two items on one position and a changed point`() throws {
        let absent = FlowPlugin.missing([
            "two items on one position are two changes named in its one tag",
            "A changed point, which has no source line, shows it by an item of its own in the Applied: line of an entry headed version N",
        ], in: try SecondReading.lastSection())
        #expect(absent.isEmpty, "the last section of docs/FLOW.md lacks \(absent)")
        #expect(FlowPlugin.missing(["record the change in the entry as an item of its own under Applied:"], in: try SecondReading.skill("flow-revise")).isEmpty,
                "flow-revise does not record a changed point")
    }

    /// Finding 13: the prefix of a position id is fixed when it is created.
    // spec-example: flow-file / positions and the ideas they stand under
    @Test func `The prefix of a position id is fixed when the position is created`() throws {
        let format = try SecondReading.formatText()
        #expect(FlowPlugin.missing(["A position id is formed when the position is created, from the idea it is created in",
                                    "The prefix of a position id does not change afterwards"], in: format).isEmpty)
        #expect(try SecondReading.carries(format, "flow-file", "positions and the ideas they stand under"),
                "docs/FLOW.md does not carry the example of positions and the ideas they stand under")
    }

    /// Finding 11: flow-revise changes nothing in a directory without the flow file or the version.
    // spec-example: flow-skills / what revising finds in the directory
    @Test func `flow-revise changes nothing without the flow file or the version`() throws {
        let stepTwo = try LedgerSkill.section(try SecondReading.skill("flow-revise"), from: "### 2. Read the flow", to: "\n### ")
        let absent = FlowPlugin.missing([
            "When the directory holds no FLOW.md, stop: change no file",
            "When it holds FLOW.md and no SOURCES.md, or a SOURCES.md whose first line is not its version line, stop: change no file, and say that the version cannot be read",
        ], in: stepTwo)
        #expect(absent.isEmpty, "step 2 of flow-revise lacks \(absent)")
        let rows = try SecondReading.specExample("flow-skills", "what revising finds in the directory")
        #expect(rows.count == 3)
    }

    /// Finding 5: prop-proofread reads some lines to route its work, which is not a format check,
    /// and its statement is part of its reply, not of a saved report.
    // spec-example: flow-skills / what the judging skill reads of each file
    @Test func `prop-proofread reads to route its work and says so in its reply`() throws {
        let common = try LedgerSkill.section(try SecondReading.judging(), from: "## Judging a flow", to: "\n### The sequential reading")
        let absent = FlowPlugin.missing([
            "To route its work this skill reads, of the files of a flow, only the version line of SOURCES.md and the field line after it when there is one, the section, appendix and idea lines of FLOW.md and the ids of its position lines, and the headings and the lines Read again in: and Releases: of DECISIONS.md",
            "Reading them does not check their format",
            "That statement is part of this skill's reply to the author; a report saved under readers/ is what the agent returned, unchanged",
        ], in: common)
        #expect(absent.isEmpty, "the common part of judging a flow lacks \(absent)")
        let rows = try SecondReading.specExample("flow-skills", "what the judging skill reads of each file")
        #expect(rows.count == 4)
        // Round 4, B1 and B9: the ids of the position lines and the lines Releases: are read to route.
        // The specification names the field line too once the change of #259 is archived.
        let read = rows.map { ($0.dropFirst().first ?? "").replacingOccurrences(of: "the version line and the field line", with: "the version line") }
        #expect(read == ["the version line", "the section, appendix and idea lines, and the ids of the position lines",
                         "the headings and the lines `Read again in:` and `Releases:`", "nothing"], "\(rows)")
    }

    /// Finding 16: item 5 applies to a sentence that a line Applied: names, not to a comment left
    /// for a later version.
    // spec-example: flow-skills / when item 5 applies
    @Test func `Item 5 applies only to a sentence that a line Applied names`() throws {
        let checker = try SecondReading.sentenceChecker()
        let absent = FlowPlugin.missing([
            "Item 5 applies to a sentence that a line Applied: of the decisions file names as changed",
            "A sentence that an entry names only under To do in version <integer>: holds a comment that has not been applied yet, and item 5 does not apply to it",
        ], in: checker)
        #expect(absent.isEmpty, "flow-sentence-checker lacks \(absent)")
        #expect(!FlowPlugin.plain(checker).contains(FlowPlugin.plain("names as changed or to be changed")),
                "flow-sentence-checker still applies item 5 to a sentence to be changed")
        let rows = try SecondReading.specExample("flow-skills", "when item 5 applies")
        #expect(rows.map { $0.last } == ["applies", "does not apply", "does not apply", "does not apply"])
    }

    /// Finding 17: reading the corrected ideas again asks for no part; a directory without FLOW.md,
    /// or without a version, starts no agent.
    // spec-example: flow-skills / the readings of the corrections
    // spec-example: flow-skills / the readers of the whole flow
    // spec-example: flow-skills / dispatching and saving
    @Test func `Reading the corrections again takes its ranges from the records`() throws {
        let judging = try SecondReading.judging()
        let absent = FlowPlugin.missing([
            "The request \"read the corrected ideas again\" names the sequential reading and leaves the part to the records: do not ask for a part",
            "Run one sequential reading for each name that a line Read again in: of an entry for the current version gives",
            "When the directory of the flow holds no FLOW.md, stop before any agent is dispatched",
            "When SOURCES.md is missing or its first line is not a version line, stop and say so",
        ], in: judging)
        #expect(absent.isEmpty, "judging a flow lacks \(absent)")
        #expect(try SecondReading.specExample("flow-skills", "the readings of the corrections").count == 4)
        // Round 5 (F7): the row of an appendix with no idea moved under a scenario of its own.
        // Round 5 fix (X6): the two rows of a flow with main sections moved under a scenario of their own.
        #expect(try SecondReading.specExample("flow-skills", "the readers of the whole flow").count == 1)
        #expect(try SecondReading.specExample("flow-skills", "dispatching and saving").count == 2)
    }

    /// Findings 7 and 8: the template records the application of version 2, and every tag names an
    /// entry that names its position.
    @Test func `The template records version 2 and each tag names an entry about its position`() throws {
        let decisions = try FlowPlugin.read(FlowPlugin.templates.appendingPathComponent("DECISIONS.md"))
        let sources = try FlowPlugin.read(FlowPlugin.templates.appendingPathComponent("SOURCES.md"))
        var entries: [String: String] = [:]
        var heading: String?
        for line in FlowPlugin.lines(decisions) {
            if line.hasPrefix("## ") {
                heading = String(line.dropFirst(3))
                entries[heading!] = ""
            } else if let heading {
                entries[heading, default: ""] += line + "\n"
            }
        }
        let versionTwo = entries.filter { $0.key.hasSuffix(", version 2") }
        #expect(!versionTwo.isEmpty, "the template decisions file has no entry for version 2")
        let applied = versionTwo.values.joined().split(separator: "\n").filter { $0.contains("Applied:") }.joined()
        #expect(applied.contains("A2.3") && applied.contains("A2.4"), "no entry of version 2 applies A2.3 and A2.4: \(applied)")
        var problems: [String] = []
        for line in FlowPlugin.lines(sources) where line.hasPrefix("- ") {
            let id = String(line.dropFirst(2).prefix { $0 != " " })
            for part in line.split(separator: ";").map({ String($0).trimmed }) where part.wholeMatch(of: /v[0-9]+: .*/) != nil {
                for match in part.matches(of: /\(([0-9]{4}-[0-9]{2}-[0-9]{2}[^()]*(?:\([0-9]+\))?)\)/) {
                    let named = String(match.output.1)
                    guard let body = entries[named] else { problems.append("\(id): '\(named)' is no heading"); continue }
                    if !body.contains(id) { problems.append("\(id): the entry '\(named)' does not name \(id)") }
                }
            }
        }
        #expect(problems.isEmpty, "\(problems.joined(separator: "\n"))")
    }

    /// Finding 7: every tag the format document shows names, for each change, a heading of the form
    /// the decisions section gives.
    @Test func `Every tag the format document shows names well formed headings`() throws {
        let format = try SecondReading.formatText()
        let tags = FlowPlugin.codeTexts(format).map(\.text).filter { $0.firstMatch(of: /v[0-9]+: (reworded|added|moved)/) != nil }
        #expect(!tags.isEmpty)
        var problems: [String] = []
        for text in tags {
            guard let start = text.firstMatch(of: #/v[0-9]+: /#)?.range.lowerBound else { continue }
            let tag = String(text[start...]).split(separator: ";").first.map(String.init) ?? ""
            for change in tag.components(separatedBy: " and ") {
                if change.firstMatch(of: /\([0-9]{4}-[0-9]{2}-[0-9]{2}( [0-9]{2}:[0-9]{2} [+-][0-9]{2}:[0-9]{2})?, version [0-9]+( \([0-9]+\))?\)$/) == nil {
                    problems.append("'\(change)' of '\(text)' names no heading")
                }
            }
        }
        #expect(problems.isEmpty, "\(problems.joined(separator: "\n"))")
    }

    /// Finding 12: the tables of the documents are compared with the tables of the specifications
    /// themselves, not only with copies in the tests.
    // spec-example: flow-file / lines that are and are not in the format
    // spec-example: flow-file / ids that are and are not well formed
    // spec-example: flow-file / lines of the two files side by side
    // spec-example: flow-file / where an id is after a revision
    // spec-example: flow-file / report file names
    @Test(arguments: ["lines that are and are not in the format", "ids that are and are not well formed",
                      "lines of the two files side by side", "where an id is after a revision", "report file names"])
    func `The format document carries the tables of the specification`(title: String) throws {
        #expect(try SecondReading.carries(try SecondReading.formatText(), "flow-file", title), "docs/FLOW.md does not carry the Example '\(title)'")
    }
}
