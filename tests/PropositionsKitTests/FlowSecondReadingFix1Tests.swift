import Foundation
import Testing

/// The corrections made after two readers read the change for the second reading (#170). Each
/// test names the item of the correction round it holds; the phrases are compared with
/// `FlowPlugin.plain`, as in `FlowSecondReadingTests`.
enum SecondReadingFix1 {
    /// The text of `### Requirement: <title>` in the specification of `capability`: from the delta
    /// of an active change when one holds it, otherwise from the main specification.
    static func specRequirement(_ capability: String, _ title: String) throws -> String {
        let changes = repositoryRoot.appendingPathComponent("openspec/changes")
        let names = ((try? FileManager.default.contentsOfDirectory(atPath: changes.path)) ?? [])
            .filter { $0 != "archive" && !$0.hasPrefix(".") }.sorted()
        var files = names.map { changes.appendingPathComponent($0).appendingPathComponent("specs/\(capability)/spec.md") }
        files.append(repositoryRoot.appendingPathComponent("openspec/specs/\(capability)/spec.md"))
        let heading = "### Requirement: \(title)"
        for file in files {
            guard let text = try? FlowPlugin.read(file) else { continue }
            let lines = FlowPlugin.lines(text)
            guard let start = lines.firstIndex(of: heading) else { continue }
            var block: [String] = []
            for line in lines[start...] {
                if !block.isEmpty && (line.hasPrefix("### Requirement:") || line.trimmed == "---" || line.hasPrefix("## ")) { break }
                block.append(line)
            }
            return block.joined(separator: "\n")
        }
        throw RequirementMissing(capability: capability, title: title)
    }

    struct RequirementMissing: Error, CustomStringConvertible {
        let capability: String
        let title: String
        var description: String { "no requirement '\(title)' in the specification \(capability)" }
    }

    /// The section of `CHANGELOG.md` for 0.24.1, the release that carries the changes of issue 170.
    static func release0241() throws -> String {
        try LedgerSkill.section(try FlowPlugin.read(repositoryRoot.appendingPathComponent("CHANGELOG.md")),
                                from: "\n## [0.24.1]", to: "\n## [")
    }

    static func readersSection() throws -> String {
        try LedgerSkill.section(try SecondReading.formatText(), from: "## Readers' reports", to: "\n## ")
    }

    static func decisionsSection() throws -> String {
        try LedgerSkill.section(try SecondReading.formatText(), from: "## The decisions file", to: "\n## ")
    }
}

