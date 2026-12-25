import Foundation
import Testing
@testable import PropositionsKit

struct CiteOrderTests {
    let manuscript: Manuscript
    let order: ReadingOrder

    init() throws {
        manuscript = try Manuscript(["main.tex": lines(40)])
        order = try manuscript.order()
    }

    // spec-example: citation-order / three citations
    @Test(arguments: [
        ("L12", "claim", "L30", true),
        ("L3", "restatement", "L30", true),
        ("L12", "claim", "L5", false),
    ])
    func `Three citations`(citing: String, type: String, cited: String, warned: Bool) {
        let report = CiteOrder.check(
            ledger: ledger(prop("A", citing, cites: ["B"], type: type), prop("B", cited)), order: order)
        #expect(report.checked == 1)
        #expect(report.unreadable.isEmpty)
        #expect(report.forward == (warned
            ? [ForwardCitation(from: "A", fromLocation: citing, to: "B", toLocation: cited)] : []))
    }

    // spec-example: citation-order / a retired proposition is not checked
    @Test func `A retired proposition is not checked`() {
        let report = CiteOrder.check(
            ledger: ledger(prop("A", "L3", cites: ["B"], retired: true), prop("B", "L30")), order: order)
        #expect(report.checked == 0)
        #expect(report.forward.isEmpty)
    }

    @Test func `A citation of a retired proposition is skipped`() {
        let report = CiteOrder.check(
            ledger: ledger(prop("A", "L3", cites: ["B", "ghost"]), prop("B", "L30", retired: true)), order: order)
        #expect(report.checked == 0)
        #expect(report.forward.isEmpty)
        #expect(report.isComplete)
    }

    @Test func `Ledger order is not reading order`() {
        // B is listed first but sits later in the manuscript: citing it from L5 is forward.
        let report = CiteOrder.check(
            ledger: ledger(prop("B", "L30"), prop("A", "L5", cites: ["B"]), prop("C", "L35", cites: ["B"])),
            order: order)
        #expect(report.forward.map(\.from) == ["A"])
        #expect(report.checked == 2)
    }

    @Test func `Two propositions at the same position are not reported`() {
        let report = CiteOrder.check(
            ledger: ledger(prop("A", "L7", cites: ["B"]), prop("B", "L7-L9")), order: order)
        #expect(report.forward.isEmpty)
        #expect(report.checked == 1)
    }

    @Test func `The lines of a report with one warning`() {
        let report = CiteOrder.check(ledger: ledger(prop("A", "L12", cites: ["B"]), prop("B", "L30")), order: order)
        #expect(CiteOrder.render(report) == [
            "WARN cite-order: A (L12) cites B (L30), which comes later",
            "cite-order: 1 forward citation(s) among 1 citation(s) checked",
        ])
    }

    // spec-example: citation-order / a second proposition with an id already used
    @Test func `A second proposition with an id already used`() {
        // The second "A" sits at L35 and cites B at L30: backward from where it stands.
        // Citations of "A" by others are judged against the first "A", at L5.
        let report = CiteOrder.check(
            ledger: ledger(prop("A", "L5"), prop("B", "L30", cites: ["A"]), prop("A", "L35", cites: ["B"])),
            order: order)
        #expect(report.forward.isEmpty)
        #expect(report.checked == 2)
    }

    // spec-example: citation-order / cites that is not a list of strings
    @Test(arguments: ["{\"id\": \"A\", \"location\": \"L3\", \"cites\": \"B\"}",
                      "{\"id\": \"A\", \"location\": \"L3\", \"cites\": [\"B\", 7]}",
                      "{\"id\": \"A\", \"location\": \"L3\", \"cites\": null}"])
    func `Cites that is not a list of strings`(line: String) {
        // A's own citations cannot be read, but A still stands at L3: B's citation of it is checked.
        let report = CiteOrder.check(
            ledger: Ledger(jsonl: line + "\n" + prop("B", "L30", cites: ["A"]) + "\n"), order: order)
        #expect(report.unreadable == ["line 1: the cites of A is not a list of strings"])
        #expect(report.checked == 1)
        #expect(report.forward.isEmpty)
    }

    // spec-example: citation-order / a comment line in the ledger
    @Test func `A comment line in the ledger`() {
        let text = ["// hand-written note", prop("A", "L1"), "  // another", prop("B", "L2", cites: ["A"])]
            .joined(separator: "\n")
        let report = CiteOrder.check(ledger: Ledger(jsonl: text), order: order)
        #expect(report.isComplete)
        #expect(report.checked == 1)
    }

    // spec-example: citation-order / a retired block that is not well formed
    @Test(arguments: ["0", "true", "{}", "\"x\"", "{\"mechanism\": \"removed\", \"reason\": \"r\"}",
                      "{\"since\": \"2026-02-30\", \"mechanism\": \"removed\", \"match\": \"exact\", \"reason\": \"r\"}"])
    func `A retired block that is not well formed`(block: String) {
        // Such a block buys no exemption: the proposition is checked like any other.
        let line = "{\"id\": \"A\", \"location\": \"L3\", \"cites\": [\"B\"], \"retired\": \(block)}"
        let report = CiteOrder.check(ledger: Ledger(jsonl: line + "\n" + prop("B", "L30") + "\n"), order: order)
        #expect(report.checked == 1)
        #expect(report.forward.count == 1)
    }

    @Test(arguments: ["null", "false"])
    func `No retired block leaves the proposition live`(value: String) {
        let line = "{\"id\": \"A\", \"location\": \"L3\", \"cites\": [\"B\"], \"retired\": \(value)}"
        let report = CiteOrder.check(ledger: Ledger(jsonl: line + "\n" + prop("B", "L30") + "\n"), order: order)
        #expect(report.forward.count == 1)
    }

    @Test func `Control characters in an id are shown escaped`() {
        let report = CiteOrder.check(
            ledger: ledger(prop("A\nWARN cite-order: forged", "L12", cites: ["B"]), prop("B", "L30")), order: order)
        let lines = CiteOrder.render(report)
        #expect(lines.count == 2)
        #expect(lines[0] == "WARN cite-order: A\\u{A}WARN cite-order: forged (L12) cites B (L30), which comes later")
    }

    // spec-example: citation-order / a location the schema does not allow
    @Test func `A location the schema does not allow`() {
        let report = CiteOrder.check(
            ledger: ledger(prop("A", "L1"), prop("B", "main.tex:12", cites: ["A"])), order: order)
        #expect(!report.isComplete)
        #expect(report.unreadable == [
            "line 2: the location of B is 'main.tex:12', not [<file>.tex:]L<a>[-L<b>]",
        ])
        #expect(CiteOrder.render(report).last == "cite-order: incomplete, 1 item(s) could not be read")
    }

    // spec-example: citation-order / a file outside the input tree
    @Test func `A file outside the input tree`() {
        let report = CiteOrder.check(ledger: ledger(prop("A", "parts/b.tex:L4")), order: order)
        #expect(report.unreadable == [
            "line 1: the location of A names parts/b.tex, which the input tree does not hold",
        ])
    }

    @Test func `Ledger lines that are not propositions are reported by line`() {
        let text = [prop("A", "L1"), "not json", "[1, 2]", "{\"location\": \"L3\"}", "", prop("B", "L2", cites: ["A"])]
            .joined(separator: "\n")
        let report = CiteOrder.check(ledger: Ledger(jsonl: text), order: order)
        #expect(report.unreadable == [
            "line 2: not a JSON object", "line 3: not a JSON object", "line 4: no string id",
        ])
        #expect(report.checked == 1)
        #expect(report.forward.isEmpty)
    }

    @Test func `A proposition without a location is reported`() {
        let report = CiteOrder.check(ledger: Ledger(jsonl: "{\"id\": \"A\"}\n"), order: order)
        #expect(report.unreadable == ["line 1: the location of A is missing, not [<file>.tex:]L<a>[-L<b>]"])
    }

    @Test func `A citation across files follows the input tree`() throws {
        let multi = try Manuscript([
            "main.tex": lines(20, [10: "\\input{parts/a}"]),
            "parts/a.tex": lines(60),
        ])
        let report = CiteOrder.check(
            ledger: ledger(
                prop("early", "L8", cites: ["inA"]),            // forward: parts/a comes at line 10
                prop("inA", "parts/a.tex:L50", cites: ["late"]), // forward: line 12 of main comes after
                prop("late", "main.tex:L12", cites: ["inA", "early"])),
            order: try multi.order())
        #expect(report.forward.map { "\($0.from)>\($0.to)" } == ["early>inA", "inA>late"])
        #expect(report.checked == 4)
    }

    @Test func `The JSON output holds the three keys`() throws {
        let report = CiteOrder.check(ledger: ledger(prop("A", "L12", cites: ["B"]), prop("B", "L30")), order: order)
        let object = try #require(
            JSONSerialization.jsonObject(with: Data(try CiteOrder.renderJSON(report).utf8)) as? [String: Any])
        #expect(object["checked"] as? Int == 1)
        #expect((object["unreadable"] as? [String]) == [])
        let forward = try #require(object["forward"] as? [[String: String]])
        #expect(forward == [["from": "A", "fromLocation": "L12", "to": "B", "toLocation": "L30"]])
    }
}

