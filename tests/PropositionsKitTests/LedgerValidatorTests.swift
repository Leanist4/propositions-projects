import Foundation
import Testing
@testable import PropositionsKit

/// `propositions validate ledger` (issue 68, specification `ledger-validation`), the port of
/// `validate-propositions.py`. The cases are in `LedgerValidatorCases.swift`.
struct LedgerValidatorTests {
    typealias Case = LedgerValidatorCase

    @Test(arguments: LedgerValidatorCase.all)
    func `Each case reaches its rule`(test: Case) throws {
        let output = try test.run()
        #expect(output.exit == test.exit, "\(output.stdout)\(output.stderr)")
        for text in test.prints { #expect(output.stdout.contains(text), "no \(text) in:\n\(output.stdout)\(output.stderr)") }
    }

    /// The outputs of both validators, for every case at once.
    private func compare(_ cases: [Case]) throws {
        let boxes = try cases.map { try $0.box() }
        let expected = try withExtendedLifetime(boxes) { try Case.python(zip(cases, boxes).map { ($0.given, $1.root) }) }
        for (index, test) in cases.enumerated() {
            var output = Case.swift(test.given, in: boxes[index])
            output.stdout = Case.withoutSkippedList(output.stdout)
            // `String` comparison would take two spellings of one letter for the same.
            let isSame = output.exit == expected[index].exit && Array(output.stdout.utf8) == Array(expected[index].stdout.utf8)
                && Array(output.stderr.utf8) == Array(expected[index].stderr.utf8)
            #expect(isSame, "\(test.name)\nPython, \(expected[index].exit):\n\(expected[index].stdout)\(expected[index].stderr)\nSwift, \(output.exit):\n\(output.stdout)\(output.stderr)")
        }
    }

    // spec-example: ledger-validation / the two validators print the same
    @Test(.enabled(if: ParityTests.interpreter != nil))
    func `Every case prints the same in both`() throws {
        try compare(Case.all)
    }

    /// Ledgers put together at random, always the same ones: fields, texts, locations and manuscripts that
    /// the cases do not think of.
    // spec-example: ledger-validation / the two validators print the same
    @Test(.enabled(if: ParityTests.interpreter != nil))
    func `Generated ledgers print the same in both`() throws {
        var random = Seeded(state: 68)
        try compare((0..<200).map { .generated($0, &random) })
    }

    // spec-example: ledger-validation / the two validators print the same
    @Test(.enabled(if: ParityTests.interpreter != nil))
    func `The fixtures print the same in both`() throws {
        let fixtures = repositoryRoot.appendingPathComponent("tests/fixtures")
        var runs: [[String]] = []
        for name in try FileManager.default.contentsOfDirectory(atPath: fixtures.path + "/_smoke_tests").sorted() where name.hasSuffix(".jsonl") {
            let stem = "_smoke_tests/" + name.dropLast(".jsonl".count)
            runs.append(["--jsonl", stem + ".jsonl", "--meta", stem + "_meta.json", "--tex", stem + ".tex"])
        }
        for name in ["structure", "structure-v1"] { runs.append(["--jsonl", "\(name)/main.jsonl", "--meta", "\(name)/_meta.json", "--tex", "\(name)/main.tex"]) }
        #expect(runs.count == 7)
        runs += runs.map { $0 + ["--strict"] } + runs.map { Array($0[0...1] + $0[4...5]) }
        let expected = try Case.python(runs.map { ($0, fixtures) })
        for (arguments, python) in zip(runs, expected) {
            var output = Case.swift(arguments, in: fixtures)
            output.stdout = Case.withoutSkippedList(output.stdout)
            #expect(output == python, "\(arguments)")
        }
    }

    // MARK: - Where the two differ

    // spec-example: ledger-validation / a field that a rule cannot use
    /// Ledgers on which the Python validator stops with a traceback and exits with 1.
    static let stops: [(name: String, message: String, test: Case)] = [
        ("a text that is missing", "✗ entry 2 (\(Case.id(2))): it has no `text`", Case(name: "", ledger: [Case.row(1), Case.row(2, ["text": nil])])),
        ("a text that is no string", "`text` is not a string", Case(name: "", ledger: [Case.row(1, ["text": "3"])])),
        ("a location that is no string", "`location` is not a string", Case(name: "", ledger: [Case.row(1, ["location": "3"])])),
        ("cites that are null", "`cites` is not a list", Case(name: "", ledger: [Case.row(1, ["cites": "null"])])),
        ("a citation that is a list", "an item of `cites` is a list or an object", Case(name: "", ledger: [Case.row(1, ["cites": "[[]]"])])),
        ("asserts that are null", "`asserts` is not a list", Case(name: "", ledger: [Case.row(1, ["asserts": "null"])])),
        ("an assertion that is no string", "an item of `asserts` is not a string", Case(name: "", ledger: [Case.row(1, ["asserts": "[1]"])])),
        ("introduces that is a number", "`introduces` is not a list", Case(name: "", ledger: [Case.row(1, ["introduces": "1"])])),
        ("a claim_type that is a list", "`claim_type` is a list or an object", Case(name: "", ledger: [Case.row(1, ["claim_type": "[]"])])),
        ("a containing_block that is a number", "`containing_block` is not a string", Case(name: "", ledger: [Case.row(1, ["containing_block": "1"])])),
        ("a containing_block that is null beside others", "`containing_block` is not a string", Case(name: "", ledger: [Case.row(1), Case.row(2, ["containing_block": "null"])])),
        ("an id that is a list", "the id [] is a list or an object", Case(name: "", ledger: [Case.row(1, ["id": "[]"])])),
        ("a version that is a number", "✗ `schema_version` is 1.7, not a string", Case(name: "", ledger: [Case.row(1)], meta: #"{"schema_version": 1.7}"#)),
        ("metadata that is a list", "✗ parse error: _meta.json is not a JSON object (top level is list)", Case(name: "", ledger: [Case.row(1)], meta: "[]")),
        ("a list in place of the older layout", "main.json is not a JSON object",
         Case(name: "", ledger: [], files: ["main.json": "[]"], arguments: ["--json", "main.json", "--tex", "main.tex"])),
        ("an ordinal of a line without an id", "missing required 'id' field", Case(name: "", ledger: [Case.row(1, ["id": nil])], arguments: ["view-ordinal", "main.jsonl"])),
        ("an ordinal of a line that is no object", "main.jsonl:1: not a JSON object", Case(name: "", ledger: ["3"], arguments: ["view-ordinal", "main.jsonl"])),
        ("propositions that are null", "`propositions` of main.json is not a list",
         Case(name: "", ledger: [], files: ["main.json": #"{"propositions": null}"#], arguments: ["--json", "main.json", "--tex", "main.tex"])),
        ("a ledger that is a directory", "✗ cannot read parts", Case(name: "", ledger: [], files: ["parts/a": ""], arguments: ["--jsonl", "parts", "--tex", "main.tex"])),
    ]

    @Test func `A field that no rule can use stops the check with its name`() throws {
        let boxes = try Self.stops.map { try $0.test.box() }
        for (stop, box) in zip(Self.stops, boxes) {
            let output = Case.swift(stop.test.given, in: box)
            #expect(output.exit == 2 && output.stdout.isEmpty && output.stderr.contains(stop.message), "\(stop.name): \(output)")
        }
        guard ParityTests.interpreter != nil else { return }
        let expected = try withExtendedLifetime(boxes) { try Case.python(zip(Self.stops, boxes).map { ($0.test.given, $1.root) }) }
        for (stop, output) in zip(Self.stops, expected) {
            #expect(output.exit == 1 && output.stderr.contains("Traceback"), "\(stop.name): \(output)")
        }
    }

    // spec-example: ledger-validation / a line that is not JSON
    @Test func `What is not JSON or not UTF-8 stops the check, in other words than the Python parser's`() throws {
        for (test, start) in [
            (Case(name: "", ledger: [Case.row(1), "{oops"]), "✗ parse error: JSONL line 2 parse error: "),
            (Case(name: "", ledger: [Case.row(1, ["note": "NaN"])]), "✗ parse error: JSONL line 1 parse error: "),
            (Case(name: "", ledger: ["\u{FEFF}" + Case.row(1)]), "✗ parse error: JSONL line 1 parse error: "),
            (Case(name: "", ledger: [Case.row(1)], meta: "{"), "✗ parse error: _meta.json: "),
            (Case(name: "", ledger: [], files: ["main.json": ""], arguments: ["--json", "main.json", "--tex", "main.tex"]), "✗ parse error: main.json: "),
            (Case(name: "", ledger: ["{"], arguments: ["view-ordinal", "main.jsonl"]), "✗ main.jsonl:1: parse error: "),
        ] {
            let output = try test.run()
            #expect(output.exit == 2 && output.stdout.isEmpty && output.stderr.hasPrefix(start), "\(output)")
        }
        for name in ["main.jsonl", "_meta.json", "main.tex"] {
            let test = Case(name: "", ledger: Case.four)
            let box = try test.box()
            try Data([0x61, 0xFF]).write(to: box.root.appendingPathComponent(name))
            let output = Case.swift(test.given, in: box)
            #expect(output.exit == 2 && output.stdout.isEmpty && output.stderr.contains(name) && output.stderr.contains("UTF-8"), "\(output)")
        }
    }

    // spec-example: ledger-validation / a chain of citations
    @Test func `A chain of citations longer than Python follows is followed`() throws {
        let count = 3000
        let ledger = (1...count).map { Case.row($0 + 10, ["cites": $0 == count ? "[]" : "[\"\(Case.id($0 + 11))\"]", "text": #""The first claim holds.""#]) }
        let output = Case.swift(["--jsonl", "main.jsonl", "--tex", "main.tex"], in: try Case(name: "", ledger: ledger).box())
        #expect(output.stdout.contains("[PASS] R3 DAG — no cycles") && output.exit == 0)
    }

    // spec-example: ledger-validation / the default files
    @Test func `Without a ledger the files under manuscript are read`() throws {
        let box = try Manuscript(["manuscript/main.tex": Case.manuscript, "manuscript/propositions/main.json": #"{"propositions": []}"#])
        #expect(Case.swift([], in: box).stdout.contains("JSON: manuscript/propositions/main.json\nTeX:  manuscript/main.tex\n"))
        try (Case.four.joined(separator: "\n")).write(to: box.root.appendingPathComponent("manuscript/propositions/main.jsonl"), atomically: true, encoding: .utf8)
        #expect(Case.swift([], in: box).stdout.contains("JSONL: manuscript/propositions/main.jsonl\nTeX:"))
        try Case.meta("1.9").write(to: box.root.appendingPathComponent("manuscript/propositions/_meta.json"), atomically: true, encoding: .utf8)
        #expect(Case.swift([], in: box).stdout.contains("Meta: manuscript/propositions/_meta.json\n"))
        let both = Case.swift(["--json", "a", "--jsonl", "b"], in: box)
        #expect(both.exit == 2 && both.stdout.isEmpty && both.stderr.contains("--json and --jsonl"))
        #expect(Case.swift(["main.jsonl"], in: box).exit == 2)
    }

    // spec-example: ledger-validation / R9 names what it did not examine
    @Test func `R9 lists each proposition it did not examine with the reason`() throws {
        let test = try #require(Case.all.first { $0.name == "R9 every way past it" })
        let lines = try test.run().stdout.components(separatedBy: "\n")
        let start = try #require(lines.firstIndex { $0.hasSuffix("not a mismatch):") })
        #expect(lines[start] == "[summary] R9 — 11 prop(s) not examined (skipped from env check, not a mismatch):")
        #expect(Array(lines[(start + 1)...(start + 11)]) == [
            "    \(Case.id(1)) — it has no containing_block",
            "    \(Case.id(2)) — it has no location",
            "    \(Case.id(3)) — its location 'main.tex:L9-L3' cannot be read",
            "    \(Case.id(4)) — its location 'page 3' cannot be read",
            "    \(Case.id(5)) — its location 'x.tex:L9' names a file that is not in the input tree",
            "    \(Case.id(6)) — no environment has the label of its containing_block 'thm:none'",
            "    \(Case.id(7)) — no environment has the label of its containing_block 'theorem:main'",
            "    \(Case.id(8)) — no environment has the label of its containing_block 'theorem:x'",
            "    \(Case.id(10)) — the label of its containing_block 'far' stands more than two lines after the \\begin of the environment around it",
            "    \(Case.id(11)) — the environment with the label of its containing_block 'open' has no \\end",
            "    \(Case.id(12)) — it has no containing_block",
        ])
    }

    // spec-example: ledger-validation / a label that does not name its environment
    @Test func `R9 says of a label only what is so`() throws {
        let blocks = try rule("R9", of: "R9 labels that do not name their environment")
        #expect(blocks.nothingToCompare == [Case.id(1), Case.id(2)])
        #expect(blocks.skipped.map(\.unit) == [Case.id(3)])
        #expect(blocks.skipped.first?.reason == "the environment around the label of its containing_block 'thm:c' has another label before it")
        let far = Case(name: "", ledger: [Case.row(1, ["containing_block": #""thm:far""#]), Case.row(1, ["containing_block": #""eq:far""#])],
                       tex: Case.manuscript + "\\begin{theorem}\n\n\n\\label{thm:far}\n\\end{theorem}\n")
        let lines = try far.run().stdout.components(separatedBy: "\n")
        #expect(lines.contains("    line 1 — the label of its containing_block 'thm:far' stands more than two lines after the \\begin of the environment around it"))
    }

    // spec-example: ledger-validation / a proposition without its class
    @Test func `From schema 1_10 on a missing claim_type is an error and a missing evidence_class a warning`() throws {
        func run(_ ledger: [String], _ version: String = "1.10") throws -> Case.Output {
            let test = Case(name: "", ledger: ledger, meta: Case.meta(version))
            return try test.run()
        }
        #expect(try run(Case.four) == run(Case.four, "1.9"))
        let noClass = try run([Case.row(1, ["evidence_class": nil])] + Case.four.dropFirst())
        #expect(noClass.exit == 0 && noClass.stdout.contains("[WARN] R11 evidence-class-required — 1 prop(s) have no evidence_class\n"))
        #expect(noClass.stdout.contains("(\(Case.id(1))): R11: no evidence_class, which schema_version 1.10 and later require of every claim_type but connective, reference, scope_qualifier, commentary\n"))
        #expect(try run([Case.row(1, ["evidence_class": "null"])] + Case.four.dropFirst()).exit == 1)
        let noType = try run([Case.row(1, ["claim_type": nil])] + Case.four.dropFirst())
        #expect(noType.exit == 1 && noType.stdout.contains("[FAIL] R12 claim-type-required — 1 prop(s) have no claim_type\n"))
        for type in ["connective", "reference", "scope_qualifier", "commentary"] {
            let exempt = try run(Case.four.dropLast() + [Case.row(4, ["claim_type": "\"\(type)\"", "evidence_class": nil, "asserts": "[]"])])
            #expect(exempt.exit == 0 && !exempt.stdout.contains("WARNING"), "\(type): \(exempt.stdout)")
        }
        let neither = [Case.row(1, ["evidence_class": nil, "claim_type": nil])] + Case.four.dropFirst()
        let both = try run(neither).stdout
        #expect(both.contains("[WARN] R11 evidence-class-required — 1 prop") && both.contains("[FAIL] R12 claim-type-required — 1 prop"))
        #expect(try !run(neither, "1.9").stdout.contains("-required"))
    }

    // MARK: - The report

    /// The report of a case; nil when the check could not be done.
    static func report(_ test: Case) throws -> CheckReport? {
        guard test.given.first != "view-ordinal" else { return nil }
        let options = try ValidateLedgerOptions.parse(test.given)
        let box = try test.box()
        let paths = LedgerValidation.paths(jsonl: options.jsonl, json: options.json, meta: options.meta, tex: options.tex, box.root)
        let (result, report) = withExtendedLifetime(box) { LedgerValidation.run(paths, strict: options.strict, workingDirectory: box.root) }
        guard result.exitCode == 2 else { return report }
        #expect(report.rules.map(\.id) == LedgerValidator.ruleNames.map(\.id) && report.rules.map(\.unit) == LedgerValidator.ruleNames.map(\.unit) && report.inputs.isEmpty)
        for rule in report.rules { #expect(rule.notRun == result.reason && rule.examined.isEmpty && rule.skipped.isEmpty) }
        return nil
    }

    /// Every unit of the input is in exactly one list of every rule that ran, and what is printed is in it.
    private func judge(_ test: Case, _ report: CheckReport) throws {
        #expect(report.problems.isEmpty, "\(test.name): \(report.problems)")
        #expect(report.rules.map(\.id) == LedgerValidator.ruleNames.map(\.id))
        let units = try #require(report.rules.first { $0.id == "R8" }).examined
        #expect(Set(units.map { JSONKey($0) }).count == units.count)
        for rule in report.rules {
            let listed = rule.examined + rule.nothingToCompare + rule.skipped.map(\.unit)
            if rule.unit == .proposition, rule.notRun == nil {
                #expect(Set(listed.map { JSONKey($0) }) == Set(units.map { JSONKey($0) }), "\(test.name): \(rule.id)")
            } else if rule.notRun == nil, rule.unit != .section {
                #expect(listed.count == 1, "\(test.name): \(rule.id)")
            }
            #expect(rule.notRun != nil || rule.unit == .file || !rule.scope.isEmpty || ["R2", "R3", "R8", "R10"].contains(rule.id), "\(rule.id)")
        }
        let output = try test.run().stdout
        for severity in ["error", "warning"] {
            let printed = output.components(separatedBy: "\n").first { $0.hasSuffix(" \(severity.uppercased())(s) ===") }?.dropFirst(4).prefix { $0.isNumber }
            // The report also names the propositions on a circle that the lines do not name.
            let found = report.rules.flatMap(\.findings).filter { $0.severity == severity && !$0.message.hasPrefix("on a cycle of citations among") }
            #expect(found.count == printed.flatMap { Int($0) } ?? 0, "\(test.name): \(severity)")
        }
    }

    // spec-example: ledger-validation / every unit is in one list
    @Test func `Every unit is in one list of every rule`() throws {
        var random = Seeded(state: 68)
        for test in Case.all + (0..<100).map({ .generated($0, &random) }) {
            guard let report = try Self.report(test) else {
                #expect(test.exit == 2 || test.given.first == "view-ordinal", "\(test.name) has no report")
                continue
            }
            try judge(test, report)
        }
    }

    private func rule(_ id: String, of name: String) throws -> CheckReport.Rule {
        let test = try #require(Case.all.first { $0.name == name }, "no case \(name)")
        let report = try #require(try Self.report(test))
        return try #require(report.rules.first { $0.id == id })
    }

    // spec-example: ledger-validation / what a rule passes over
    @Test func `The report names what each rule passes over`() throws {
        let one = Case.id(1), two = Case.id(2)
        let twice = try rule("R2", of: "R8 an id used three times")
        #expect(twice.skipped.map(\.unit) == ["line 1", "line 3"] && twice.examined.isEmpty)
        #expect(twice.skipped.first?.reason == "line 3 has the same id, and the rule reads the last one only")
        #expect(twice.nothingToCompare == ["line 4", two])

        let circles = try rule("R3", of: "R3 circles")
        #expect(circles.findings.filter { $0.message.contains("cycle") }.map(\.unit) == [one, one, Case.id(4), two, Case.id(3)])
        let leaves = try rule("R3", of: "R3 every type that nobody cites")
        #expect(leaves.findings.filter { $0.severity == "info" }.count == LedgerVocabulary.structuralLeafTypes.count)

        let retired = try rule("R1", of: "R1 retired in every way")
        #expect(retired.findings.filter { $0.severity == "info" }.map(\.unit) == [two, Case.id(7)])
        #expect(retired.skipped.map(\.unit) == [Case.id(5)])
        #expect(try rule("R13", of: "R1 retired in every way").nothingToCompare == [two, Case.id(5), Case.id(7)])

        let sections = try rule("R1.5", of: "R1.5 every form of a section")
        #expect(sections.examined == ["section:L2", "section:L4", "section:L5", "section:L6", "section:L12"])
        #expect(sections.skipped.map(\.unit) == ["section:L7", "section:L8", "section:L8 (command 2)", "section:L13", "section:L14", "section:L16"])
        #expect(try rule("R1.5", of: "R1.5 locations past the end and unreadable").scope.last?.hasPrefix("4 proposition(s) cover nothing") == true)
        #expect(try rule("R1.5", of: "R9 an empty manuscript").scope.contains("no \\section command that R1.5 reads"))

        let blocks = try rule("R9", of: "R9 every way past it")
        #expect(blocks.skipped.count == 11, "\(blocks.skipped)")
        #expect(blocks.nothingToCompare == [Case.id(9), Case.id(13)])
        #expect(try rule("R9", of: "R9 no environment").notRun == "no theorem-like environment with a label in the files of the manuscript")

        #expect(try rule("R4", of: "a ledger that holds").nothingToCompare == ["article"])
        let pattern = try rule("R4", of: "R4 pattern C")
        #expect(pattern.examined == ["article"] && pattern.scope[2].contains("not examined, because they come later: \(two)"))
        #expect(pattern.findings.map(\.message) == ["\(one): H is introduced as bijection but no 'H(0) = 0' boundary asserted — potential #61-style incoherence"])

        for id in ["R7", "R11", "R12"] { #expect(try rule(id, of: "schema 1.1").notRun == "schema_version is below 1.2, missing or not a version") }
        #expect(try rule("R11", of: "a profile that is none").notRun == "the profile of the ledger is not valid")
        let classes = try rule("R11", of: "fields that are missing under schema 1.9")
        #expect(classes.examined == [two] && classes.skipped.map(\.unit) == [one, Case.id(3)] && classes.nothingToCompare == [Case.id(4)])
        #expect(try rule("R12", of: "fields that are missing under schema 1.9").skipped.map(\.unit) == [two, Case.id(3)])
        #expect(try rule("R10", of: "fields that are missing under schema 1.9").skipped.map(\.unit) == [two, Case.id(3)])

        let anchors = try rule("R13", of: "R13 what cannot be anchored")
        #expect(anchors.examined.isEmpty && anchors.skipped.count == 7)
        #expect(anchors.skipped.first { $0.unit == Case.id(6) }?.reason == "its text is in no file of the manuscript, which is what R1 judges")
        #expect(try rule("R13", of: "R13 one of two with an id is retired").skipped.map(\.unit) == [one])
    }

    // spec-example: ledger-validation / the report changes no line
    @Test func `The report is written with the digest of each file, and changes no line`() throws {
        let test = try #require(Case.all.first { $0.name == "a snapshot that holds" })
        let box = try test.box()
        let before = try FileManager.default.subpathsOfDirectory(atPath: box.root.path).sorted()
        let plain = Case.swift(test.given, in: box)
        #expect(try FileManager.default.subpathsOfDirectory(atPath: box.root.path).sorted() == before)
        #expect(Case.swift(test.given + ["--report", "report.json"], in: box) == plain)
        let text = try String(contentsOf: box.root.appendingPathComponent("report.json"), encoding: .utf8)
        #expect(text.hasSuffix("}\n"))
        let value = try JSONValue.parse(text)
        #expect(value["command"]?.string == "validate ledger" && value["mode"]?.members?.isEmpty == true)
        let inputs = try #require(value["inputs"]?.array)
        #expect(inputs.map { $0["path"]?.string } == ["_meta.json", "main.jsonl", "main.tex", "parts/a.tex"])
        for input in inputs {
            let bytes = try Data(contentsOf: box.root.appendingPathComponent(try #require(input["path"]?.string)))
            #expect(input["sha256"]?.string == CheckReport.digest(bytes))
        }
        _ = Case.swift(test.given + ["--strict", "--report", "report.json"], in: box)
        #expect(try String(contentsOf: box.root.appendingPathComponent("report.json"), encoding: .utf8).contains("\"mode\": {\"strict\": \"true\"}"))
    }

    // spec-example: ledger-validation / the two validators print the same
    @Test(.enabled(if: ParityTests.interpreter != nil))
    func `A main file that is a link has its parts beside the file it leads to`() throws {
        let test = try #require(Case.all.first { $0.name == "R13 files" })
        let box = try test.box()
        try FileManager.default.createDirectory(at: box.root.appendingPathComponent("links"), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(atPath: box.root.path + "/links/paper.tex", withDestinationPath: "../main.tex")
        let arguments = ["--jsonl", "main.jsonl", "--meta", "_meta.json", "--tex", "links/paper.tex"]
        let python = try withExtendedLifetime(box) { try Case.python([(arguments, box.root)]) }
        var output = Case.swift(arguments + ["--report", "report.json"], in: box)
        output.stdout = Case.withoutSkippedList(output.stdout)
        #expect(output == python[0])
        let report = try JSONValue.parse(try String(contentsOf: box.root.appendingPathComponent("report.json"), encoding: .utf8))
        let paths = report["inputs"]?.array?.compactMap { $0["path"]?.string } ?? []
        #expect(paths.count == 4 && paths[2] == "links/paper.tex" && paths.last?.hasSuffix("/parts/a.tex") == true, "\(paths)")
        #expect(paths.last.map { FileManager.default.fileExists(atPath: $0) } == true)
    }

    // spec-example: ledger-validation / a report in place of an input
    @Test func `The report does not replace a file the check reads`() throws {
        let test = Case(name: "", ledger: Case.four)
        let box = try test.box()
        try FileManager.default.createSymbolicLink(atPath: box.root.path + "/link", withDestinationPath: "main.jsonl")
        for name in ["main.jsonl", "./main.tex", "link", "_meta.json"] {
            let output = Case.swift(test.given + ["--report", name], in: box)
            #expect(output.exit == 2 && output.stderr == "error: the report \(name) would be written over a file that the command reads\n", "\(name)")
        }
        #expect(try String(contentsOf: box.root.appendingPathComponent("main.jsonl"), encoding: .utf8) == Case.four.joined(separator: "\n") + "\n")
        #expect(Case.swift(test.given + ["--report", "none/report.json"], in: box).exit == 2)
        // A check that could not be done says so in its report.
        #expect(Case.swift(["--jsonl", "none", "--strict", "--report", "report.json"], in: box).exit == 2)
        let report = try JSONValue.parse(try String(contentsOf: box.root.appendingPathComponent("report.json"), encoding: .utf8))
        #expect(report["mode"]?["strict"]?.string == "true")
        #expect(report["rules"]?.array?.allSatisfy { $0["not_run"]?.string == "propositions source not found: none" } == true)
    }
}

extension LedgerValidatorCase {
    /// A ledger and a manuscript of two files put together at random. No field has a value on which the
    /// Python validator stops.
    static func generated(_ number: Int, _ random: inout Seeded) -> LedgerValidatorCase {
        func pick<T>(_ items: [T], _ random: inout Seeded) -> T { items.randomElement(using: &random)! }
        let sentences = ["Hence $\\eta(1,s) = s$ for all $s$.", "Case A: the map is \\emph{linear}.", "所有的映射都是連續的。", "50\\% of the maps are \\textbf{open.}",
                         "We have\n\\[ x \\leq y \\]\nand no more.", "A sentence % with a note\nover two lines.", "The end.", "Let σ-constant + log $u$: $v = 1$.",
                         "\\item One of two.", "e\u{301}tale maps, x &= y \\\\ z & w"]
        let lines = ["\\section{A}", "\\section*{B % c}", "\\begin{theorem}\\label{thm:a}", "\\end{theorem}", "\\begin{lemma}", "\\label{lem:b}", "\\end{lemma}", "\\begin{proof}", "\\end{proof}",
                     "\\begin{proof}[Of \\ref{lem:b}]", "\\begin{comment}", "\\end{comment}", "% \\section{No}", "", " ", "\\input{b}", "\\subfile{x}", "\u{0C}", "\\url{a%b}\\section{C}"]
        func text(_ count: Int, _ random: inout Seeded) -> String {
            (0..<count).map { _ in Bool.random(using: &random) ? pick(sentences, &random) : pick(lines, &random) }.joined(separator: "\n") + "\n"
        }
        var main = text(Int.random(in: 0...45, using: &random), &random)
        var part = text(Int.random(in: 0...20, using: &random), &random).replacingOccurrences(of: "\\input{b}", with: "x")
        // After a form feed the two count the lines of the input tree differently (`multifile-manuscript-support`).
        if main.contains("\\subfile") { main = main.replacingOccurrences(of: "\u{0C}", with: "") }
        if part.contains("\\subfile") { part = part.replacingOccurrences(of: "\u{0C}", with: "") }
        let count = Int.random(in: 1...9, using: &random)
        let ledger = (1...count).map { _ -> String in
            let quoted = { (text: String) in JSONValue.quoted(text) }
            var fields: [String: String?] = [
                "id": quoted(id(Int.random(in: 1...(count + 2), using: &random))),
                "text": quoted(pick(sentences + ["Not there.", "The", "% The end."], &random).split(separator: "\n").joined(separator: pick([" ", "\n", "  "], &random))),
                "location": pick([nil, "null", quoted("L0"), quoted("b.tex:L\(Int.random(in: 1...20, using: &random))"), quoted("main.tex:L\(Int.random(in: 1...45, using: &random))"), quoted("c.tex:L1")]
                    + (0..<8).map { _ in quoted("L\(Int.random(in: 1...45, using: &random))") }
                    + (0..<4).map { _ in let a = Int.random(in: 1...40, using: &random); return quoted("L\(a)-L\(a + Int.random(in: -1...6, using: &random))") }, &random),
                "containing_block": pick([nil, quoted("thm:a"), quoted("lemma:lem:b"), quoted("thm:a/proof"), quoted("sec:x"), quoted("lem:none")], &random),
                "claim_type": pick([nil] + ["claim", "connective", "axiom", "result", "hypothesis", "commentary", "x"].map(quoted), &random),
                "evidence_class": pick([nil, "null"] + ["derived", "tested", "x"].map(quoted), &random),
                "asserts": pick([nil, "[]", #"["η(1,s) = s"]"#, #"["eta(lambda, s) = f(s)", "f-extended"]"#, #"["H(0) = 0"]"#], &random),
                "introduces": pick([nil, nil, #"["H"]"#], &random),
                "cites": "[" + (0..<Int.random(in: 0...3, using: &random)).map { _ in quoted(id(Int.random(in: 1...(count + 3), using: &random))) }.joined(separator: ", ") + "]",
            ]
            if Int.random(in: 0..<4, using: &random) == 0 {
                fields["retired"] = retired(["mechanism": pick(["removed", "line_comment", "comment_env", "x"].map(quoted), &random)])
            }
            return "{" + fields.compactMap { field in field.value.map { (field.key, $0) } }.sorted { $0.0 < $1.0 }.map { "\"\($0.0)\": \($0.1)" }.joined(separator: ", ") + "}"
        }
        let meta = pick([nil, meta("1.1"), meta("1.5"), meta("1.6"), meta("1.7", #""profile": "empirical""#), meta("1.9", #""source": {"parts": ["b.tex"]}"#)], &random)
        var test = LedgerValidatorCase(name: "generated \(number)", ledger: ledger, tex: main, meta: meta, files: ["b.tex": part])
        if Int.random(in: 0..<5, using: &random) == 0 { test.arguments = test.given + ["--strict"] }
        return test
    }
}
