import Foundation
import Testing

/// Issue 190: the flow is brought into line with its manuscript after the text was edited. The
/// agreement is judged by the agreement check of `propositions:prop-proofread` and its agent
/// `propositions:flow-agreement-checker`; the flow is changed by `flow:flow-sync`; the markers and
/// the deliberate differences are written in the format document.
///
/// Specs: the requirements "Syncing brings the flow into line with its manuscript after the author
/// agrees" and "The agreement of a manuscript with its flow is judged by prop-proofread" of
/// `flow-skills`, and "A manuscript written from a flow marks the text of each position" of
/// `flow-file`. Phrases are compared with `FlowPlugin.plain`, so rewrapping a line or marking a
/// name as code does not change whether a phrase is found.
struct FlowSyncTests {
    static let syncRequirement = "Syncing brings the flow into line with its manuscript after the author agrees"
    static let agreementRequirement = "The agreement of a manuscript with its flow is judged by prop-proofread"
    static let markerRequirement = "A manuscript written from a flow marks the text of each position"
    static let formatHeading = "## The manuscript written from a flow"

    /// The seven results of a line of an agreement report, and the three other kinds of line.
    static let results = ["same", "deliberate", "content", "added", "removed", "merged", "cannot-tell"]
    static let otherLines = ["order |", "marker |", "outside |"]
    /// The kinds `flow:flow-sync` sorts the lines of a report into, as the table of the requirement
    /// names them.
    static let kinds = [
        "content changed", "wording changed, content the same", "a deliberate difference", "sentence removed",
        "sentence added with no position", "positions merged", "position moved", "cannot be told",
        "a marker problem", "text outside the flow",
    ]

    static func agreementSection() throws -> String {
        try LedgerSkill.section(try SecondReading.judging(), from: "### The agreement check", to: "\n### ")
    }

    // MARK: The specification

