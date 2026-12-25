import Foundation
import Testing
@testable import PropositionsKit

/// What `propositions records proofread` adds to a record: the checks the reading did, what it read, who
/// read it and when (issue 62). Without the options for it the output is that of the Python tool, which
/// `VerificationParityTests` compares.
struct ProofreadRecordsTests {
    typealias Case = VerificationCase

    static let walked = [VerificationParityTests.line("x"), VerificationParityTests.line("~", Case.b, "Second, define…"),
                         VerificationParityTests.line("-", Case.c, "Third remark…")].joined(separator: "\n") + "\n"

    func box(_ checklist: String = walked, ledger: [String] = Case.ledger, files: [String: String] = [:]) throws -> Case {
        try Case(records: [], ledger: ledger, files: [".proofread/main.md": checklist].merging(files) { $1 })
    }

    func convert(_ box: Case, _ more: [String]) -> CommandResult {
        PropositionsCLI.run(["records", "proofread", "--checklist", ".proofread/main.md", "--ledger", "paper/ledger/main.jsonl", "--checked-at", "2026-09-26"] + more,
                            workingDirectory: box.box.root)
    }

    func records(_ result: CommandResult) throws -> [JSONValue] { try result.stdout.map(JSONValue.parse) }

    func inputs(_ record: JSONValue) -> [String] { record["inputs"]?.array?.map { "\($0["kind"]!.string!) \($0["ref"]!.string!)" } ?? [] }