struct FlowSecondReadingFix1Tests {
    /// Item 1: the older scenario of flow-status agrees with the first-match order.
    // spec-example: flow-skills / a version with no sequential reading
    @Test func `The scenario that names prop-proofread excludes an owed item`() throws {
        let requirement = try SecondReadingFix1.specRequirement("flow-skills", "Reporting the state runs nothing and writes nothing")
        #expect(FlowPlugin.missing(["finds that the version owes no change and no item and has had no sequential reading"], in: requirement).isEmpty,
                "the scenario 'The next skill is named, not run' does not exclude an owed item")
        let rows = try SecondReading.specExample("flow-skills", "a version with no sequential reading")
        #expect(rows == [["owes no change and no item", "`propositions:prop-proofread`"], ["still owes an item", "`flow:flow-revise`"]])
    }

    /// Item 2: saving a report under the name a line `Read again in:` gives is not a new name, in the
    /// three places that state the rule for a new name.
    // spec-example: flow-file / the name a reading is saved under
    @Test func `A reserved name is not allocated again`() throws {
        let places = [("docs/FLOW.md", try SecondReadingFix1.readersSection()),
                      ("prop-proofread", try SecondReading.judging()),
                      ("flow-file", try SecondReadingFix1.specRequirement("flow-file", "Decisions, reader reports and approvals are kept beside the flow"))]
        for (name, text) in places {
            #expect(FlowPlugin.missing(["saved under the name that line gives", "that is not a new name"], in: text).isEmpty,
                    "\(name) does not say that a reserved name is not a new name")
        }
        let rows = try SecondReading.specExample("flow-file", "the name a reading is saved under")
        #expect(rows.contains { $0.last == "`v3-read-K3-K3-1.md`" && ($0.first ?? "").contains("answers a line") })
    }

    /// Item 3: a name a line `Read again in:` gives is taken; no two lines share a name; a computed
    /// name taken at saving is computed again. The coordinator's reading, not the maintainer's.
    // spec-example: flow-file / the integer of the next report
    @Test func `A name already given by a line is taken and never shared`() throws {
        let format = try SecondReading.formatText()
        let revise = try SecondReading.skill("flow-revise")
        let judging = try SecondReading.judging()
        for (name, text) in [("docs/FLOW.md", format), ("flow-revise", revise)] {
            #expect(!FlowPlugin.plain(text).contains(FlowPlugin.plain("given again: one reading made after both changes answers both lines")),
                    "\(name) still shares a pending name")
            #expect(FlowPlugin.missing(["no two lines Read again in: give the same name"], in: text).isEmpty,
                    "\(name) does not say that no two lines give the same name")
        }
        #expect(!FlowPlugin.plain(judging).contains(FlowPlugin.plain("even when two lines give it")),
                "prop-proofread still runs one reading for two lines that share a name")
        let rule = "of the names of that kind, scope and version that lines Read again in:"
        #expect(FlowPlugin.missing([rule], in: try SecondReadingFix1.readersSection()).isEmpty, "docs/FLOW.md does not count the names already given")
        #expect(FlowPlugin.missing([rule], in: judging).isEmpty, "prop-proofread does not count the names already given")
        // fix2 A: the decisions paragraph of the format document and flow-revise count the kind too.
        let allocation = "of the reports of that kind, scope and version already in readers/ and of the names of that kind, scope and version that lines Read again in:"
        for (name, text) in [("docs/FLOW.md", format), ("flow-revise", revise)] {
            #expect(FlowPlugin.missing([allocation], in: text).isEmpty,
                    "\(name) does not count the reports and the names of the same kind, scope and version")
            #expect(!FlowPlugin.plain(text).contains(FlowPlugin.plain("of that scope and version")),
                    "\(name) still counts reports and names of any kind")
        }
        #expect(FlowPlugin.missing(["compute the name again and tell the author",
                                    "this does not apply to a name a line Read again in: gives"], in: judging).isEmpty,
                "prop-proofread has no rule for a computed name that is taken at saving")
        let requirement = try SecondReadingFix1.specRequirement("flow-file", "Decisions, reader reports and approvals are kept beside the flow")
        #expect(FlowPlugin.missing(["no two lines Read again in: give the same name"], in: requirement).isEmpty,
                "the flow-file specification does not say that no two lines give the same name")
        // fix2 B: the gap scenario holds only when no line gives a larger integer of the same kind.
        #expect(FlowPlugin.missing(["holds v3-read-K3-K3-2.md and no v3-read-K3-K3-1.md, no line Read again in: already gives a name of that kind, scope and version with a larger integer"],
                                   in: requirement).isEmpty,
                "the gap scenario does not exclude a larger name that a line Read again in: already gives")
        let rows = try SecondReading.specExample("flow-file", "the integer of the next report")
        #expect(rows.count == 5 && rows.last == ["`v3-read-K3-K3-1.md`, and a line `Read again in:` already gives `v3-read-K3-K3-2.md`, whose report is not in `readers/`", "`v3-read-K3-K3-3.md`"])
        #expect(rows.contains(["`v3-read-K3-K3-2.md` only", "`v3-read-K3-K3-3.md`"]))
    }

    /// Item 4: the specification gives the condition under which a correction is read again.
    @Test func `A correction is read again only when made after the sequential reading`() throws {
        let requirement = try SecondReadingFix1.specRequirement("flow-skills", "A flow is revised one version at a time")
        #expect(FlowPlugin.missing(["A correction made after the version's sequential reading SHALL, like every other change made to `FLOW.md` after it, be recorded with its lines `Read again in:`"], in: requirement).isEmpty,
                "the revision requirement records the two corrections with Read again in: without the condition")
    }

    /// Item 5 made the format document give the three kinds of the specification; round 4 (B12)
    /// gives all four places one list, which names a change that answers a finding of a reading.
    @Test func `The format document gives the one list of corrections`() throws {
        #expect(FlowPlugin.missing([FlowMainFindingsTests.correctionList], in: try SecondReading.formatText()).isEmpty,
                "docs/FLOW.md does not give the one list of corrections")
    }

    /// Item 6: every reply about a flow carries the disclosure; the format duty belongs to a skill
    /// that checks the format.
    @Test func `Every reply about a flow, the question included, carries the disclosure`() throws {
        let common = try LedgerSkill.section(try SecondReading.judging(), from: "## Judging a flow", to: "\n### The sequential reading")
        #expect(FlowPlugin.missing(["Every reply this skill gives the author about a flow, the one question it asks for what is missing included"], in: common).isEmpty,
                "prop-proofread does not cover every reply about a flow")
        let requirement = try SecondReadingFix1.specRequirement("flow-file", "A flow file is made of five kinds of line")
        #expect(FlowPlugin.missing(["SHALL be reported as a format problem by a skill that checks the format of the file"], in: requirement).isEmpty,
                "flow-file gives the format duty to any skill that reads the file")
    }

    /// Item 7: the note of the id table says where the position was created.
    // spec-example: flow-file / ids that are and are not well formed
    @Test func `The id table says where a position was created`() throws {
        let rows = try SecondReading.specExample("flow-file", "ids that are and are not well formed")
        #expect(rows.first { $0.first == "`K3.4`" }?.last == "created under K3 or K3b")
        #expect(try SecondReading.carries(try SecondReading.formatText(), "flow-file", "ids that are and are not well formed"))
    }

    /// Item 8: flow-revise names what it found: a missing file or a first line that is not a version line.
    @Test func `flow-revise reports a missing file or a first line that is not a version line`() throws {
        #expect(FlowPlugin.missing(["report the missing file, or the first line of SOURCES.md that is not a version line, as applicable"],
                                   in: try SecondReading.skill("flow-revise")).isEmpty)
    }

    /// Item 9: the last row of the replies shows the first of the five exclusions.
    @Test func `The last row of the replies shows the first exclusion`() throws {
        let approve = try SecondReading.skill("flow-approve")
        #expect(FlowPlugin.missing(["The last row shows the first of the five exclusions, a statement in an earlier message"], in: approve).isEmpty)
        #expect(!FlowPlugin.plain(approve).contains(FlowPlugin.plain("The last row is the first of the five")))
    }

    /// Item 10: the example of cannot-tell 5 states the case in which item 5 applies and cannot be judged.
    // spec-example: flow-skills / lines of a sentence report
    @Test func `The example of cannot-tell 5 is a point that Applied names`() throws {
        let line = "K3 point | cannot-tell 5 | Applied: names it as changed; 2026-12-01, version 2 gives no words of the author for that change"
        #expect(FlowPlugin.missing([line], in: try SecondReading.sentenceChecker()).isEmpty, "flow-sentence-checker does not show the case")
        #expect(!FlowPlugin.plain(try SecondReading.sentenceChecker()).contains(FlowPlugin.plain("cannot-tell 5 | no recorded comment")))
        #expect(!FlowPlugin.plain(try SecondReading.sentenceChecker()).contains(FlowPlugin.plain("no entry gives the author's words for that change")),
                "flow-sentence-checker still gives the K3 line without the heading of the entry")
        let rows = try SecondReading.specExample("flow-skills", "lines of a sentence report")
        #expect(rows.last == ["a point that a line `Applied:` names as changed, when the one entry that names it gives no words of the author for that change",
                              "`K3 point \\| cannot-tell 5 \\| Applied: names it as changed; 2026-12-01, version 2 gives no words of the author for that change`"])
    }

    /// Item 11: a change of a point is an item of its own under Applied:; the marker alone is no proof.
    // spec-example: flow-skills / items for a point under Applied:
    @Test func `A change of a point is an item of its own`() throws {
        let last = try SecondReading.lastSection()
        #expect(FlowPlugin.missing(["shows it by an item of its own in the Applied: line of an entry headed version N",
                                    "two changes to one point are two items",
                                    "The words <idea id> point alone do not show a change"], in: last).isEmpty,
                "the first condition still takes <idea id> point alone as proof")
        // fix2 C: the field states the point rule of the completion condition; positions are not pinned here.
        let field = try SecondReadingFix1.decisionsSection()
        #expect(FlowPlugin.missing(["a change of a point is written as <idea id> point followed by what was changed and, for a change that an earlier entry recorded as to do, the heading of that entry, one item for each change"],
                                   in: field).isEmpty,
                "the field Applied: does not say that a change of a point is written with what was changed")
        #expect(!FlowPlugin.plain(field).contains(FlowPlugin.plain("a point as <idea id> point;")),
                "the field Applied: still reads as allowing the bare marker <idea id> point")
        #expect(FlowPlugin.missing(["record the change in the entry as an item of its own under Applied:",
                                    "each change of a point as an item of its own"], in: try SecondReading.skill("flow-revise")).isEmpty,
                "flow-revise does not record a change of a point as an item of its own")
        let requirement = try SecondReadingFix1.specRequirement("flow-skills", "A flow is revised one version at a time")
        #expect(FlowPlugin.missing(["SHALL record each change of a point as an item of its own under Applied:"], in: requirement).isEmpty,
                "the revision requirement does not record a change of a point")
        let rows = try SecondReading.specExample("flow-skills", "items for a point under Applied:")
        #expect(rows.count == 2 && rows.last?.last == "`K3 point reworded to drop the fare (2026-12-01, version 2)`")
    }

    /// Item 13: the change log keeps the maintainer's choices, the answers to the readers and the
    /// readings that no record settled apart.
    @Test func `The change log separates choices, answers and readings`() throws {
        let section = try SecondReadingFix1.release0241()
        #expect(FlowPlugin.missing(["The maintainer's nine choices of 2026-12-03",
                                    "What answers the findings of the readers",
                                    "Readings that the records did not settle. They are readings, not decisions",
                                    "the coordinator's reading"], in: section).isEmpty,
                "the section of 0.24.1 does not keep the three kinds apart")
        // fix2 D: the first group's integer rule says that names already given count, pointing to the third group.
        let choices = try LedgerSkill.section(section, from: "The maintainer's nine choices of 2026-12-03", to: "What answers the findings of the readers")
        #expect(FlowPlugin.missing(["Names that lines Read again in: already give count as well, as the third group below says"], in: choices).isEmpty,
                "the first group's integer rule reads as the whole current rule")
        // The maintainer's two later choices of 2026-12-03: they are choices, and the order of
        // flow:flow-status is no longer a reading.
        #expect(FlowPlugin.missing(["「每一則都要符合」", "「維持：先點名 flow-revise」"], in: choices).isEmpty,
                "the maintainer's choices on item 5 and on the order of flow-status are not among the choices")
        let readings = try LedgerSkill.section(section, from: "Readings that the records did not settle", to: "### Fixed")
        #expect(!FlowPlugin.plain(readings).contains(FlowPlugin.plain("the order in which flow:flow-status names the next skill")),
                "the order of flow-status is still listed as a reading")
    }
}
