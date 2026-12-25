import Foundation
import Testing
@testable import PropositionsKit

/// `propositions validate structure`, the port of `validate-structure.py` (issue 68). The Python stays, so the
/// two are run on the same files and have to print the same and exit alike.
struct ValidateStructureTests {
    typealias Case = StructureCase
    private static func id(_ number: Int) -> String { Case.id(number) }

    // MARK: - Both languages

    /// Runs every case through both, in text and in JSON.
    private func compare(_ cases: [Case]) throws {
        let boxes = try cases.map { try Manuscript($0.files) }
        var runs: [(test: Case, box: Manuscript, arguments: [String])] = []
        for (test, box) in zip(cases, boxes) { for format in ["text", "json"] { runs.append((test, box, test.arguments(["--format", format]))) } }
        let answers = try Case.python(runs.map { ($0.box.root.path, $0.arguments) })
        for (run, python) in zip(runs, answers) {
            let swift = PropositionsCLI.run(["validate", "structure"] + run.arguments, workingDirectory: run.box.root)
            #expect(swift.stdout.map { $0 + "\n" }.joined().utf8.elementsEqual(python.stdout.utf8), "\(run.test.name)\nPython printed:\n\(python.stdout)\nSwift printed:\n\(swift.stdout.joined(separator: "\n"))")
            #expect(swift.stderr.map { $0 + "\n" }.joined().utf8.elementsEqual(python.stderr.utf8), "\(run.test.name): \(python.stderr) \(swift.stderr)")
            #expect(python.exitCode == Int(swift.exitCode), "\(run.test.name)")
        }
    }

    static let generatedCases = ProcessInfo.processInfo.environment["STRUCTURE_CASES"].flatMap(Int.init) ?? 250

    // spec-example: article-structure / the two validators on generated articles
    @Test(.enabled(if: ParityTests.interpreter != nil))
    func `Generated articles print the same in both languages`() throws {
        let cases = (0..<Self.generatedCases).map(Case.generated)
        var exits: [Int32: Int] = [:], failing: Set<String> = [], warning: Set<String> = []
        for test in cases {
            let result = try test.swift()
            exits[result.exitCode, default: 0] += 1
            for (rule, _) in StructureCheck.rules {
                if result.stdout.contains(where: { $0.hasPrefix("[FAIL] \(rule) ") }) { failing.insert(rule) }
                if result.stdout.contains(where: { $0.hasPrefix("[WARN] \(rule) ") }) { warning.insert(rule) }
            }
        }
        // The cases reach every rule, and every exit code.
        #expect(failing == ["S1", "S2", "S3", "S4", "S5", "S9"] && warning.isSuperset(of: ["S4", "S6", "S7", "S8"]), "\(failing) \(warning)")
        #expect([0, 1, 2].allSatisfy { (exits[$0] ?? 0) >= 5 }, "\(exits)")
        try compare(cases)
    }

