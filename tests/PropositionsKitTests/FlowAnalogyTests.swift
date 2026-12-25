import Foundation
import Testing
@testable import PropositionsKit

/// The field line of `SOURCES.md` as the flow commands read it (#259).
struct FlowFieldLineTests {
    static let version = "> version: 3", field = "> field: psychology", section = "# Section 1. Setting", source = "- K3.1 | new"
    static let stray = "the field line is not directly after the version line"

    static let cases: [(name: String, lines: [String], problems: [String])] = [
        ("no field line", [version, section, source], []),
        ("on line 2", [version, field, section, source], []),
        ("on line 2, and a blank line after it", [version, field, "", section, source], []),
        ("after a blank line", [version, "", field, section, source], ["SOURCES.md:3: \(stray)"]),
        ("under a section line", [version, section, field, source], ["SOURCES.md:3: \(stray)"]),
        ("written twice", [version, field, "> field: mathematics", section, source], ["SOURCES.md:3: \(stray)"]),
        ("before the version line", [field, version, section, source],
         ["SOURCES.md:1: the first line is not the version line", "SOURCES.md:2: not a line of the format"]),
        ("with nothing after it", [version, "> field:  ", section, source], ["SOURCES.md:2: not a line of the format"]),
    ]

    // spec-example: flow-renumber / the field line
    @Test(arguments: cases.map(\.name))
    func `The field line stands on line 2 of SOURCES.md or nowhere`(name: String) throws {
        let row = try #require(Self.cases.first { $0.name == name })
        let box = try FlowBox()
        try box.write(FlowCase.text(FlowCase.head + ["- K3.1 | claim | The ferry was withdrawn."]), to: "FLOW.md")
        try box.write(FlowCase.text(row.lines), to: "SOURCES.md")
        let check = box.run(["check", "."])
        #expect(check.stdout.filter { $0.hasPrefix("SOURCES.md") } == row.problems)
        #expect(check.exitCode == (row.problems.isEmpty ? 0 : 1))
        #expect(box.run(["renumber", "."]).stderr == row.problems.map { "flow renumber: \($0)" })
        #expect(box.run(["id", ".", "K3.1"]).exitCode == (row.problems.isEmpty ? 0 : 2))
    }

    @Test func `The field line is no line of FLOW.md`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: 3)
        var lines = FlowCase.three
        lines.insert(Self.field, at: 1)
        try box.write(FlowCase.text(lines), to: "FLOW.md")
        #expect(box.run(["check", "."]).stdout.first == "FLOW.md:2: not a line of the format")
    }

    // spec-example: flow-renumber / the field line is kept
    @Test func `A renumbering keeps the field line byte for byte, and the check of it holds`() throws {
        // A line with two spaces, characters outside ASCII, an ending space and a carriage return.
        let line = "> field:  心理學 (caf\u{E9}); an analogy is not accepted as support \r"
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: 3)
        let sources = try box.text("SOURCES.md").replacingOccurrences(of: "> version: 3\n", with: "> version: 3\n\(line)\n")
        try box.write(sources, to: "SOURCES.md")
        try box.approve(version: 3)
        let written = box.run(["renumber", ".", "--write"])
        #expect(written.exitCode == 0, "\(written)")
        #expect(try Array(box.text("SOURCES.md").utf8) == Array("> version: 4\n\(line)\n# Section 1. Setting\n- K3.1 | new\n- K3.2 | new\n- K3.3 | new\n".utf8))
        let check = box.run(["renumber-check", "."])
        #expect(check.exitCode == 0, "\(check)")
        #expect(check.stdout.first?.hasPrefix("ok renumber-check: ") == true)
        // The field line is part of the file the approval records: another field is another file.
        try box.write(box.text("SOURCES.md").replacingOccurrences(of: "caf\u{E9}", with: "caf"), to: "SOURCES.md")
        #expect(box.run(["renumber-check", "."]).stdout == ["SOURCES.md, with its ids put back, is not the SOURCES.md of the last approval of version 3"])
    }
}

/// Support by analogy in the documents of the flow plugin and of the judging skill (#259).
struct FlowAnalogyDocsTests {
    /// The one sentence a task message can hold beside the paths and the part to examine.
    static let sentence = "The field of this article does not accept support by analogy: report each step supported only by analogy."
    /// When the field line says that analogy is not accepted, as both plugins write it.
    static let rule = "it names psychology or a field of psychology and does not say that analogy is accepted; or it says in its own words that analogy is not accepted as support"
    /// The two kinds of step, as the format document and the reader write them.
    static let kinds = [
        "about another construct, population or outcome than the claim",
        "the text gives no direct link between the two",
        "the reasoning is the same as elsewhere, such as for the previous hypothesis, and does not give it",
    ]

    static func skill(_ name: String) throws -> String {
        try FlowPlugin.read(FlowPlugin.skillsDirectory.appendingPathComponent("\(name)/SKILL.md"))
    }