/// The command, run through the library: what it prints and the exit code it asks for.
struct CommandTests {
    let manuscript: Manuscript

    init() throws { manuscript = try Manuscript(["main.tex": lines(40)]) }

    func write(_ name: String, _ lines: String...) throws -> String {
        let url = manuscript.root.appendingPathComponent(name)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try (lines.joined(separator: "\n") + "\n").write(to: url, atomically: true, encoding: .utf8)
        return url.path
    }

    func run(_ arguments: String...) -> CommandResult {
        PropositionsCLI.run(arguments, workingDirectory: manuscript.root)
    }

    // spec-example: citation-order / warnings leave the exit code at 0
    @Test func `Warnings leave the exit code at 0`() throws {
        let jsonl = try write("one.jsonl", prop("A", "L12", cites: ["B"]), prop("B", "L30"))
        let result = run("cite-order", "--jsonl", jsonl, "--tex", manuscript.main.path)
        #expect(result.exitCode == 0)
        #expect(result.stdout == [
            "WARN cite-order: A (L12) cites B (L30), which comes later",
            "cite-order: 1 forward citation(s) among 1 citation(s) checked",
        ])
        #expect(result.stderr.isEmpty)
    }

    // spec-example: citation-order / a location the schema does not allow
    @Test func `A location the schema does not allow`() throws {
        let jsonl = try write("bad.jsonl", prop("A", "L1"), prop("B", "main.tex:12", cites: ["A"]))
        let result = run("cite-order", "--jsonl", jsonl, "--tex", manuscript.main.path)
        #expect(result.exitCode == 1)
        #expect(result.stdout.first == "UNREADABLE cite-order: line 2: the location of B is 'main.tex:12', not [<file>.tex:]L<a>[-L<b>]")
        #expect(result.stdout.last == "cite-order: incomplete, 1 item(s) could not be read")
    }

    // spec-example: citation-order / a ledger that does not exist
    @Test func `A ledger that does not exist`() {
        let result = run("cite-order", "--jsonl", "nope.jsonl", "--tex", "main.tex")
        #expect(result.exitCode == 2)
        #expect(result.stdout.isEmpty)
        #expect(result.stderr == ["cite-order: cannot read the ledger nope.jsonl"])
    }

    @Test func `A main file that does not exist exits with 2`() throws {
        _ = try write("one.jsonl", prop("A", "L1"))
        let result = run("cite-order", "--jsonl", "one.jsonl", "--tex", "nope.tex")
        #expect(result.exitCode == 2)
        #expect(result.stderr == ["cite-order: cannot read the main file nope.tex"])
    }

    @Test func `An input tree that cannot be read exits with 2, with its text escaped`() throws {
        let broken = try Manuscript(["main.tex": "\\input{go\u{1B}ne}\n"])
        let jsonl = try write("one.jsonl", prop("A", "L1"))
        let result = run("cite-order", "--jsonl", jsonl, "--tex", broken.main.path)
        #expect(result.exitCode == 2)
        #expect(result.stderr == ["cite-order: \\input target not found: go\\u{1B}ne.tex (referenced at main.tex:1)"])
    }

    // spec-example: citation-order / the JSON object
    @Test func `The JSON object`() throws {
        let jsonl = try write("one.jsonl", prop("A", "L12", cites: ["B"]), prop("B", "L30"))
        let result = run("cite-order", "--json", "--jsonl", jsonl, "--tex", manuscript.main.path)
        #expect(result.exitCode == 0)
        #expect(result.stdout == [
            #"{"checked":1,"forward":[{"from":"A","fromLocation":"L12","to":"B","toLocation":"L30"}],"unreadable":[]}"#,
        ])
    }

    @Test func `The JSON object of an incomplete check still exits with 1`() throws {
        let jsonl = try write("bad.jsonl", prop("B", "main.tex:12"))
        let result = run("cite-order", "--json", "--jsonl", jsonl, "--tex", manuscript.main.path)
        #expect(result.exitCode == 1)
        #expect(result.stdout.count == 1)
    }

    /// One discourse record: the proposition and the kinds of the commitments it opens.
    private func record(_ id: String, opens kinds: String...) -> String {
        let opened = kinds.enumerated().map { #"{"id": "c-\#($0.offset)-\#(id)", "kind": "\#($0.element)"}"# }
        return #"{"prop_id": "\#(id)", "opens": [\#(opened.joined(separator: ", "))]}"#
    }

    // spec-example: citation-order / which commitments announce a later proposition
    @Test(arguments: [("plan", false), ("announcement", false), ("aim", true), ("question", true), ("hypothesis", true),
                      ("setup", true), ("future_work", true), ("Plan", true)])
    func `Only a plan or an announcement announces a later proposition`(kind: String, warned: Bool) throws {
        let jsonl = try write("one.jsonl", prop("A", "L12", cites: ["B"], type: "restatement"), prop("B", "L30"))
        let discourse = try write("discourse.jsonl", record("A", opens: kind), record("B"))
        let result = run("cite-order", "--jsonl", jsonl, "--tex", manuscript.main.path, "--discourse", discourse)
        #expect(result.exitCode == 0)
        let warning = "WARN cite-order: A (L12) cites B (L30), which comes later"
        #expect(result.stdout == (warned
            ? [warning, "cite-order: 1 forward citation(s) among 1 citation(s) checked",
               "cite-order: 0 more forward citation(s) announced by the sentence that makes them"]
            : ["ANNOUNCED cite-order: A (L12) cites B (L30), which comes later",
               "cite-order: 0 forward citation(s) among 1 citation(s) checked",
               "cite-order: 1 more forward citation(s) announced by the sentence that makes them"]))
    }

    // spec-example: citation-order / the record of the cited proposition announces nothing
    @Test func `The commitment has to be opened by the proposition that cites`() throws {
        let jsonl = try write("one.jsonl", prop("A", "L12", cites: ["B"]), prop("B", "L30"))
        let discourse = try write("discourse.jsonl", record("A"), record("B", opens: "plan"))
        let result = run("cite-order", "--jsonl", jsonl, "--tex", manuscript.main.path, "--discourse", discourse)
        #expect(result.stdout == [
            "WARN cite-order: A (L12) cites B (L30), which comes later",
            "cite-order: 1 forward citation(s) among 1 citation(s) checked",
            "cite-order: 0 more forward citation(s) announced by the sentence that makes them",
        ])
        #expect(result.exitCode == 0)
    }

    // spec-example: citation-order / the lines of a discourse file
    @Test func `The lines of a discourse file`() throws {
        // A path that is not absolute, blank lines, and a plan that is not the last commitment.
        _ = try write("side/one.jsonl", prop("A", "L12", cites: ["B", "C"]), prop("B", "L30"), prop("C", "L5"))
        _ = try write("side/discourse.jsonl", "", record("A", opens: "aim", "plan", "setup"), "  ", record("B"))
        let result = run("cite-order", "--jsonl", "side/one.jsonl", "--tex", manuscript.main.path, "--discourse", "side/discourse.jsonl")
        #expect(result == CommandResult(stdout: [
            "ANNOUNCED cite-order: A (L12) cites B (L30), which comes later",
            "cite-order: 0 forward citation(s) among 2 citation(s) checked",
            "cite-order: 1 more forward citation(s) announced by the sentence that makes them",
        ], exitCode: 0))
    }

    // spec-example: citation-order / a discourse file that cannot be used
    @Test func `A discourse file that cannot be used`() throws {
        let jsonl = try write("one.jsonl", prop("A", "L12", cites: ["B"]), prop("B", "L30"))
        let missing = run("cite-order", "--jsonl", jsonl, "--tex", manuscript.main.path, "--discourse", "nope.jsonl")
        #expect(missing.exitCode == 2)
        #expect(missing.stdout.isEmpty)
        #expect(missing.stderr == ["cite-order: cannot read the discourse file nope.jsonl"])
        let broken = try write("discourse.jsonl", "{not json", #"{"opens": []}"#, #"{"prop_id": "A", "opens": "plan"}"#, #"{"prop_id": ""}"#)
        let result = run("cite-order", "--jsonl", jsonl, "--tex", manuscript.main.path, "--discourse", broken)
        #expect(result.exitCode == 1)
        #expect(result.stdout.prefix(5) == [
            "UNREADABLE cite-order: discourse line 1: not a JSON object",
            "UNREADABLE cite-order: discourse line 2: no string prop_id",
            "UNREADABLE cite-order: discourse line 3: the opens of A is not a list of objects",
            "UNREADABLE cite-order: discourse line 4: no string prop_id",
            "WARN cite-order: A (L12) cites B (L30), which comes later",
        ])
    }

    // spec-example: citation-order / the JSON object with a discourse file
    @Test func `The JSON object with a discourse file`() throws {
        let jsonl = try write("one.jsonl", prop("A", "L12", cites: ["B"]), prop("B", "L30"))
        let discourse = try write("discourse.jsonl", record("A", opens: "setup", "plan"))
        let result = run("cite-order", "--json", "--jsonl", jsonl, "--tex", manuscript.main.path, "--discourse", discourse)
        #expect(result.stdout == [
            #"{"announced":[{"from":"A","fromLocation":"L12","to":"B","toLocation":"L30"}],"checked":1,"forward":[],"unreadable":[]}"#,
        ])
        #expect(result.exitCode == 0)
    }

    // spec-example: citation-order / two announced citations and a warning
    @Test func `Two announced citations and a warning`() throws {
        // The warning is made last, by C, and is printed first; the announced citations keep their order.
        let jsonl = try write("one.jsonl", prop("A", "L2", cites: ["D"]), prop("B", "L4", cites: ["E"]),
                              prop("C", "L6", cites: ["D"]), prop("D", "L20"), prop("E", "L30"))
        let discourse = try write("discourse.jsonl", record("A", opens: "plan"), record("B", opens: "announcement"), record("C"))
        let result = run("cite-order", "--jsonl", jsonl, "--tex", manuscript.main.path, "--discourse", discourse)
        #expect(result == CommandResult(stdout: [
            "WARN cite-order: C (L6) cites D (L20), which comes later",
            "ANNOUNCED cite-order: A (L2) cites D (L20), which comes later",
            "ANNOUNCED cite-order: B (L4) cites E (L30), which comes later",
            "cite-order: 1 forward citation(s) among 3 citation(s) checked",
            "cite-order: 2 more forward citation(s) announced by the sentence that makes them",
        ], exitCode: 0))
    }

    /// A structure file whose sections are given as a role and the first proposition.
    private func structure(_ sections: (role: String, first: String)...) -> String {
        let items = sections.enumerated().map {
            #"{"id": "s\#($0.offset)", "heading": "H", "role": "\#($0.element.role)", "first_prop": "\#($0.element.first)"}"#
        }
        return #"{"structure_version": "2.0", "sections": [\#(items.joined(separator: ", "))]}"#
    }

    /// Two propositions of the abstract and two of the introduction, with a forward citation by each of
    /// the first three. The introduction starts at `C`.
    private func writeArticle() throws -> String {
        try write("p/main.jsonl", prop("A", "L2", cites: ["D"]), prop("B", "L4", cites: ["D", "A"]),
                  prop("C", "L10", cites: ["D"]), prop("D", "L20"))
    }

    // spec-example: citation-order / the forward citations of the abstract
    @Test func `The forward citations of the abstract`() throws {
        let jsonl = try writeArticle()
        _ = try write("p/structure.json", structure(("abstract", "A"), ("introduction", "C")))
        let elsewhere = try write("other.json", structure(("introduction", "A")))
        let warning = "WARN cite-order: C (L10) cites D (L20), which comes later"
        let made = ["ABSTRACT cite-order: A (L2) cites D (L20), which comes later",
                    "ABSTRACT cite-order: B (L4) cites D (L20), which comes later"]
        let counts = "cite-order: 1 forward citation(s) among 4 citation(s) checked"
        // structure.json is taken from the ledger's directory.
        #expect(run("cite-order", "--jsonl", "p/main.jsonl", "--tex", manuscript.main.path) == CommandResult(
            stdout: [warning] + made + [counts, "cite-order: 2 more forward citation(s) made in the abstract"], exitCode: 0))
        // With the discourse file: A opens a plan, which S5 forbids in the abstract, and is counted once.
        let discourse = try write("p/discourse.jsonl", record("A", opens: "plan"), record("C", opens: "plan"))
        #expect(run("cite-order", "--jsonl", jsonl, "--tex", manuscript.main.path, "--discourse", discourse) == CommandResult(
            stdout: ["ANNOUNCED cite-order: C (L10) cites D (L20), which comes later"] + made + [
                "cite-order: 0 forward citation(s) among 4 citation(s) checked",
                "cite-order: 1 more forward citation(s) announced by the sentence that makes them",
                "cite-order: 2 more forward citation(s) made in the abstract"], exitCode: 0))
        // --structure names another file, of an article without an abstract.
        #expect(run("cite-order", "--jsonl", jsonl, "--tex", manuscript.main.path, "--structure", elsewhere).stdout.suffix(2)
            == ["cite-order: 3 forward citation(s) among 4 citation(s) checked",
                "cite-order: 0 more forward citation(s) made in the abstract"])
    }

    // spec-example: citation-order / an article that is an abstract only
    @Test func `An article that is an abstract only`() throws {
        // The one section holds every live proposition. A retired block that is not well formed takes B
        // out of the section list and not out of the check, so B's citation is a warning.
        let broken = #"{"id": "B", "location": "L4", "cites": ["D"], "retired": true}"#
        let jsonl = try write("p/main.jsonl", prop("A", "L2", cites: ["D"]), broken, prop("D", "L20"))
        _ = try write("p/structure.json", structure(("abstract", "A")))
        #expect(run("cite-order", "--jsonl", jsonl, "--tex", manuscript.main.path).stdout == [
            "WARN cite-order: B (L4) cites D (L20), which comes later",
            "ABSTRACT cite-order: A (L2) cites D (L20), which comes later",
            "cite-order: 1 forward citation(s) among 2 citation(s) checked",
            "cite-order: 1 more forward citation(s) made in the abstract",
        ])
    }

    // spec-example: citation-order / a structure file that cannot be used
    @Test func `A structure file that cannot be used`() throws {
        let jsonl = try writeArticle()
        let plain = run("cite-order", "--jsonl", jsonl, "--tex", manuscript.main.path)
        #expect(plain.exitCode == 0 && plain.stderr.isEmpty)
        #expect(plain.stdout.last == "cite-order: 3 forward citation(s) among 4 citation(s) checked")
        let missing = run("cite-order", "--jsonl", jsonl, "--tex", manuscript.main.path, "--structure", "nope.json")
        #expect(missing == CommandResult(stderr: ["cite-order: cannot read the structure file nope.json"], exitCode: 2))
        // The output is that of a run without the file; standard error says why.
        for (text, reason) in [
            ("{", "the structure file is not a JSON object"),
            (#"{"structure_version": "1.0"}"#, "the structure file does not have the structure version 2.0"),
            (structure(("abstract", "A"), ("introduction", "ghost")),
             "section 2 of the structure file has a first_prop that is not the id of a live proposition"),
        ] {
            _ = try write("p/structure.json", text)
            #expect(run("cite-order", "--jsonl", jsonl, "--tex", manuscript.main.path) == CommandResult(
                stdout: plain.stdout, stderr: ["[warn] citations made in the abstract are not counted apart: \(reason)"], exitCode: 0))
        }
        // Without a section list a plan opened in the abstract announces like any other.
        let discourse = try write("p/discourse.jsonl", record("A", opens: "plan"))
        #expect(run("cite-order", "--jsonl", jsonl, "--tex", manuscript.main.path, "--discourse", discourse).stdout.contains(
            "ANNOUNCED cite-order: A (L2) cites D (L20), which comes later"))
    }

    @Test func `A structure file beside the ledger that is not UTF-8 is not used`() throws {
        let jsonl = try writeArticle()
        try Data([0x7B, 0xFF, 0x7D]).write(to: manuscript.root.appendingPathComponent("p/structure.json"))
        let result = run("cite-order", "--jsonl", jsonl, "--tex", manuscript.main.path)
        #expect(result.stderr == ["[warn] citations made in the abstract are not counted apart: the structure file cannot be read"])
        #expect(result.exitCode == 0)
    }

    // spec-example: citation-order / the JSON object with a structure file
    @Test func `The JSON object with a structure file`() throws {
        let jsonl = try write("one.jsonl", prop("A", "L12", cites: ["B"]), prop("B", "L30"))
        let sections = try write("s.json", structure(("abstract", "A"), ("introduction", "B")))
        let result = run("cite-order", "--json", "--jsonl", jsonl, "--tex", manuscript.main.path, "--structure", sections)
        #expect(result == CommandResult(stdout: [
            #"{"abstract":[{"from":"A","fromLocation":"L12","to":"B","toLocation":"L30"}],"checked":1,"forward":[],"unreadable":[]}"#,
        ], exitCode: 0))
    }

    // spec-example: citation-order / the defaults of the two paths
    @Test func `The defaults of the two paths`() throws {
        // No option: the two files are looked for under the directory the command runs in.
        let project = try Manuscript(["manuscript/main.tex": lines(40)])
        let ledger = project.root.appendingPathComponent("manuscript/propositions/main.jsonl")
        try FileManager.default.createDirectory(at: ledger.deletingLastPathComponent(), withIntermediateDirectories: true)
        try (prop("A", "L12", cites: ["B"]) + "\n" + prop("B", "L30") + "\n").write(to: ledger, atomically: true, encoding: .utf8)
        let found = PropositionsCLI.run(["cite-order"], workingDirectory: project.root)
        #expect(found.exitCode == 0)
        #expect(found.stdout.last == "cite-order: 1 forward citation(s) among 1 citation(s) checked")
        let empty = PropositionsCLI.run(["cite-order"], workingDirectory: manuscript.root)
        #expect(empty.exitCode == 2)
        #expect(empty.stderr == ["cite-order: cannot read the ledger manuscript/propositions/main.jsonl"])
    }

    // spec-example: citation-order / the line for an import macro that is not followed
    @Test func `The line for an import macro that is not followed`() throws {
        let other = try Manuscript(["main.tex": "\\subfile{x}\n" + lines(5)])
        let jsonl = try write("one.jsonl", prop("A", "L2"))
        let result = run("cite-order", "--jsonl", jsonl, "--tex", other.main.path)
        #expect(result.exitCode == 0)
        #expect(result.stderr == ["[warn] non-standard import macro skipped at main.tex:1 (\\subimport/\\subfile/\\import unsupported)"])
    }

    // spec-example: citation-order / no subcommand
    @Test func `No subcommand`() {
        let result = run()
        #expect(result.exitCode == 0)
        #expect(result.stderr.isEmpty)
        #expect(result.stdout.joined(separator: "\n").contains("cite-order"))
    }

    // spec-example: citation-order / help for the subcommand
    @Test(arguments: [["cite-order", "--help"], ["cite-order", "-h"], ["help", "cite-order"]])
    func `Help for the subcommand`(arguments: [String]) {
        let result = PropositionsCLI.run(arguments, workingDirectory: manuscript.root)
        #expect(result.exitCode == 0)
        let text = result.stdout.joined(separator: "\n")
        #expect(text.contains("--jsonl"))
        #expect(text.contains("Exit codes"))
    }

    // spec-example: citation-order / a wrong argument
    @Test func `A wrong argument`() {
        let result = run("cite-order", "--bogus")
        #expect(result.exitCode == 2)
        #expect(result.stdout.isEmpty)
        #expect(result.stderr.joined(separator: "\n").contains("--bogus"))
    }

    // spec-example: citation-order / the version
    @Test func `The version`() {
        let result = run("--version")
        #expect(result.exitCode == 0)
        #expect(result.stdout == [PropositionsVersion.current])
        #expect(result.stderr.isEmpty)
    }
}