    /// One fault or pattern each, with the rules that fail and that warn.
    static var cases: [(test: Case, fails: Set<String>, warns: Set<String>)] {
        func opens(_ id: String, _ kind: String) -> [[String: Any]] { [["id": id, "kind": kind]] }
        return [
            (Case("an article without a fault", 4), [], []),
            (Case("the example of the specification", 3) { $0.record(2, ["relation": "Consequence"]); $0.records[2] = ["prop_id": "stray"] }, ["S1", "S2"], []),
            (Case("a missing, a duplicate, an extra record and one out of order", 5) {
                $0.records.remove(at: 1)
                $0.records.append($0.records[0])
                $0.records.append(["prop_id": "stray"])
                $0.records.append(["prop_id": 7])
                $0.records.swapAt(1, 2)
            }, ["S1"], []),
            (Case("a retired row, and one whose retired key holds null", 5) { $0.retire(2, 4); $0.rows[3]["retired"] = NSNull(); $0.record(3, ["head": id(1)]); $0.record(5, ["head": id(1)]) }, [], []),
            (Case("two rows with one id", 4) { $0.rows[2]["id"] = id(2); $0.records.remove(at: 2); $0.record(4, ["head": id(1)]) }, [], []),
            (Case("ids that are no strings", 4) { $0.rows[1]["id"] = 7; $0.rows[2]["id"] = NSNull(); $0.rows[3]["id"] = 1.5; $0.records.removeLast(3) }, ["S1"], []),
            (Case("two spellings of one letter", 3) {
                $0.rows[1]["id"] = "\u{E9}"; $0.rows[2]["id"] = "e\u{301}"
                $0.records = [["prop_id": id(1)], ["prop_id": "\u{E9}", "head": id(1), "relation": "continue"], ["prop_id": "e\u{301}", "head": "\u{E9}", "relation": "basis"]]
            }, [], ["S8"]),
            (Case("heads of every wrong kind", 9, starts: [1, 7]) {
                $0.record(2, ["head": id(2)]); $0.record(3, ["head": id(8)]); $0.record(4, ["head": 7]); $0.record(5, ["head": "pending"])
                $0.record(6, ["head": NSNull(), "relation": nil]); $0.record(8, ["relation": "Consequence", "refers_to": 1]); $0.record(7, ["relation": "continue"])
            }, ["S2"], []),
            (Case("two roots, no root and a cycle", 9, starts: [1, 4, 7]) {
                $0.record(2, ["head": nil, "relation": nil]); $0.record(4, ["head": id(6), "relation": "reason"]); $0.record(8, ["head": id(9)]); $0.record(9, ["head": id(8)])
            }, ["S2"], []),
            (Case("a draft whose last paragraph has no root yet", 5, starts: [1, 3], partial: true) {
                $0.record(3, ["head": id(4), "relation": "reason"]); $0.record(4, ["head": "pending", "relation": nil]); $0.record(5, ["head": "pending", "relation": "soon"])
            }, ["S2"], []),
            (Case("pending before the last paragraph", 4, starts: [1, 3], partial: true) { $0.record(2, ["head": "pending"]) }, ["S2"], []),
            (Case("also entries of every wrong kind", 4) {
                $0.record(3, ["also": [["to": id(3), "relation": "basis"], ["to": id(2), "relation": "contrast"], ["to": "x"], 7, ["to": id(4), "relation": "basis"]] as [Any]])
                $0.record(4, ["also": "x"]); $0.record(2, ["also": NSNull()])
            }, ["S2"], ["S8"]),
            (Case("commitments of every wrong kind", 8) {
                $0.record(1, ["opens": opens("c-1", "aim") + opens("C 1", "aim") + opens("c-2", "Aim") + opens("c-3", "future_work") + [["id": 7]]])
                $0.record(2, ["opens": "c-4", "discharges": ["c-3", "c-9", "c-5"]]); $0.record(3, ["opens": opens("c-1", "plan"), "discharges": "c-1"])
                $0.record(4, ["opens": opens("c-5", "setup"), "discharges": ["c-5"]]); $0.record(5, ["discharges": [1]])
                $0.record(6, ["opens": opens("c-" + String(repeating: "x", count: 63), "plan") + opens("c-" + String(repeating: "x", count: 62), "plan")])
            }, ["S3", "S4"], []),
            (Case("the same in a draft", 4, partial: true) { $0.record(1, ["opens": opens("c-1", "aim") + opens("c-2", "setup")]); $0.structure["thesis"] = [Any]() }, [], []),
            (Case("a setup that nothing uses", 3) { $0.record(1, ["opens": opens("c-1", "setup")]) }, [], ["S4"]),
            (Case("an abstract that opens commitments", 4, starts: [1, 3]) {
                $0.structure["sections"] = [Case.section("a", 1, role: "abstract"), Case.section("b", 3)]
                $0.paragraph(1, ["head": nil, "relation": nil])
                $0.record(1, ["opens": [["id": "c-1", "kind": "aim"], ["kind": "aim"], ["id": ["x": 1.0]]]]); $0.record(2, ["opens": [7]])
                $0.record(4, ["discharges": ["c-1"]])
            }, ["S3", "S5"], []),
            (Case("sections of every wrong kind", 8, starts: [1, 3, 5, 7]) {
                $0.structure["sections"] = [Case.section("a", 3), 7, ["id": ""], Case.section("a", 5, role: "literature"), Case.section("b", 5, role: "abstract"),
                                            ["id": "c", "heading": " \u{3000}", "role": 7, "first_prop": "x"]] as [Any]
            }, ["S5"], ["S6"]),
            (Case("a section that starts inside a paragraph, and one with a later parent", 6, starts: [1, 4]) {
                $0.structure["sections"] = [Case.section("a", 1), Case.section("b", 3, parent: "c"), Case.section("c", 4, parent: "a"), Case.section("d", 5, parent: "d")]
            }, ["S5"], []),
            (Case("paragraphs of every wrong kind", 8, starts: [1, 2, 3, 4]) {
                $0.paragraph(0, ["relation": "continue"]); $0.paragraph(1, ["head": "p-2"]); $0.paragraph(2, ["head": "p-4", "relation": nil]); $0.paragraph(3, ["head": "p-3", "relation": "x"])
            }, ["S5"], []),
            (Case("a paragraph list out of order", 6, starts: [1, 3, 5]) { $0.paragraph(0, ["first_prop": id(5)]); $0.paragraph(1, ["id": "p-3"]); $0.paragraph(2, ["id": 7]) }, ["S5"], ["S2"]),
            (Case("no lists, no thesis", 2) { $0.structure = ["structure_version": "2.0"] }, ["S5"], ["S2", "S6"]),
            (Case("a paragraph head in another section, and a section of two roots", 5, starts: [1, 2, 3, 4]) {
                $0.structure["sections"] = [Case.section("a", 1), Case.section("b", 3)]; $0.paragraph(2, ["head": nil, "relation": nil]); $0.paragraph(1, ["head": nil, "relation": nil])
            }, ["S5"], []),
            (Case("an announcement kept far away", 6, starts: [1, 2, 3, 4]) {
                $0.structure["sections"] = [Case.section("a", 1), Case.section("b", 2), Case.section("c", 3), Case.section("d", 4)]
                for index in 1...3 { $0.paragraph(index, ["head": nil, "relation": nil]) }
                $0.record(1, ["opens": opens("far", "announcement") + opens("near", "announcement")]); $0.record(2, ["discharges": ["near"]]); $0.record(5, ["discharges": ["far"]])
            }, [], ["S6"]),
            (Case("arcs that cross", 8, starts: [1, 5, 6, 7]) {
                $0.record(2, ["head": id(4)]); $0.record(3, ["head": id(1)]); $0.record(4, ["head": id(1)])
                $0.paragraph(1, ["head": "p-4"]); $0.paragraph(2, ["head": "p-1"]); $0.paragraph(3, ["head": "p-1"])
            }, [], ["S7"]),
            (Case("basis edges", 5) {
                $0.record(2, ["relation": "basis"]); $0.record(3, ["relation": "basis", "also": [["to": id(1), "relation": "basis"], ["to": id(4), "relation": "basis"]]])
                $0.rows[2]["cites"] = [id(2), 7, id(4)]; $0.rows[1]["cites"] = "abc"
            }, [], ["S8"]),
            (Case("moves and types outside the vocabulary", 4, starts: [1, 3]) {
                $0.record(1, ["move": "raise-objection"]); $0.record(2, ["move": "reply"]); $0.record(3, ["move": ["x"]])
                $0.paragraph(0, ["type": "objection-reply"]); $0.paragraph(1, ["type": "illustration"])
                $0.records.append(["prop_id": "stray", "move": NSNull()])
            }, ["S1", "S9"], []),
        ]
    }

