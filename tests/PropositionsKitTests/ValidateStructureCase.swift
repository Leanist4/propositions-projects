import Foundation
import Testing
@testable import PropositionsKit

/// The three files that `validate structure` reads, made for a test. A proposition is written by its number:
/// `id(3)` is the id of the third row of the ledger.
struct StructureCase: CustomTestStringConvertible {
    var name = ""
    var rows: [[String: Any]]
    var records: [[String: Any]]
    var structure: [String: Any]
    var partial = false
    /// The text of `vocabulary.yaml`; nil for the one the plugin ships.
    var vocabulary: String?
    /// Written instead of the three above when it is there.
    var raw: [String: String] = [:]

    var testDescription: String { name }

    static func id(_ number: Int) -> String { "01910b9c-d4f0-7000-8000-" + String(repeating: "0", count: 12 - "\(number)".count) + "\(number)" }

    /// `n` propositions, a paragraph from each of `starts`, one section. In a paragraph the first record is the
    /// root, and each later one hangs on the one before it by `continue`.
    init(_ name: String = "", _ n: Int, starts: [Int] = [1], partial: Bool = false, _ change: (inout StructureCase) -> Void = { _ in }) {
        self.name = name
        self.partial = partial
        rows = (1...n).map { ["id": Self.id($0), "text": "Sentence \($0)."] }
        records = (1...n).map { number in
            starts.contains(number) ? ["prop_id": Self.id(number)]
                : ["prop_id": Self.id(number), "head": Self.id(number - 1), "relation": "continue"]
        }
        structure = [
            "structure_version": "2.0", "thesis": [Self.id(1)],
            "sections": [Self.section("sec-1", 1)],
            "paragraphs": starts.enumerated().map { index, start in
                index == 0 ? ["id": "p-1", "first_prop": Self.id(start)]
                    : ["id": "p-\(index + 1)", "first_prop": Self.id(start), "head": "p-1", "relation": "addition"]
            },
        ]
        change(&self)
    }

    static func section(_ id: String, _ first: Int, role: String = "introduction", parent: String? = nil) -> [String: Any] {
        var section: [String: Any] = ["id": id, "heading": "Heading", "role": role, "first_prop": Self.id(first)]
        section["parent"] = parent
        return section
    }

    static var retired: [String: Any] { ["since": "2026-11-02", "mechanism": "removed", "match": "exact", "reason": "test"] }

    /// Takes the records of retired rows away, and their marks as retired are set.
    mutating func retire(_ numbers: Int...) {
        for number in numbers {
            rows[number - 1]["retired"] = Self.retired
            records.removeAll { $0["prop_id"] as? String == Self.id(number) }
        }
    }

    mutating func record(_ number: Int, _ change: [String: Any?]) {
        let index = records.firstIndex { $0["prop_id"] as? String == Self.id(number) }!
        for (key, value) in change { records[index][key] = value }
    }

    mutating func paragraph(_ index: Int, _ change: [String: Any?]) {
        var paragraphs = structure["paragraphs"] as! [[String: Any]]
        for (key, value) in change { paragraphs[index][key] = value }
        structure["paragraphs"] = paragraphs
    }

