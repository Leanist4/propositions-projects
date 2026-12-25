import Foundation
import Testing
@testable import PropositionsKit

/// The fields of a verification record that say what it counts for, and the rule on which verdict counts
/// (issue 62). The parity with the Python tools is in `VerificationParityTests`.
struct VerificationRecordsTests {
    typealias Case = VerificationCase

    // MARK: - The verdict that counts

    static let derivation = "proofread (derivation)", empirical = "proofread (empirical)"

    /// Records in the order of the file, and what the finding on the first proposition says.
    struct Rule: CustomTestStringConvertible {
        let name: String
        /// Each a method, a status, a date and further members; `{n}` in them is the digest of record n, `{in}` the
        /// present inputs, `{old}` inputs that have changed.
        let records: [(String, String, String, String)]
        var finding: String?
        var testDescription: String { name }
    }

    static let later = "2026-09-26"
    static let day = "2026-09-25"
    static let L = Case.derivation, E = Case.empirical
    // spec-example: verification-records / which verdict counts
    static let rules: [Rule] = [
        Rule(name: "no record", records: []),
        Rule(name: "a refutation by one method alone", records: [("lean", "refuted", day, "")], finding: "lean=refuted; against it: L1"),
        Rule(name: "two methods that disagree", records: [("lean", "supported", day, ""), ("proofread", "partial", day, "")],
             finding: "lean=supported, proofread=partial; against it: L2"),
        Rule(name: "the earlier format: the latest verdict", records: [("cas", "refuted", day, ""), ("cas", "supported", later, "")]),
        Rule(name: "the earlier format: on one day the later line", records: [("cas", "supported", day, ""), ("cas", "refuted", day, "")],
             finding: "cas=refuted; against it: L2"),
        Rule(name: "the earlier format: an older line with a later date", records: [("cas", "refuted", later, ""), ("cas", "supported", day, "")],
             finding: "cas=refuted; against it: L1"),
        Rule(name: "not_attempted replaces nothing", records: [("cas", "refuted", day, ""), ("cas", "not_attempted", later, "")],
             finding: "cas=refuted; against it: L1"),
        Rule(name: "unresolved replaces nothing", records: [("cas", "partial", day, "{in}"), ("cas", "unresolved", later, "{in}")],
             finding: "cas=partial; against it: L1"),
        Rule(name: "unresolved alone is no verdict", records: [("cas", "unresolved", day, "")]),
        Rule(name: "one walk does not hide the other", records: [("proofread", "refuted", day, "\(E), {in}"), ("proofread", "supported", later, "\(L), {in}")],
             finding: "\(empirical)=refuted, \(derivation)=supported; against it: L1"),
        Rule(name: "a second reading without supersedes: the unfavourable one", records: [("proofread", "refuted", day, "\(L), {in}"), ("proofread", "supported", later, "\(L), {in}")],
             finding: "\(derivation)=refuted; against it: L1"),
        Rule(name: "the same the other way round", records: [("proofread", "supported", day, "\(L), {in}"), ("proofread", "partial", later, "\(L), {in}")],
             finding: "\(derivation)=partial; against it: L2"),
        Rule(name: "refuted before partial", records: [("proofread", "partial", day, "\(L), {in}"), ("proofread", "refuted", day, "\(L), {in}")],
             finding: "\(derivation)=refuted; against it: L2"),
        Rule(name: "a second reading that names the first", records: [("proofread", "refuted", day, "\(L), {in}"),
                                                                      ("proofread", "supported", later, #"\#(L), {in}, "supersedes": ["{1}"]"#)]),
        Rule(name: "the replacement is unfavourable", records: [("proofread", "supported", day, "\(L), {in}"),
                                                                ("proofread", "refuted", later, #"\#(L), {in}, "supersedes": ["{1}"]"#)],
             finding: "\(derivation)=refuted; against it: L2"),
        Rule(name: "a chain of replacements", records: [("proofread", "refuted", day, "\(L), {in}"),
                                                        ("proofread", "partial", day, #"\#(L), {in}, "supersedes": ["{1}"]"#),
                                                        ("proofread", "supported", later, #"\#(L), {in}, "supersedes": ["{2}"]"#)]),
        Rule(name: "a replaced record stays replaced when the one that replaced it is out of date",
             records: [("proofread", "refuted", day, "\(L), {in}"), ("proofread", "supported", later, #"\#(L), {old}, "supersedes": ["{1}"]"#)]),
        Rule(name: "a walk of more checks replaces one of fewer", records: [("proofread", "partial", day, #""covers": ["proofread:L4"], {in}"#),
                                                                            ("proofread", "supported", later, #"\#(L), {in}, "supersedes": ["{1}"]"#)]),
        Rule(name: "a record of the earlier format is replaced only by name", records: [("proofread", "partial", day, ""), ("proofread", "supported", later, "\(L), {in}")],
             finding: "proofread=partial, \(derivation)=supported; against it: L1"),
        Rule(name: "and it is, when it is named", records: [("proofread", "partial", day, ""), ("proofread", "supported", later, #"\#(L), {in}, "supersedes": ["{1}"]"#)]),
        Rule(name: "a refutation of an earlier version", records: [("proofread", "refuted", day, "\(L), {old}")]),
        Rule(name: "a refutation of an earlier version, and support for the present one",
             records: [("proofread", "refuted", day, "\(L), {old}"), ("proofread", "supported", later, "\(L), {in}")]),
        Rule(name: "a refutation that does not say what it read", records: [("proofread", "refuted", day, L), ("proofread", "supported", later, "\(L), {in}")],
             finding: "\(derivation)=refuted; against it: L1"),
        Rule(name: "the earlier format: replacing the latest does not bring back an older one",
             records: [("proofread", "refuted", day, ""), ("proofread", "supported", later, ""), ("proofread", "supported", later, #"\#(L), {in}, "supersedes": ["{2}"]"#)]),
        Rule(name: "a judgement on a warning is no verdict on the proposition", records: [("human", "refuted", day, #""judges": {"check": "ledger:R4", "finding": "x"}"#)]),
    ]

    @Test(arguments: rules)
    func `The verdict that counts`(rule: Rule) throws {
        let present = try Case.reads()
        let old = present.replacingOccurrences(of: "\"sha256\": \"[0-9a-f]", with: "\"sha256\": \"", options: .regularExpression)
            .replacingOccurrences(of: "\"}]", with: "0\"}]")
        var records: [String] = []
        for (method, status, date, extra) in rule.records {
            var extra = extra.replacingOccurrences(of: "{in}", with: present).replacingOccurrences(of: "{old}", with: old)
            for (index, record) in records.enumerated() { extra = extra.replacingOccurrences(of: "{\(index + 1)}", with: try Case.digest(record)) }
            records.append(Case.record(method, status, date, ref: "ref \(records.count)", with: extra))
        }
        let box = try Case(records: records)
        let result = box.validate()
        #expect(result.exitCode == 0, "\(result)")
        #expect(box.findings("not-refuted") == (rule.finding.map { ["[not-refuted] \(Case.a): \($0)"] } ?? []))
        #expect(box.findings("V1", "V2", "V4", "V6").isEmpty)
    }

    // spec-example: verification-records / a current verdict that leaves out what was found wrong
    @Test func `A verdict that leaves out what was found wrong does not settle it`() throws {
        func model(_ digest: String) -> String { #", {"kind": "artifact", "ref": "../model.rds", "sha256": "\#(digest)"}"# }
        let refuted = Case.record("proofread", "refuted", ref: "1", with: "\(Case.empirical), \(try Case.reads(Case.a, Case.ledger, model(String(repeating: "0", count: 64))))")
        func second(_ files: String, _ more: String = "") throws -> String {
            Case.record("proofread", "supported", "2026-09-26", ref: "2", with: "\(Case.empirical), \(try Case.reads(Case.a, Case.ledger, files))\(more)")
        }
        let present = model(CheckReport.digest(Data("m".utf8)))
        for (records, isAside) in [([refuted], true), ([refuted, try second("")], true), ([refuted, try second(present)], false),
                                   ([refuted, try second("", #", "supersedes": ["\#(try Case.digest(refuted))"]"#)], false)] {
            let box = try Case(records: records, files: ["paper/model.rds": "m"])
            #expect(box.findings("set-aside").count == (isAside ? 1 : 0) && box.findings("not-refuted").isEmpty && box.validate().exitCode == 0, "\(records)")
            #expect(box.findings("set-aside").allSatisfy { $0.hasPrefix("[set-aside] \(Case.a): the verdict against it on line(s) 1 is about an earlier version") })
            let rule = try #require(try box.report()["rules"]?.array?.last)
            #expect((rule["skipped"]?.array?.contains { $0["unit"]?.string == Case.a } == true) == isAside, "\(records)")
            #expect((rule["examined"]?.array?.contains(.string(Case.a)) == true) == !isAside, "\(records)")
        }
    }

    /// The function the outcome rules (issue 71) are to use, on its own.
    @Test func `A verdict says which records carry it and whether they are current`() throws {
        let covers = #""covers": ["proofread:L2", "proofread:L1"]"#
        let records = try [
            Case.record("proofread", "supported", ref: "1", with: covers), Case.record("proofread", "supported", ref: "2", with: covers),
            Case.record("cross_model", "partial", ref: "3", with: covers), Case.record("lean", "unresolved", ref: "4"),
            Case.record("human", "supported", ref: "5", with: #""judges": {"check": "structure:S6", "finding": "late"}"#), Case.record("cas", on: Case.b, ref: "6"),
        ].enumerated().map { VerificationRecord(line: $0.offset + 1, value: try JSONValue.parse($0.element)) }
        let verdicts = VerificationVerdicts.verdicts(records) { [1: .unknown, 2: .current, 3: .outdated][$0.line] ?? .unknown }
        #expect(verdicts.map(\.method) == ["cross_model", "human", "lean", "proofread", "cas"])
        #expect(verdicts.map(\.status) == [nil, "supported", nil, "supported", "supported"])
        #expect(verdicts.map(\.isCurrent) == [false, false, false, true, false])
        #expect(verdicts[0].outdated.map(\.line) == [3] && verdicts[3].records.map(\.line) == [1, 2])
        #expect(verdicts[3].covers == ["proofread:L1", "proofread:L2"] && verdicts[4].propID == Case.b)
        #expect(verdicts[1].judges == .init(check: "structure:S6", finding: "late"))
    }

    // MARK: - The inputs

    // spec-example: verification-records / an input that has changed
    @Test func `A changed input is named and an unchanged one is not`() throws {
        let file = CheckReport.digest(Data("text\n".utf8))
        let files = #", {"kind": "manuscript", "ref": "../main.tex", "sha256": "\#(file)"}, {"kind": "cited_proposition", "ref": "\#(Case.b)", "sha256": "\#(try CanonicalJSON.digest(ofRow: JSONValue.parse(Case.ledger[1])))"}"#
        let record = Case.record("proofread", "refuted", with: "\(Case.derivation), \(try Case.reads(Case.a, Case.ledger, files))")
        #expect(try Case(records: [record]).findings("stale") == [])

        // Where the text stands, a note and the order of the keys are not read; every other field is.
        let moved = Case.ledger[0].replacingOccurrences(of: "main.tex:L3", with: "main.tex:L30").replacingOccurrences(of: "{\"id\"", with: "{\"notes\": \"x\", \"id\"")
        #expect(try Case(records: [record], ledger: [moved] + Case.ledger.dropFirst()).findings("stale") == [])
        let changes: [(ledger: [String], main: String?, notes: [String])] = [
            ([Case.ledger[0].replacingOccurrences(of: "\"claim\"", with: "\"axiom\"")] + Case.ledger.dropFirst(), "text\n", ["proposition '\(Case.a)' has changed since it was read"]),
            ([Case.ledger[0], Case.ledger[1].replacingOccurrences(of: "define", with: "let")], "text\n", ["cited_proposition '\(Case.b)' has changed since it was read"]),
            ([Case.ledger[0]], "text\n", ["cited_proposition '\(Case.b)' is no longer in the ledger"]),
            (Case.ledger, "text", ["manuscript '../main.tex' has changed since it was read"]),
        ]
        for change in changes {
            let box = try Case(records: [record], ledger: change.ledger, files: ["paper/main.tex": change.main ?? ""])
            #expect(box.findings("stale") == change.notes.map { "[stale] L1: \($0)" })
            #expect(box.findings("set-aside").count == 1)
            #expect(box.validate().exitCode == 0 && box.findings("not-refuted").isEmpty)
        }
        // A file that cannot be read shows nothing, so the refutation stands.
        let box = try Case(records: [record])
        try FileManager.default.removeItem(at: box.box.root.appendingPathComponent("paper/main.tex"))
        #expect(box.findings("stale") == ["[stale] L1: manuscript '../main.tex' cannot be read, so whether it changed is not known"])
        #expect(box.findings("not-refuted").count == 1 && box.findings("set-aside").isEmpty)
    }

    @Test func `The records of the document are in the format`() throws {
        let document = try String(contentsOf: repositoryRoot.appendingPathComponent("plugins/propositions/docs/VERIFICATION.md"), encoding: .utf8)
        let records = try document.components(separatedBy: "\n").filter { $0.hasPrefix("{\"prop_id\"") }.map(JSONValue.parse)
        #expect(records.count == 3 && records.allSatisfy { VerificationRecord.shapeProblems($0).isEmpty })
        #expect(records[2]["supersedes"] == .array([.string(CanonicalJSON.digest(records[1]))]))
        for field in ["read_at", "reader", "covers", "inputs", "judges", "supersedes", "concerns"] { #expect(document.contains("| `\(field)` | — |"), "\(field)") }
        for kind in VerificationRecord.inputKinds { #expect(document.contains("| `\(kind)` |"), "\(kind)") }
    }

    // spec-example: verification-records / the digest of a proposition with standard tools
    @Test(.enabled(if: FileManager.default.isExecutableFile(atPath: "/usr/bin/jq")))
    func `The command of the document gives the digest of a proposition`() throws {
        let document = try String(contentsOf: repositoryRoot.appendingPathComponent("plugins/propositions/docs/VERIFICATION.md"), encoding: .utf8)
        let program = try #require(document.components(separatedBy: "\n").first { $0.hasPrefix("jq -jcS ") })
        let box = try Case(records: [])
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = ["-c", "id=\(Case.a)\n" + program.replacingOccurrences(of: "main.jsonl", with: "paper/ledger/main.jsonl").components(separatedBy: " | shasum")[0]]
        process.currentDirectoryURL = box.box.root
        let output = Pipe()
        process.standardOutput = output
        try process.run()
        let printed = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        #expect(CheckReport.digest(printed) == CanonicalJSON.digest(ofRow: try JSONValue.parse(Case.ledger[0])))
    }

    // MARK: - Records from a source-fidelity review (issue 22)

    // spec-example: verification-records / the status of each source_support
    /// The two documents give the same status for every value of the vocabulary, and each status is one a record can have.
    @Test func `Each level of source support has its status in both documents`() throws {
        for path in ["plugins/propositions/docs/VERIFICATION.md", "plugins/tschema-check/docs/SCHEMA.md"] {
            let document = try String(contentsOf: repositoryRoot.appendingPathComponent(path), encoding: .utf8)
            for (support, status) in [("attested", "supported"), ("doc", "supported"), ("inferred", "partial"), ("unsupported", "unresolved")] {
                #expect(document.contains("| `\(support)` | `\(status)` |"), "\(path): \(support)")
                #expect(TschemaCheck.sourceSupport.contains(support) && VerificationRecord.statuses.contains(status))
            }
        }
        #expect(TschemaCheck.sourceSupport.count == 4 && VerificationCheck.isMethod("x-source-check"))
    }

    // MARK: - The reader

    // spec-example: verification-records / a second reading by the same model
    @Test func `A cross_model record with the model of the first reading is named`() throws {
        func record(_ method: String, _ model: String?, _ covers: String = Case.derivation, on id: String = Case.a, _ more: String = "") -> String {
            Case.record(method, on: id, ref: "\(method) \(model ?? "") \(more.isEmpty)", with: covers + (model.map { #", "reader": {"model": "\#($0)", "run": "r"}"# } ?? "") + more)
        }
        let first = record("proofread", "m1")
        let cases: [(records: [String], found: [String])] = [
            ([first, record("cross_model", "m1")], ["L2"]), ([record("cross_model", "m1", #""covers": ["proofread:L4"]"#), first], ["L1"]),
            ([first, record("cross_model", "m2")], []), ([first, record("cross_model", nil)], []), ([first, record("cross_model", "m1", Case.empirical)], []),
            ([first, record("cross_model", "m1", on: Case.b)], []),
            // The first reading was replaced by one of another model.
            ([first, record("proofread", "m2", Case.derivation, on: Case.a, #", "supersedes": ["\#(try Case.digest(first))"]"#), record("cross_model", "m1")], []),
        ]
        for (records, found) in cases {
            let box = try Case(records: records)
            #expect(box.findings("same-model").map { $0.components(separatedBy: " ")[1].dropLast() }.map(String.init) == found, "\(records)")
            #expect(box.validate().exitCode == 0)
        }
    }

    // MARK: - The form of the fields

    // spec-example: verification-records / fields that are not in the format
    @Test func `A field of the wrong form is an error`() throws {
        let digest = String(repeating: "a", count: 64)
        func input(_ kind: String = "manuscript", _ ref: String = "main.tex", _ sha256: String? = nil) -> String {
            #"{"kind": "\#(kind)", "ref": "\#(ref)", "sha256": "\#(sha256 ?? digest)"}"#
        }
        let cases: [(field: String, code: String, words: String)] = [
            (#""covers": []"#, "V1", "covers must be a list"), (#""covers": "proofread:L1""#, "V1", "covers must be a list"),
            (#""covers": ["proofread:L1", "proofread:L1"]"#, "V1", "each once"), (#""covers": ["L1"]"#, "V1", "'L1' is not a check id"),
            (#""covers": ["proofread:L6"]"#, "V1", "no layer of the proofread walk"), (#""inputs": {}"#, "V1", "inputs must be a list"),
            (#""inputs": [\#(input("file"))]"#, "V1", "inputs[0].kind 'file' not in"), (#""inputs": [\#(input("artifact", "x", "ABC"))]"#, "V1", "inputs[0].sha256"),
            (#""inputs": [\#(input("artifact", "/tmp/x"))]"#, "V1", "not a path from the ledger's directory"), (#""inputs": [\#(input()), \#(input())]"#, "V1", "inputs[1] is listed twice"),
            (#""inputs": [\#(input("proposition", Case.b))]"#, "V1", "neither prop_id nor in concerns"), (#""inputs": [{"kind": "sidecar"}]"#, "V1", "inputs[0] must be an object"),
            (#""reader": {"run": "r"}"#, "V1", "reader must be an object with a model"), (#""reader": {"model": "m", "run": 5}"#, "V1", "reader.run"),
            (#""read_at": "2026-02-30""#, "V4", "read_at '2026-02-30' is not a YYYY-MM-DD date"), (#""read_at": 5"#, "V1", "read_at must be a string"),
            (#""read_at": "2026-09-26""#, "V4", "read_at 2026-09-26 is after checked_at 2026-09-25"),
            (#""judges": {"check": "ledger:R4"}"#, "V1", "judges must be an object"), (#""judges": {"check": "R4", "finding": "x"}"#, "V1", "judges.check 'R4' is not a check id"),
            (#""judges": {"check": "ledger:R4", "finding": "x"}, \#(Case.derivation)"#, "V1", "not both"),
            (#""concerns": ["\#(Case.a)"]"#, "V1", "concerns names the proposition of prop_id"), (#""concerns": ["x"]"#, "V2", "concerns names 'x'"),
            (#""supersedes": ["L3"]"#, "V1", "supersedes must hold SHA-256 digests"), (#""supersedes": ["\#(digest)"]"#, "V1", "digest of no record in this file"),
        ]
        for (field, code, words) in cases {
            let box = try Case(records: [Case.record("lean", "refuted", with: field)])
            let result = box.validate()
            #expect(result.exitCode == 1, "\(field)")
            #expect(result.stdout.contains { $0.hasPrefix("[\(code)] L1: ") && $0.contains(words) }, "\(field): \(result.stdout)")
            // The verdict of a record with an error is not used, and the report says so.
            #expect(box.findings("not-refuted").isEmpty)
            #expect(try box.report()["rules"]?.array?.last?["skipped"]?.array?.first?["unit"]?.string == Case.a, "\(field)")
        }
    }

    // spec-example: verification-records / a record that cannot replace the one it names
    @Test func `A record replaces only what it covers`() throws {
        let first = Case.record("proofread", "refuted", with: Case.empirical), plain = Case.record("proofread", "refuted")
        func second(_ status: String = "supported", method: String = "proofread", on id: String = Case.a, _ covers: String = Case.derivation, of named: String) throws -> String {
            Case.record(method, status, on: id, ref: "2", with: (covers.isEmpty ? "" : covers + ", ") + #""supersedes": ["\#(try Case.digest(named))"]"#)
        }
        for (records, words) in [
            ([first, try second(of: first)], "covers a check or judges a finding that this one does not"),
            ([first, try second("supported", Case.empirical.replacingOccurrences(of: ", \"proofread:E7\"", with: ""), of: first)], "covers a check"),
            ([first, try second("supported", "", of: first)], "covers a check"),
            ([first, try second("supported", method: "human", Case.empirical, of: first)], "another prop_id or method"),
            ([first, try second("supported", on: Case.b, Case.empirical, of: first)], "another prop_id or method"),
            ([first, try second("unresolved", Case.empirical, of: first)], "is no verdict"),
        ] {
            let result = try Case(records: records).validate()
            #expect(result.exitCode == 1 && result.stdout.contains { $0.hasPrefix("[V1] L2: ") && $0.contains(words) }, "\(result.stdout)")
            #expect(result.stdout.contains { $0.hasPrefix("[not-refuted]") })
        }
        #expect(try Case(records: [plain, try second("supported", "", of: plain)]).validate().exitCode == 0)
        // The order of the keys and the space between them are no part of a record's digest.
        let spaced = #"{ "status":"refuted","method":"proofread", "prop_id":"\#(Case.a)","evidence_ref":"proofs/Main.lean:thm","checked_at":"2026-09-25" }"#
        #expect(try Case.digest(spaced) == Case.digest(plain))
        #expect(try Case(records: [spaced, try second("supported", "", of: plain)]).findings("not-refuted").isEmpty)
    }

    @Test func `Two readings on one line of a checklist are not a duplicate`() throws {
        let twice = Case.record("proofread", "supported", with: Case.derivation)
        #expect(try Case(records: [twice, Case.record("proofread", "supported", with: Case.empirical)]).findings("V6").isEmpty)
        #expect(try Case(records: [twice, twice]).findings("V6").count == 1)
        // Neither are two that only another reader, or another day of reading, tells apart.
        let readers = ["m1", "m2"].map { Case.record("proofread", "supported", with: #""reader": {"model": "\#($0)"}"#) }
        #expect(try Case(records: readers + [Case.record("proofread", "supported", with: #""read_at": "2026-09-24""#)]).findings("V6").isEmpty)
    }

    // MARK: - The report

    /// Every unit of the input is in one list of every rule, whatever is wrong with the files.
    @Test func `The report places every record and every proposition once`() throws {
        let retired = #"{"id": "0192bbbb-0000-7000-8000-000000000000", "text": "x", "retired": {"since": "2026-01-01", "mechanism": "removed", "match": "exact", "reason": "r"}}"#
        let shared = #"{"id": "shared", "text": "x"}"#
        let ledger = Case.ledger + [retired, shared, shared, #"{"id": 7}"#, #"{"id": ""}"#]
        var dice = VerificationParityTests.Dice(state: 68)
        let present = try Case.reads()
        let extras = ["", "", Case.derivation, "\(Case.derivation), \(present)", "\(Case.empirical), \(present)", #""covers": 1"#, #""reader": {"model": "m"}"#,
                      #"\#(Case.derivation), "reader": {"model": "m"}"#, #""inputs": [{"kind": "artifact", "ref": "none", "sha256": "\#(String(repeating: "0", count: 64))"}]"#,
                      #""judges": {"check": "ledger:R4", "finding": "x"}"#, present.replacingOccurrences(of: "\"sha256\": \"", with: "\"sha256\": \"0").replacingOccurrences(of: "[0-9a-f]\"\\}\\]", with: "\"}]", options: .regularExpression)]
        for count in 0..<120 {
            let records = (0..<count % 9).map { index -> String in
                if dice.roll(20) == 0 { return dice.pick(["{", "[]", #"{"prop_id": 1}"#, ""]) }
                return Case.record(dice.pick(["proofread", "cross_model", "lean", "proofread", "wrong"]), dice.pick(VerificationRecord.statuses),
                                   on: dice.pick([Case.a, Case.a, Case.b, Case.c, "shared", "nowhere"]), dice.pick(["2026-09-25", "2026-09-26", "x"]), ref: "\(index % 4)", with: dice.pick(extras))
            }
            let box = try Case(records: records, ledger: ledger)
            let bytes = try String(contentsOf: box.box.root.appendingPathComponent("paper/ledger/verification.jsonl"), encoding: .utf8)
            let outcome = VerificationCheck.run(records: bytes, ledger: try VerificationLedger(Data((ledger.joined(separator: "\n")).utf8)),
                                                directory: box.box.root.path + "/paper/ledger/", given: "")
            #expect(CheckReport(command: "x", rules: outcome.rules).problems.isEmpty, "\(records)")
            let lines = records.enumerated().filter { !$0.element.isEmpty }.map { "line \($0.offset + 1)" }
            let propositions = [Case.a, Case.b, Case.c, "0192bbbb-0000-7000-8000-000000000000", "line 5", "line 6", "line 7", "line 8"]
            #expect(outcome.rules.map(\.id) == ["V1", "V2", "V3", "V4", "V5", "V6", "stale", "same-model", "not-refuted"])
            for rule in outcome.rules {
                let units = rule.examined + rule.nothingToCompare + rule.skipped.map(\.unit)
                #expect(units.sorted() == (rule.unit == .record ? lines : propositions).sorted(), "\(rule.id) \(records)")
            }
            // What is printed and what is reported are the same findings.
            let printed = outcome.errors.count + outcome.warnings.count + outcome.stale.count + outcome.sameModel.count + outcome.refuted.count
            #expect(outcome.rules.reduce(0) { $0 + $1.findings.count } <= printed)
        }
    }

    // spec-example: verification-records / the report of a run
    @Test func `The report says what each rule examined and why it skipped a unit`() throws {
        let files = #", {"kind": "manuscript", "ref": "../main.tex", "sha256": "\#(String(repeating: "0", count: 64))"}"#
        let box = try Case(records: [Case.record("proofread", "refuted", with: "\(Case.derivation), \(try Case.reads(Case.a, Case.ledger, files))"),
                                     Case.record("lean", "not_attempted", on: Case.b), Case.record("cross_model", on: Case.b)])
        let report = try box.report()
        #expect(report["command"]?.string == "validate verification")
        #expect(report["inputs"]?.array?.map { $0["path"]?.string } == ["paper/ledger/verification.jsonl", "paper/ledger/main.jsonl", "paper/ledger/../main.tex"])
        #expect(report["inputs"]?.array?.last?["sha256"]?.string == CheckReport.digest(Data("text\n".utf8)))
        let rules = Dictionary(uniqueKeysWithValues: try #require(report["rules"]?.array).map { ($0["id"]!.string!, $0) })
        func skipped(_ rule: String) -> [String: String] {
            Dictionary(uniqueKeysWithValues: rules[rule]!["skipped"]!.array!.map { ($0["unit"]!.string!, $0["reason"]!.string!) })
        }
        #expect(rules["V5"]?["nothing_to_compare"] == .array([.string("line 2")]))
        #expect(skipped("stale") == ["line 2": "it records no inputs", "line 3": "it records no inputs"])
        #expect(rules["stale"]?["findings"]?.array?.first?["severity"]?.string == "info")
        #expect(skipped("same-model") == ["line 3": "it does not name its model"])
        #expect(skipped("not-refuted")[Case.a]?.contains("about an earlier version") == true)
        #expect(rules["not-refuted"]?["examined"] == .array([.string(Case.b)]) && rules["not-refuted"]?["nothing_to_compare"] == .array([.string(Case.c)]))
    }

    @Test func `A report takes the place of a report and of nothing else`() throws {
        let box = try Case(records: [Case.record()])
        let plain = box.validate()
        #expect(box.validate(["--report", "r.json"]) == plain && box.validate(["--report", "r.json"]) == plain)
        for (path, why) in [("paper/ledger/main.jsonl", "would be written over a file that the command reads"), ("paper", "is there and is not a regular file"), ("none/r.json", "cannot be written")] {
            let result = box.validate(["--report", path])
            #expect(result.exitCode == 2 && result.stdout == plain.stdout && result.stderr == ["error: the report \(path) \(why)"])
        }
        // A file that a record names is one that the command reads.
        let reader = try Case(records: [Case.record("lean", with: #""inputs": [{"kind": "manuscript", "ref": "../main.tex", "sha256": "\#(String(repeating: "0", count: 64))"}]"#)])
        #expect(reader.validate(["--report", "paper/main.tex"]).stderr == ["error: the report paper/main.tex would be written over a file that the command reads"])
        #expect(try String(contentsOf: box.box.root.appendingPathComponent("paper/ledger/main.jsonl"), encoding: .utf8) == Case.ledger.joined(separator: "\n") + "\n")
    }

    @Test func `A file that cannot be read exits with 2`() throws {
        let box = try Case(records: [])
        for (records, ledger, named) in [("none.jsonl", "paper/ledger/main.jsonl", "none.jsonl"), ("paper/ledger/verification.jsonl", "./paper", "paper")] {
            let result = PropositionsCLI.run(["validate", "verification", "--records", records, "--ledger", ledger], workingDirectory: box.box.root)
            #expect(result == CommandResult(stderr: ["✗ cannot read input: \(named)"], exitCode: 2))
        }
        #expect(PropositionsCLI.run(["validate", "verification"], workingDirectory: box.box.root).exitCode == 2)
    }
}
