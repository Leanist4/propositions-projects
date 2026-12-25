import Foundation
import Testing
@testable import PropositionsKit

/// A ledger with a sidecar of verification records in a temporary directory, for the tests of issue 62.
struct VerificationCase {
    static let a = "01910b9c-d4f0-7000-8000-0123456789ab"
    static let b = "01910b9c-d4f0-7001-8000-0123456789ab"
    static let c = "0192aaaa-0000-7000-8000-000000000000"
    static let ledger = [
        #"{"id": "\#(a)", "text": "First claim holds for all n.", "location": "main.tex:L3", "cites": ["\#(b)"], "claim_type": "claim"}"#,
        #"{"id": "\#(b)", "text": "Second, define the operator T.", "location": "main.tex:L4", "cites": []}"#,
        #"{"id": "\#(c)", "text": "Third remark on\n  notation.", "location": "main.tex:L5"}"#,
    ]

    let box: Manuscript

    init(records: [String], ledger: [String] = VerificationCase.ledger, files: [String: String] = [:]) throws {
        box = try Manuscript(["paper/ledger/main.jsonl": ledger.joined(separator: "\n") + "\n",
                              "paper/ledger/verification.jsonl": records.map { $0 + "\n" }.joined(),
                              "paper/main.tex": "text\n"].merging(files) { $1 })
    }

    /// A record as JSON; `extra` holds further members as they are written.
    static func record(_ method: String = "lean", _ status: String = "supported", on id: String = a, _ date: String = "2026-09-25",
                       ref: String = "proofs/Main.lean:thm", with extra: String = "") -> String {
        #"{"prop_id": "\#(id)", "method": "\#(method)", "status": "\#(status)", "checked_at": "\#(date)", "evidence_ref": "\#(ref)"\#(extra.isEmpty ? "" : ", " + extra)}"#
    }

    static func digest(_ record: String) throws -> String { CanonicalJSON.digest(try JSONValue.parse(record)) }

    /// `inputs` that names the proposition as the row in `ledger` has it.
    static func reads(_ id: String = a, _ ledger: [String] = VerificationCase.ledger, _ files: String = "") throws -> String {
        let row = try ledger.map { try JSONValue.parse($0) }.first { $0["id"]?.string == id }
        return #""inputs": [{"kind": "proposition", "ref": "\#(id)", "sha256": "\#(CanonicalJSON.digest(ofRow: try #require(row)))"}\#(files)]"#
    }

    static let derivation = #""covers": ["proofread:L1", "proofread:L2", "proofread:L3", "proofread:L4", "proofread:L5"]"#
    static let empirical = #""covers": [\#((1...10).map { "\"proofread:E\($0)\"" }.joined(separator: ", "))]"#

    func validate(_ more: [String] = []) -> CommandResult {
        PropositionsCLI.run(["validate", "verification", "--records", "paper/ledger/verification.jsonl", "--ledger", "paper/ledger/main.jsonl"] + more,
                            workingDirectory: box.root)
    }

    /// The lines of a run that begin with one of the codes, without the digests.
    func findings(_ codes: String...) -> [String] {
        validate().stdout.filter { line in codes.contains { line.hasPrefix("[\($0)]") } }
            .map { $0.replacingOccurrences(of: #" \([0-9a-f]{64}\)"#, with: "", options: .regularExpression) }
    }

    /// The report of a run as JSON.
    func report() throws -> JSONValue {
        #expect(validate(["--report", "report.json"]).stderr.isEmpty)
        return try JSONValue.parse(try String(contentsOf: box.root.appendingPathComponent("report.json"), encoding: .utf8))
    }

    /// Runs a Python program from the root of the repository; what it prints is JSON.
    static func python(_ program: String, input: Any) throws -> Any { try ParityTests().python(program, input: input) }
}