    // spec-example: verification-records / the records of a derivation walk
    @Test func `A walk records what it covered, what it read, who read and when`() throws {
        let box = try box()
        let result = convert(box, ["--reading", "derivation", "--read-at", "2026-09-25", "--model", "m1", "--run", "r7", "--checker", "che",
                                   "--input", "manuscript=paper/main.tex"])
        #expect(result.exitCode == 0)
        #expect(result.stderr == ["⚠ nothing shows that paper/ledger/main.jsonl is the ledger that was read; the digests are those of the ledger as it is now",
                                  "⚠ nothing shows that these files are as they were read; the digests are those of the files as they are now: manuscript ../main.tex"])
        let records = try records(result)
        #expect(records[0].members?.map(\.key) == ["prop_id", "method", "status", "checked_at", "evidence_ref", "checker", "read_at", "reader", "covers", "inputs"])
        #expect(records[0]["checked_at"]?.string == "2026-09-26" && records[0]["read_at"]?.string == "2026-09-25")
        #expect(records[0]["reader"]?["model"]?.string == "m1" && records[0]["reader"]?["run"]?.string == "r7")
        #expect(records.allSatisfy { $0["covers"]?.array?.compactMap(\.string) == ["proofread:L1", "proofread:L2", "proofread:L3", "proofread:L4", "proofread:L5"] })
        #expect(inputs(records[0]) == ["proposition \(Case.a)", "cited_proposition \(Case.b)", "manuscript ../main.tex"])
        #expect(inputs(records[1]) == ["proposition \(Case.b)", "manuscript ../main.tex"])
        #expect(!records[2].has("inputs"))  // out of scope, so not read

        // The validator takes the records, and calls none of them stale until something changes.
        func validate() throws -> [String] {
            try (result.stdout.joined(separator: "\n") + "\n").write(to: box.box.root.appendingPathComponent("paper/ledger/verification.jsonl"), atomically: true, encoding: .utf8)
            return box.findings("V1", "V2", "V3", "V4", "V5", "stale", "not-refuted")
        }
        #expect(try validate() == ["[not-refuted] \(Case.b): proofread (derivation)=partial; against it: L2"])
        try "other\n".write(to: box.box.root.appendingPathComponent("paper/main.tex"), atomically: true, encoding: .utf8)
        #expect(try validate() == [1, 2].map { "[stale] L\($0): manuscript '../main.tex' has changed since it was read" })
    }

    // spec-example: verification-records / the records of an empirical walk
    @Test func `An empirical walk lists the artifacts of each proposition`() throws {
        let row = Case.ledger[0].dropLast() + #", "artifacts": [{"path": "output/model.rds", "kind": "model"}]}"#
        let checklist = VerificationParityTests.line("x", tail: " (asserts: 1) [E6: compared]") + "\n" + VerificationParityTests.line("~", Case.b, "Second", tail: " [E6: not restated]")
        let box = try box(checklist, ledger: [String(row), Case.ledger[1]], files: ["output/model.rds": "m"])
        let result = convert(box, ["--reading", "empirical", "--artifact-root", "."]), records = try records(result)
        #expect(result.stderr.last?.hasSuffix("the digests are those of the files as they are now: artifact ../../output/model.rds") == true)
        #expect(inputs(records[0]) == ["proposition \(Case.a)", "artifact ../../output/model.rds"])
        #expect(inputs(records[1]) == ["proposition \(Case.b)"])
        #expect(records[0]["inputs"]?.array?.last?["sha256"]?.string == CheckReport.digest(Data("m".utf8)))
        #expect(convert(box, ["--reading", "empirical"]).stderr.last == "⚠ the artifacts of 1 proposition(s) are not among the inputs; --artifact-root adds them")
        // The note [E6: …] is written by the empirical walk only.
        let wrong = convert(box, ["--reading", "derivation"])
        #expect(wrong.exitCode == 1 && wrong.stdout.isEmpty && wrong.stderr.first?.contains("L1: has the note [E6: …] of an empirical walk") == true)
        #expect(try self.records(convert(try self.box(), ["--reading", "ledger"]))[0]["covers"]?.array?.count == 4)
    }

    // spec-example: verification-records / a checklist of the walk of seven layers
    @Test func `A walked line without the note of the empirical walk is not taken for one`() throws {
        let words = "✗ .proofread/main.md L1: has no note [E6: …], which the walk of E1 to E10 writes on each line it reads; walk the line again"
        for mark in ["x", "~"] {
            let line = VerificationParityTests.line(mark) + "\n", note = #"<!-- proofread-record: {"reading": "empirical"} -->"# + "\n"
            for (text, more, number) in [(line, ["--reading", "empirical"], 1), (note + line, [], 2)] as [(String, [String], Int)] {
                let result = convert(try box(text), more)
                #expect(result.exitCode == 1 && result.stdout.isEmpty, "\(result)")
                #expect(result.stderr == [words.replacingOccurrences(of: "L1:", with: "L\(number):"), "✗ no records written"])
            }
            let unnamed = convert(try box(line), [])
            #expect(unnamed.exitCode == 0, "without a reading the record says of no layer that it was read")
        }
        // A line out of scope was not read, and has no note.
        let left = convert(try box(VerificationParityTests.line("-") + "\n"), ["--reading", "empirical"])
        #expect(left.exitCode == 0 && left.stdout.count == 1)
    }

    // spec-example: verification-records / a checklist that says what was read
    @Test func `A checklist can state the reading itself`() throws {
        let digest = CheckReport.digest(Data((Case.ledger.joined(separator: "\n") + "\n").utf8)), tex = CheckReport.digest(Data("text\n".utf8))
        let note = #"<!-- proofread-record: {"reading": "derivation", "read_at": "2026-09-25", "reader": {"model": "m1"}, "ledger_sha256": "\#(digest)", "inputs": [{"kind": "manuscript", "ref": "../main.tex", "sha256": "\#(tex)"}]} -->"#
        let box = try box("# Proofread\n\n\(note)\n\n" + Self.walked)
        let result = convert(box, [])
        #expect(result.exitCode == 0 && result.stderr.isEmpty)
        let first = try records(result)[0]
        #expect(first["evidence_ref"]?.string == ".proofread/main.md:L5" && first["read_at"]?.string == "2026-09-25" && first["reader"]?["model"]?.string == "m1")
        #expect(inputs(first) == ["proposition \(Case.a)", "cited_proposition \(Case.b)", "manuscript ../main.tex"])
        #expect(convert(box, ["--reading", "derivation", "--model", "m1", "--input", "manuscript=paper/main.tex"]).stdout == result.stdout)

        // An option that says something else stops the run.
        for (more, words) in [(["--reading", "ledger"], "--reading says ledger, and the checklist says derivation"), (["--model", "m2"], "--model says m2"),
                              (["--read-at", "2026-09-24"], "--read-at says 2026-09-24")] {
            let result = convert(box, more)
            #expect(result.exitCode == 2 && result.stdout.isEmpty && result.stderr[0].contains(words), "\(result.stderr)")
        }

        // The ledger has changed since: the digests come from the one that was read, or from none.
        try "x\n".write(to: box.box.root.appendingPathComponent("paper/main.tex"), atomically: true, encoding: .utf8)
        #expect(convert(box, ["--input", "manuscript=paper/main.tex"]).stderr == ["✗ the manuscript ../main.tex has changed since the checklist was made"])
        let old = try String(contentsOf: box.box.root.appendingPathComponent("paper/ledger/main.jsonl"), encoding: .utf8)
        try old.write(to: box.box.root.appendingPathComponent("old.jsonl"), atomically: true, encoding: .utf8)
        try old.replacingOccurrences(of: "\"claim\"", with: "\"axiom\"").write(to: box.box.root.appendingPathComponent("paper/ledger/main.jsonl"), atomically: true, encoding: .utf8)
        #expect(convert(box, []).stderr == ["✗ the ledger has changed since the checklist was made; give the one that was read with --read-ledger"])
        #expect(convert(box, ["--read-ledger", "old.jsonl"]).stdout == result.stdout)
        #expect(convert(box, ["--read-ledger", "paper/ledger/main.jsonl"]).stderr == ["✗ --read-ledger is not the ledger that the checklist names"])
    }

    @Test func `A note that is not in the form stops the run`() throws {
        for (note, words) in [
            ("{", "is not `<!-- proofread-record: {…} -->`"), (#"{"covers": ["proofread:L1"]}"#, "has the key 'covers'"), (#"{"reading": "x"}"#, "reading 'x' not in derivation/empirical/ledger"),
            (#"{"read_at": "2026-02-30"}"#, "read_at '2026-02-30' is not"), (#"{"reader": "m"}"#, "reader must be an object"), (#"{"ledger_sha256": "x"}"#, "ledger_sha256"),
            (#"{"inputs": [{"kind": "proposition", "ref": "", "sha256": "\#(String(repeating: "0", count: 64))"}]}"#, "L1: "),
            (#"{} --> \#n<!-- proofread-record: {}"#, "a second proofread-record note"),
        ] {
            let result = convert(try box("<!-- proofread-record: \(note) -->\n" + Self.walked), [])
            #expect(result.exitCode == 1 && result.stdout.isEmpty && result.stderr[0].contains(words) && result.stderr.last == "✗ no records written", "\(result.stderr)")
        }
    }

    // spec-example: verification-records / options the converter refuses
    @Test func `Options that do not fit are refused`() throws {
        let box = try box()
        for (more, words) in [
            (["--input", "manuscript=paper/main.tex"], "give --reading"), (["--reading", "derivation", "--input", "tex=paper/main.tex"], "is not <kind>=<path>"),
            (["--reading", "derivation", "--input", "sidecar=none.json"], "cannot read the sidecar"), (["--run", "r"], "--run needs --model"),
            (["--read-at", "2026-09-27"], "is after --checked-at"), (["--read-at", "x"], "--read-at 'x' is not a YYYY-MM-DD date"), (["--model", " "], "--model is empty"),
            (["--reading", "L"], "reading"),
        ] {
            let result = convert(box, more)
            #expect(result.exitCode == 2 && result.stdout.isEmpty && result.stderr.joined().contains(words), "\(more) \(result.stderr)")
        }
        let dangling = try self.box(ledger: [Case.ledger[0]] + [Case.ledger[2]])
        let result = convert(dangling, ["--allow-unmatched", "--reading", "derivation"])
        #expect(result.exitCode == 1 && result.stderr.contains { $0.contains("L1: its proposition cites '\(Case.b)', which is not in the ledger") })
        // A line out of scope was not read, so a dangling citation of its proposition does not matter.
        let left = convert(try self.box(VerificationParityTests.line("-") + "\n", ledger: [Case.ledger[0]]), ["--reading", "derivation"])
        #expect(left.exitCode == 0 && left.stdout.count == 1 && left.stdout[0].contains("not_attempted") && !left.stdout[0].contains("\"inputs\""))
    }

    @Test func `The day of the conversion is the one in Taipei`() {
        #expect(ProofreadRecordsOptions.today(Date(timeIntervalSince1970: 1_790_000_000)) == "2026-09-21")
        #expect(ProofreadRecordsOptions.today(Date(timeIntervalSince1970: 1_790_006_400 - 1)) == "2026-09-21")
        #expect(ProofreadRecordsOptions.today(Date(timeIntervalSince1970: 1_790_006_400)) == "2026-09-22")
    }
}
