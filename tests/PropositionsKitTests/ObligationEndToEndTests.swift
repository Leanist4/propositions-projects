import Foundation
import Testing
@testable import PropositionsKit

/// The outcomes of a whole article from reports that the real commands write (issue 71).
@Suite struct ObligationEndToEndTests {
    private typealias Case = ObligationCase

    static let gaps: Set<String> = Set(try! ObligationTable(String(contentsOfFile: Case.table, encoding: .utf8), name: "t").entries.filter { $0.check == nil }.map(\.id))

    @Test func `One entry of each outcome, from reports of the real commands`() throws {
        var article = Case()
        try article.readEverything()
        article.rows[4]["cites"] = [Case.id(2), Case.id(4), "nothing"]  // and so the readings of 5 are of an earlier version
        let run = try article.write().check(), found = try run.outcomes()
        #expect(found.of("truth.numbers-match-artifact", 1) == "not_applicable")
        #expect(found.of("truth.numbers-match-artifact", 4) == "passed")
        #expect(found.of("index.cites-resolve", 5) == "failed" && found.why("index.cites-resolve", 5) == "cites undefined nothing")
        #expect(found.of("index.cites-resolve", 1) == "not_applicable" && found.of("index.cites-resolve", 4) == "passed")
        #expect(found.of("support.cites-imply", 4) == "passed" && found.of("support.cites-imply", 5) == "unverified")
        #expect(found.why("support.cites-imply", 5) == "no proofread record that counts supports proofread:L4; no cross_model record that counts supports proofread:L4")
        #expect(found.of("consistency.no-contradiction") == "unverified" && found.why("consistency.no-contradiction") == "no check yet (#61)")
        #expect(found.exitCode == 1 && found.json["sound"] == .bool(false) && found.json["preconditions_hold"] == .bool(false))

        let text = run.command()
        #expect(text.exitCode == 1 && text.stderr.isEmpty && text.stdout.last == "the article is not sound")
        #expect(text.stdout.contains("FAILED index.cites-resolve (ledger:R2): Every id in the proposition's cites names a proposition in the ledger."))
        #expect(text.stdout.contains("    \(Case.id(5)): cites undefined nothing"))
        #expect(text.stdout.contains("Obligations: not to be trusted while a precondition is failed or unverified"))
    }

    /// With the readings and one judgement, what is left is the entries without a check.
    @Test func `An article in order lacks only the gaps, and a table without them finds it sound`() throws {
        var article = Case()
        try article.readEverything()
        let run = try article.write().check(), found = try run.outcomes()
        #expect(found.count("failed") == 0, "\(run.command().stdout.joined(separator: "\n"))")
        #expect(found.entries("unverified").subtracting(Self.gaps) == [], "\(run.command().stdout.joined(separator: "\n"))")

        let shipped = try String(contentsOfFile: Case.table, encoding: .utf8)
        let entries = shipped.components(separatedBy: "\n  - id: ").filter { !$0.contains("\n    check: gap\n") }
        try run.write("table.yaml", entries.joined(separator: "\n  - id: "))
        let sound = run.command(table: "table.yaml")
        #expect(sound.exitCode == 0 && sound.stdout.last == "the article is sound", "\(sound)")
        #expect(sound.stdout.count == 4, "\(sound.stdout)")
    }

    /// A report is of the bytes it judged.
    @Test func `A file changed after the runs takes the reports on it away`() throws {
        var article = Case()
        try article.readEverything()
        let run = try article.write().check()
        #expect(try run.outcomes().of("index.text-in-manuscript", 1) == "passed")
        try run.write("manuscript/main.tex", article.tex.replacingOccurrences(of: "Does practice", with: "% a remark\nDoes practice"))
        let found = try run.outcomes()
        for name in ["ledger", "coverage", "order", "cites", "placeholders", "symbols", "citations", "code"] {
            #expect(found.uncounted(name) == "manuscript/main.tex has changed since", "\(name)")
        }
        #expect(found.of("index.text-in-manuscript", 1) == "unverified" && found.of("completeness.no-placeholder") == "unverified")
        #expect(found.why("completeness.no-placeholder") == "no report of `propositions placeholders` counts: r/placeholders.json: manuscript/main.tex has changed since")
        // These read the ledger and its sidecars alone.
        #expect(found.uncounted("structure") == nil && found.of("index.paragraph-is-a-tree", 1) == "passed")
        // The records name the propositions and not the file; the judgement names the file.
        #expect(found.of("index.asserts-faithful", 1) == "passed")
        #expect(run.command().stdout.contains("NOT COUNTED r/order.json (ledger-order): manuscript/main.tex has changed since"))

        // Run again, the checks count again; the judgement was made on the file as it was.
        run.check(["records", "coverage"], changed: ["coverage": ["validate", "coverage", "--tex", "manuscript/main.tex", "--lines", "3-18", "--jsonl", ObligationRun.ledger]])
        let again = try run.outcomes()
        #expect(again.of("index.extraction-covers-text") == "unverified" && again.states("index.extraction-covers-text") == ["not_judged"])
    }

