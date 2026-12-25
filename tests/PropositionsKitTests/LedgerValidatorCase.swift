import Foundation
import Testing
@testable import PropositionsKit

/// One ledger with its manuscript, for the tests of `propositions validate ledger`. To add a case, add an
/// entry to `LedgerValidatorCase.all`: both validators then run it, their lines have to be the same, and
/// the report of the Swift one has to name every unit once for every rule.
struct LedgerValidatorCase: CustomTestStringConvertible {
    var name: String
    /// The lines of the ledger; `row` writes one.
    var ledger: [String]
    var tex = manuscript
    /// `_meta.json`, or nil for a run without `--meta`.
    var meta: String? = #"{"schema_version": "1.9"}"#
    /// Other files beside the main one.
    var files: [String: String] = [:]
    /// The arguments; `--jsonl main.jsonl --tex main.tex`, and `--meta _meta.json` when there is one, by default.
    var arguments: [String]?
    /// What one line of the output each has to hold, so that a case is known to reach its rule.
    var prints: [String] = []
    var exit: Int32 = 0

    var testDescription: String { name }

    static func id(_ number: Int) -> String { "01920000-0000-7000-8000-" + String(repeating: "0", count: 12 - String(number).count) + String(number) }

    /// A ledger line: proposition 1 to 4 of `manuscript`, with `changes` as JSON text; nil takes a key away.
    static func row(_ number: Int, _ changes: [String: String?] = [:]) -> String {
        let texts = [1: "The first claim holds.", 2: "The second claim follows from the first.", 3: "Every map is continuous.", 4: "The proof is short."]
        let places = [1: "L4", 2: "L5", 3: "L9", 4: "L12-L13"]
        let blocks = [1: "sec:one", 2: "sec:one", 3: "thm:main", 4: "thm:main/proof"]
        var fields: [String: String] = [
            "id": "\"\(id(number))\"", "text": "\"\(texts[number] ?? "Text \(number).")\"", "location": "\"\(places[number] ?? "L4")\"",
            "containing_block": "\"\(blocks[number] ?? "sec:one")\"", "claim_type": #""claim""#, "asserts": #"["x"]"#,
            "evidence_class": #""derived""#, "cites": number == 1 ? "[\"\(id(4))\"]" : number == 2 ? "[]" : "[\"\(id(number - 1))\"]",
        ]
        if number == 1 { fields["claim_type"] = #""definition""# }
        if number == 4 { fields["claim_type"] = #""commentary""# }
        for (key, value) in changes { fields[key] = value }
        return "{" + fields.sorted { $0.key < $1.key }.map { "\"\($0.key)\": \($0.value)" }.joined(separator: ", ") + "}"
    }

    static let manuscript = """
        \\documentclass{article}
        \\newtheorem{theorem}{Theorem}
        \\section{One}
        The first claim holds.
        The second claim follows from the first.

        \\begin{theorem}
        \\label{thm:main}
        Every map is continuous.
        \\end{theorem}
        \\begin{proof}
        The proof
        is short.
        \\end{proof}

        """

    static let four = (1...4).map { row($0) }

    static func retired(_ changes: [String: String?] = [:]) -> String {
        var fields: [String: String] = ["since": #""2026-11-01""#, "mechanism": #""removed""#, "match": #""exact""#, "reason": #""cut""#]
        for (key, value) in changes { fields[key] = value }
        return "{" + fields.sorted { $0.key < $1.key }.map { "\"\($0.key)\": \($0.value)" }.joined(separator: ", ") + "}"
    }

    static func meta(_ version: String, _ rest: String = "") -> String { #"{"schema_version": "\#(version)"\#(rest.isEmpty ? "" : ", " + rest)}"# }

    /// The files of the case in a temporary directory.
    func box() throws -> Manuscript {
        var all = files
        all["main.tex"] = tex
        all["main.jsonl"] = ledger.joined(separator: "\n") + "\n"
        if let meta { all["_meta.json"] = meta }
        return try Manuscript(all)
    }

    var given: [String] {
        arguments ?? (["--jsonl", "main.jsonl"] + (meta == nil ? [] : ["--meta", "_meta.json"]) + ["--tex", "main.tex"])
    }

    // MARK: - Running

    struct Output: Equatable {
        var stdout: String
        var stderr: String
        var exit: Int32
    }

    static func swift(_ arguments: [String], in directory: URL) -> Output {
        let result = PropositionsCLI.run(["validate", "ledger"] + arguments, workingDirectory: directory)
        func text(_ lines: [String]) -> String { lines.isEmpty ? "" : lines.joined(separator: "\n") + "\n" }
        return Output(stdout: text(result.stdout), stderr: text(result.stderr), exit: result.exitCode)
    }

    /// The manuscript is kept until the run ends: its directory goes with it.
    static func swift(_ arguments: [String], in box: Manuscript) -> Output {
        withExtendedLifetime(box) { swift(arguments, in: box.root) }
    }

    /// The output of the case.
    func run() throws -> Output { LedgerValidatorCase.swift(given, in: try box()) }

    /// The lines without the list of propositions that R9 did not examine, which only the Swift version prints.
    static func withoutSkippedList(_ stdout: String) -> String {
        var out: [Substring] = []
        var left = 0
        for line in stdout.split(separator: "\n", omittingEmptySubsequences: false) {
            if left > 0 { left -= 1; continue }
            if line.hasPrefix("[summary] R9 — "), line.hasSuffix("(skipped from env check, not a mismatch):") {
                left = Int(line.dropFirst("[summary] R9 — ".count).prefix { $0.isNumber }) ?? 0
                continue
            }
            out.append(line)
        }
        return out.joined(separator: "\n")
    }

    /// Runs the Python validator on many cases in one process: the arguments and the directory of each.
    static func python(_ runs: [(arguments: [String], directory: URL)]) throws -> [Output] {
        let answer = try ParityTests().python("""
            import contextlib, importlib.util, io, os, traceback
            spec = importlib.util.spec_from_file_location('v', 'plugins/propositions/scripts/validate-propositions.py')
            v = importlib.util.module_from_spec(spec); spec.loader.exec_module(v)
            out = []
            for arguments, directory in json.load(sys.stdin):
                os.chdir(directory)
                sys.argv = ['validate-propositions.py'] + arguments
                stdout, stderr, code = io.StringIO(), io.StringIO(), 0
                with contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
                    try:
                        v.main()
                    except SystemExit as stop:
                        code = stop.code or 0
                    except Exception:
                        traceback.print_exc()
                        code = 1
                out.append([stdout.getvalue(), stderr.getvalue(), code])
            sys.stdout.write(json.dumps(out))
            """, input: runs.map { [$0.arguments, $0.directory.path] as [Any] })
        return try #require(answer as? [[Any]]).map {
            Output(stdout: $0[0] as? String ?? "", stderr: $0[1] as? String ?? "", exit: Int32($0[2] as? Int ?? -1))
        }
    }
}
