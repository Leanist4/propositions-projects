import Foundation
import Testing
@testable import PropositionsKit

/// `propositions structure split` and `merge`, the port of `structure-batch.py`, and the refusal of the moves
/// alone while the tree is not in place (issue 179, point 10).
struct StructureBatchTests {
    typealias Case = StructureCase

    private static func arguments(_ command: String, movesOnly: Bool = false, out: String = "out", _ more: [String] = []) -> [String] {
        [command, "--jsonl", "main.jsonl", "--structure", "structure.json", "--discourse", "discourse.jsonl", "--out-dir", out]
            + (movesOnly ? ["--moves-only"] : []) + more
    }

    private static func swift(_ box: Manuscript, _ arguments: [String]) -> CommandResult {
        PropositionsCLI.run(["structure"] + arguments, workingDirectory: box.root)
    }

    /// The files of a directory by name.
    private static func files(_ box: Manuscript, _ directory: String) -> [String: String] {
        let url = box.root.appendingPathComponent(directory)
        let names = (try? FileManager.default.contentsOfDirectory(atPath: url.path)) ?? []
        return Dictionary(uniqueKeysWithValues: names.map { ($0, (try? String(contentsOf: url.appendingPathComponent($0), encoding: .utf8)) ?? "") })
    }

    /// What `structure-batch.py` prints for each case and its exit code, in one process; no exit code stands for a traceback.
    private static func python(_ cases: [(directory: String, arguments: [String])]) throws -> [(stdout: String, stderr: String, exitCode: Int?)] {
        let answer = try ParityTests().python("""
            import contextlib, importlib.util, io, os
            spec = importlib.util.spec_from_file_location('structure_batch', 'plugins/propositions/scripts/structure-batch.py')
            module = importlib.util.module_from_spec(spec)
            sys.modules[spec.name] = module
            spec.loader.exec_module(module)
            out = []
            for case in json.load(sys.stdin):
                os.chdir(case['directory'])
                stdout, stderr = io.StringIO(), io.StringIO()
                with contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
                    try:
                        code = module.main(case['arguments'])
                    except SystemExit as exc:
                        code = exc.code
                    except Exception as exc:
                        code = None
                out.append([stdout.getvalue(), stderr.getvalue(), code])
            print(json.dumps(out))
            """, input: cases.map { ["directory": $0.directory, "arguments": $0.arguments] as [String: Any] })
        return try #require(answer as? [[Any]]).map { ($0[0] as? String ?? "", $0[1] as? String ?? "", ($0[2] as? NSNumber)?.intValue) }
    }

    /// Answers every batch of a directory: with the tree as the records have it, or with a move and a type.
    private static func answer(_ box: Manuscript, _ directory: String, test: Case, movesOnly: Bool, _ change: (inout [String: Any], inout [String: Any]) -> Void = { _, _ in }) throws {
        let positions = Dictionary(uniqueKeysWithValues: test.rows.enumerated().map { ($1["id"] as! String, $0 + 1) })
        let paragraphs = Dictionary(uniqueKeysWithValues: (test.structure["paragraphs"] as! [[String: Any]]).map { ($0["id"] as! String, $0) })
        for (name, text) in files(box, directory) where name.hasPrefix("input-") {
            let batch = try #require(JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any])
            var props: [String: Any] = [:], pars: [String: Any] = [:]
            for entry in batch["propositions"] as! [[String: Any]] {
                let position = (entry["position"] as! NSNumber).intValue
                if movesOnly { props["\(position)"] = ["move": "define \u{E9}\u{2028}"]; continue }
                let record = test.records[position - 1]
                var item: [String: Any] = ["head": NSNull(), "relation": NSNull()]
                if let head = record["head"] as? String { item["head"] = positions[head]!; item["relation"] = record["relation"] ?? NSNull() }
                if position % 3 == 0 { item["note"] = "runner-up: #1; lost because \"it\" is far" }
                if position % 4 == 0 { item["also"] = [["to": 1, "relation": "basis"]] }
                props["\(position)"] = item
            }
            for entry in batch["paragraphs"] as! [[String: Any]] {
                let id = entry["id"] as! String
                pars[id] = movesOnly ? ["type": "setup"] : ["head": paragraphs[id]!["head"] ?? NSNull(), "relation": paragraphs[id]!["relation"] ?? NSNull()]
            }
            change(&props, &pars)
            let data = try JSONSerialization.data(withJSONObject: ["propositions": props, "paragraphs": pars], options: [.sortedKeys])
            try data.write(to: box.root.appendingPathComponent(directory + "/" + name.replacingOccurrences(of: "input-", with: "output-")))
        }
    }

