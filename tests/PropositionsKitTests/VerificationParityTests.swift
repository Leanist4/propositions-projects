import Foundation
import Testing
@testable import PropositionsKit

/// `propositions validate verification` and `propositions records proofread` against the Python tools they
/// are ports of (issue 62). The Python tools stay until the skills call the Swift ones.
@Suite(.enabled(if: ParityTests.interpreter != nil))
struct VerificationParityTests {
    /// Runs `main` of a Python script in each directory with the same arguments, and gives what each run
    /// printed, on standard output and on standard error, and its exit code.
    static func python(_ script: String, _ arguments: [String], in directories: [String]) throws -> [(out: String, err: String, code: Int)] {
        let answer = try VerificationCase.python("""
            import contextlib, importlib.util, io, os
            job = json.load(sys.stdin)
            spec = importlib.util.spec_from_file_location('tool', 'plugins/propositions/scripts/' + job['script'])
            tool = importlib.util.module_from_spec(spec); spec.loader.exec_module(tool)
            results = []
            for directory in job['directories']:
                os.chdir(directory)
                out, err = io.StringIO(), io.StringIO()
                with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
                    code = tool.main(job['arguments'])
                results.append([out.getvalue(), err.getvalue(), code])
            print(json.dumps(results))
            """, input: ["script": script, "arguments": arguments, "directories": directories])
        return try #require(answer as? [[Any]]).map { ($0[0] as! String, $0[1] as! String, $0[2] as! Int) }
    }

    static func text(_ lines: [String]) -> String { lines.map { $0 + "\n" }.joined() }

    /// A generator with a fixed start, so that a failure comes back.
    struct Dice {
        var state: UInt64
        mutating func roll(_ sides: Int) -> Int {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Int((state >> 33) % UInt64(sides))
        }
        mutating func pick<T>(_ items: [T]) -> T { items[roll(items.count)] }
    }

    // MARK: - The validator

