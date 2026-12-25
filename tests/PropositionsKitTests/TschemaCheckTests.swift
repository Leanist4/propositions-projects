import Foundation
import Testing
@testable import PropositionsKit

/// The port of the tschema-check validator (issue 96). Until the plugin calls the Swift command the
/// Python validator stays, so these cases are run through both and have to print the same bytes.
struct TschemaCheckTests {
    static let one = "01920000-0000-7000-8000-000000000001"
    static let two = "01920000-0000-7000-8000-000000000002"
    static let three = "01920000-0000-7000-8000-000000000003"
    static let statement = "與會者同意先以既有資料評估可行性，再決定是否擴大收案。"
    static let minutes = "# 會議記錄\n\n- 與會者同意先以既有資料評估可行性，\n  再決定是否擴大收案。\n- 下次會議請主計室說明報帳流程。\n"
    static let subtitles = "1\n00:05:30,000 --> 00:05:33,000\n我們先用手上的資料看看\n\n2\n00:05:33,000 --> 00:05:36,000\n可不可行，再說要不要擴大\n\n"
        + "3\n00:05:36,000 --> 00:05:39,000\n1996\n\n"

    /// A claim record; `nil` in `changes` takes the key away.
    static func claim(_ changes: [String: String?] = [:]) -> String {
        var fields = [
            "kind": #""claim""#, "id": "\"\(one)\"", "text": "\"\(statement)\"", "location": #""L3-L4""#,
            "source_support": #""attested""#, "semantic_distance": #""near""#, "evidence": #""我們先用手上的資料看看可不可行""#,
            "source_locator": #"{"type": "transcript", "ref": "[05:30]", "path": "sources/meeting.srt"}"#,
        ]
        for (key, value) in changes { fields[key] = value }
        return "{" + fields.sorted { $0.key < $1.key }.map { "\"\($0.key)\": \($0.value)" }.joined(separator: ", ") + "}"
    }

    static func record(_ kind: String, _ rest: String, id: String = three) -> String {
        #"{"kind": "\#(kind)", "id": "\#(id)", \#(rest)}"#
    }

    struct Case: CustomTestStringConvertible {
        let name: String
        let records: String
        var document = TschemaCheckTests.minutes
        var documentName = "minutes.md"
        var codes: Set<String> = []
        var exit: Int32 = 0
        var testDescription: String { name }
    }

