import Foundation
import Testing
@testable import PropositionsKit

/// An invented article with its ledger, sidecars and code, and the runs of the checks on it (issue 71). As it
/// stands every mechanical check is clean, but for the bibliography command, which no proposition covers.
struct ObligationCase {
    typealias Object = [String: Any]

    static func id(_ n: Int) -> String { "01910b9c-d4f0-7000-8000-" + String(repeating: "0", count: 11) + String(n) }
    static let table = repositoryRoot.appendingPathComponent("plugins/propositions/catalog/obligations.yaml").path
    static let directory = "manuscript/propositions"
    static let bibliography = #"no proposition covers manuscript/main.tex:L15-L17: \bibliography{refs}"#

    var tex = #"""
        \documentclass{article}
        \begin{document}
        \section{Introduction}
        Does practice change the threshold?

        We expect a lower threshold after practice.

        \section{Method}
        \begin{definition}\label{def:threshold}
        The threshold is the smallest difference that is seen.
        \end{definition}

        \section{Results}
        The threshold fell by 3 units after practice \cite{smith}.
        Practice lowers the threshold.

        \bibliography{refs}
        \end{document}

        """#
    var meta: Object? = ["schema_version": "1.10", "profile": "empirical"]
    var rows: [Object] = [
        row(1, "Does practice change the threshold?", "L4", type: "hypothesis", evidence: "open"),
        row(2, "We expect a lower threshold after practice.", "L6", cites: [1], type: "hypothesis", evidence: "hypothesized"),
        row(3, "The threshold is the smallest difference that is seen.", "L10", type: "definition", evidence: "conventional", block: "def:threshold"),
        row(4, #"The threshold fell by 3 units after practice \cite{smith}."#, "L14", cites: [3], type: "result", evidence: "measured"),
        row(5, "Practice lowers the threshold.", "L15", cites: [2, 4], type: "claim", evidence: "derived"),
    ]
    var structure: Object = [
        "structure_version": "2.0", "thesis": [id(5)],
        "sections": [section("intro", "introduction", 1), section("method", "method", 3), section("results", "results", 4)],
        "paragraphs": [paragraph("k1", 1), paragraph("k2", 3), paragraph("k3", 4)],
    ]
    var discourse: [Object] = [
        ["prop_id": id(1), "opens": [["id": "q1", "kind": "question"]]],
        ["prop_id": id(2), "head": id(1), "relation": "continue", "opens": [["id": "h1", "kind": "hypothesis"]]],
        ["prop_id": id(3)],
        ["prop_id": id(4)],
        ["prop_id": id(5), "head": id(4), "relation": "consequence", "discharges": ["q1", "h1"]],
    ]
    var records: [Object] = []
    var files = [
        "manuscript/refs.bib": "@article{smith,\n  title = {Seeing}\n}\n",
        "manuscript/docs/notes.md": "The script fits with `fit_threshold`.\n",
        "code/fit.py": "def fit_threshold(data):\n    return data\n",
    ]
    /// Written into the ledger as it is, after the rows.
    var rawLedger = ""

    static func row(_ n: Int, _ text: String, _ place: String, cites: [Int] = [], type: String, evidence: String, block: String = "sec:text") -> Object {
        ["id": id(n), "text": text, "location": "main.tex:" + place, "containing_block": block, "claim_type": type, "evidence_class": evidence,
         "cites": cites.map(id), "asserts": [text]]
    }
    static func section(_ id: String, _ role: String, _ first: Int) -> Object { ["id": id, "heading": id, "role": role, "first_prop": self.id(first)] }
    static func paragraph(_ id: String, _ first: Int) -> Object { ["id": id, "first_prop": self.id(first)] }
    static var retired: Object { ["since": "2026-11-01", "mechanism": "removed", "match": "exact", "reason": "cut"] }

    static func json(_ value: Any) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: value, options: [.sortedKeys, .withoutEscapingSlashes, .fragmentsAllowed]), as: UTF8.self)
    }

    /// The files that stand beside the ledger, by their names.
    var sidecars: [String: String] {
        var all = ["structure.json": ObligationCase.json(structure), "discourse.jsonl": discourse.map { ObligationCase.json($0) + "\n" }.joined()]
        if let meta { all["_meta.json"] = ObligationCase.json(meta) }
        return all
    }

    /// The article on the disk.
    func write() throws -> ObligationRun {
        var all = files
        let place = ObligationCase.directory
        all["manuscript/main.tex"] = tex
        all[place + "/main.jsonl"] = rows.map { ObligationCase.json($0) + "\n" }.joined() + rawLedger
        for (name, text) in sidecars { all[place + "/" + name] = text }
        all[place + "/verification.jsonl"] = records.map { ObligationCase.json($0) + "\n" }.joined()
        all["r/.keep"] = ""
        return ObligationRun(box: try Manuscript(all))
    }

    // MARK: Records

    /// What a record says it read, with the digests of now: the propositions, and files by their kind.
    func inputs(_ own: Int, cited: [Int] = [], compared: [Int] = [], files named: [String: String] = [:]) throws -> [Object] {
        func digest(_ n: Int) throws -> String {
            CanonicalJSON.digest(ofRow: try JSONValue.parse(ObligationCase.json(try #require(rows.first { $0["id"] as? String == ObligationCase.id(n) }))))
        }
        var all: [Object] = []
        func add(_ kind: String, _ n: Int) throws { all.append(["kind": kind, "ref": ObligationCase.id(n), "sha256": try digest(n)]) }
        try add("proposition", own)
        for n in compared { try add("proposition", n) }
        for n in cited { try add("cited_proposition", n) }
        for path in named.keys.sorted() {
            var content: String? = sidecars[path] ?? files[path.replacingOccurrences(of: "../../", with: "")]
            if path == "../main.tex" { content = tex }
            let text = try #require(content, "\(path)")
            all.append(["kind": named[path]!, "ref": path, "sha256": CheckReport.digest(Data(text.utf8))])
        }
        return all
    }

    static func record(_ method: String, _ status: String, on n: Int, model: String? = nil, covers: [String]? = nil, judges: (String, String)? = nil,
                       inputs: [Object]? = nil, date: String = "2026-12-20") -> Object {
        var record: Object = ["prop_id": id(n), "method": method, "status": status, "checked_at": date, "evidence_ref": "notes/\(method)-\(model ?? "none").md"]
        if let model { record["reader"] = ["model": model] }
        if let covers { record["covers"] = covers }
        if let judges { record["judges"] = ["check": judges.0, "finding": judges.1] }
        if let inputs { record["inputs"] = inputs }
        return record
    }

    static let layers = Reading.derivation.checks, empirical = Reading.empirical.checks

    /// The favourable records of a reading of docs/READINGS.md on a proposition, and of the second one by another
    /// model, with what that document asks them to name.
    func reading(_ check: String, on n: Int) throws -> [Object] {
        let text = ["../main.tex": "manuscript"], compared = check == "proofread:contradiction" ? ObligationCase.compared[n]! : []
        let sidecars: [String] = switch check {
        case "proofread:structure": ["structure.json", "discourse.jsonl"]
        case "proofread:profile": meta == nil ? [] : ["_meta.json"]
        case "proofread:interpretation": ["structure.json"]
        default: []
        }
        let inputs = try inputs(n, compared: compared, files: sidecars.reduce(into: text) { $0[$1] = "sidecar" })
        return [("proofread", "one"), ("cross_model", "two")].map { method, model in
            var record = ObligationCase.record(method, "supported", on: n, model: model, covers: [check], inputs: inputs)
            if !compared.isEmpty { record["concerns"] = compared.map(ObligationCase.id) }
            return record
        }
    }

    /// The propositions with which each one is in a comparison group: those it cites and those that cite it, or
    /// one that both cite.
    static let compared = [1: [2], 2: [1, 5], 3: [4], 4: [3, 5], 5: [2, 4]]

    /// A reading and a second one by another model that support every proposition, and the bibliography command
    /// judged by a person.
    mutating func readEverything() throws {
        for (n, cites) in [(1, []), (2, [1]), (3, []), (4, [3]), (5, [2, 4])] {
            for (method, model) in [("proofread", "one"), ("cross_model", "two")] {
                records.append(ObligationCase.record(method, "supported", on: n, model: model, covers: ObligationCase.layers, inputs: try inputs(n, cited: cites)))
            }
        }
        for (method, model) in [("proofread", "one"), ("cross_model", "two")] {
            records.append(ObligationCase.record(method, "supported", on: 4, model: model, covers: ObligationCase.empirical,
                                                 inputs: try inputs(4, files: ["../../code/fit.py": "artifact", "../main.tex": "manuscript"])))
        }
        for check in Reading.ofTheTable {
            for n in 1...5 { records += try reading(check, on: n) }
        }
        records.append(ObligationCase.record("human", "supported", on: 1, judges: ("coverage:text", ObligationCase.bibliography),
                                             inputs: try inputs(1, files: ["../main.tex": "manuscript"])))
    }
}

/// An article on the disk, the runs of the checks on it, and what the command says of them.
struct ObligationRun {
    let box: Manuscript

    static let ledger = ObligationCase.directory + "/main.jsonl"
    /// Every command with the arguments a session gives it, by the name of its report.
    static let commands: [String: [String]] = [
        "ledger": ["validate", "ledger", "--jsonl", ledger, "--meta", ObligationCase.directory + "/_meta.json"],
        "structure": ["validate", "structure", "--jsonl", ledger],
        "records": ["validate", "verification", "--records", ObligationCase.directory + "/verification.jsonl", "--ledger", ledger],
        "coverage": ["validate", "coverage", "--tex", "manuscript/main.tex", "--lines", "3-17", "--jsonl", ledger],
        "order": ["ledger-order", "--jsonl", ledger, "--tex", "manuscript/main.tex"],
        "cites": ["cite-order", "--discourse", ObligationCase.directory + "/discourse.jsonl"],
        "placement": ["placement"],
        "placeholders": ["placeholders", "--tex", "manuscript/main.tex"],
        "symbols": ["audit", "symbols", "--manuscript-root", "manuscript"],
        "citations": ["audit", "citations", "--manuscript-root", "manuscript"],
        "code": ["audit", "code", "--manuscript-root", "manuscript", "--code-root", "code"],
        "replaced": ["revise", "check", "--jsonl", ledger],
    ]

    func cli(_ arguments: [String]) -> CommandResult { PropositionsCLI.run(arguments, workingDirectory: box.root) }

    /// Runs the checks, all of them unless some are named; `changed` gives a check other arguments.
    @discardableResult
    func check(_ names: [String]? = nil, changed: [String: [String]] = [:]) -> ObligationRun {
        for name in names ?? ObligationRun.commands.keys.sorted() {
            let result = cli((changed[name] ?? ObligationRun.commands[name]!) + ["--report", "r/\(name).json"])
            #expect(!result.stderr.contains { $0.contains("report") }, "\(name): \(result.stderr)")
        }
        return self
    }

    func report(_ name: String) throws -> CheckReport { try CheckReport(reading: Data(contentsOf: box.root.appendingPathComponent("r/\(name).json"))) }

    func write(_ path: String, _ text: String) throws { try text.write(to: box.root.appendingPathComponent(path), atomically: true, encoding: .utf8) }

    func command(_ more: [String] = [], table: String = ObligationCase.table, code: Bool = true) -> CommandResult {
        let reports = ObligationRun.commands.keys.sorted().map { "r/\($0).json" }.filter { FileManager.default.fileExists(atPath: box.root.appendingPathComponent($0).path) }
        return cli(["obligations", "--table", table] + (code ? ["--code-root", "code"] : []) + (reports.isEmpty ? [] : ["--report"] + reports) + more)
    }

    func outcomes(code: Bool = true) throws -> Outcomes {
        let result = command(["--json"], code: code)
        return Outcomes(json: try JSONValue.parse(result.stdout.joined(separator: "\n")), exitCode: result.exitCode)
    }

    struct Outcomes {
        let json: JSONValue
        let exitCode: Int32

        private func decision(_ entry: String, _ unit: String) -> JSONValue? {
            json["entries"]?.array?.first { $0["id"]?.string == entry }?["outcomes"]?.array?.first { $0["unit"]?.string == unit }
        }
        /// The outcome for a proposition by its number, or for the article.
        func of(_ entry: String, _ n: Int? = nil) -> String? { decision(entry, n.map(ObligationCase.id) ?? "article")?["outcome"]?.string }
        func of(_ entry: String, line: Int) -> String? { decision(entry, "line \(line)")?["outcome"]?.string }
        func why(_ entry: String, _ n: Int? = nil) -> String {
            (decision(entry, n.map(ObligationCase.id) ?? "article")?["reasons"]?.array ?? []).compactMap(\.string).joined(separator: "; ")
        }
        func states(_ entry: String, _ n: Int? = nil) -> [String] {
            (decision(entry, n.map(ObligationCase.id) ?? "article")?["findings"]?.array ?? []).compactMap { $0["state"]?.string }
        }
        func uncounted(_ name: String) -> String? {
            json["reports"]?.array?.first { $0["path"]?.string == "r/\(name).json" }?["reason"]?.string
        }
        func count(_ outcome: String) -> Int { if case let .number(n)? = json["counts"]?[outcome] { Int(n.literal) ?? -1 } else { -1 } }
        /// The entries with an outcome, for any unit.
        func entries(_ outcome: String) -> Set<String> {
            Set((json["entries"]?.array ?? []).filter { $0["outcomes"]?.array?.contains { $0["outcome"]?.string == outcome } ?? false }.compactMap { $0["id"]?.string })
        }
    }
}