    static let written: [[String]] = [
        [], ["", "   "], ["[1]", "5", "null", "\"x\"", "{}"],
        [VerificationCase.record(), VerificationCase.record()],
        [VerificationCase.record("proofread", "partial"), VerificationCase.record()],
        [#"{"prop_id": 5, "method": null, "status": ["x"], "checked_at": {}, "evidence_ref": null}"#],
        [#"{"prop_id": "\#(VerificationCase.a)", "method": "lean", "status": "supported", "checked_at": "2026-01-01", "evidence_ref": null}"#],
        [VerificationCase.record("lean\\u0301"), VerificationCase.record("x-"), VerificationCase.record("x-é"), VerificationCase.record("X-mc")],
        // A character that ends a line for `str.splitlines`, inside a string and between two records.
        ["{\"prop_id\": \"\u{2028}\"}", VerificationCase.record() + "\u{0C}" + VerificationCase.record("cas") + "\u{85}"],
        ["\u{FEFF}" + VerificationCase.record()],
        [VerificationCase.record("it's \\\"so\\\"", "\\t\\u200b", on: "né\\\\", "2026-9-1", ref: " \\u3000")],
        [VerificationCase.record("cas", "supported", on: VerificationCase.b, "2026-09-25", ref: "x", with: #""method": "leanprover""#)],
    ]

    static func generated(_ count: Int) -> [[String]] {
        var dice = Dice(state: 62)
        let ids = [VerificationCase.a, VerificationCase.b, VerificationCase.c, "0199ffff-0000-7000-8000-000000000000", ""]
        let methods = LedgerVocabulary.verificationMethods + ["x-mc", "x-", "leanprover", ""]
        let dates = ["2026-09-01", "2026-09-20", "2026-09-20", "2026-02-30", "2024-02-29", "1582-10-10", "1500-02-29", "2000-02-29", "2026-12-31", "2026-13-01", "2026-00-10", "2026-04-31", "2026-W01-1", "20260925", "2026-01-01\\n", "0000-01-01", "٢٠٢٦-01-01", ""]
        let refs = ["a:L1", "a:L1", "b:L2", "", " \\t"]
        return (0..<count).map { _ in
            (0..<dice.roll(8)).map { _ in
                if dice.roll(12) == 0 { return dice.pick(["", "{\"prop_id\": 1}", "[]", "7", "{\"method\": \"cas\", \"status\": \"supported\"}"]) }
                let good = dice.roll(3) > 0
                return VerificationCase.record(good ? dice.pick(Array(methods.prefix(7))) : dice.pick(methods),
                                               dice.pick(VerificationRecord.statuses + (good ? [] : ["proved", ""])),
                                               on: good ? ids[dice.roll(3)] : dice.pick(ids),
                                               good ? dates[dice.roll(3)] : dice.pick(dates), ref: good ? refs[dice.roll(3)] : dice.pick(refs))
            }
        }
    }

    // spec-example: verification-records / the two validators print the same
    @Test func `The validators print the same but for the verdicts`() throws {
        let cases = Self.written + Self.generated(400)
        let boxes = try cases.map { try VerificationCase(records: $0) }
        let arguments = ["--records", "./verification.jsonl", "--ledger", "main.jsonl"]
        let python = try Self.python("validate-verification.py", arguments, in: boxes.map { $0.box.root.path + "/paper/ledger" })
        var disagreements = 0
        for (index, box) in boxes.enumerated() {
            let swift = PropositionsCLI.run(["validate", "verification"] + arguments, workingDirectory: box.box.root.appendingPathComponent("paper/ledger"))
            // The words of Python's JSON reader after `malformed JSON` are not repeated.
            let old = python[index].out.components(separatedBy: "\n").dropLast()
                .map { $0.replacingOccurrences(of: "malformed JSON: .*", with: "malformed JSON", options: .regularExpression) }
            #expect(swift.stdout.filter { !$0.hasPrefix("[not-refuted]") } == old.filter { !$0.hasPrefix("[WARN] disagreement") }, "\(cases[index])")
            #expect(Int(swift.exitCode) == python[index].code && swift.stderr.isEmpty)
            // Every proposition the Python tool names as a disagreement is one of the new finding.
            let refuted = swift.stdout.filter { $0.hasPrefix("[not-refuted] ") }.map { $0.dropFirst(14).prefix(36) }
            for line in old where line.hasPrefix("[WARN] disagreement ") {
                disagreements += 1
                #expect(refuted.contains(line.dropFirst(20).prefix(36)), "\(cases[index])")
            }
        }
        #expect(disagreements > 20)
    }

    // spec-example: verification-records / a ledger that cannot be read
    @Test func `A ledger is read alike`() throws {
        let row = VerificationCase.ledger[0]
        // Each with whether its message holds words of Python's own JSON reader, which the Swift command leaves out.
        let ledgers: [(text: String, words: Bool)] = [
            ("// a comment\n\n\(row)\r\n\(row)\r{\"id\": 5}\n{\"id\": 5.0}\n{\"id\": true}\n{\"id\": 1}\n{\"id\": null}\n", false),
            ("\(row)\n5\n", false), ("\(row)\ntrue", false), ("null", false), ("[\"id\"]", false), ("\(row)\n{\"text\": \"x\"}", false),
            ("", false), ("\u{A0}\u{2003}\n\(row)", false), ("{oops", true), ("\u{FEFF}\(row)", true), ("\(row)\u{2028}\(row)", true),
        ]
        let boxes = try ledgers.map { try Manuscript(["main.jsonl": $0.text, "verification.jsonl": VerificationCase.record() + "\n",
                                                      "c.md": "- [x] **P1** `\(VerificationCase.a)` [claim] — \"First claim\"\n"]) }
        for (script, command, arguments) in [
            ("validate-verification.py", ["validate", "verification"], ["--records", "verification.jsonl", "--ledger", "main.jsonl"]),
            ("proofread-to-verification.py", ["records", "proofread"], ["--checklist", "c.md", "--ledger", "main.jsonl", "--checked-at", "2026-09-25"]),
        ] {
            let python = try Self.python(script, arguments, in: boxes.map(\.root.path))
            for (index, box) in boxes.enumerated() {
                let swift = PropositionsCLI.run(command + arguments, workingDirectory: box.root)
                #expect(Self.text(swift.stdout) == python[index].out && Int(swift.exitCode) == python[index].code, "\(ledgers[index].text)")
                if ledgers[index].words {
                    #expect(swift.exitCode == 2 && python[index].err.hasPrefix(swift.stderr[0]), "\(python[index].err)")
                } else {
                    #expect(Self.text(swift.stderr) == python[index].err)
                }
            }
        }
    }

    // MARK: - The converter

    static func line(_ mark: String, _ id: String = VerificationCase.a, _ quote: String = "First claim holds…", tail: String = " (asserts: 1, cites: 0)") -> String {
        "- [\(mark)] **P001** `\(id)` [claim] @L1-L1 — \"\(quote)\"\(tail)"
    }

    static let checklists: [String] = [
        "", "# Proofread\n\n" + line("x") + "\n" + line("~", VerificationCase.b, "Second, define…") + "\n" + line("-", VerificationCase.c, "Third remark on notation...") + "\n" + line(" ", "0192aaaa", "x"),
        line("X") + "\r\n" + line("x") + "\r" + line("x"),
        line("ok") + "\n" + line("") + "\n" + line("?") + "\n" + line("[x]") + "\n" + line("x]") + "\n" + line("\u{200B}\t\u{2028}é"),
        "- [ ] [see the appendix] **P001** `\(VerificationCase.a)` — \"First\"\n" + line("x"),
        line("x", VerificationCase.a.uppercased()), line("x", "01910b9c"), line("x", VerificationCase.a, "Rewritten…"), line("x", VerificationCase.a, "…"),
        "- [x] **P001** `\(VerificationCase.a)` [claim] @L10-L12", "- [x] **C٣** `\(VerificationCase.a)` – \u{201C}First claim holds…\u{201D} (x)",
        line("x", VerificationCase.a, "First claim holds…", tail: " (asserts: 1) — reviewer: \"looks fine\""),
        line("x", VerificationCase.a, "First claim holds... …", tail: "[note]"), line("x", VerificationCase.a, "First\u{2028}claim\u{A0}\u{0B}holds"),
        "\u{3000}-\u{1C}[x]\u{85}**P1**`\(VerificationCase.a)`-\"First\"", "\u{200B}" + line("x"), "* " + line("x"),
        "\u{FEFF}" + line("x"), line("x", VerificationCase.a, "First claim\n holds"), line("x", VerificationCase.a, "Fi\u{301}rst"),
        "<!-- x -->\n" + line("x", VerificationCase.a, "First claim \" (holds"),
    ]

    /// Lines that hold an entry after a character that ends no line.
    static let secondEntries: [String] = {
        let second = line("~", VerificationCase.b, "Second, define…")
        let joined = ["\u{0B}", "\u{0C}", "\u{1C}", "\u{1D}", "\u{1E}", "\u{85}", "\u{2028}", "\u{2029}"].map { (char: String) -> String in line("x") + char + second }
        let open = line(" ", VerificationCase.b, "Second, define…")
        let others: [String] = [line(" ") + "\u{2028}" + second, "## Results\u{2028}" + second, line("x") + "\u{2028}" + open, line("x") + "\u{1F}" + second,
                                line("x") + "\u{2028}  " + line("?", VerificationCase.b, "Second"), "\u{2028}" + second]
        return joined + others
    }()

    static func generatedChecklists(_ count: Int) -> [String] {
        var dice = Dice(state: 21)
        let quotes = ["First claim holds…", "First claim", "Second, define", "Third remark on notation.", "Third  remark\t on", "Other", " ", "…"]
        return (0..<count).map { _ in
            (0..<dice.roll(6)).map { _ in
                let good = dice.roll(4) > 0
                let index = dice.roll(3)
                return line(good ? dice.pick(["x", "~", "-", " ", "X"]) : dice.pick(["xx", "", "ok", "x", "[ ]"]),
                            good ? [VerificationCase.a, VerificationCase.b, VerificationCase.c][index] : dice.pick(["01910b9c", VerificationCase.a, "ffff-1"]),
                            good ? quotes[[0, 2, 3][index]] : dice.pick(quotes), tail: dice.pick([" (asserts: 1)", "", " [E6: compared]", " \"x\" (y)", " x"]))
            }.joined(separator: dice.pick(["\n", "\r\n", "\n\n"]))
        }
    }

    // spec-example: verification-records / the two converters print the same
    @Test(arguments: [[], ["--allow-unmatched"], ["--checker", "né \"x\"\u{7F}"]])
    func `The converters print the same`(more: [String]) throws {
        // The third proposition twice, so that a line can match two.
        let twice = VerificationCase.ledger + [VerificationCase.ledger[2]]
        let boxes = try (Self.checklists + Self.secondEntries + Self.generatedChecklists(200)).enumerated().map { index, text in
            try Manuscript([".proofread/main.md": text, "main.jsonl": (index % 5 == 0 ? twice : VerificationCase.ledger).joined(separator: "\n")])
        }
        let arguments = ["--checklist", "./.proofread//main.md", "--ledger", "main.jsonl", "--checked-at", "2026-09-25"] + more
        let python = try Self.python("proofread-to-verification.py", arguments, in: boxes.map(\.root.path))
        for (index, box) in boxes.enumerated() {
            let swift = PropositionsCLI.run(["records", "proofread"] + arguments, workingDirectory: box.root)
            let checklist = try String(contentsOf: box.root.appendingPathComponent(".proofread/main.md"), encoding: .utf8)
            #expect(Data(Self.text(swift.stdout).utf8) == Data(python[index].out.utf8), "\(checklist)")
            #expect(Data(Self.text(swift.stderr).utf8) == Data(python[index].err.utf8), "\(checklist)")
            #expect(Int(swift.exitCode) == python[index].code)
        }
        #expect(python.contains { $0.code == 0 && !$0.out.isEmpty } && python.contains { $0.code == 1 })
    }

    // spec-example: verification-records / the checklist of the second walk
    @Test func `The checklist of the second walk is refused in the same words`() throws {
        let line = Self.line("x"), rows = VerificationCase.ledger.joined(separator: "\n")
        let files: [String: String] = [".proofread/ledger/main.md": line, ".proofread/ledger/bad.md": Self.line("?"), ".proofread/ledger.md": line,
                                       ".proofread/ledger/old.md": Self.line("x", VerificationCase.a, "Other"), "ledger/main.md": line, "main.jsonl": rows]
        let box = try Manuscript(files)
        let cases: [(String, Int)] = [(".proofread/ledger/main.md", 2), ("ledger/../.proofread//ledger/main.md", 2), (".proofread/ledger/bad.md", 1),
                                      (".proofread/ledger/old.md", 2), (".proofread/ledger.md", 0), ("ledger/main.md", 0)]
        for (path, code) in cases {
            let arguments = ["--checklist", path, "--ledger", "main.jsonl", "--checked-at", "2026-09-25", "--allow-unmatched"]
            let python = try Self.python("proofread-to-verification.py", arguments, in: [box.root.path])[0]
            let swift = PropositionsCLI.run(["records", "proofread"] + arguments, workingDirectory: box.root)
            #expect(python.code == code && Int(swift.exitCode) == code, "\(path)")
            #expect(Self.text(swift.stdout) == python.out && Self.text(swift.stderr) == python.err, "\(path): \(python.err)")
        }
        let named = PropositionsCLI.run(["records", "proofread", "--checklist", ".proofread/ledger/main.md", "--ledger", "main.jsonl", "--reading", "ledger"], workingDirectory: box.root)
        #expect(named.exitCode == 0 && named.stdout.count == 1)
    }

    // spec-example: verification-records / dates the converters refuse
    @Test func `A date that is none is refused in the same words`() throws {
        let box = try Manuscript(["c.md": Self.line("x"), "main.jsonl": VerificationCase.ledger[0]])
        for date in ["2026-W01-1", "2026-02-30", "20260925", "it's"] {
            let arguments = ["--checklist", "c.md", "--ledger", "main.jsonl", "--checked-at", date]
            let python = try Self.python("proofread-to-verification.py", arguments, in: [box.root.path])[0]
            let swift = PropositionsCLI.run(["records", "proofread"] + arguments, workingDirectory: box.root)
            #expect(swift.exitCode == 2 && python.code == 2 && swift.stdout.isEmpty && Self.text(swift.stderr) == python.err)
        }
    }

    // MARK: - The digest

    // spec-example: verification-records / the digest of a proposition
    /// The canonical form as `docs/VERIFICATION.md` describes it, computed by another program.
    @Test func `A digest can be computed again in another language`() throws {
        let rows = VerificationCase.ledger + [
            #"{"z": {"é": 1, "e\u0301": [true, null, -2.5], "": "\u007f\u2028\/\u0001\"\\\n"}, "notes": "x", "id": "x", "cited_by_inferred": ["y"], "Z": [], "z2": {}, "\ud83d\ude00": 1, "\uffff": 12345678901234567890}"#,
        ]
        let answer = try VerificationCase.python("""
            import hashlib
            out = []
            for raw in json.load(sys.stdin):
                row = {k: v for k, v in json.loads(raw).items() if k not in ('location', 'notes', 'cited_by_inferred')}
                out.append(hashlib.sha256(json.dumps(row, sort_keys=True, ensure_ascii=False, separators=(',', ':')).encode()).hexdigest())
            print(json.dumps(out))
            """, input: rows)
        #expect(try rows.map { CanonicalJSON.digest(ofRow: try JSONValue.parse($0)) } == answer as? [String])
    }
}
