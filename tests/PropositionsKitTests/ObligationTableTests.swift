import Foundation
import Testing
@testable import PropositionsKit

/// The table as the command reads it, and what the command knows of its checks (issue 71).
@Suite struct ObligationTableTests {
    private static let shipped = try! String(contentsOfFile: ObligationCase.table, encoding: .utf8)

    @Test func `The shipped table is read, and every key says what the file says`() throws {
        let table = try ObligationTable(Self.shipped, name: "obligations.yaml")
        #expect(table.entries.count == Self.shipped.components(separatedBy: "\n  - id: index.").count - 1
            + (Self.shipped.components(separatedBy: "\n    class: obligation\n").count - 1))
        let layer = try #require(table.entries.first { $0.id == "support.contrast-estimated" })
        #expect(layer.applies.map(\.key) == ["profile", "evidence_class"] && layer.applies[1].values == ["measured", "tested", "descriptive", "not_computable"])
        #expect(layer.methods == ["proofread", "cross_model"] && layer.check == "proofread:E5" && layer.group == "support" && !layer.isPrecondition)
        let gap = try #require(table.entries.first { $0.id == "truth.references-exist" })
        #expect(gap.check == nil && gap.owner == 50 && gap.methods == nil && gap.unit == .article)
        #expect(table.entries.filter(\.isInformation).count == 4)
    }

    /// Whether the Python on this machine has PyYAML, which no test installs.
    static let hasPyYAML: Bool = {
        guard ParityTests.interpreter != nil else { return false }
        let answer = try? ParityTests().python("import importlib.util\nprint(json.dumps([importlib.util.find_spec('yaml') is not None]))", input: [])
        return (answer as? [Bool]) == [true]
    }()

    /// PyYAML reads the table alike.
    @Test(.enabled(if: hasPyYAML, "PyYAML is not installed"))
    func `The reader of the table agrees with PyYAML`() throws {
        let answer = try ParityTests().python("""
            import yaml
            print(json.dumps(yaml.safe_load(json.load(sys.stdin)[0])))
            """, input: [Self.shipped])
        let written = String(decoding: try JSONSerialization.data(withJSONObject: answer), as: UTF8.self)
        #expect(try CatalogFile.parse(Self.shipped, nested: true) == JSONValue.parse(written))
    }

    /// One entry with a line of it changed.
    private func refusal(_ old: String, _ new: String) -> String {
        do {
            _ = try ObligationTable(Self.shipped.replacingOccurrences(of: old, with: new), name: "t.yaml")
            return "read"
        } catch { return (error as? CatalogFile.Failure)?.message ?? "\(error)" }
    }

    @Test func `A table that could be read in a wrong way is refused`() {
        let first = "  - id: index.text-in-manuscript\n    class: precondition\n    unit: proposition\n"
        for (new, words) in [
            ("  - id: index.text-in-manuscript\n    class: information\n    unit: proposition\n", "entry 'index.text-in-manuscript': class 'information' is not one of precondition, obligation"),
            ("  - id: index.text-in-manuscript\n    class: precondition\n    unit: section\n", "entry 'index.text-in-manuscript': unit 'section' is not one of proposition, article"),
            (first + "    move: x\n", "entry 'index.text-in-manuscript': the key move is not known"),
            (first + "    group: support\n", "entry 'index.text-in-manuscript': an obligation has a group, and a precondition has none"),
            (first + "    applies:\n", "entry 'index.text-in-manuscript': applies is not a mapping with a key"),
            (first + "    applies:\n      move: [a]\n", "entry 'index.text-in-manuscript': applies has the key move, which is not one for this unit"),
            (first + "    applies:\n      claim_type: [lemma]\n", "entry 'index.text-in-manuscript': lemma is not a value of claim_type"),
            (first + "    applies:\n      claim_type: [claim]\n      claim_type: [axiom]\n", "line 72: `claim_type` is written twice in `applies`"),
            (first + "    applies:\n      claim_type: [claim, , axiom]\n", "line 71: a list holds words in small letters, separated by commas"),
            (first + "    applies:\n      claim_type: [claim\n", "line 71: a list ends on its own line, with nothing after it"),
            (first + "    unit: article\n", "line 70: `unit` is written twice in one entry"),
            (first + "    owner: 7\n", "entry 'index.text-in-manuscript': a gap has an owner, the number of an issue, and no other entry has one"),
            (first + "      profile: [empirical]\n", "line 70: `unit` has a value, so it holds no keys"),
        ] {
            let found = refusal(first, new)
            // The number of the line depends on the comments above the first entry.
            let start = Self.shipped.components(separatedBy: first)[0].components(separatedBy: "\n").count
            let expected = words.replacingOccurrences(of: "line 72", with: "line \(start + 5)").replacingOccurrences(of: "line 71", with: "line \(start + 4)").replacingOccurrences(of: "line 70", with: "line \(start + 3)")
            #expect(found == "t.yaml: " + expected, "\(new)")
        }
        // A check that the command does not know, and entries that it could not tell apart.
        #expect(refusal("check: ledger:R7", "check: ledger:R6") == "t.yaml: entry 'index.id-is-uuid': this command does not know the check ledger:R6")
        #expect(refusal("check: proofread:L1", "check: proofread:L9") == "t.yaml: entry 'index.asserts-faithful': proofread:L9 is no check that a reading covers")
        #expect(refusal("check: ledger:R7", "check: ledger:R8") == "t.yaml: the entries of ledger:R8 are index.id-is-unique, index.id-is-uuid, and this command can tell the findings apart only for one entry")
        #expect(refusal("- id: commitment.kept", "- id: commitment.hold") == "t.yaml: the entries of structure:S4 are commitment.hold, commitment.setups-used, and this command can tell the findings apart only for commitment.kept, commitment.setups-used")
        #expect(refusal("check: structure:S8\n    verified_by: [mechanical]\n    on_warning: judge", "check: structure:S8\n    verified_by: [mechanical]\n    on_warning: info")
            == "t.yaml: entry 'index.basis-edges-cited': on_warning is info, and this command does not know for which warning")
    }

    // MARK: - The checks

    /// The inventory is the list in the specification `article-obligations`; the guard compares the table with it.
    @Test func `The command knows every check of the inventory and no other`() throws {
        let table = try ObligationTable(Self.shipped, name: "obligations.yaml")
        let named = Set(table.entries.compactMap(\.check))
        #expect(named == Set(ObligationChecks.all.map(\.id)).union(Reading.everyLayer))
        #expect(Set(ObligationChecks.all.map(\.id)).count == ObligationChecks.all.count)
        let document = try String(contentsOf: repositoryRoot.appendingPathComponent("tests/test_plugin_payload_tracked.py"), encoding: .utf8)
        let inventory = try #require(document.components(separatedBy: "OBL_INVENTORY = (").dropFirst().first?.components(separatedBy: "\n)\n").first)
        for check in ObligationChecks.all where !check.id.contains(":R") && !check.id.contains(":S") && !check.id.contains(":V") {
            #expect(inventory.contains("\"\(check.id)\""), "\(check.id)")
        }
        #expect(Set(ObligationChecks.commands.map(\.name)) == Set(ObligationChecks.all.map(\.command)))
        for route in ObligationChecks.routes { #expect(table.entries.contains { $0.id == route.entry && $0.check == route.check }, "\(route.entry)") }
    }

    /// A layer of the empirical walk needs an artifact, and each reading of docs/READINGS.md the files of the manuscript.
    @Test func `The command knows what each reading has to name`() {
        for check in Reading.everyLayer.sorted() {
            let asked = ObligationChecks.toName(check)
            #expect(asked.artifact == Reading.empirical.checks.contains(check), "\(check)")
            #expect(asked.files.contains { $0 == .tree } == Reading.ofTheTable.contains(check), "\(check)")
            #expect(asked.cited == (check == "proofread:L4") && asked.compared == (check == "proofread:contradiction"), "\(check)")
        }
    }

    /// The names of the rules are those that the commands write.
    @Test func `Every rule that the command looks for is in the report of its command`() throws {
        let run = try ObligationCase().write().check()
        let reports = try ObligationRun.commands.keys.map { try run.report($0) }
        #expect(Set(reports.map(\.command)) == Set(ObligationChecks.commands.map(\.name)))
        for check in ObligationChecks.all {
            let report = try #require(reports.first { $0.command == check.command })
            for rule in check.rules { #expect(report.rules.contains { $0.id == rule }, "\(check.id)") }
        }
        // The kinds of unit that a route names are kinds that the rule has.
        for route in ObligationChecks.routes {
            let check = try #require(ObligationChecks.check(route.check)), report = try #require(reports.first { $0.command == check.command })
            for unit in route.units ?? [] { #expect(report.rules.contains { check.rules.contains($0.id) && $0.unit == unit }, "\(route.entry)") }
        }
    }

    // MARK: - Reports read again

    @Test func `A report that is read again is the one that was written`() throws {
        var article = ObligationCase()
        article.rows[0]["cites"] = ["nothing \"quoted\""]
        article.discourse[1]["head"] = "nobody"
        let run = try article.write().check()
        for name in ObligationRun.commands.keys {
            let report = try run.report(name)
            let written = try String(contentsOf: run.box.root.appendingPathComponent("r/\(name).json"), encoding: .utf8)
            #expect(report.json.joined(separator: "\n") + "\n" == written, "\(name)")
        }
        let good = try run.report("cites").json.joined(separator: "\n")
        for (old, new) in [("\"report\": 1", "\"report\": 2"), ("\"tool\": \"propositions\"", "\"tool\": \"other\""), ("\"examined\"", "\"seen\""),
                           ("\"unit\": \"proposition\"", "\"unit\": \"word\""), ("\"nothing_to_compare\": [", "\"nothing_to_compare\": [\n \"\(ObligationCase.id(5))\",")] {
            let changed = good.replacingOccurrences(of: old, with: new)
            #expect(changed != good && (try? CheckReport(reading: Data(changed.utf8))) == nil, "\(new)")
        }
    }

    // MARK: - revise check

    @Test func `The check of replacements says what it judged`() throws {
        var article = ObligationCase()
        func retired(_ n: Int, _ replaced: Any?) -> ObligationCase.Object {
            var row = ObligationCase.row(n, "Gone \(n).", "L6", type: "claim", evidence: "derived"), block = ObligationCase.retired
            if let replaced { block["replaced_by"] = replaced }
            row["retired"] = block
            return row
        }
        let entry = "index.replacements-hold"
        #expect(try article.write().check(["replaced"]).report("replaced").rules.first?.nothingToCompare == ["article"])
        article.files["other/main.jsonl"] = ObligationCase.json(ObligationCase.row(9, "There.", "L1", type: "claim", evidence: "derived")) + "\n"
        article.rows += [retired(6, [ObligationCase.id(5)]), retired(7, nil), retired(8, [["ledger": "../../other/main.jsonl", "id": ObligationCase.id(9)]])]
        let run = try article.write().check(["replaced"]), report = try run.report("replaced")
        #expect(report.inputs.map(\.path) == [ObligationRun.ledger, ObligationCase.directory + "/../../other/main.jsonl"])
        #expect(report.rules[0].examined == ["article"] && report.rules[0].findings.isEmpty)
        #expect(report.rules[0].scope == ["the replaced_by of each retired proposition; 1 have none"])
        #expect(try run.outcomes().of(entry) == "passed")
        // The other ledger is one of the files that the report is about.
        try run.write("other/main.jsonl", "")
        #expect(try run.outcomes().of(entry) == "unverified")
        run.check(["replaced"])
        #expect(try run.outcomes().of(entry) == "failed")
        // The output is the same with and without the option, and a ledger that cannot be read leaves a report that says so.
        #expect(run.cli(ObligationRun.commands["replaced"]!) == run.cli(ObligationRun.commands["replaced"]! + ["--report", "r/replaced.json"]))
        #expect(run.cli(["revise", "check", "--jsonl", "none.jsonl", "--report", "r/replaced.json"]).exitCode == 2)
        #expect(try run.report("replaced").rules[0].notRun?.hasPrefix("ledger not found") == true)
    }
}