    private static func json(_ value: Any) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: value, options: [.sortedKeys]), as: UTF8.self)
    }

    var files: [String: String] {
        var files = [
            "main.jsonl": "// a comment\n\n" + rows.map(Self.json).joined(separator: "\n") + "\n",
            // Python ends a line of this file at a line separator too, so that one is written as an escape.
            "discourse.jsonl": records.map(Self.json).joined(separator: "\n").replacingOccurrences(of: "\u{2028}", with: "\\u2028") + "\n",
            "structure.json": Self.json(structure) + "\n",
        ]
        if let vocabulary { files["vocabulary.yaml"] = vocabulary }
        return files.merging(raw) { $1 }
    }

    static let shippedVocabulary = repositoryRoot.appendingPathComponent("plugins/propositions/catalog/vocabulary.yaml").path

    func arguments(_ more: [String] = []) -> [String] {
        ["--jsonl", "main.jsonl", "--vocabulary", vocabulary == nil ? Self.shippedVocabulary : "vocabulary.yaml"] + (partial ? ["--partial"] : []) + more
    }

    func swift(_ more: [String] = []) throws -> CommandResult {
        let box = try Manuscript(files)
        return PropositionsCLI.run(["validate", "structure"] + arguments(more), workingDirectory: box.root)
    }

    /// The result and the report, read back from the file it is written to.
    func report() throws -> (result: CommandResult, report: Report) {
        let box = try Manuscript(files)
        let result = PropositionsCLI.run(["validate", "structure"] + arguments(["--report", "report.json"]), workingDirectory: box.root)
        let text = try String(contentsOf: box.root.appendingPathComponent("report.json"), encoding: .utf8)
        return (result, Report(value: try JSONValue.parse(text)))
    }

    /// A report as it stands in its file.
    struct Report {
        let value: JSONValue

        struct Block {
            let value: JSONValue
            private func strings(_ key: String) -> [String] { (value[key]?.array ?? []).compactMap(\.string) }
            var rule: String { value["id"]?.string ?? "" }
            var unit: String { value["unit"]?.string ?? "" }
            var examined: [String] { strings("examined") }
            var nothing: [String] { strings("nothing_to_compare") }
            var skipped: [String: String] {
                Dictionary((value["skipped"]?.array ?? []).map { ($0["unit"]?.string ?? "", $0["reason"]?.string ?? "") }) { $0 + "|" + $1 }
            }
            var findings: [(unit: String, severity: String, message: String)] {
                (value["findings"]?.array ?? []).map { ($0["unit"]?.string ?? "", $0["severity"]?.string ?? "", $0["message"]?.string ?? "") }
            }
            var notRun: String? { value["not_run"]?.string }
            var units: [String] { examined + nothing + (value["skipped"]?.array ?? []).compactMap { $0["unit"]?.string } }

            /// What the report says of one unit: `finding`, `examined`, `nothing`, or the reason it was skipped.
            func verdict(_ unit: String) -> String {
                if findings.contains(where: { $0.unit == unit }) { return "finding" }
                return skipped[unit] ?? (examined.contains(unit) ? "examined" : nothing.contains(unit) ? "nothing" : "absent")
            }
        }

        var blocks: [Block] { (value["rules"]?.array ?? []).map(Block.init) }
        func block(_ rule: String, _ unit: String = "proposition") throws -> Block {
            try #require(blocks.first { $0.rule == rule && $0.unit == unit })
        }
    }

    // MARK: - The Python

    /// What `validate-structure.py` prints for each case and its exit code, all in one process. `nil` as the
    /// exit code stands for a traceback.
    static func python(_ cases: [(directory: String, arguments: [String])]) throws -> [(stdout: String, stderr: String, exitCode: Int?)] {
        let answer = try ParityTests().python("""
            import contextlib, importlib.util, io, os
            spec = importlib.util.spec_from_file_location('validate_structure', 'plugins/propositions/scripts/validate-structure.py')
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

    // MARK: - Generated cases

    struct Random {
        var state: UInt64
        mutating func next(_ bound: Int) -> Int {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return Int((z ^ (z >> 31)) % UInt64(bound))
        }
        mutating func chance(_ percent: Int) -> Bool { next(100) < percent }
        mutating func pick<T>(_ items: [T]) -> T { items[next(items.count)] }
    }

    /// Values of every JSON type, for a field that a rule reads.
    static var odd: [Any] {
        [NSNull(), 7, 1.5, "", "x'y\"z", [Any](), ["a"], [String: Any](), ["k": NSNull()], "a\nb\u{2028}\u{200B}", "\u{E9}", "e\u{301}"]
    }

    /// An article of a seed: some of its fields are wrong in a way that some rule looks at.
    static func generated(_ seed: Int) -> StructureCase {
        var random = Random(state: UInt64(seed) &* 7919 &+ 13)
        let n = 1 + random.next(13)
        // From an article without a fault to one with many.
        let faults = [0, 2, 6, 15][random.next(4)]
        var starts = [1], sections = [1]
        for number in 2..<max(n + 1, 3) where number <= n {
            if random.chance(30) { starts.append(number) }
        }
        for start in starts.dropFirst() where random.chance(45) { sections.append(start) }
        var test = StructureCase("seed \(seed)", n, starts: starts, partial: random.chance(40))
        let ids = (1...n).map(id) + ["unknown"]
        func paragraph(_ number: Int) -> (first: Int, end: Int) {
            (starts.last { $0 <= number }!, (starts.first { $0 > number } ?? n + 1))
        }

        // The sections and the paragraphs that hang on the root of their section.
        test.structure["sections"] = sections.enumerated().map { index, first -> [String: Any] in
            var entry = section("sec-\(index + 1)", first, role: index == 0 && random.chance(30) ? "abstract" : random.pick(Array(StructureVocabulary.roles.dropFirst())))
            if index > 0, random.chance(30) { entry["parent"] = "sec-\(1 + random.next(index))" }
            for key in ["id", "heading", "role", "first_prop", "parent"] where random.chance(faults / 3) {
                entry[key] = random.chance(30) ? nil : random.chance(50) ? random.pick(odd) : random.pick(["sec-1", "abstract", ids[random.next(ids.count)]] as [Any])
            }
            return entry
        }
        test.structure["paragraphs"] = starts.enumerated().map { index, first -> [String: Any] in
            let home = sections.lastIndex { $0 <= first }!
            let inSection = starts.indices.filter { place in sections.lastIndex { $0 <= starts[place] }! == home }
            var entry: [String: Any] = ["id": "p-\(index + 1)", "first_prop": id(first)]
            if index != inSection[0] {
                entry["head"] = "p-\(random.pick(inSection.filter { $0 != index && ($0 < index || random.chance(faults)) }) + 1)"
                entry["relation"] = random.pick(StructureVocabulary.relations)
            }
            if random.chance(50) { entry["type"] = random.pick(["discussion", "illustration", "setup"]) }
            for key in ["id", "first_prop", "head", "relation", "type"] where random.chance(faults / 2) {
                entry[key] = random.chance(30) ? nil : random.chance(50) ? random.pick(odd) : random.pick(["p-1", "p-2", "continue", ids[random.next(ids.count)]])
            }
            return entry
        }
        if random.chance(faults) { test.structure["thesis"] = random.pick([[Any](), ["unknown"], [id(1), 7], "x", NSNull()] as [Any]) }
        if random.chance(faults / 3) { test.structure[random.pick(["sections", "paragraphs"])] = random.pick([[Any](), NSNull(), "x", [7], [["id": "p-1"]]] as [Any]) }

        // The records.
        var open: [String] = []
        for index in test.records.indices {
            let number = index + 1
            let (first, end) = paragraph(number)
            var record = test.records[index]
            if number != first, random.chance(60) {
                record["head"] = id(random.chance(75) ? first + random.next(number - first) : first + random.next(end - first))
                record["relation"] = random.pick(StructureVocabulary.relations)
            }
            if random.chance(25) {
                record["also"] = [["to": ids[random.next(ids.count - (faults > 0 ? 0 : 1))], "relation": random.pick(["basis", "contrast"])]]
            }
            var kept: [String] = []
            while !open.isEmpty, random.chance(55) { kept.append(open.remove(at: random.next(open.count))) }
            if random.chance(faults) { kept.append(random.pick(["c-1", "c-2", "c-9", "nobody"])) }
            if !kept.isEmpty { record["discharges"] = kept }
            if random.chance(35) {
                let commitment = random.chance(faults) ? "c-1" : "c-\(number)"
                let kind = random.pick(StructureVocabulary.kinds)
                record["opens"] = [["id": commitment, "kind": kind]]
                if kind != "future_work" || random.chance(faults) { open.append(commitment) }
            }
            if random.chance(40) { record["move"] = random.pick(["raise-objection", "rule-out", "define"]) }
            if number == n, test.partial, random.chance(50) { record["head"] = "pending"; if random.chance(50) { record["relation"] = nil } }
            for key in ["prop_id", "head", "relation", "also", "opens", "discharges", "move", "refers_to"] where random.chance(faults / 2) {
                switch random.next(4) {
                case 0: record[key] = nil
                case 1: record[key] = random.pick(key == "also" ? odd.filter { !($0 is Int) && !($0 is Double) } : odd)
                case 2: record[key] = ["pending", ids[random.next(ids.count)], "elaboration", [["id": "C 1", "kind": "aim"]], [["id": "c-1", "kind": "Aim"]], [7]][random.next(6)] as Any
                default: record[key] = [["to": ids[random.next(ids.count)], "relation": random.pick(["basis", "Basis"])], 7] as [Any]
                }
            }
            test.records[index] = record
        }
        for index in test.rows.indices where random.chance(30) { test.rows[index]["cites"] = (0..<random.next(4)).map { _ in ids[random.next(ids.count)] } }

        // Rows that are retired, or not the only ones with their id; records that are missing, extra or out of order.
        if faults > 0 || random.chance(30) {
            for number in 1...n where random.chance(8) {
                test.rows[number - 1]["retired"] = random.pick([retired, retired, NSNull(), "x"] as [Any])
                if random.chance(80) { test.records.removeAll { $0["prop_id"] as? String == id(number) } }
            }
        }
        if random.chance(faults) { test.rows[random.next(n)]["id"] = random.pick([7, 1.5, NSNull(), true, "", "\u{E9}", "e\u{301}", id(1), id(n)] as [Any]) }
        if random.chance(faults) { test.rows[random.next(n)]["cites"] = random.pick(["abc", ["k": 1], NSNull(), 0, [7]] as [Any]) }
        if random.chance(faults), !test.records.isEmpty { test.records.remove(at: random.next(test.records.count)) }
        if random.chance(faults), !test.records.isEmpty { test.records.insert(random.pick(test.records), at: random.next(test.records.count)) }
        if random.chance(faults), test.records.count > 1 { test.records.swapAt(random.next(test.records.count), random.next(test.records.count)) }
        if random.chance(faults) { test.records.insert(["prop_id": "stray", "opens": [["id": "c-9", "kind": "announcement"]], "discharges": ["c-1"]], at: random.next(test.records.count + 1)) }
        if random.chance(faults / 2) { test.structure["structure_version"] = random.pick(["1.0", 2.0, NSNull()] as [Any]) }
        return test
    }
}