    // spec-example: flow-file / field lines and whether analogy is marked
    // spec-example: flow-file / steps with a mark
    @Test func `The format document says when a step is marked, how, and when the mark is settled`() throws {
        let section = try LedgerSkill.section(try FlowPlugin.read(FlowPlugin.formatDocument), from: "\n## Support by analogy\n", to: "\n## ")
        let absent = FlowPlugin.missing([Self.rule] + Self.kinds + [
            "in a flow without a field line, no step is marked",
            "analogy: <the direct evidence that is missing>", "holds no semicolon",
            "listed under Left for the author:",
            "A mark changes no line of FLOW.md",
            "A step is not removed, moved or reworded because of its mark without the author's word",
            "A mark is open until the author settles it",
            "does not prevent an approval",
        ], in: section)
        #expect(absent.isEmpty, "the section Support by analogy lacks \(absent)")
        let marked = [
            ["`> field: psychology`", "yes"],
            ["`> field: social psychology, three experiments`", "yes"],
            ["`> field: transport studies; an analogy is not accepted as support for a hypothesis`", "yes"],
            ["`> field: psychology; this article may argue by analogy`", "no"],
            ["`> field: mathematics`", "no"],
            ["`# Section 1. Setting`, there being no field line", "no"],
        ]
        #expect(FlowPlugin.table(in: section, firstColumn: marked.map { $0[0] }) == marked)
        // Each mark of the example is a part of its own, between semicolons.
        let steps = try #require(FlowPlugin.tables(section).last?.dropFirst())
        let parts = steps.map { row in (row.last ?? "").replacingOccurrences(of: "`", with: "").components(separatedBy: "; ").filter { $0.hasPrefix("analogy: ") }.count }
        #expect(parts == [0, 1, 1])
    }

    @Test func `The judging skill and the two agents that read for it hold the one sentence, and the rule for it is that of the format document`() throws {
        let judging = try FlowPluginDocumentsText.judging()
        #expect(FlowPlugin.lines(judging).contains(Self.sentence), "the sentence is not a line of its own in prop-proofread")
        for name in ["flow-reader", "flow-sentence-checker"] {
            let agent = try FlowPluginDocumentsText.agent(name)
            #expect(agent.contains("`\(Self.sentence)`"), "\(name) lacks the sentence")
            #expect(FlowPlugin.missing(Self.kinds, in: agent).isEmpty, "\(name) lacks \(FlowPlugin.missing(Self.kinds, in: agent))")
        }
        let absent = FlowPlugin.missing([
            Self.rule, "In these two cases, and in no other", "exactly as it stands here",
            "No other text from the author's words or from a file of the flow goes into a task message, the field line included",
            "When there is no field line, or it says anything else, the sentence is left out and nothing is reported about analogy",
        ], in: judging)
        #expect(absent.isEmpty, "prop-proofread lacks \(absent)")
    }

    // spec-example: flow-skills / a step supported only by analogy, as the two agents report it
    @Test func `The agents report such a step only when the task message holds the sentence, and the kinds stay eight`() throws {
        let reader = try FlowPluginDocumentsText.agent("flow-reader")
        #expect(FlowPlugin.missing([
            "Report it as a finding of kind GAP", "Its question begins with Analogy:",
            "When the task message does not hold the sentence, do not report a step because its support is an analogy",
            "these eight kinds and no other",
            "GAP | MEDIUM | K4.6 | Analogy: which study of ferry passengers, and not of office workers, shows that choosing shortens the time they feel?",
        ], in: reader).isEmpty)
        let checker = try FlowPluginDocumentsText.agent("flow-sentence-checker")
        #expect(FlowPlugin.missing([
            "Item 6 applies only when the task message holds the sentence on support by analogy",
            "When the task message does not hold the sentence, item 6 applies to nothing",
            "records the author's words that the step stays as it is",
        ], in: checker).isEmpty)
    }

    static let skillPhrases: [String: [String]] = [
        "flow-draft": [
            "It writes the field line of SOURCES.md only from the author's word",
            "ask for the field in step 7, once",
            "the steps marked as supported only by analogy, each with the direct evidence that is missing",
            "so that one reply settles the field and the files",
            "write no field line and no mark, and do not ask again",
            "the field line, when there is one, as the second",
            "does not remove or reword a step because its support is an analogy",
        ],
        "flow-revise": [
            "It writes, changes or takes out the field line only on the author's word",
            "they change no line of FLOW.md, so they call for no line Read again in:",
            "does not remove, move or reword a step because of its mark without the author's word",
            "when it does not, or was taken out, take every mark out",
            "the mark stays in the source line and is no longer open",
            "each step this run marked as supported only by analogy with the direct evidence that is missing",
        ],
        "flow-sync": [
            "when the field line says that analogy is not accepted, mark each position this run writes or rewords that is supported only by analogy",
            "take a mark out of a position the change no longer leaves resting only on analogy",
            "each step this run marked as supported only by analogy with the direct evidence that is missing",
        ],
        "flow-write": [
            "the support as the position gives it, said as an analogy and no more",
        ],
        "flow-status": [
            "the steps marked as supported only by analogy whose mark is still open",
            "Supported only by analogy, still open: <each id with the direct evidence that is missing, or none>",
            "An open mark is not one of the four conditions and does not change the next skill",
        ],
        "flow-approve": [
            "the steps marked as supported only by analogy whose mark is still open; they do not prevent the approval",
            "the steps whose mark of support by analogy is still open, each with the direct evidence that is missing",
            "Supported only by analogy, shown to the author: <each id with the direct evidence that is missing, or none>",
        ],
    ]

    @Test(arguments: FlowPlugin.skills)
    func `Each skill does its part with the marks and names the format document for them`(name: String) throws {
        let text = try Self.skill(name)
        let absent = FlowPlugin.missing(try #require(Self.skillPhrases[name]) + ["one of its five kinds, a field line standing only directly after the version line"], in: text)
        #expect(absent.isEmpty, "\(name) lacks \(absent)")
        // The rule is written in the format document and is not written again in a skill.
        #expect(FlowPlugin.missing([Self.rule], in: text).count == 1, "\(name) restates when the field line says so")
    }
}

/// The texts of the propositions plugin that judge a flow.
enum FlowPluginDocumentsText {
    static func judging() throws -> String {
        try LedgerSkill.section(try FlowPlugin.read(FlowPlugin.proofread), from: "\n## Judging a flow\n", to: "\n## ")
    }

    static func agent(_ name: String) throws -> String {
        try FlowPlugin.read(FlowPlugin.agentsDirectory.appendingPathComponent("\(name).md"))
    }
}