    static let relation = #""source_relation": "causal", "rendered_relation": "sequential""#
    static let cases: [Case] = [
        // Foundation's own compatibility mapping leaves each of these uncomposed, or its marks in another order.
        Case(name: "half-width kana in the evidence", records: claim(["evidence": "\"\u{FF76}\u{FF9E}評估\""]), codes: ["T4"], exit: 1),
        Case(name: "marks that compatibility mapping reorders", records: claim(["text": "\"\u{385}\u{322}\u{32D2}\u{FF9E}\""]),
             document: "\n\n\u{20}\u{322}\u{308}\u{301}\u{30F4}\n\n"),
        Case(name: "a claim that holds", records: claim()),
        Case(name: "no record", records: "\n  \n"),
        Case(name: "an unknown kind", records: record("quote", #""text": "x""#), codes: ["T1"], exit: 1),
        Case(name: "no kind", records: "{}", codes: ["T1"], exit: 1),
        Case(name: "a record that is no object", records: "[1]\n" + claim(), codes: ["T1"], exit: 1),
        Case(name: "keys missing", records: #"{"kind": "claim", "id": "x"}"#, codes: ["T1"], exit: 1),
        Case(name: "values outside every vocabulary", records: claim([
            "source_support": #""derived""#, "semantic_distance": "3", "drift_type": #"["modality"]"#, "id": #""x'y""#,
            "location": "null", "evidence": "1.50", "text": #""  ""#,
            "source_locator": #"{"type": {"a": [true, null, "\t\u200b\"'"], "b": 1e-7}, "ref": " ", "path": ""}"#,
        ]), codes: ["T1"], exit: 1),
        Case(name: "three values outside", records: claim(["id": #""x'y""#, "source_support": #""derived""#, "semantic_distance": "3"]), codes: ["T1"], exit: 1),
        Case(name: "numbers as Python writes them", records: claim(["semantic_distance": "[1, -0, 1.0, 1E5, 1e16, 0.1, -2.50e-9, 12345678901234567890]"]),
             codes: ["T1"], exit: 1),
        Case(name: "a locator that is no object", records: claim(["source_locator": #""x""#]), codes: ["T1"], exit: 1),
        Case(name: "paths that leave the directory", records: ["/etc/passwd", "../x", "sources/../../x", "a//../b"].enumerated().map {
            claim(["id": "\"01920000-0000-7000-8000-00000000001\($0.offset)\"",
                   "source_locator": #"{"type": "other", "ref": "x", "path": "\#($0.element)"}"#])
        }.joined(separator: "\n"), codes: ["T1"], exit: 1),
        Case(name: "bad locations", records: ["L0", "L4-L3", "3", "L3-", "L", "L3-4", "L3-L4-L5"].enumerated().map {
            claim(["id": "\"01920000-0000-7000-8000-00000000002\($0.offset)\"", "location": "\"\($0.element)\""])
        }.joined(separator: "\n"), codes: ["T1"], exit: 1),
        Case(name: "numbers too large for an integer", records: [("L100000000000000000000-L99999999999999999999", 0), ("L9223372036854775808-L9223372036854775807", 1)]
            .map { claim(["id": "\"01920000-0000-7000-8000-00000000003\($0.1)\"", "location": "\"\($0.0)\""]) }.joined(separator: "\n"),
             codes: ["T1"], exit: 1),
        Case(name: "numbers between 2 to the 53 and 1e16", records: claim(["semantic_distance": "[9.5e15, 9007199254740992.0, 9007199254740994.0, -9999999999999998.0, 1e16, 123456789012345680.0]"]),
             codes: ["T1"], exit: 1),
        Case(name: "a path with a character that ends a C string", records: claim(["source_locator": #"{"type": "email", "ref": "x", "path": "sources/meeting.srt\u0000.none"}"#]),
             codes: ["T4"], exit: 1),
        Case(name: "a combining mark after a slash", records: ["sources/../\\u0301f.srt", "/\\u0301f.srt"].enumerated().map {
            claim(["id": "\"01920000-0000-7000-8000-00000000004\($0.offset)\"", "source_locator": #"{"type": "other", "ref": "x", "path": "\#($0.element)"}"#])
        }.joined(separator: "\n"), codes: ["T1"], exit: 1),
        Case(name: "a source whose name begins with a combining mark", records: claim(["source_locator": #"{"type": "other", "ref": "x", "path": "\u0301f.SRT"}"#])),
        Case(name: "a source in a directory whose name only begins alike", records: claim(["source_locator": #"{"type": "other", "ref": "x", "path": "beside.srt"}"#]),
             codes: ["T4"], exit: 1),
        Case(name: "an id used twice", records: claim() + "\n" + claim(), codes: ["T1"], exit: 1),
        Case(name: "a statement that is not there", records: claim(["text": #""與會者反對擴大收案。""#]), codes: ["T2"], exit: 1),
        Case(name: "a statement elsewhere", records: claim(["location": #""L5""#]), codes: ["T3"]),
        Case(name: "a location past the end", records: claim(["location": #""L90-L99999999999999999999""#]), codes: ["T3"]),
        Case(name: "width and white space", records: claim(["text": #""與會者同意先以既有資料評估 可行性,再決定\u3000是否擴大收案。""#])),
        Case(name: "a quote that was not said", records: claim(["evidence": #""我們決定擴大收案""#]), codes: ["T4"], exit: 1),
        Case(name: "a number that was said", records: claim(["evidence": #""要不要擴大1996""#])),
        Case(name: "a quote too short", records: claim(["evidence": #""先 用 手""#]), codes: ["T4"], exit: 1),
        Case(name: "a quote of exactly 4 characters", records: claim(["evidence": #""我 們先用""#])),
        Case(name: "a source that is not there", records: claim(["source_locator": #"{"type": "email", "ref": "x", "path": "sources/none.txt"}"#]),
             codes: ["T4"], exit: 1),
        Case(name: "a source that is a directory", records: claim(["source_locator": #"{"type": "email", "ref": "x", "path": "./sources"}"#]),
             codes: ["T4"], exit: 1),
        Case(name: "a source outside, by a link", records: claim(["source_locator": #"{"type": "email", "ref": "x", "path": "sources/link.srt"}"#]),
             codes: ["T4"], exit: 1),
        Case(name: "a source that is a loop of links", records: claim(["source_locator": #"{"type": "email", "ref": "x", "path": "sources/loop.srt"}"#]),
             codes: ["T4"], exit: 1),
        // The file begins with the evidence, so that only its size makes it T4.
        Case(name: "a source over 50 MB", records: claim(["source_locator": #"{"type": "email", "ref": "x", "path": "sources/large.txt"}"#]),
             codes: ["T4"], exit: 1),
        Case(name: "a source that is not UTF-8", records: claim(["source_locator": #"{"type": "email", "ref": "x", "path": "sources/bytes.txt"}"#]),
             codes: ["T4"], exit: 1),
        Case(name: "a path and no evidence", records: claim(["source_support": #""doc""#, "evidence": nil]), codes: ["T4"], exit: 1),
        Case(name: "attested and no evidence", records: claim(["evidence": #""\u3000""#]), codes: ["T5", "T4"], exit: 1),
        Case(name: "attested and no source", records: claim(["source_locator": "null"]), codes: ["T5"], exit: 1),
        Case(name: "attested and no local path", records: claim(["source_locator": #"{"type": "statute", "ref": "§3"}"#]), codes: ["T5"]),
        Case(name: "types counted apart", records: claim() + "\n"
            + claim(["id": "\"\(two)\"", "source_support": #""inferred""#, "evidence": nil, "source_locator": nil]) + "\n"
            + claim(["id": "\"\(three)\"", "source_support": #""doc""#, "source_locator": #"{"type": "email", "ref": "x"}"#])),
        Case(name: "a relation", records: [claim(), claim(["id": "\"\(two)\""]),
                                           record("relation", #""pair": ["\#(one)", "\#(two)"], "# + relation)].joined(separator: "\n")),
        Case(name: "relations that do not hold", records: [claim(),
            record("relation", #""pair": ["\#(one)", "\#(two)"], "# + relation),
            record("relation", #""pair": ["\#(one)", "\#(one)"], "# + relation, id: "01920000-0000-7000-8000-000000000004"),
            record("relation", #""pair": ["\#(one)", ["x"]], "source_relation": "cause", "rendered_relation": "none""#,
                   id: "01920000-0000-7000-8000-000000000005"),
            record("logic", #""target": "\#(two)", "drift_type": "tautology""#, id: "01920000-0000-7000-8000-000000000006"),
            record("logic", #""target": 7, "drift_type": "typo""#, id: "01920000-0000-7000-8000-000000000007"),
        ].joined(separator: "\n"), codes: ["T1", "T6"], exit: 1),
        Case(name: "a relation that names a claim with a T1 finding", records: [claim(), claim(["id": "\"\(two)\"", "semantic_distance": #""close""#]),
            record("relation", #""pair": ["\#(one)", "\#(two)"], "# + relation)].joined(separator: "\n"), codes: ["T1", "T6"], exit: 1),
        Case(name: "a failure phrase", records: claim(), document: minutes + "出處未能查得，也未能確認。\n", codes: ["T7"]),
        Case(name: "a failure phrase after a percent sign in Markdown", records: claim(), document: minutes + "50% 未能查得\n", codes: ["T7"]),
        Case(name: "a failure phrase in a TeX comment", records: claim(), document: minutes + "x % 未能查得\n", documentName: "minutes.TEX"),
        Case(name: "a failure phrase after an escaped percent sign", records: claim(), document: minutes + "50\\% 未能查得\n",
             documentName: "minutes.tex", codes: ["T7"]),
        Case(name: "a byte-order mark and Windows line ends", records: "\u{FEFF}" + claim() + "\r\n",
             document: "\u{FEFF}" + minutes.replacingOccurrences(of: "\n", with: "\r\n")),
        Case(name: "a form feed ends a line", records: claim(["location": #""L4-L5""#]), document: "\u{0C}" + minutes),
        Case(name: "a letter before a combining mark", records: claim(["text": #""abcq""#, "location": #""L1""#]), document: "abcq\u{0323}\n"),
    ]

    /// The records' directory of one case, and beside it `records-2`, whose path begins alike and which
    /// is not inside it. Both are in one temporary directory, which goes when the case ends.
    struct Project {
        let box: Manuscript
        var root: URL { box.root.appendingPathComponent("records") }
    }

    func project(_ test: Case) throws -> Project {
        let project = Project(box: try Manuscript([
            "records/\(test.documentName)": test.document, "records/tschema.jsonl": test.records + "\n",
            "records/sources/meeting.srt": Self.subtitles, "records/\u{301}f.SRT": Self.subtitles, "records-2/s.srt": Self.subtitles]))
        let sources = project.root.appendingPathComponent("sources")
        try Data([0x61, 0xFF, 0x62]).write(to: sources.appendingPathComponent("bytes.txt"))
        for (name, target) in [("sources/link.srt", "/etc/hosts"), ("sources/loop.srt", "again.srt"), ("sources/again.srt", "loop.srt"),
                               ("beside.srt", project.box.root.path + "/records-2/s.srt")] {
            try FileManager.default.createSymbolicLink(atPath: project.root.path + "/" + name, withDestinationPath: target)
        }
        if test.records.contains("sources/large.txt") {
            let large = sources.appendingPathComponent("large.txt")
            try "我們先用手上的資料看看可不可行".write(to: large, atomically: true, encoding: .utf8)
            #expect(truncate(large.path, 50 * 1024 * 1024 + 1) == 0)
        }
        return project
    }

    func swift(_ test: Case, in box: Project) -> CommandResult {
        TschemaCheckCLI.run(["--records", "./tschema.jsonl", "--document", test.documentName], workingDirectory: box.root)
    }

    @Test(arguments: cases)
    func `Each case gets its findings`(test: Case) throws {
        let result = swift(test, in: try project(test))
        #expect(result.exitCode == test.exit)
        #expect(Set(result.stdout.filter { $0.hasPrefix("[T") }.map { String($0.dropFirst().prefix(2)) }) == test.codes)
    }

    // spec-example: tschema-check / the two validators print the same
    /// The lines themselves, from both validators; `Each case prints the same in both` runs every case.
    @Test func `The messages for values outside the vocabularies`() throws {
        let test = try #require(Self.cases.first { $0.name == "three values outside" })
        let box = try project(test)
        let result = swift(test, in: box)
        var printed = [(result.stdout, result.exitCode)]
        if ParityTests.interpreter != nil {
            let python = try python(test, in: box)
            printed.append((python.output.components(separatedBy: "\n"), python.exitCode))
        }
        for (lines, exitCode) in printed {
            #expect(lines.filter { $0.hasPrefix("[") } == [
                "[T1] L1: id \"x'y\" is not a UUID v7",
                "[T1] L1: source_support 'derived' not in attested/doc/inferred/unsupported",
                "[T1] L1: semantic_distance 3 not in verbatim/near/far",
            ])
            #expect(exitCode == 1)
        }
    }

    // spec-example: tschema-check / a document read from a pipe
    @Test func `A pipe and an empty device are files too`() throws {
        let box = try project(Self.cases[2])
        try Self.claim().write(to: box.root.appendingPathComponent("tschema.jsonl"), atomically: true, encoding: .utf8)
        let pipe = box.root.appendingPathComponent("pipe.md")
        #expect(mkfifo(pipe.path, 0o600) == 0)
        let writer = Thread { try? FileHandle(forWritingTo: pipe).write(contentsOf: Data(Self.minutes.utf8)) }
        writer.start()
        let piped = TschemaCheckCLI.run(["--records", "tschema.jsonl", "--document", "pipe.md"], workingDirectory: box.root)
        #expect(piped.exitCode == 0 && piped.stdout.last == "✓ NO ERRORS — 1 of 1 claim(s) checked against their source", "\(piped)")
        #expect(TschemaCheckCLI.run(["--records", "/dev/null", "--document", "minutes.md/."], workingDirectory: box.root).stdout.first
                == "Records:  /dev/null (0 line(s))")
    }

    func python(_ test: Case, in box: Project) throws -> (output: String, exitCode: Int32) {
        try python(["--records", "./tschema.jsonl", "--document", test.documentName], in: box)
    }

    func python(_ arguments: [String], in box: Project) throws -> (output: String, exitCode: Int32) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: try #require(ParityTests.interpreter))
        process.arguments = [repositoryRoot.appendingPathComponent("plugins/tschema-check/scripts/validate-tschema.py").path] + arguments
        process.currentDirectoryURL = box.root
        process.environment = ProcessInfo.processInfo.environment.merging(["PYTHONIOENCODING": "utf-8"]) { $1 }
        let output = Pipe()
        process.standardOutput = output
        try process.run()
        let printed = String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        process.waitUntilExit()
        return (printed, process.terminationStatus)
    }

    @Test(.enabled(if: ParityTests.interpreter != nil), arguments: cases)
    func `Each case prints the same in both`(test: Case) throws {
        let box = try project(test)
        let (printed, exitCode) = try python(test, in: box)
        let result = swift(test, in: box)
        #expect(Data((result.stdout.joined(separator: "\n") + "\n").utf8) == Data(printed.utf8), "Python printed:\n\(printed)")
        #expect(result.exitCode == exitCode)
    }

    // spec-example: tschema-check / where the two validators differ
    @Test func `A line that is not JSON is named without the parser's own words`() throws {
        let test = Case(name: "", records: "{oops\n{\"kind\": NaN}")
        let result = swift(test, in: try project(test))
        #expect(result.exitCode == 1)
        #expect(result.stdout.filter { $0.hasPrefix("[") } == ["[T1] L1: malformed JSON", "[T1] L2: malformed JSON"])
    }

    // spec-example: tschema-check / a file that cannot be read
    @Test func `A file that cannot be read exits with 2`() throws {
        let box = try Manuscript(["tschema.jsonl": "", "minutes.md": ""])
        try Data([0xFF]).write(to: box.root.appendingPathComponent("bytes.md"))
        for (arguments, name) in [(["--records", "none.jsonl", "--document", "minutes.md"], "none.jsonl"),
                                  (["--records", "tschema.jsonl", "--document", "bytes.md"], "bytes.md")] {
            let result = TschemaCheckCLI.run(arguments, workingDirectory: box.root)
            #expect(result == CommandResult(stderr: ["✗ cannot read input: \(name)"], exitCode: 2))
        }
    }

    // spec-example: citation-order / the arguments of tschema-check
    @Test func `The arguments of the command`() {
        let here = FileManager.default.temporaryDirectory
        #expect(TschemaCheckCLI.run(["--version"], workingDirectory: here) == CommandResult(stdout: [PropositionsVersion.current], exitCode: 0))
        let help = TschemaCheckCLI.run(["--help"], workingDirectory: here)
        #expect(TschemaCheckCLI.run(["-h"], workingDirectory: here) == help)
        #expect(help.exitCode == 0 && help.stderr.isEmpty && help.stdout.joined().contains("--records"))
        for arguments in [[], ["notes.md"], ["--records", "tschema.jsonl"], ["--bogus"], ["--version", "--bogus"], ["--help", "--bogus"], ["-h", "--version"],
                          ["--records", "a", "--document", "b", "--version"], ["--generate-completion-script", "zsh"], ["--experimental-dump-help"]] {
            let result = TschemaCheckCLI.run(arguments, workingDirectory: here)
            #expect(result.exitCode == 2 && result.stdout.isEmpty && !result.stderr.isEmpty, "\(arguments)")
        }
    }

    // spec-example: tschema-check / arguments the two validators read differently
    @Test func `Arguments that only one of the two takes`() throws {
        let box = try project(Self.cases[2])
        for name in ["-5", "-a b"] {
            try Self.minutes.write(to: box.root.appendingPathComponent(name), atomically: true, encoding: .utf8)
        }
        for (arguments, swiftCode, pythonCode) in [(["--document", "-5"], 2, 0), (["--document", "-a b"], 2, 0), (["--document=-5"], 0, 0),
                                                   (["--document", "minutes.md", "--"], 0, 2)] as [([String], Int32, Int32)] {
            let arguments = ["--records", "tschema.jsonl"] + arguments
            #expect(TschemaCheckCLI.run(arguments, workingDirectory: box.root).exitCode == swiftCode, "\(arguments)")
            if ParityTests.interpreter != nil {
                #expect(try python(arguments, in: box).exitCode == pythonCode, "\(arguments)")
            }
        }
    }

    @Test func `The format document lists every vocabulary value`() throws {
        let text = try String(contentsOf: repositoryRoot.appendingPathComponent("plugins/tschema-check/docs/SCHEMA.md"), encoding: .utf8)
        for value in TschemaCheck.sourceSupport + TschemaCheck.semanticDistance + TschemaCheck.driftTypes
            + TschemaCheck.locatorTypes + TschemaCheck.relations {
            #expect(text.contains("`\(value)`"), "\(value)")
        }
    }
}