    // MARK: - Both languages

    // spec-example: paragraph-moves / the two batch tools
    @Test(.enabled(if: ParityTests.interpreter != nil))
    func `The batches and the merged files are those of the Python`() throws {
        var runs: [(test: Case, box: Manuscript, moves: Bool, size: String)] = []
        for seed in 0..<120 {
            var test = Case.generated(seed)
            if seed % 3 > 0 {  // Two of three without a fault, so that the runs reach the end.
                let n = 4 + seed % 20
                let starts = [1] + (2...n).filter { ($0 * 7 + seed) % 4 == 0 }
                test = Case("clean \(seed)", n, starts: starts) {
                    $0.rows[1]["cites"] = [Case.id(1), "elsewhere"]; $0.rows[2]["text"] = "Caf\u{E9} \"x\" \\alpha \u{200B}"
                    $0.record(1, ["opens": [["id": "c-1", "kind": "aim"]]]); $0.record(n, ["discharges": ["c-1"]])
                }
            }
            runs.append((test, try Manuscript(test.files), seed % 2 == 0, ["60", "4", "1"][seed % 3]))
        }
        func compare(_ command: String, _ more: (String) -> [String]) throws -> [Int32: Int] {
            let python = try Self.python(runs.map { ($0.box.root.path, Self.arguments(command, movesOnly: $0.moves, out: "python", more($0.size))) })
            var exits: [Int32: Int] = [:]
            for (run, python) in zip(runs, python) {
                let swift = Self.swift(run.box, Self.arguments(command, movesOnly: run.moves, out: "swift", more(run.size)))
                exits[swift.exitCode, default: 0] += 1
                // What the Swift command refuses and the Python did not is a refusal of the closed list.
                if swift.exitCode == 0 {
                    #expect(python.exitCode == 0, "\(run.test.name): \(python.stderr)")
                    let own = Self.files(run.box, "swift"), other = Self.files(run.box, "python")
                    #expect(own.keys.sorted() == other.keys.sorted(), "\(run.test.name)")
                    for (name, text) in own { #expect(text.utf8.elementsEqual((other[name] ?? "").utf8), "\(run.test.name) \(name)\n\(text)\n\(other[name] ?? "")") }
                } else if run.test.name.hasPrefix("clean") {
                    Issue.record("\(run.test.name): \(swift.stderr) | \(python.stderr)")
                } else if python.exitCode == 0 {
                    let why = swift.stderr[0]
                    #expect(why.contains("the tree is not in place") || why.contains("sections must start") || why.contains("is not a list with an entry")
                        || why.contains("structure_version") || why.contains("not a string") || why.contains("no `id`") || why.contains("two entries of") || why.contains("is not a list"), "\(run.test.name): \(why)")
                }
            }
            return exits
        }
        let split = try compare("split") { ["--max-props", $0] }
        #expect(split[0, default: 0] >= 80 && split[1, default: 0] >= 3 && split[2, default: 0] >= 3, "exits \(split)")
        runs = runs.filter { !Self.files($0.box, "swift").isEmpty && $0.test.name.hasPrefix("clean") }
        for run in runs { for directory in ["python", "swift"] { try Self.answer(run.box, directory, test: run.test, movesOnly: run.moves) } }
        #expect(try compare("merge") { _ in [] } == [0: 80])
    }