    @Test func `A file changed back gives the reports back`() throws {
        let article = Case(), run = try article.write().check(["placeholders"])
        try run.write("manuscript/main.tex", "other")
        #expect(try run.outcomes().of("completeness.no-placeholder") == "unverified")
        try run.write("manuscript/main.tex", article.tex)
        #expect(try run.outcomes().of("completeness.no-placeholder") == "passed")
    }

    @Test func `Without reports and records nothing passes, and nothing is failed`() throws {
        let run = try Case().write(), found = try run.outcomes()
        #expect(found.count("passed") == 0 && found.count("failed") == 0 && found.count("unverified") > 0 && found.exitCode == 1)
        #expect(found.why("index.id-is-uuid", 1) == "no report of `propositions validate ledger` was given")
    }

    @Test func `What cannot be computed exits with 2`() throws {
        let run = try Case().write().check(["placement"])
        try run.write("bad.json", "{\"report\": 1}")
        try run.write("bad.yaml", "groups: []\n")
        for (arguments, words) in [
            (["--jsonl", "none.jsonl"], "cannot read the ledger none.jsonl"),
            (["--tex", "none.tex"], "cannot read the main file none.tex"),
            (["--records", "none.jsonl"], "cannot read the records none.jsonl"),
            (["--report", "none.json"], "cannot read the report none.json"),
            (["--report", "bad.json"], "bad.json cannot be used as a report: it is no report, version 1, of `propositions`"),
            (["--report", "manuscript/main.tex"], "manuscript/main.tex cannot be used as a report: it is not a JSON object"),
            (["--table", "bad.yaml"], "bad.yaml: the keys are not exactly groups, entries and unconstrained"),
            (["--table", "none.yaml"], "cannot read the table none.yaml"),
        ] {
            let result = run.command(arguments)
            #expect(result == CommandResult(stderr: ["error: \(words)"], exitCode: 2), "\(arguments): \(result)")
        }
        #expect(run.cli(["obligations"]).exitCode == 2)
    }

    /// The command writes nothing.
    @Test func `Every file stays as it is`() throws {
        let run = try Case().write().check()
        func all() throws -> [String: Data] {
            let names = try FileManager.default.subpathsOfDirectory(atPath: run.box.root.path)
            return Dictionary(uniqueKeysWithValues: names.compactMap { name in (try? Data(contentsOf: run.box.root.appendingPathComponent(name))).map { (name, $0) } })
        }
        let before = try all()
        _ = run.command()
        #expect(try all() == before)
    }

    /// The runs that `docs/OBLIGATIONS.md` lists, as they stand there.
    @Test func `The commands of the document give every report that is needed`() throws {
        let document = try String(contentsOf: repositoryRoot.appendingPathComponent("plugins/propositions/docs/OBLIGATIONS.md"), encoding: .utf8)
        let section = try #require(document.components(separatedBy: "### The runs that are needed\n").dropFirst().first)
        let block = try #require(section.components(separatedBy: "```bash\n").dropFirst().first?.components(separatedBy: "```").first)
        var article = Case()
        try article.readEverything()
        let run = try article.write(), plugin = repositoryRoot.appendingPathComponent("plugins/propositions").path
        var commands = block.replacingOccurrences(of: "\\\n", with: " ").components(separatedBy: "\n").filter { $0.hasPrefix("propositions ") }
        let reports = commands.compactMap { $0.components(separatedBy: " --report $R/").dropFirst().first }.filter { $0 != "*.json" }
        #expect(reports.count == ObligationRun.commands.count && commands.count == reports.count + 1)
        commands = commands.map { line in
            [("\"$PLUGIN", plugin), ("yaml\"", "yaml"), ("$R/*.json", reports.map { "r/" + $0 }.joined(separator: " ")), ("$R", "r"), ("$D", Case.directory),
             ("$T", "manuscript/main.tex"), ("<first>-<last>", "3-17")].reduce(line) { $0.replacingOccurrences(of: $1.0, with: $1.1) }
        }
        var last: CommandResult?
        for command in commands { last = run.cli(command.split(separator: " ").dropFirst().map(String.init)) }
        let result = try #require(last)
        #expect(result.exitCode == 1 && result.stderr.isEmpty && !result.stdout.contains { $0.hasPrefix("NOT COUNTED") || $0.hasPrefix("FAILED") }, "\(result)")
        let open = result.stdout.filter { $0.hasPrefix("UNVERIFIED") }
        #expect(!open.isEmpty && open.allSatisfy { $0.contains("(gap, #") }, "\(open)")
    }
}