    @Test func `The specification states the three requirements of issue 190`() throws {
        let sync = try SecondReadingFix1.specRequirement("flow-skills", Self.syncRequirement)
        let agreement = try SecondReadingFix1.specRequirement("flow-skills", Self.agreementRequirement)
        let marker = try SecondReadingFix1.specRequirement("flow-file", Self.markerRequirement)
        #expect(FlowPlugin.missing(Self.kinds + ["and no other", "SHALL judge no agreement itself"], in: sync).isEmpty)
        #expect(FlowPlugin.missingWords(Self.results, in: agreement).isEmpty)
        #expect(FlowPlugin.missing(["these seven results and no other", "these four kinds and no other",
                                    "that no position of the flow says", "stands outside its marker"], in: agreement).isEmpty)
        #expect(FlowPlugin.missing(["these are the only deliberate differences", "% flow: end"], in: marker).isEmpty)
        let skills = try SecondReadingFix1.specRequirement("flow-skills", "The flow plugin ships one skill for each request")
        #expect(skills.contains("SHALL ship exactly these five skills, each in"))
    }

    // spec-example: flow-skills / which skill a request goes to
    @Test func `The skill table of the plugin sends the two new requests to their skills`() throws {
        let rows = try SecondReading.specExample("flow-skills", "which skill a request goes to")
        let new = [["I edited the manuscript; bring the flow into line with it", "`flow:flow-sync`"],
                   ["does the manuscript still say what the flow says", "`\(FlowPlugin.judge)`"]]
        #expect(new.allSatisfy { rows.contains($0) }, "\(rows)")
        let table = FlowPlugin.tables(try FlowPlugin.read(FlowPlugin.skillTable)).flatMap { $0 }
        #expect(new.allSatisfy { table.contains($0) }, "docs/SKILLS.md lacks a row for flow:flow-sync or the agreement check")
    }

    // MARK: The format document

    @Test func `The format document defines markers, the text of a marker and what lies outside the flow`() throws {
        let section = try LedgerSkill.section(try SecondReading.formatText(), from: Self.formatHeading, to: "\n## ")
        let absent = FlowPlugin.missing([
            "% flow: <position id>", "% flow: <position id>, <position id>", "% flow: end",
            "\\part", "\\chapter", "\\section", "\\subsection", "\\subsubsection", "\\paragraph", "\\appendix",
            "Blank lines and comment lines are not text", "it ends the text of the marker before it",
            "is outside the flow",
            "defines only the LaTeX form",
            "these are the only deliberate differences",
            "a locator kept for checking", "a typesetting choice", "> note: typeset: <position ids>: <how they are set>",
            "v<version>-agreement-<first idea>-<last idea>-<integer>.md",
            "recorded as a comment the author says to apply at once",
            "the text of its marker as the author left it",
            "Read again in:",
        ], in: section)
        #expect(absent.isEmpty, "the format document lacks \(absent)")
    }

    // spec-example: flow-file / lines of a manuscript and what they are
    @Test func `The format document carries the examples of markers and of deliberate differences`() throws {
        let format = try SecondReading.formatText()
        #expect(try SecondReading.carries(format, "flow-file", "lines of a manuscript and what they are"))
        #expect(try SecondReading.carries(format, "flow-file", "differences and whether they are deliberate"))
    }

    // MARK: flow:flow-sync

    @Test func `flow-sync changes the flow only after the author agrees, from a report it did not make`() throws {
        let text = try SecondReading.skill("flow-sync")
        var problems = FlowPlugin.commonSkillProblems("flow-sync", text)
        problems += FlowPlugin.toolProblems("flow-sync", text)
        problems += FlowPlugin.missing(Self.kinds + [
            // The refusals (issue 190, Expected 3).
            "the manuscript holds no marker linking its text to the positions of the flow",
            "it does not guess which text carries which position",
            "only the LaTeX form of a marker is defined",
            // Judging is not done here (Expected 2).
            "judges no agreement itself", "the agreement check", "propositions:flow-agreement-checker",
            // The proposal and the agreement (Expected 1).
            "these kinds and no other",
            "write only after the author agrees in the current message",
            "numbered so that the author can answer for each",
            "when the author gives another kind for a position",
            "changed after the report",
            "the text of its marker as the author left it",
            "a comment the author says to apply at once",
            // Deliberate differences and what the flow does not cover (Expected 4 and 5).
            "> note: typeset:",
            "parts of the manuscript the flow does not cover",
            // The approval and the next skill (Expected 6).
            "the flow does not stand as approved",
            "flow:flow-approve",
            "the marker line the author is to write",
        ], in: text).map { "flow-sync does not say '\($0)'" }
        for tool in ["Bash", "Agent", "Task", "Skill"] where FlowPlugin.toolList(text).contains(where: { $0.hasPrefix(tool) }) {
            problems.append("flow-sync: allowed-tools holds \(tool)")
        }
        #expect(problems.isEmpty, "\(problems.joined(separator: "\n"))")
    }

    @Test func `flow-sync names a step for each line kind of the report`() throws {
        let text = try SecondReading.skill("flow-sync")
        let rows = FlowPlugin.tables(text).flatMap { $0 }.map { $0.map { $0.replacingOccurrences(of: "`", with: "") } }
        let lineKinds = Self.results + ["order", "marker", "outside"]
        let absent = lineKinds.filter { kind in !rows.contains { $0.first == kind } }
        #expect(absent.isEmpty, "the table of kinds of flow-sync lacks the rows \(absent)")
    }

    // MARK: The agreement check

    @Test func `prop-proofread runs the agreement check with its agent and saves only finished reports`() throws {
        let section = try Self.agreementSection()
        let absent = FlowPlugin.missing([
            "propositions:flow-agreement-checker", "a fresh agent for every check",
            "v<version>-agreement-<first idea>-<last idea>-<integer>.md",
            "not examined |", "Checked:", "it is not a finished report",
            "does not change the manuscript",
        ], in: section)
        #expect(absent.isEmpty, "the agreement check of prop-proofread lacks \(absent)")
        let proofread = try FlowPlugin.read(FlowPlugin.proofread)
        #expect(proofread.contains("6. **The agreement check**"))
    }

    @Test func `The agreement checker reads the flow file and the manuscript and gives seven results`() throws {
        let text = try FlowPlugin.read(FlowPlugin.agentsDirectory.appendingPathComponent("flow-agreement-checker.md"))
        let absent = FlowPlugin.missingWords(Self.results, in: text) + FlowPlugin.missing(Self.otherLines + [
            "these seven results and no other", "these three kinds and no other",
            "not examined | the manuscript holds no marker", "is not a LaTeX file", "Checked:",
            "a locator kept for checking", "a typesetting choice",
            "% flow: end", "the fewest positions", "that no position of the flow says", "follows none",
            "stands outside its marker", "it ends the text of the marker before it",
        ], in: text)
        #expect(absent.isEmpty, "flow-agreement-checker lacks \(absent)")
        let description = SkillDivision.frontmatter(text)["description"] ?? ""
        #expect(description.contains("Never give it SOURCES.md"), "\(description)")
    }

    // MARK: Lists of skills

    @Test func `Every document that lists the flow skills names flow-sync`() throws {
        for rel in ["plugins/flow/README.md", "plugins/flow/docs/SKILLS.md", "plugins/propositions/docs/SKILLS.md"] {
            let text = try FlowPlugin.read(repositoryRoot.appendingPathComponent(rel))
            #expect(text.contains("flow:flow-sync"), "\(rel) does not name flow:flow-sync")
        }
        let manifest = try FlowPlugin.read(FlowPlugin.manifest)
        #expect(manifest.contains("Five skills"), "the manifest of flow does not say five skills")
        #expect(!manifest.contains("Four skills"))
    }
}