    // spec-example: paragraph-moves / one batch of a ledger
    @Test func `A batch holds whole paragraphs and the tree`() throws {
        let test = Case("", 5, starts: [1, 3, 5]) { $0.rows[3]["cites"] = [Case.id(1), "elsewhere"] }
        let box = try Manuscript(test.files)
        let result = Self.swift(box, Self.arguments("split", movesOnly: true, ["--max-props", "3"]))
        #expect(result == CommandResult(stdout: ["2 batch(es), 3 paragraphs, 5 propositions: out"], exitCode: 0))
        let files = Self.files(box, "out")
        #expect(files.keys.sorted() == ["input-01.json", "input-02.json"])
        let second = try JSONValue.parse(try #require(files["input-02.json"]))
        #expect((second["paragraphs"]?.array ?? []).compactMap { $0["id"]?.string } == ["p-2", "p-3"])
        let four = try #require(second["propositions"]?.array?[1])
        #expect(Revise.dumps(four) == #"{"position": 4, "paragraph": "p-2", "section": "sec-1", "claim_type": null, "containing_block": null, "text": "Sentence 4.", "cites": [1], "head": 3, "relation": "continue"}"#)
    }

    // MARK: - The tree is in place

    private static let states: [(String, Int, String?)] = [
        ("every head is there; no move, no type", 0, nil),
        ("some moves are there already, one of them in no vocabulary", 0, nil),
        ("a commitment is opened and not kept", 0, nil),
        ("the last head is `pending`", 1, "  #4 \(StructureCase.id(4)): `head` is still `pending`"),
        ("a head in the first paragraph is `pending`", 1, "  #2 \(StructureCase.id(2)): `head` is still `pending`"),
        ("a head names no proposition", 1, "  [S2] #2 \(StructureCase.id(2)): head 'nobody' is not a non-retired ledger proposition or `pending`"),
        ("the paragraphs have no heads", 1, nil),
        ("`structure.json` has no `structure_version`", 2, nil),
    ]

    // spec-example: paragraph-moves / when the moves are annotated alone
    @Test(arguments: states)
    func `The moves are annotated alone only when the tree is in place`(_ name: String, _ code: Int, _ line: String?) throws {
        let test = Case(name, 4, starts: [1, 3]) {
            switch name {
            case "some moves are there already, one of them in no vocabulary": $0.record(1, ["move": "define"]); $0.record(2, ["move": "no-such-move"])
            case "a commitment is opened and not kept": $0.record(1, ["opens": [["id": "c-1", "kind": "aim"]]])
            case "the last head is `pending`": $0.record(4, ["head": "pending", "relation": nil])
            case "a head in the first paragraph is `pending`": $0.record(2, ["head": "pending", "relation": nil])
            case "a head names no proposition": $0.record(2, ["head": "nobody"])
            case "`structure.json` has no `structure_version`": $0.structure["structure_version"] = nil
            case "the paragraphs have no heads": for number in 1...4 { $0.record(number, ["head": nil, "relation": nil]) }
            default: break
            }
        }
        #expect(try SecondReading.specExample("paragraph-moves", "when the moves are annotated alone").contains { $0.first == name })
        let box = try Manuscript(test.files)
        let result = Self.swift(box, Self.arguments("split", movesOnly: true))
        #expect(result.exitCode == Int32(code), "\(result)")
        #expect(Self.files(box, "out").isEmpty == (code != 0))
        if code == 2 { #expect(result.stderr == ["error: structure.json: structure_version None is not '2.0'; migrate version 1.0 sidecars with migrate-structure-v2.py"]) }
        if code == 1 {
            #expect(result.stderr.first == "error: the tree is not in place, so the moves are not annotated alone:")
            #expect(result.stderr.last == "Nothing was written. Do everything that is missing by one full annotation.")
        }
        if let line { #expect(result.stderr.contains(line), "\(result.stderr)"); #expect(result.stderr.count == 3, "\(result.stderr)") }
        // The tree itself is what a full annotation is for, so the same files are split without the flag.
        #expect(Self.swift(box, Self.arguments("split", out: "all")).exitCode == 0)
    }

    @Test func `A merge of moves is refused too when a head has become pending`() throws {
        var test = Case("", 4, starts: [1, 3])
        let box = try Manuscript(test.files)
        #expect(Self.swift(box, Self.arguments("split", movesOnly: true)).exitCode == 0)
        try Self.answer(box, "out", test: test, movesOnly: true)
        test.record(4, ["head": "pending", "relation": nil])
        try test.files["discourse.jsonl"]!.write(to: box.root.appendingPathComponent("discourse.jsonl"), atomically: true, encoding: .utf8)
        #expect(Self.swift(box, Self.arguments("merge", movesOnly: true)).exitCode == 1)
        #expect(Self.files(box, "out")["structure.json"] == nil)
    }

    // MARK: - Merge

    @Test func `A merge of moves changes nothing else, and the validator passes`() throws {
        let test = Case("", 6, starts: [1, 4]) { $0.record(1, ["opens": [["id": "c-1", "kind": "aim"]]]); $0.record(6, ["discharges": ["c-1"]]) }
        let box = try Manuscript(test.files)
        #expect(Self.swift(box, Self.arguments("split", movesOnly: true, ["--max-props", "3"])).exitCode == 0)
        try Self.answer(box, "out", test: test, movesOnly: true) { props, pars in
            for key in props.keys { props[key] = ["move": "define"] }
            for key in pars.keys { pars[key] = ["type": "setup"] }
        }
        #expect(Self.swift(box, Self.arguments("merge", movesOnly: true)) == CommandResult(
            stdout: ["merged 2 batch(es) into out; run `propositions validate structure` on the result"], exitCode: 0))
        let merged = Self.files(box, "out")
        let records = try PythonText.lines(try #require(merged["discourse.jsonl"])).map(JSONValue.parse)
        #expect(records.map { JSONValue.object($0.members!.filter { $0.key != "move" }) } == (try PythonText.lines(test.files["discourse.jsonl"]!).map(JSONValue.parse)))
        let check = PropositionsCLI.run(["validate", "structure", "--jsonl", "main.jsonl", "--structure", "out/structure.json",
                                         "--discourse", "out/discourse.jsonl", "--vocabulary", Case.shippedVocabulary], workingDirectory: box.root)
        #expect(check.exitCode == 0, "\(check.stdout)")
    }

    // spec-example: paragraph-moves / answers that stop a merge
    @Test func `A merge writes nothing unless the batches answer the ledger once`() throws {
        let rows = try SecondReading.specExample("paragraph-moves", "answers that stop a merge")
        let test = Case("", 4, starts: [1, 3]), grown = Case("", 4, starts: [1, 3, 4])
        func run(_ movesOnly: Bool, _ change: @escaping (inout [String: Any], inout [String: Any]) -> Void, _ after: (URL) throws -> Void = { _ in }) throws -> String {
            let box = try Manuscript(test.files)
            #expect(Self.swift(box, Self.arguments("split", movesOnly: movesOnly, ["--max-props", "2"])).exitCode == 0)
            try Self.answer(box, "out", test: test, movesOnly: movesOnly, change)
            try after(box.root.appendingPathComponent("out"))
            let result = Self.swift(box, Self.arguments("merge", movesOnly: movesOnly))
            #expect(result.exitCode == 2 && result.stdout.isEmpty)
            #expect(Self.files(box, "out")["discourse.jsonl"] == nil && Self.files(box, "out")["structure.json"] == nil)
            return result.stderr.joined(separator: "\n")
        }
        func duplicate(_ out: URL, _ from: String, _ to: String) throws {
            try FileManager.default.copyItem(at: out.appendingPathComponent(from), to: out.appendingPathComponent(to))
        }
        func takeAway(_ out: URL, _ names: [String]) throws {
            for name in names { try FileManager.default.removeItem(at: out.appendingPathComponent(name)) }
        }
        var found: [String: String] = [:]
        found["`output-02.json` is not there"] = try run(false, { _, _ in }) { try takeAway($0, ["output-02.json"]) }
        found["no answer for #2"] = try run(false, { props, _ in props["2"] = nil })
        found["the head of #2 is 99"] = try run(false, { props, _ in if props["2"] != nil { props["2"] = ["head": 99, "relation": "continue"] as [String: Any] } })
        found["the move of #2 is empty"] = try run(true, { props, _ in if props["2"] != nil { props["2"] = ["move": " "] } })
        found["`p-2` hangs on `p-9`"] = try run(false, { _, pars in if pars["p-2"] != nil { pars["p-2"] = ["head": "p-9", "relation": "addition"] } })
        found["the answer about #2 has no `head`"] = try run(false, { props, _ in if props["2"] != nil { props["2"] = ["move": "define"] } })
        found["the answer about `p-2` has no `head`"] = try run(false, { _, pars in if pars["p-2"] != nil { pars["p-2"] = ["type": "setup"] } })
        found["`input-02.json` and its answer are not there"] = try run(false, { _, _ in }) { try takeAway($0, ["input-02.json", "output-02.json"]) }
        found["`structure.json` has a paragraph `p-3` since the split"] = try run(false, { _, _ in }) {
            let staged = $0.deletingLastPathComponent().appendingPathComponent("structure.json")
            try grown.files["structure.json"]!.write(to: staged, atomically: true, encoding: .utf8)
        }
        found["`input-03.json`, left by an earlier split, gives #1 and #2 again"] = try run(false, { _, _ in }) {
            try duplicate($0, "input-01.json", "input-03.json")
            try duplicate($0, "output-01.json", "output-03.json")
        }
        found["the same `input-03.json` without an answer"] = try run(false, { _, _ in }) { try duplicate($0, "input-01.json", "input-03.json") }
        #expect(rows.count == found.count)
        for row in rows { #expect(found[row[0]] == row[1].replacingOccurrences(of: "`", with: ""), "\(row[0]): \(found[row[0]] ?? "no such case")") }
    }

    // spec-example: paragraph-moves / a merge that cannot write one of its files
    @Test func `A merge replaces no file when one cannot be written`() throws {
        let test = Case("", 4, starts: [1, 3])
        let box = try Manuscript(test.files), out = box.root.appendingPathComponent("out")
        #expect(Self.swift(box, Self.arguments("split")).exitCode == 0)
        try Self.answer(box, "out", test: test, movesOnly: false)
        try "old\n".write(to: out.appendingPathComponent("discourse.jsonl"), atomically: true, encoding: .utf8)
        try FileManager.default.createDirectory(at: out.appendingPathComponent("structure.json"), withIntermediateDirectories: false)
        let result = Self.swift(box, Self.arguments("merge"))
        #expect(result.exitCode == 2 && result.stderr.first?.hasPrefix("error: cannot write structure.json in ") == true, "\(result)")
        #expect(Self.files(box, "out")["discourse.jsonl"] == "old\n")
        #expect(Self.files(box, "out").keys.sorted() == ["discourse.jsonl", "input-01.json", "output-01.json", "structure.json"])
        // With the directory out of the way the same answers go in, over the older file.
        try FileManager.default.removeItem(at: out.appendingPathComponent("structure.json"))
        #expect(Self.swift(box, Self.arguments("merge")).exitCode == 0)
        #expect(Self.files(box, "out")["discourse.jsonl"]?.hasPrefix("{") == true)
    }

    // spec-example: paragraph-moves / a key that is written twice
    @Test(.enabled(if: ParityTests.interpreter != nil))
    func `A key written twice stands once in the files of both`() throws {
        var test = Case("", 4, starts: [1, 3])
        let once = try #require(test.files["structure.json"])
        let twice = once.replacingOccurrences(of: #""heading":"Heading""#, with: #""heading":"One","heading":"Two""#)
        #expect(once != twice)
        test.raw["structure.json"] = twice
        let box = try Manuscript(test.files)
        for command in ["split", "merge"] {
            let python = try Self.python([(box.root.path, Self.arguments(command, out: "python"))])
            #expect(python[0].exitCode == 0, "\(python[0].stderr)")
            #expect(Self.swift(box, Self.arguments(command, out: "swift")).exitCode == 0)
            #expect(Self.files(box, "swift") == Self.files(box, "python"))
            if command == "split" { for directory in ["python", "swift"] { try Self.answer(box, directory, test: test, movesOnly: false) } }
        }
        let merged = try JSONValue.parse(try #require(Self.files(box, "swift")["structure.json"]))
        #expect(merged["sections"]?.array?.first?.members?.filter { $0.key == "heading" }.map(\.value) == [.string("Two")])
    }

    // MARK: - Inputs

    @Test func `Inputs that cannot be used are named`() throws {
        func run(_ change: (inout Case) -> Void, _ more: [String] = []) throws -> String {
            var test = Case("", 4, starts: [1, 3])
            change(&test)
            let box = try Manuscript(test.files)
            let result = Self.swift(box, Self.arguments("split", more))
            #expect(result.exitCode == 2 && Self.files(box, "out").isEmpty)
            return result.stderr.joined(separator: "\n")
        }
        #expect(try run({ _ in }, ["--max-props", "0"]) == "error: --max-props must be at least 1")
        #expect(try run { $0.records.removeLast() } == "error: the discourse records do not match the ledger's non-retired propositions (S1)")
        #expect(try run { $0.paragraph(1, ["first_prop": "nobody"]) } == "error: structure.json names an unknown proposition or lacks a field: 'nobody'")
        #expect(try run { $0.structure["sections"] = [Case.section("sec-1", 2)] } == "error: sections must start at the first proposition and follow reading order")
        #expect(try run { $0.rows[0]["cites"] = "x" } == "error: the ledger's line 3 has a `cites` that is not a list")
        #expect(try run { $0.rows[0]["cites"] = [[Case.id(1)]] } == "error: the ledger's line 3 has a `cites` that holds a list or an object")
        #expect(try run { $0.raw["structure.json"] = "{" } == "error: structure.json: invalid JSON")
        // `split` passes over a comment line of the discourse file; the validator, and so the moves alone, do not.
        #expect(try run({ $0.raw["discourse.jsonl"] = "// a comment\n" + $0.files["discourse.jsonl"]! }, ["--moves-only"]) == "error: discourse.jsonl line 1: invalid JSON")
    }
}