    @Test func `Each case fails and warns where it should`() throws {
        for (test, fails, warns) in Self.cases {
            let result = try test.swift()
            func rules(_ status: String) -> Set<String> {
                Set(result.stdout.filter { $0.hasPrefix("[\(status)] S") }.map { String($0.split(separator: " ")[1]) })
            }
            #expect(rules("FAIL") == fails, "\(test.name): \(result)")
            #expect(rules("WARN") == warns, "\(test.name): \(result)")
            #expect(result.exitCode == (fails.isEmpty ? 0 : 1) && result.stderr.isEmpty, "\(test.name)")
            #expect(result.stdout.filter { $0.contains("] S") && $0.hasPrefix("[") }.count == 9)
        }
    }

    @Test func `The lines of the example of the specification`() throws {
        #expect(try Self.cases[1].test.swift().stdout.prefix(5) == [
            "[FAIL] S1 records-cover-ledger (2 problem(s))",
            "  [S1] line 3: extra record for stray: not a non-retired ledger proposition",
            "  [S1] #3 \(Self.id(3)): missing record",
            "[FAIL] S2 paragraph-trees (1 problem(s))",
            "  [S2] #2 \(Self.id(2)): relation 'Consequence' not in {continue, restatement, specification, instance, addition, contrast, reason, consequence, sequence, basis}",
        ])
    }

    // spec-example: article-structure / the two validators print the same
    @Test(.enabled(if: ParityTests.interpreter != nil))
    func `Each case prints the same in both languages`() throws {
        try compare(Self.cases.map(\.test))
    }

    /// The files of `tests/fixtures`, those that the retired tools were recorded on included, and paths written in several ways.
    @Test(.enabled(if: ParityTests.interpreter != nil))
    func `The fixtures print the same in both languages`() throws {
        let fixtures = repositoryRoot.appendingPathComponent("tests/fixtures")
        var runs: [[String]] = []
        for name in ["structure", "structure-v1"] {
            for more in [[], ["--partial"], ["--format", "json"], ["--partial", "--format=json"]] { runs.append(["--jsonl", "\(name)/main.jsonl"] + more) }
        }
        let ledger = "structure/main.jsonl"
        runs += [
            ["--jsonl", ".//structure/./main.jsonl", "--format", "json"], ["--jsonl", fixtures.path + "/structure/main.jsonl", "--format", "json"],
            ["--jsonl", "structure"], ["--jsonl", ""], ["--jsonl", "/"], ["--jsonl", "none/../none.jsonl"], ["--jsonl", "structure/README.md/main.jsonl"],
            ["--jsonl", ledger, "--structure", "structure-v1/structure.json"], ["--jsonl", ledger, "--discourse", "none/discourse.jsonl"],
            ["--jsonl", ledger, "--structure", "."], ["--jsonl", ledger, "--discourse", "structure-v1/discourse.jsonl"],
            ["--jsonl", "structure-v1/main.jsonl", "--discourse", "structure/discourse.jsonl", "--structure", "structure/structure.json"],
            ["--jsonl", ledger, "--vocabulary", "none.yaml"], ["--jsonl", "none", "--jsonl", ledger, "--partial", "--partial", "--format", "json", "--format", "text"], ["--jsonl", "structure/_meta.json"],
        ]
        for (arguments, python) in zip(runs, try Case.python(runs.map { (fixtures.path, $0) })) {
            let swift = PropositionsCLI.run(["validate", "structure"] + arguments, workingDirectory: fixtures)
            #expect(swift.stdout.map { $0 + "\n" }.joined() == python.stdout, "\(arguments)")
            #expect(python.exitCode == Int(swift.exitCode), "\(arguments): \(python.stderr)")
            if arguments.last != "structure/_meta.json" { #expect(swift.stderr.map { $0 + "\n" }.joined() == python.stderr, "\(arguments)") }
        }
    }

    // spec-example: article-structure / where the two validators differ
    @Test func `What the Swift command says where the Python differs`() throws {
        func refused(_ name: String, _ text: String, _ message: String, _ more: [String] = [], arguments: [String]? = nil) throws {
            var test = Case(name, 3)
            test.raw = [name: text]
            let box = try Manuscript(test.files)
            let result = PropositionsCLI.run(["validate", "structure"] + (arguments ?? test.arguments(more)), workingDirectory: box.root)
            #expect(result == CommandResult(stderr: ["error: " + message], exitCode: 2))
        }
        try refused("main.jsonl", "{\"id\": \"a\"}\n{oops\n", "main.jsonl: JSONL line 2 parse error: malformed JSON")
        try refused("main.jsonl", "{\"id\": NaN}\n", "main.jsonl: JSONL line 1 parse error: malformed JSON")
        try refused("main.jsonl", "[1]\n", "main.jsonl: JSONL line 1 is not a JSON object")
        try refused("main.jsonl", "{\"id\": \"a\"}\n{\"text\": \"b\"}\n", "main.jsonl: prop at index 1 missing required 'id' field")
        try refused("main.jsonl", "{\"id\": [1]}\n", "main.jsonl: JSONL line 1 has an `id` that is a list or an object")
        try refused("main.jsonl", "{\"id\": \"a\", \"cites\": 7}\n", "main.jsonl: JSONL line 1 has a `cites` that is not a list")
        try refused("main.jsonl", "{\"id\": \"a\", \"cites\": 7}\n{\"text\": \"b\"}\n", "main.jsonl: prop at index 1 missing required 'id' field")
        // A line ends at CR, and the CRLF after it ends another.
        try refused("main.jsonl", "{\"id\": \"a\"}\r\r\n{oops\n", "main.jsonl: JSONL line 3 parse error: malformed JSON")
        try refused("discourse.jsonl", "{}\n\n{\"note\": \"a\u{2028}b\"}\n", "discourse.jsonl line 3: invalid JSON")
        try refused("discourse.jsonl", "7\n", "discourse.jsonl line 1: not a JSON object")
        try refused("structure.json", "{\n \"a\": 1\n \"b\": 2}\n", "structure.json: invalid JSON at line 3")
        try refused("structure.json", "[]", "structure.json: not a JSON object")

        var bytes = Case("", 2)
        bytes.records[0]["move"] = "define"
        let box = try Manuscript(bytes.files)
        #expect(PropositionsCLI.run(["validate", "structure", "--jsonl", "main.jsonl"], workingDirectory: box.root) == CommandResult(stderr: [
            "error: the sidecars have moves or paragraph types; name their vocabulary with --vocabulary (catalog/vocabulary.yaml in the directory of the propositions plugin)",
        ], exitCode: 2))
        try Data([0x7B, 0xFF, 0x7D]).write(to: box.root.appendingPathComponent("structure.json"))
        #expect(PropositionsCLI.run(["validate", "structure", "--jsonl", "main.jsonl"], workingDirectory: box.root)
                == CommandResult(stderr: ["error: structure.json: cannot be read as UTF-8 text"], exitCode: 2))
        // Python stops with a traceback at an `also` that is a number; here S2 says it, and the other rules run.
        let also = try Case("", 2) { $0.record(2, ["also": 7]) }.swift()
        #expect(also.exitCode == 1 && also.stdout.contains { $0.hasSuffix("`also` must be a list of {to, relation}") })
        for arguments in [["validate", "structure"], ["validate", "structure", "--jsonl", "x", "--format", "xml"], ["validate", "structure", "--jsonl", "x", "y"]] {
            #expect(PropositionsCLI.run(arguments, workingDirectory: box.root).exitCode == 2)
        }
    }

    // MARK: - The vocabularies

    @Test(.enabled(if: ParityTests.interpreter != nil))
    func `The vocabularies are those of the Python`() throws {
        let answer = try ParityTests().python("""
            import importlib.util
            spec = importlib.util.spec_from_file_location('validate_structure', 'plugins/propositions/scripts/validate-structure.py')
            module = importlib.util.module_from_spec(spec)
            sys.modules[spec.name] = module
            spec.loader.exec_module(module)
            print(json.dumps([module.RELATIONS, module.KINDS, module.ROLES, module.MUST_KEEP] + [list(r) for r in module.RULES]))
            """, input: [String]())
        #expect(try #require(answer as? [[String]]) == [
            StructureVocabulary.relations, StructureVocabulary.kinds, StructureVocabulary.roles, StructureVocabulary.mustKeep,
        ] + StructureCheck.rules.map { [$0.id, $0.name] })
        #expect(OutlineCommitments.kinds == SectionPlacement.commitmentKinds && OutlineCheck.roles == SectionPlacement.sectionRoles)
    }

    static let entry = "  - id: a\n    does: A sentence.\n    zh: 甲\n"
    /// Vocabulary files, each with the message that refuses it, or nil for one that is read.
    static let vocabularies: [(text: String, refusal: String?)] = [
        ("moves:\n\(entry)    not: Not b.\n# a comment\n\nparagraph_types: []\n", nil),
        ("moves:\n\(entry)      # an indented comment\n  - id: 'b-2'\n    does: \"With: a colon # and more\"\n    zh: '乙''s'\n    not:\nparagraph_types:\n\(entry)", nil),
        ("moves:\n\(entry)  - id: b\n    does: It's a:b, [c] {d} & e - f\n    zh: 乙   \nparagraph_types: []\n", nil),
        ("moves:\n\(entry)\(entry)paragraph_types: []\n", "vocabulary.yaml: moves `a` is repeated"),
        ("moves:\n\(entry)    zz: x\n    example: x\nparagraph_types: []\n", "vocabulary.yaml: moves `a` has unknown key(s) example, zz"),
        ("moves:\n  - id: A\n    does: x\n    zh: x\n", "vocabulary.yaml: moves entry 1 has an invalid id 'A'"),
        ("moves:\n  - id:\n    does: x\n", "vocabulary.yaml: moves entry 1 has an invalid id None"),
        ("moves:\n\(entry)  - id: b\n    zh: x\nparagraph_types: []\n", "vocabulary.yaml: moves `b` needs a non-empty `does`"),
        ("moves:\n  - id: b\n    does: x\n    zh: ' '\nparagraph_types: []\n", "vocabulary.yaml: moves `b` needs a non-empty `zh`"),
        ("moves:\n\(entry)", "vocabulary.yaml: `paragraph_types` must be a list"),
        ("moves:\nparagraph_types: []\n", "vocabulary.yaml: `moves` must be a list"),
        ("moves:\n\(entry)paragraph_types: []\nnotes:\n\(entry)", "vocabulary.yaml: unknown top-level key(s) notes"),
        ("# nothing\n", "vocabulary.yaml: not a mapping"),
    ]
    /// What the strict reader refuses, some of which YAML would read.
    static let refusedForms: [(text: String, line: Int)] = [
        ("moves: [unclosed\n", 1), ("moves:\n  - {id: a, does: x, zh: y}\n", 2), ("moves:\n- id: a\n", 2), ("moves:\n  - id: a\n      does: x\n", 3),
        ("moves:\n  - id: a\n    does: x\n      continued\n", 4), ("moves:\n  - id: a\n    does: x: y\n", 3), ("moves:\n  - id: a\n    does: x # y\n", 3),
        ("moves:\n  - id: yes\n", 2), ("moves:\n  - id: 7\n", 2), ("moves:\n  - id: a\n    does: |\n", 3), ("moves:\n  - id: a\n    does: \"a\\n\"\n", 3),
        ("moves:\n  - id: a\n    does: 'a' b\n", 3), ("moves:\n  - id: a\n    id: b\n", 3), ("moves:\n\tid: a\n", 2), ("---\nmoves: []\n", 1),
        ("moves: []\nmoves: []\n", 2), ("moves: []\n  - id: a\n", 2), ("  - id: a\n", 1), ("moves:\n    does: x\n", 2), ("moves:\n  - id: a\n    no: x\n", 3),
        ("moves:\n  - id: a\n    does:x\n", 3), ("\u{FEFF}moves: []\n", 1), ("moves:\n  - id: a\n    does: ~\n", 3), ("moves:\n  - id: a\n    does: a:\n", 3),
    ]

    private func moves(_ vocabulary: String) throws -> CommandResult {
        var test = Case("", 2) { $0.record(1, ["move": "a"]) }
        test.vocabulary = vocabulary
        return try test.swift()
    }

    @Test func `A vocabulary is read or refused with the reason`() throws {
        for (text, refusal) in Self.vocabularies {
            let result = try moves(text)
            #expect(result.stderr == (refusal.map { ["error: \($0)"] } ?? []), "\(text)")
            #expect(result.exitCode == (refusal == nil ? 0 : 2), "\(text)")
        }
        for (text, line) in Self.refusedForms {
            let result = try moves(text)
            #expect(result.exitCode == 2 && result.stderr.first?.hasPrefix("error: vocabulary.yaml: invalid vocabulary (line \(line): ") == true, "\(text) \(result)")
        }
    }

    /// PyYAML reads what the strict reader reads, and reads it alike: the shipped file, and the files above.
    @Test(.enabled(if: ParityTests.interpreter != nil))
    func `The vocabulary reader agrees with PyYAML`() throws {
        let shipped = try String(contentsOfFile: Case.shippedVocabulary, encoding: .utf8)
        let texts = [shipped, shipped.replacingOccurrences(of: "\n", with: "\r\n")] + Self.vocabularies.map(\.text)
        let answer = try ParityTests().python("""
            try:
                import yaml
            except ImportError:
                yaml = None
            print(json.dumps([yaml.safe_load(t) for t in json.load(sys.stdin)] if yaml else ['no yaml']))
            """, input: texts)
        let read = try #require(answer as? [Any])
        try #require(read.count == texts.count, "the Python of this test needs PyYAML, which is not installed")
        for (text, python) in zip(texts, read) {
            let written = String(decoding: try JSONSerialization.data(withJSONObject: python, options: [.fragmentsAllowed]), as: UTF8.self)
            // A key written twice is refused here before PyYAML's reading counts, and no text above has one.
            #expect(try MoveVocabulary.parse(text) == JSONValue.parse(written), "\(text.prefix(300))")
        }
        let vocabulary = try MoveVocabulary(shipped, name: "vocabulary.yaml")
        #expect(vocabulary.moves.count == 25 && vocabulary.paragraphTypes.count == 16)
        #expect(vocabulary.moves.contains(JSONKey("raise-objection")) && vocabulary.paragraphTypes.contains(JSONKey("illustration")))
    }
}