/// Facts about the repository itself that three specifications state.
struct RepositoryTests {
    // spec-example: citation-order / no plugin ships an executable directory
    @Test func `No plugin ships an executable directory`() throws {
        let plugins = repositoryRoot.appendingPathComponent("plugins")
        let names = try FileManager.default.contentsOfDirectory(atPath: plugins.path)
        #expect(!names.isEmpty)
        for name in names {
            let bin = plugins.appendingPathComponent(name).appendingPathComponent("bin")
            #expect(!FileManager.default.fileExists(atPath: bin.path), "plugins/\(name)/bin exists")
        }
    }

    // spec-example: umbrella-marketplace-layout / the Swift package is at the root and nowhere else
    @Test func `The Swift package is at the root and nowhere else`() throws {
        #expect(FileManager.default.fileExists(atPath: repositoryRoot.appendingPathComponent("Package.swift").path))
        let plugins = repositoryRoot.appendingPathComponent("plugins")
        let walker = try #require(FileManager.default.enumerator(atPath: plugins.path))
        var inside: [String] = []
        for case let path as String in walker where path.hasSuffix("Package.swift") || path.hasSuffix(".swift") {
            inside.append(path)
        }
        #expect(inside.isEmpty)
    }

    // spec-example: plugin-release-flow / the release document names the binary's script, version file and tag
    @Test func `The release document names the binary's script, version file and tag`() throws {
        let text = try String(contentsOf: repositoryRoot.appendingPathComponent("docs/RELEASE-FLOW.md"), encoding: .utf8)
        for needle in ["## Releasing the command-line binary", "scripts/release-signed.sh",
                       "Sources/PropositionsKit/Version.swift", "propositions-cli-v<X.Y.Z>",
                       "Pinned entry-point contract unchanged"] {
            #expect(text.contains(needle), "docs/RELEASE-FLOW.md lacks \(needle)")
        }
    }
}
