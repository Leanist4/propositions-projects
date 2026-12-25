import Foundation
import Testing
@testable import PropositionsKit

/// What `validate structure --report` says that each rule examined (issue 68).
struct StructureReportTests {
    typealias Case = StructureCase
    private static func id(_ number: Int) -> String { Case.id(number) }
    private func opens(_ id: String, _ kind: String) -> [[String: Any]] { [["id": id, "kind": kind]] }

    /// The blocks a report has, in this order, whatever the input is.
    static let blocks = [
        "S1 proposition", "S1 record", "S2 proposition", "S2 record", "S2 paragraph", "S3 proposition", "S3 record", "S4 proposition", "S4 record",
        "S5 article", "S5 section", "S5 paragraph", "S5 proposition", "S5 record", "S6 proposition", "S6 record", "S7 proposition", "S7 record",
        "S7 paragraph", "S8 proposition", "S8 record", "S9 proposition", "S9 record", "S9 paragraph",
    ]

    /// Checks a report against the files it is about, without what the report was made from.
    private func verify(_ test: Case, _ result: CommandResult, _ report: Case.Report) {
        #expect(report.blocks.map { "\($0.rule) \($0.unit)" } == Self.blocks, "\(test.name)")
        let live = Set(test.rows.filter { $0["retired"] == nil }.compactMap { $0["id"] as? String }.map { JSONKey($0) })
        func entries(_ key: String) -> Int { (test.structure[key] as? [Any])?.count ?? 0 }
        let sizes = [
            "proposition": test.rows.count, "article": 1, "section": entries("sections"), "paragraph": entries("paragraphs"),
            "record": test.records.filter { record in !((record["prop_id"] as? String).map { live.contains(JSONKey($0)) } ?? false) }.count,
        ]
        for block in report.blocks {
            let label = "\(test.name), \(block.rule) \(block.unit)"
            if block.notRun != nil {
                #expect(block.units.isEmpty && block.findings.isEmpty, "\(label)")
                continue
            }
            // Every unit of the input is in one list, once, under a name of its own.
            #expect(block.units.count == sizes[block.unit], "\(label): \(block.units)")
            #expect(Set(block.units.map { JSONKey($0) }).count == block.units.count, "\(label): \(block.units)")
            let examined = Set(block.examined.map { JSONKey($0) })
            #expect(block.findings.allSatisfy { examined.contains(JSONKey($0.unit)) }, "\(label)")
            #expect(block.skipped.values.allSatisfy { !$0.isEmpty }, "\(label)")
        }
        // Every printed problem is a finding of the same rule, and every finding was printed, except one that
        // names what the rule passed over of a unit with a finding; two printed lines say that a rule was not
        // evaluated, and the report says that in other words.
        for (rule, _) in StructureCheck.rules {
            let findings = report.blocks.filter { $0.rule == rule }.flatMap(\.findings)
            // A message can hold a line end, so the printed text is searched and not split.
            let text = result.stdout.joined(separator: "\n")
            for finding in findings where !(finding.severity == "warning" && finding.message.hasPrefix("not judged: ")) { #expect(PythonText.contains(text, ": " + finding.message), "\(test.name): \(finding)") }
            for line in result.stdout where line.hasPrefix("  [\(rule)] ") || line.hasPrefix("  [INFO] \(rule) ") {
                if line.contains("not evaluated: the") { continue }
                #expect(findings.contains { PythonText.contains(line, ": " + $0.message) }, "\(test.name): \(line)")
            }
        }
    }

    // spec-example: article-structure / every unit is in one list
    @Test func `Every unit of a generated article is in one list for every rule`() throws {
        var passed = 0, reasons: Set<String> = []
        for test in (0..<ValidateStructureTests.generatedCases).map(Case.generated) + ValidateStructureTests.cases.map(\.test) {
            guard try test.swift().exitCode != 2 else { continue }
            let (result, report) = try test.report()
            #expect(result == (try test.swift()), "\(test.name): the report changes what is printed")
            verify(test, result, report)
            passed += 1
            for block in report.blocks { reasons.formUnion(block.skipped.map { "\(block.rule) \($0.value.prefix(14))" }) }
        }
        #expect(passed > 100 && reasons.count > 30, "\(passed) \(reasons.sorted())")
    }

    @Test func `The article of the fixtures is examined whole`() throws {
        let fixture = repositoryRoot.appendingPathComponent("tests/fixtures/structure")
        let box = try Manuscript([:])
        try FileManager.default.createDirectory(at: box.root, withIntermediateDirectories: true)
        let output = box.root.appendingPathComponent("report.json").path
        let result = PropositionsCLI.run(["validate", "structure", "--jsonl", "structure/main.jsonl", "--report", output],
                                         workingDirectory: fixture.deletingLastPathComponent())
        #expect(result.exitCode == 0)
        let report = Case.Report(value: try JSONValue.parse(String(contentsOfFile: output, encoding: .utf8)))
        #expect(report.value["command"]?.string == "validate structure" && report.value["mode"]?.members?.isEmpty == true)
        #expect(report.value["inputs"]?.array?.map { $0["path"]?.string } == ["structure/main.jsonl", "structure/discourse.jsonl", "structure/structure.json"])
        #expect(try report.value["inputs"]?.array?.map { $0["sha256"]?.string } == ["main.jsonl", "discourse.jsonl", "structure.json"].map {
            CheckReport.digest(try Data(contentsOf: fixture.appendingPathComponent($0)))
        })
        func counts(_ rule: String, _ unit: String = "proposition") throws -> [Int] {
            let block = try report.block(rule, unit)
            return [block.examined.count, block.nothing.count, block.skipped.count]
        }
        // The numbers are those of the table in the fixture's README.
        #expect(try counts("S1") == [12, 0, 0] && counts("S2") == [12, 0, 0] && counts("S2", "paragraph") == [6, 0, 0])
        #expect(try counts("S3") == [11, 1, 0] && counts("S4") == [6, 6, 0] && counts("S6") == [1, 11, 0])
        #expect(try counts("S5", "article") == [1, 0, 0] && counts("S5", "section") == [5, 0, 0] && counts("S5", "paragraph") == [6, 0, 0] && counts("S5") == [0, 12, 0])
        #expect(try counts("S7") == [6, 6, 0] && counts("S7", "paragraph") == [1, 5, 0] && counts("S8") == [1, 11, 0] && counts("S9") == [0, 12, 0])
    }

    /// `verdict` is `finding`, `examined`, `nothing`, or the beginning of the reason it was skipped.
    private func expect(_ test: Case, _ expected: [(rule: String, unit: String, verdict: String)], unitType: String = "proposition",
                        location: SourceLocation = #_sourceLocation) throws {
        let (result, report) = try test.report()
        verify(test, result, report)
        for (rule, unit, verdict) in expected {
            let said = try report.block(rule, unitType).verdict(unit)
            #expect(said.hasPrefix(verdict), "\(test.name), \(rule), \(unit): \(said)", sourceLocation: location)
        }
    }

    // spec-example: article-structure / rows that the rules pass over
    @Test func `Retired rows, rows without a record and rows with one id`() throws {
        let a = Self.id(1), b = Self.id(2), c = Self.id(3), d = Self.id(4)
        let rules = ["S1", "S2", "S3", "S4", "S5", "S6", "S7", "S8", "S9"]
        try expect(Case("retired", 5) { $0.retire(2, 3); $0.rows[2]["retired"] = NSNull(); $0.record(4, ["head": Self.id(1)]) },
                   rules.flatMap { [($0, b, "the ledger has it as retired"), ($0, c, "its ledger row has a `retired` key, though not a well-formed one")] })
        try expect(Case("no record", 4) { $0.records.remove(at: 1); $0.record(3, ["head": Self.id(1)]) },
                   [("S1", b, "finding")] + rules.dropFirst().map { ($0, b, "it has no record in the discourse file (S1)") }
                       + [("S2", c, "#2 of its paragraph has no record"), ("S7", c, "#2 of its paragraph has no record"), ("S1", c, "examined")])
        // The second line has the id of the third, so every rule passes over it, and all nine say PASS.
        let twice = Case("one id twice", 4) { $0.rows[2]["id"] = Self.id(2); $0.records.remove(at: 2); $0.record(4, ["head": Self.id(1)]) }
        #expect(try twice.swift().exitCode == 0)
        let again = "line 5 of the ledger has its id again, and the records are taken to be of that line"
        try expect(twice, rules.map { ($0, "line 4", again) })
        try expect(twice, [("S1", "line 5", "examined"),
                           ("S9", "line 5", "nothing"), ("S2", d, "#2 of its paragraph has no record")])
        try expect(Case("ids that name nothing", 3) { $0.rows[1]["id"] = 7; $0.rows[2]["id"] = ""; $0.record(3, ["prop_id": ""]); $0.records.remove(at: 1) },
                   [("S1", "line 4", "finding"), ("S1", "line 5", "examined"), ("S1", a, "examined")])
        try expect(Case("a retired row with the id of a live one", 3) {
            $0.rows.append(["id": Self.id(2), "retired": Case.retired, "cites": [Self.id(1)]]); $0.record(2, ["relation": "basis"])
        }, [("S1", b, "examined"), ("S1", "line 6", "the ledger has it as retired"), ("S8", b, "the `cites` it was compared with are those of line 6 of the ledger")])
    }

    @Test func `Records that belong to no live proposition`() throws {
        try expect(Case("strays", 3) {
            $0.records.append(["prop_id": "stray", "opens": opens("c-1", "announcement"), "head": Self.id(1), "relation": "basis", "move": "define"])
            $0.records.append(["prop_id": 7, "discharges": ["c-1"]])
            $0.record(1, ["opens": opens("c-2", "aim")]); $0.record(2, ["opens": opens("c-3", "announcement")])
            $0.records[4]["discharges"] = ["c-1", "c-2", "c-3"]
        }, [("S1", "discourse line 4", "finding"), ("S1", "discourse line 5", "finding"), ("S2", "discourse line 4", "it belongs to no live proposition"),
            ("S3", "discourse line 5", "it discharges `c-1`, which only discourse line 4 opens"), ("S4", "discourse line 4", "`c-1` is discharged only by discourse line 5"),
            ("S5", "discourse line 4", "it belongs to no live"), ("S6", "discourse line 4", "it belongs to no live"), ("S6", "discourse line 5", "nothing"),
            ("S7", "discourse line 4", "it belongs to no live"), ("S8", "discourse line 4", "it belongs to no live"), ("S9", "discourse line 4", "examined"),
            ("S9", "discourse line 5", "nothing")], unitType: "record")
        try expect(Case("kept by a stray", 3) {
            $0.record(1, ["opens": opens("c-1", "aim") + opens("c-2", "announcement")]); $0.records.append(["prop_id": "stray", "discharges": ["c-1", "c-2"]])
        }, [("S4", Self.id(1), "`c-1` is discharged only by discourse line 4"), ("S6", Self.id(1), "its announcement `c-2` is first discharged by discourse line 4")])
    }

    // spec-example: article-structure / a head that is still pending
    @Test func `A draft whose end is not written`() throws {
        let draft = Case("draft", 5, starts: [1, 3], partial: true) {
            $0.record(3, ["head": Self.id(4), "relation": "reason"]); $0.record(4, ["head": "pending", "relation": nil]); $0.record(5, ["head": Self.id(4)])
            $0.record(1, ["opens": opens("c-1", "aim") + opens("c-2", "announcement")]); $0.structure["thesis"] = [Any]()
        }
        try expect(draft, [("S2", Self.id(1), "examined"), ("S2", Self.id(3), "#4 of its paragraph has a head that is still `pending`"),
                           ("S2", Self.id(4), "its head is `pending`, which --partial accepts"), ("S7", Self.id(4), "its head is `pending`, so it has no arc yet"),
                           ("S7", Self.id(3), "#4 of its paragraph"), ("S2", Self.id(5), "#4 of its paragraph has a head that is still `pending`"), ("S7", Self.id(1), "nothing"), ("S8", Self.id(4), "nothing"), ("S4", Self.id(1), "finding"),
                           ("S6", Self.id(1), "its announcement `c-2` is never discharged (S4)")])
        try expect(draft, [("S2", "p-1", "examined"), ("S2", "p-2", "#4 of its paragraph has a head that is still `pending`")], unitType: "paragraph")
        let (result, report) = try draft.report()
        #expect(result.exitCode == 0 && report.value["mode"]?["partial"]?.string == "true")
        #expect(try report.block("S4").findings.map(\.severity) == ["info", "info"] && report.block("S5", "article").findings.map(\.severity) == ["info"])
        try expect(Case("basis on a pending head", 2, partial: true) { $0.record(2, ["head": "pending", "relation": "basis"]) },
                   [("S8", Self.id(2), "its head, with the relation `basis`, names no live proposition")])
    }

    // spec-example: article-structure / a paragraph that is no tree
    @Test func `Paragraphs that are no tree`() throws {
        try expect(Case("a cycle, two roots, and heads that are not usable", 11, starts: [1, 4, 7, 10]) {
            $0.record(2, ["head": Self.id(3)]); $0.record(5, ["head": nil, "relation": nil]); $0.record(8, ["head": "x"]); $0.records.append(["prop_id": Self.id(11), "head": Self.id(10), "relation": "reason"])
        }, [("S2", Self.id(1), "finding"), ("S2", Self.id(2), "finding"), ("S2", Self.id(3), "finding"), ("S2", Self.id(4), "finding"), ("S2", Self.id(6), "finding"),
            ("S2", Self.id(7), "#8 of its paragraph has a head that is not usable"), ("S2", Self.id(8), "finding"), ("S7", Self.id(8), "its head is not usable (S2)"),
            ("S7", Self.id(9), "#8 of its paragraph"), ("S2", Self.id(10), "examined"), ("S2", Self.id(11), "it has 2 records"), ("S7", Self.id(11), "it has 2 records")])
        try expect(Case("no paragraph plan", 3) { $0.paragraph(0, ["first_prop": "x"]); $0.record(3, ["refers_to": 1]) },
                   [("S2", Self.id(1), "the paragraph plan is invalid"), ("S2", Self.id(3), "finding"), ("S3", Self.id(1), "nothing")])
        // The record with a finding was not judged whole, and a warning says so.
        #expect(try Case("no paragraph plan", 3) { $0.paragraph(0, ["first_prop": "x"]); $0.record(3, ["refers_to": 1]) }.report().report.block("S2")
            .findings.contains { $0.unit == Self.id(3) && $0.severity == "warning" && $0.message.hasPrefix("not judged: the paragraph plan is invalid") })
        let (_, report) = try Case("no paragraph plan", 3) { $0.structure["paragraphs"] = nil }.report()
        for (rule, unit) in [("S2", "paragraph"), ("S5", "paragraph"), ("S7", "proposition"), ("S7", "paragraph"), ("S9", "paragraph")] {
            #expect(try report.block(rule, unit).notRun != nil, "\(rule) \(unit)")
        }
    }

    // spec-example: article-structure / plans that are not usable
    @Test func `Sections and paragraphs that S5 passes over`() throws {
        let sections = [Case.section("a", 1), Case.section("b", 4)]
        try expect(Case("one bad section", 6, starts: [1, 4]) { $0.structure["sections"] = [sections[0], Case.section("b", 4, role: "x")] },
                   [("S5", "a", "the section list is not usable"), ("S5", "b", "finding")], unitType: "section")
        try expect(Case("one bad section", 6, starts: [1, 4]) { $0.structure["sections"] = [sections[0], Case.section("b", 4, role: "x")] },
                   [("S5", "p-1", "the section plan is invalid"), ("S9", "p-1", "nothing"), ("S7", "p-2", "examined")], unitType: "paragraph")
        try expect(Case("one bad section", 6, starts: [1, 4]) { $0.structure["sections"] = [sections[0], Case.section("b", 4, role: "x")] },
                   [("S5", Self.id(1), "the section plan is invalid")])
        for unit in ["proposition", "record"] {
            let (_, report) = try Case("one bad section", 6, starts: [1, 4]) { $0.structure["sections"] = [sections[0], Case.section("b", 4, role: "x")] }.report()
            #expect(try report.block("S6", unit).notRun == "the section plan is invalid (see S5)")
        }
        try expect(Case("one bad paragraph", 6, starts: [1, 4]) { $0.paragraph(1, ["id": "p-1"]) },
                   [("S5", "paragraph 1", "the paragraph list is not usable"), ("S5", "paragraph 2", "finding")], unitType: "paragraph")
        try expect(Case("one bad paragraph", 6, starts: [1, 4]) { $0.paragraph(1, ["id": "p-1"]) }, [("S5", "sec-1", "the paragraph plan is invalid")], unitType: "section")
        // A section with the only fault is told what was not judged, and is not told that another one has a fault.
        let alone = try Case("one bad section", 6, starts: [1, 4]) { $0.structure["sections"] = [sections[0], Case.section("b", 4, role: "x")] }.report().report
        #expect(try alone.block("S5", "section").findings.filter { $0.unit == "b" }.map(\.message).last
                == "not judged: the section list is not usable, so its parent and its paragraphs were not judged")
        // Ids that read like the place of another entry do not name two entries alike.
        try expect(Case("ids that read like places", 6, starts: [1, 4]) { $0.paragraph(0, ["id": "paragraph 2"]); $0.paragraph(1, ["id": 7]) },
                   [("S5", "paragraph 1", "the paragraph list is not usable"), ("S5", "paragraph 2", "finding")], unitType: "paragraph")
        // The paragraph without a usable head counts as the root of section b, so S5 says nothing of the section itself.
        let bad = Case("a head that is not usable", 6, starts: [1, 2, 4, 5]) {
            $0.structure["sections"] = sections; $0.paragraph(2, ["head": "p-9"]); $0.paragraph(3, ["head": "p-3"])
        }
        try expect(bad, [("S5", "a", "examined"), ("S5", "b", "its paragraph `p-3` has a head that is not usable")], unitType: "section")
        try expect(bad, [("S5", "p-1", "examined"), ("S5", "p-3", "finding"), ("S5", "p-4", "paragraph `p-3` of its section has a head"), ("S7", "p-1", "nothing"),
                         ("S7", "p-2", "examined"), ("S7", "p-3", "its head is not usable (S5)"), ("S7", "p-4", "paragraph `p-3` has a head that is not usable")], unitType: "paragraph")
        let abstract = Case("an abstract", 6, starts: [1, 4]) {
            $0.structure["sections"] = [Case.section("a", 1, role: "abstract"), Case.section("b", 4)]; $0.paragraph(1, ["head": nil, "relation": nil])
            $0.record(1, ["opens": opens("c-1", "setup")]); $0.record(2, ["opens": 7]); $0.record(3, ["opens": [7]]); $0.record(4, ["opens": opens("c-1", "setup")])
        }
        // The finding of a proposition whose `opens` was read is its only one.
        #expect(try abstract.report().report.block("S5").findings.map { "\($0.unit) \($0.message)" }
                == ["\(Self.id(1)) opens `c-1` inside the abstract; the abstract opens no commitments"])
        try expect(abstract, [("S5", Self.id(1), "finding"), ("S5", Self.id(2), "its `opens` is not a list"), ("S5", Self.id(3), "no item of its `opens` is an object"), ("S5", Self.id(4), "nothing"),
            ("S4", Self.id(2), "its `opens` is not a list (S3)"), ("S4", Self.id(3), "an item of its `opens` has no valid id and kind (S3)"),
            ("S6", Self.id(4), "the id of its commitment `c-1` is used before (S3)"), ("S4", Self.id(5), "nothing")])
    }

    // spec-example: article-structure / basis edges that are not compared
    @Test func `Edges that S8 passes over`() throws {
        try expect(Case("edges", 9) {
            $0.record(2, ["relation": "basis"]); $0.rows[1]["cites"] = [Self.id(1)]; $0.record(3, ["relation": "basis"])
            $0.record(4, ["also": "x"]); $0.record(5, ["also": [["to": "x", "relation": "basis"]]]); $0.record(6, ["relation": "Basis"])
            $0.record(7, ["also": [7]]); $0.record(8, ["relation": "basis", "head": 7])
        }, [("S8", Self.id(1), "nothing"), ("S8", Self.id(2), "examined"), ("S8", Self.id(3), "finding"), ("S8", Self.id(4), "its `also` is not a list (S2)"),
            ("S8", Self.id(5), "a target of its `also`, with the relation `basis`, names no live proposition"), ("S8", Self.id(6), "the relation of its head is not one of the ten"),
            ("S8", Self.id(7), "the relation of a target of its `also` is not one"), ("S8", Self.id(8), "its head, with the relation `basis`, names no live"), ("S8", Self.id(9), "nothing")])
    }

    @Test func `Moves and types, and the vocabulary among the files read`() throws {
        let test = Case("moves", 4, starts: [1, 3]) { $0.record(1, ["move": "define"]); $0.record(2, ["move": "x"]); $0.paragraph(1, ["type": "illustration"]) }
        try expect(test, [("S9", Self.id(1), "examined"), ("S9", Self.id(2), "finding"), ("S9", Self.id(3), "nothing")])
        try expect(test, [("S9", "p-1", "nothing"), ("S9", "p-2", "examined")], unitType: "paragraph")
        #expect(try test.report().report.value["inputs"]?.array?.last?["path"]?.string == Case.shippedVocabulary)
        try expect(Case("an entry that is no object", 2) { $0.structure["paragraphs"] = [7] }, [("S9", "paragraph 1", "it is not an object (S5)")], unitType: "paragraph")
    }

    @Test func `The report is not written over a file that was read, and a run that stops says so`() throws {
        let box = try Manuscript(Case("", 2).files)
        func run(_ arguments: String...) -> CommandResult { PropositionsCLI.run(["validate", "structure", "--jsonl", "main.jsonl"] + arguments, workingDirectory: box.root) }
        try FileManager.default.createSymbolicLink(atPath: box.root.path + "/link.json", withDestinationPath: "structure.json")
        for name in ["discourse.jsonl", "link.json", "./main.jsonl"] {
            let before = try Data(contentsOf: box.root.appendingPathComponent(name))
            let result = run("--report", name)
            #expect(result.exitCode == 2 && result.stderr == ["error: the report \(name) would be written over a file that the command reads"], "\(result)")
            #expect(try Data(contentsOf: box.root.appendingPathComponent(name)) == before)
        }
        #expect(run("--report", "none/report.json").stderr == ["error: the report none/report.json cannot be written"])
        #expect(run("--structure", "none.json", "--partial", "--report", "report.json").exitCode == 2)
        let report = Case.Report(value: try JSONValue.parse(String(contentsOf: box.root.appendingPathComponent("report.json"), encoding: .utf8)))
        #expect(report.blocks.map { "\($0.rule) \($0.unit)" } == Self.blocks && report.value["inputs"]?.array?.isEmpty == true)
        #expect(report.blocks.allSatisfy { $0.notRun == "structure sidecar not found: none.json" && $0.units.isEmpty })
        #expect(report.value["mode"]?["partial"]?.string == "true")
    }
}
