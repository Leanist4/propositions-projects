import Foundation
import Testing
@testable import PropositionsKit

/// `propositions locations`, the port of refresh-prop-locations.py: what the two print and write is
/// compared on the fixtures and on generated manuscripts, and each difference is held by a test.
struct LocationsTests {
    // MARK: - Runs of the two

    /// One run: a directory with the files, and the arguments after `--jsonl l.jsonl`.
    private struct Case {
        var files: [String: Data]
        var arguments = ["--tex", "main.tex"]

        init(_ files: [String: Data]) { self.files = files }

        init(_ manuscript: String, _ rows: [String]) {
            files = ["main.tex": Data(manuscript.utf8), "l.jsonl": Data(rows.map { $0 + "\n" }.joined().utf8)]
        }
    }

    private struct Outcome: Equatable {
        let stderr: String
        let exit: Int
        let ledger: String
    }

    private static func directory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("locations-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private static func write(_ item: Case, to directory: URL) throws {
        for (name, data) in item.files {
            let url = directory.appendingPathComponent(name)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url)
        }
    }

    private static func swift(_ item: Case) throws -> Outcome {
        let directory = try directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        try write(item, to: directory)
        let result = PropositionsCLI.run(["locations", "--jsonl", "l.jsonl"] + item.arguments, workingDirectory: directory)
        #expect(result.stdout.isEmpty)
        let ledger = String(decoding: try Data(contentsOf: directory.appendingPathComponent("l.jsonl")), as: UTF8.self)
        return Outcome(stderr: result.stderr.map { $0 + "\n" }.joined(), exit: Int(result.exitCode), ledger: ledger)
    }

    /// What the script does with each case, all in one process of Python. The validator, which it loads
    /// again for each ledger, is loaded once.
    private static func python(_ cases: [Case]) throws -> [Outcome] {
        let root = try directory()
        defer { try? FileManager.default.removeItem(at: root) }
        for (index, item) in cases.enumerated() { try write(item, to: root.appendingPathComponent("\(index)")) }
        let answer = try ParityTests().python("""
            import contextlib, importlib.util, io, os, pathlib
            spec = importlib.util.spec_from_file_location('r', 'plugins/propositions/scripts/refresh-prop-locations.py')
            r = importlib.util.module_from_spec(spec); spec.loader.exec_module(r)
            validator = r.load_validator()
            r.load_validator = lambda: validator
            out = []
            for directory, arguments in json.load(sys.stdin):
                os.chdir(directory)
                sys.argv = ['r', '--jsonl', 'l.jsonl'] + arguments
                printed, errors = io.StringIO(newline=''), io.StringIO(newline='')
                with contextlib.redirect_stdout(printed), contextlib.redirect_stderr(errors):
                    try:
                        code = r.main()
                    except SystemExit as stop:
                        code = stop.code
                    except Exception:
                        code = 1000
                assert printed.getvalue() == ''
                out.append([errors.getvalue(), code, pathlib.Path('l.jsonl').read_bytes().decode()])
            print(json.dumps(out))
            """, input: cases.enumerated().map { [root.appendingPathComponent("\($0.offset)").path, $0.element.arguments] as [Any] })
        return try #require(answer as? [[Any]]).map { row in
            Outcome(stderr: try #require(row[0] as? String), exit: try #require(row[1] as? Int), ledger: try #require(row[2] as? String))
        }
    }

    private static func row(_ id: String, _ text: String, _ location: String?, more: String = "") -> String {
        "{\"id\": \(Revise.quoted(id)), \"text\": \(Revise.quoted(text))"
            + (location.map { ", \"location\": \(Revise.quoted($0))" } ?? "") + more + "}"
    }

    /// The location that the command writes for a text.
    private static func location(_ manuscript: [String], _ text: [String], _ stored: String) throws -> String? {
        let outcome = try swift(Case(manuscript.joined(separator: "\n") + "\n", [row("p1", text.joined(separator: "\n"), stored)]))
        return try JSONValue.parse(outcome.ledger)["location"]?.string
    }

    // MARK: - Parity

    // spec-example: location-refresh / the command and the script on the fixtures
    @Test(.enabled(if: ParityTests.interpreter != nil))
    func `The fixtures are refreshed alike in both languages`() throws {
        let fixtures = repositoryRoot.appendingPathComponent("tests/fixtures")
        var cases: [Case] = []
        for name in ["structure/main", "structure-v1/main", "_smoke_tests/missing_cite", "_smoke_tests/duplicate_id", "_smoke_tests/rollback_60",
                     "_smoke_tests/rollback_60_real", "_smoke_tests/conditional_60_path_c"] {
            let tex = try Data(contentsOf: fixtures.appendingPathComponent(name + ".tex"))
            let ledger = try Data(contentsOf: fixtures.appendingPathComponent(name + ".jsonl"))
            cases.append(Case(["main.tex": tex, "l.jsonl": ledger]))
            // The same after lines were added before the text, which is what the command is for.
            cases.append(Case(["main.tex": Data("% one\n\n% two\n".utf8) + tex, "l.jsonl": ledger]))
        }
        var dry = cases[1]
        dry.arguments.append("--dry-run")
        cases.append(dry)
        let expected = try Self.python(cases)
        for (index, item) in cases.enumerated() { #expect(try Self.swift(item) == expected[index], "case \(index)") }
        #expect(expected[1].stderr.contains(" → main.tex:L") && expected[1].ledger != String(decoding: cases[1].files["l.jsonl"]!, as: UTF8.self))
        #expect(expected.last?.ledger == String(decoding: cases[1].files["l.jsonl"]!, as: UTF8.self))
    }

    // spec-example: location-refresh / the command and the script on generated manuscripts
    @Test(.enabled(if: ParityTests.interpreter != nil))
    func `Generated manuscripts are refreshed alike in both languages`() throws {
        var dice = Dice(state: 158)
        let cases = (0..<160).map { _ in Self.generated(&dice) }
        let expected = try Self.python(cases)
        var updated = 0, refused = 0
        for (index, item) in cases.enumerated() {
            let outcome = try Self.swift(item)
            guard outcome == expected[index] else {
                let files = item.files.mapValues { String(decoding: $0, as: UTF8.self) }
                Issue.record("case \(index): \(files)\nPython: \(expected[index])\nSwift: \(outcome)")
                return
            }
            updated += outcome.stderr.components(separatedBy: "✓ ").count - 1
            refused += outcome.stderr.components(separatedBy: "⚠ ").count - 1
        }
        // The cases reach both ends: texts that are found, and texts that are not.
        #expect(updated > 600 && refused > 200, "\(updated) updated, \(refused) refused")
    }

    // spec-example: location-refresh / the command and the script on files that cannot be used
    @Test(.enabled(if: ParityTests.interpreter != nil))
    func `Files that are missing and unusual rows are answered alike in both languages`() throws {
        let row = Self.row("a", "x=1.", "L3")
        var cases = [["--tex", "./x//none.tex"], ["--tex", "parts/../main.tex"], ["--tex", ".//main.tex", "--dry-run"]].map { arguments in
            var item = Case("x=1.\n", [row])
            item.files["parts/a.tex"] = Data()
            item.arguments = arguments
            return item
        }
        for line in ["\\input{gone}", "\\input{/etc/x}", "\\input{main}", "\\input{c1}", "\\subfile{x} \\import{d}{y}", "\\include{ }", "\\input{parts/a}"] {
            var item = Case(line + "\nx=1.\n", [row, Self.row("b", "y=2.", "parts/a.tex:L1"), Self.row("c", "y=2.", "a.tex:L1"), Self.row("d", "y=2.", "./parts/a.tex:L1")])
            item.files["parts/a.tex"] = Data("z\n\\subimport{a}{b}\ny=2.".utf8)
            for index in 1...5 { item.files["c\(index).tex"] = Data("\\input{c\(index + 1)}\n".utf8) }
            item.files["c6.tex"] = Data()
            cases.append(item)
        }
        for rows in [["{\"text\":\"x=1.\",\"location\":\"main.tex:L1\"}"], ["{\"id\":\"a\",\"id\":\"b\",\"text\":\"\",\"text\":\"x=1.\",\"v\":-0,\"w\":1e400,\"u\":[1.50,1E5,{\"\":0.00001}]}"],
                     ["{\"id\":\"\\n\\u0001\",\"text\":\"x=1.\",\"location\":\"L\\u0001\"}"], ["", "  ", row, "\t"], [row + "\r" + row + "\r\n" + row], [],
                     ["{\"id\":\"a\"}", "{\"id\":\"b\",\"location\":null,\"text\":\"x=1.\"}", "{\"id\":\"c\",\"location\":[],\"text\":\"x\"}", "{\"id\":\"d\",\"location\":0,\"text\":\"x=1.\"}", "{\"id\":\"e\",\"location\":false,\"text\":\"%\"}"]] {
            cases.append(Case("x=1.\n", rows))
        }
        cases += [Case("\u{FEFF}x=1.\n", [row]), Case("", [row]), Case("x=1.% a", [row, Self.row("b", "x=1.% a", "L1")])]
        let expected = try Self.python(cases)
        for (index, item) in cases.enumerated() {
            #expect(expected[index].exit < 1000, "the script stops at case \(index)")
            // A nesting too deep is told with the full path of the file, which is another one in each run.
            func named(_ outcome: Outcome) -> String { outcome.stderr.replacing(#/ /\S*//#, with: " ") }
            let outcome = try Self.swift(item)
            #expect(named(outcome) == named(expected[index]) && outcome.exit == expected[index].exit && outcome.ledger == expected[index].ledger, "case \(index)")
        }
        #expect(expected.contains { $0.stderr.contains("exceeds max depth 3") })
    }

    // MARK: - What differs from the script

    // spec-example: location-refresh / where the script stops with a Python error
    @Test(arguments: [
        ("// a comment", "line 1 of the ledger is not JSON"), ("[1]", "line 1 of the ledger is not a JSON object"),
        ("{\"id\":\"a\",\"text\":\"x=1.\",\"v\":NaN}", "line 1 of the ledger is not JSON"),
        ("{\"id\":\"a\",\"text\":\"x=1.\",\"v\":\"\\ud800\"}", "line 1 of the ledger is not JSON"),
        ("{\"id\":1,\"text\":\"x=1.\"}", "the proposition on line 1 of the ledger has no id that is a string"),
        ("{\"id\":\"a\",\"text\":null}", "the text on line 1 of the ledger is not a string"),
        ("{\"id\":\"a\",\"text\":null,\"location\":\"gone.tex:L1\"}", "the text on line 1 of the ledger is not a string"),
        ("{\"id\":[\"a\"],\"text\":\"x=1.\"}", "the proposition on line 1 of the ledger has no id that is a string"),
        ("{\"id\":\"a\",\"text\":\"x=1.\",\"v\":1e-1234567890123456}", "line 1 of the ledger is not JSON"),
        ("{\"id\":\"a\",\"text\":\"x=1.\",\"location\":5}", "the location on line 1 of the ledger is not a string"),
        ("\u{FEFF}{\"id\":\"a\",\"text\":\"x=1.\"}", "the ledger begins with a byte-order mark, or is not UTF-8"),
    ])
    func `A ledger that cannot be used stops the command and is not written`(line: String, message: String) throws {
        let outcome = try Self.swift(Case("x=1.\n", [line]))
        #expect(outcome == Outcome(stderr: "error: \(message)\n", exit: 2, ledger: line + "\n"))
    }

    // spec-example: location-refresh / where the script stops with a Python error
    @Test func `A file that is not UTF-8 or no file stops the command`() throws {
        var item = Case("", [])
        item.files["l.jsonl"] = Data("{\"id\":\"a\",\"text\":\"x\u{0}\"}".utf8.map { $0 == 0 ? 0xFF : $0 })
        #expect(try Self.swift(item).stderr == "error: the ledger begins with a byte-order mark, or is not UTF-8\n")
        item = Case("x=1.\n", [Self.row("a", "x=1.", nil)])
        item.files["main.tex"] = Data([0x78, 0xFF])
        let outcome = try Self.swift(item)
        #expect(outcome.exit == 2 && outcome.stderr.hasPrefix("✗ input-tree resolution failed: cannot read "))
        let directory = try Self.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let result = PropositionsCLI.run(["locations", "--jsonl", "."], workingDirectory: directory)
        #expect(result == CommandResult(stderr: ["error: tex not found: manuscript/main.tex"], exitCode: 2))
        #expect(PropositionsCLI.run(["locations", "--jsonl", ".", "--tex", "."], workingDirectory: directory).exitCode == 2)
        #expect(PropositionsCLI.run(["locations"], workingDirectory: directory).exitCode == 2)
    }

    // spec-example: location-refresh / a ledger that is a link
    @Test func `A ledger named through a link is not written`() throws {
        let directory = try Self.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        try Self.write(Case("\nx=1.\n", [Self.row("a", "x=1.", "L1")]), to: directory)
        let link = directory.appendingPathComponent("link.jsonl")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: directory.appendingPathComponent("l.jsonl"))
        func run(_ more: [String]) -> CommandResult {
            PropositionsCLI.run(["locations", "--jsonl", "link.jsonl", "--tex", "main.tex"] + more, workingDirectory: directory)
        }
        #expect(run(["--dry-run"]).exitCode == 0)
        #expect(run([]).stderr.last == "error: the ledger is named through a link; nothing was written. Name the file itself")
        #expect(run([]).exitCode == 2)
        #expect(try String(contentsOf: link, encoding: .utf8).contains("\"L1\""))
    }

    // spec-example: location-refresh / a ledger that is write-protected
    @Test(.disabled(if: geteuid() == 0, "the superuser writes a file whatever its permissions"))
    func `A write-protected ledger is not written`() throws {
        let directory = try Self.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        try Self.write(Case("\nx=1.\n", [Self.row("a", "x=1.", "L1")]), to: directory)
        let ledger = directory.appendingPathComponent("l.jsonl"), before = try Data(contentsOf: ledger)
        #expect(chmod(ledger.path, 0o444) == 0)
        func run(_ more: [String]) -> CommandResult {
            PropositionsCLI.run(["locations", "--jsonl", "l.jsonl", "--tex", "main.tex"] + more, workingDirectory: directory)
        }
        #expect(run(["--dry-run"]).exitCode == 0)
        let result = run([])
        #expect(result.stderr.last == "error: the ledger is write-protected; nothing was written" && result.exitCode == 2)
        #expect(try Data(contentsOf: ledger) == before)
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path).sorted() == ["l.jsonl", "main.tex"])
        // A location that is right leaves nothing to write.
        #expect(chmod(ledger.path, 0o644) == 0)
        #expect(run([]).exitCode == 0)
        #expect(chmod(ledger.path, 0o444) == 0)
        #expect(run([]).exitCode == 0)
    }

    // MARK: - One list of literal commands

    /// A use of each literal command, in which `$$` and `\input{gone}` or `\cite{K}` are text.
    private static let uses: [String: [(before: String, quoted: Int)]] = [
        "verb": [("\\verb|%@|", 1), ("\\verb*!%@!", 1)],
        "Verb": [("\\Verb|%@|", 1), ("\\Verb*!%@!", 1), ("\\Verb[fontsize=\\small]{%@}", 1)],
        "lstinline": [("\\lstinline|%@|", 1), ("\\lstinline{%@}", 1), ("\\lstinline[language=C]!%@!", 1)],
        "mintinline": [("\\mintinline{latex}|%@|", 1), ("\\mintinline[breaklines]{latex}{%@}", 1)],
        "url": [("\\url{%@}", 1)], "path": [("\\path{%@}", 1)], "nolinkurl": [("\\nolinkurl{%@}", 1)],
        "href": [("\\href{%@}{t}", 1), ("\\href[page=2]{%@}{t}", 1)],
        "string": [("\\string%@", 0)],
        "let": [("\\let\\open=%@", 0), ("\\let\\open%@", 0), ("\\let %@ \\relax", 0)],
    ]

    // spec-example: location-refresh / the list of literal commands and environments
    @Test func `There is one list of literal commands and environments`() {
        #expect(LatexLiteral.commands == [
            "verb": .quote, "Verb": .quote, "lstinline": .quote, "mintinline": .quote, "url": .address, "path": .address,
            "nolinkurl": .address, "href": .address, "string": .tokens(1), "let": .tokens(2),
        ])
        #expect(LatexLiteral.environments == [
            "verbatim": true, "Verbatim": true, "BVerbatim": true, "lstlisting": true, "minted": true, "comment": false, "filecontents": false,
        ])
        #expect(Set(Self.uses.keys) == Set(LatexLiteral.commands.keys), "a command in the list has no use here")
        #expect(Set(LatexLine.verbatimEnvironments) == Set(LatexLiteral.environments.keys))
        #expect(LatexText.literalEnvironments == LatexLiteral.environments)
    }

    // spec-example: location-refresh / each reader takes the text of a literal command for text
    @Test func `Every reader takes the text of each literal command for text`() throws {
        for (name, uses) in Self.uses {
            for (use, quoted) in uses {
                func with(_ text: String) -> String { use.replacingOccurrences(of: "%@", with: text) }
                // The input tree: the file is not there, and is not looked for.
                let tree = with(quoted == 1 ? "50% \\input{gone}" : "\\input") + " \\input{a}\n"
                let manuscript = try Manuscript(["main.tex": tree, "a.tex": "a\n"])
                #expect(try manuscript.order().files == ["main.tex", "a.tex"], "\(name): \(tree)")
                // The audits: a command there is none, and what follows is read.
                let code = String(LatexText.tokenize(Array(with(quoted == 1 ? "50% \\cite{K}" : "\\verb") + "|\\cite{Real}|")).code.chars)
                #expect(code.contains("\\cite{Real}") && !code.contains("{K}"), "\(name): \(code)")
                // The locations: a delimiter there opens nothing.
                let lines = [with(quoted == 1 ? "$$" : "\\["), "Let", "$$", "x=1.", "$$"]
                #expect(try Self.location(lines, Array(lines[1...]), "main.tex:L2-L5") == "main.tex:L2-L5", "\(name): \(lines[0])")
                let scan = LocationScan(lines.map { Array($0.unicodeScalars) })
                #expect(scan.displays.count == 2, "\(name): \(lines[0])")
            }
        }
        for name in LatexLiteral.environments.keys.flatMap({ [$0, $0 + "*"] }) {
            let block = ["\\begin{\(name)}", "% $$ \\input{gone} \\cite{K}", "\\end{\(name)}"]
            let manuscript = try Manuscript(["main.tex": (block + ["\\input{a}"]).joined(separator: "\n"), "a.tex": "a\n"])
            #expect(try manuscript.order().files == ["main.tex", "a.tex"], "\(name)")
            let code = String(LatexText.tokenize(Array((block + ["\\cite{Real}"]).joined(separator: "\n"))).code.chars)
            #expect(code.contains("\\cite{Real}") && !code.contains("{K}"), "\(name)")
            #expect(LocationScan((block + ["$$x$$"]).map { Array($0.unicodeScalars) }).displays.count == 2, "\(name)")
        }
    }

    // spec-example: location-refresh / the list has what the script knows
    @Test(.enabled(if: ParityTests.interpreter != nil))
    func `The list holds every literal command and environment the script knows`() throws {
        let answer = try ParityTests().python("""
            import importlib.util, re
            spec = importlib.util.spec_from_file_location('r', 'plugins/propositions/scripts/refresh-prop-locations.py')
            r = importlib.util.module_from_spec(spec); spec.loader.exec_module(r)
            from _lib import latex_env_parser as tree
            found = [n for n in json.load(sys.stdin) if r._scan_tex(['\\\\' + n + ('{c}' if n == 'mintinline' else '') + '|$$|']).display_roles == {}]
            masked = re.search(r'\\((.*?)\\)', tree._LITERAL_RE.pattern)[1].split('|')
            print(json.dumps([sorted(r._VERBATIM_ENVS), sorted(tree._VERBATIM_ENVS), sorted(r._LITERAL), sorted(found), sorted(masked)]))
            """, input: LatexLiteral.commands.filter { $0.key != "href" && [.quote, .address].contains($0.value) }.map(\.key))
        let lists = try #require(answer as? [[String]])
        let environments = LatexLiteral.environments.keys.sorted()
        #expect(lists[0] == environments && lists[1] == environments)
        #expect(lists[2] == ["nolinkurl", "path", "url"])
        // `\href` quotes braces only, `\string` and `\let` take tokens; the generated manuscripts hold those.
        #expect(lists[3] == ["lstinline", "nolinkurl", "path", "url", "verb"], "what the script knows changed: \(lists[3])")
        #expect(Set(lists[4]).union(["let"]) == Set(LatexLiteral.commands.keys))
    }

    // spec-example: location-refresh / two literal commands that the script does not know
    @Test(.enabled(if: ParityTests.interpreter != nil))
    func `A delimiter quoted by Verb or mintinline is text here and code in the script`() throws {
        for quoted in ["\\Verb|$$|", "\\Verb[fontsize=\\small]{$$}", "\\mintinline{latex}|$$|", "\\mintinline[breaklines]{latex}{$$}"] {
            let item = Case("See \(quoted).\nLet\n$$\nx=1.\n$$\n", [Self.row("p", "Let\n$$\nx=1.\n$$", "main.tex:L2-L5")])
            #expect(try Self.python([item])[0].ledger.contains("main.tex:L2-L4\""), "\(quoted)")
            #expect(try Self.swift(item).ledger.contains("main.tex:L2-L5\""), "\(quoted)")
        }
    }

    // spec-example: citation-order / the tokens of \let are not carried out
    @Test func `An input that let names is not followed, and one after it is`() throws {
        for line in ["\\let\\read=\\input{gone}", "\\let\\read\\input {gone}", "\\let\\input\\relax"] {
            let manuscript = try Manuscript(["main.tex": line + " \\input{a}\n", "a.tex": "a\n"])
            #expect(try manuscript.order().files == ["main.tex", "a.tex"], "\(line)")
        }
    }

    // spec-example: manuscript-audit / a command after \string or \let, and in \Verb
    @Test func `The audits read what string, let and Verb quote as text`() {
        func code(_ text: String) -> String { String(LatexText.tokenize(Array(text)).code.chars) }
        let gap = String(LatexText.opaque)
        #expect(code("\\string\\cite{K} \\string{ \\string$ \\string_x") == "\\string\(gap){K} \\string\(gap) \\string\(gap) \\string_x")
        #expect(code("\\let\\old\\url\n{\\cite{K}}") == "\\let\\old\\url\n{\\cite{K}}")
        #expect(code("\\let\\old=\\verb \\cite{K}") == "\\let\\old=\\verb \\cite{K}")
        #expect(code("\\Verb|\\cite{K}|\\cite{L}") == gap + "\\cite{L}")
        #expect(code("\\mintinline{latex}{\\cite{K}}\\cite{L}") == gap + "\\cite{L}")
        #expect(LatexText.tokenize(Array("\\Verb|a/run.py|")).displayed.map { String($0.chars) } == ["a/run.py"])
    }

    // MARK: - The parts

    // spec-example: location-refresh / a word that reads like the name of a kind of delimiter
    @Test func `The word display is no delimiter`() throws {
        #expect(try Self.location(["A formula to", "display", "x=1.", "\\]"], ["\\[", "x=1.", "\\]"], "L3") == "main.tex:L3")
        #expect(try Self.location(["The next", "environment", "x=1.", "\\end{theorem}"], ["\\begin{theorem}", "x=1.", "\\end{theorem}"], "L3") == "main.tex:L3")
    }

    @Test func `Many texts are found at once where each stands`() {
        var dice = Dice(state: 7)
        let letters = Array("aab\n中".utf8)
        for _ in 0..<300 {
            let text = (0..<dice.number(0...60)).map { _ in dice.one(of: letters) }
            let needles = Array(Set((0..<dice.number(1...30)).map { _ in (0..<dice.number(1...9)).map { _ in dice.one(of: letters) } }))
            var found = [Int](repeating: 0, count: needles.count)
            TextFinder(needles).occurrences(in: text) { found[$0] += 1 }
            let expected = needles.map { needle in
                needle.count > text.count ? 0 : (0...(text.count - needle.count)).count { text[$0..<($0 + needle.count)].elementsEqual(needle) }
            }
            #expect(found == expected, "\(needles) in \(text)")
        }
    }

    @Test func `The help says how the command differs from revise relocate`() {
        let help = PropositionsCLI.run(["locations", "--help"], workingDirectory: repositoryRoot).stdout.joined(separator: " ")
        #expect(help.contains("propositions revise relocate") && help.contains("--dry-run"))
    }

    // MARK: - Generated manuscripts

    /// Random numbers that are the same on every run, so that a case that fails can be found again.
    private struct Dice: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
        mutating func one<T>(of items: [T]) -> T { items[Int(next() % UInt64(items.count))] }
        mutating func number(_ range: ClosedRange<Int>) -> Int { range.lowerBound + Int(next() % UInt64(range.count)) }
        /// True this many times in a hundred.
        mutating func chance(_ percent: Int) -> Bool { number(0...99) < percent }
    }

    private static let words = ["x=1.", "y = 2,", "Let", "We have", "a", "b.", "display", "environment", "Case A: x", "σ", "α ≤ β", "é", "中文", "e\u{301}",
                                "n-th", "1.5", "(x)", "[0,1]", "\\alpha", "\\alpha x", "\u{A0}", "\t", "50\\%", "\\cite{K}"]
    private static let delimiters = ["\\[", "\\]", "$$", "$", "\\begin{equation}", "\\end{equation}", "\\begin{equation*}", "\\end{equation*}", "\\begin{align}", "\\end{align}",
                                     "\\begin{gather*}", "\\end{gather*}", "\\begin{theorem}", "\\end{theorem}", "\\begin{theorem}[Of Foo]", "\\begin{lemma}", "\\end{lemma}",
                                     "\\begin{itemize}", "\\item", "\\end{itemize}", "\\begin {equation}", "\\begin{cases}", "\\end{cases}", "\\begin{remark}", "\\(", "\\)"]
    private static let soft = ["\\qquad", "\\quad", "\\,", "\\;", "\\!", "\\:", "&", "\\\\", "\\noindent", "{", "}", "\\label{eq}", "\\label {e{a}}", "&=", "\\text{a b}",
                               "\\textbf{B.}", "\\emph{c}", "\\section*{S}", "\\paragraph{P.}", ".}", "\\\\[2pt]", "\\items", "\\quad2", "\\quadé", "\\begin{", "\\end{"]
    // `\Verb` and `\mintinline` are not here: they are the difference the specification names.
    private static let literals = ["\\verb|$$|", "\\verb!\\[!", "\\verb*|a$|", "\\verb{x}", "\\lstinline|$$|", "\\lstinline[language=C]{$$}", "\\url{http://x/a%20b}", "\\url{a$$b}",
                                   "\\url|x$y|", "\\path|x%y|", "\\nolinkurl{a%b}", "\\href{http://x/$$}{t}", "\\href[p=2]{x%y}{t}", "\\string$", "\\string\\[", "\\string",
                                   "\\let\\a=\\[", "\\let\\a=\\string", "\\let\\d$", "\\let", "\\verb", "\\url", "\\href", "\\lstinline[", "\\$", "\\\\%", "\\begin{verbatim}",
                                   "\\end{verbatim}", "\\begin{verbatim*}", "\\end{verbatim*}", "\\begin{comment}", "\\end{comment}", "\\begin{lstlisting}[language=C]",
                                   "\\end{lstlisting}", "\\begin", "\\begin%c", "{verbatim}", "{equation}", "|", "!", "\\"]
    private static let boxes = ["\\text{", "\\mbox{", "\\parbox{2cm}{", "\\parbox[t]{2cm}{", "\\parbox\\linewidth{", "\\makebox[2cm][l]{", "\\framebox[", "\\fbox{", "\\hbox", "\\parbox{", "]"]
    private static let comments = ["% note", "%", "% \\]", "% }", "\\% x", "%%"]

    private static func line(_ dice: inout Dice, literal: Int) -> String {
        let pools = [(words, 16), (delimiters, 8), (soft, 6), (literals, literal * 2), (boxes, literal), (comments, 2)].flatMap { Array(repeating: $0.0, count: $0.1) }
        let pieces = (0..<dice.one(of: [0, 1, 1, 1, 2, 2, 3, 4])).map { _ in dice.one(of: dice.one(of: pools)) }
        return dice.one(of: ["", "", "", " ", "\t"]) + pieces.joined(separator: dice.one(of: [" ", " ", "", "  "]))
    }

    private static func changed(_ text: String, _ dice: inout Dice) -> String {
        switch dice.number(0...99) {
        case ..<50: return text
        case ..<56: return text.replacingOccurrences(of: "\n", with: " ")
        case ..<62: return text.replacingOccurrences(of: "equation*", with: "equation").replacingOccurrences(of: "\\[", with: "$$").replacingOccurrences(of: "\\]", with: "$$")
        case ..<67: return "\\[\n" + text + "\n\\]"
        case ..<71: return "\\begin{theorem}\n" + text
        case ..<75: return text + "\n\\]"
        case ..<82: return dice.one(of: delimiters) + " " + text + dice.one(of: ["\n", "  "]) + dice.one(of: delimiters)
        case ..<86: return text.replacingOccurrences(of: " ", with: "  ")
        case ..<89: return " " + text + "\n\n"
        case ..<92: return text.components(separatedBy: "\n").filter { !$0.contains("label") && !$0.contains("%") }.joined(separator: "\n")
        case ..<97: return text.unicodeScalars.dropFirst().map { $0 }.asText
        default: return dice.one(of: ["", " ", "%", "$$", "\\[ \\]", "nowhere", "\\", "a"])
        }
    }

    private static func generated(_ dice: inout Dice) -> Case {
        let literal = dice.one(of: [0, 1, 3])
        var main = (0..<dice.one(of: [1, 4, 8, 15, 30, 60])).map { _ in line(&dice, literal: literal) }
        if dice.chance(50) {  // a second copy, near the distance of a window
            let start = dice.number(0...(main.count - 1)), end = min(main.count, start + dice.number(1...6))
            let copy = main[start..<end]
            main += (0..<dice.one(of: [0, 1, 20, 35, 38, 39, 40, 41, 45])).map { _ in dice.one(of: words) } + copy
        }
        var files = ["main.tex": main]
        if dice.chance(30) {
            files["parts/a.tex"] = (0..<dice.number(1...20)).map { _ in line(&dice, literal: literal) }
            files["b.tex"] = Array(main.prefix(5))
            files["main.tex"] = ["\\input{parts/a}", "\\include{b.tex}", "\\subfile{x} \\input{b}"] + main
        }
        let names = files.keys.sorted()
        let rows = (0..<dice.number(1...16)).map { index in
            let name = dice.one(of: names), lines = files[name]!
            let start = dice.number(0...(lines.count - 1))
            let text = lines[start..<min(lines.count, start + dice.one(of: [1, 1, 2, 3, 4, 5, 8, 20, 39, 40, 41]))].joined(separator: "\n")
            let first = max(1, start + 1 + dice.one(of: [0, 0, 0, -1, 1, -3, 5, -40, 40])), last = first + dice.number(0...4)
            var location = (name == "main.tex" && dice.chance(30) ? "" : name + ":") + "L\(first)" + (last > first ? "-L\(last)" : "")
            if dice.chance(4) { location = dice.one(of: ["", "L0", "junk", "gone.tex:L3", "./b.tex:L1", "L٣", "L9-L3", " L2 "]) }
            let more = dice.one(of: [", \"n\": 1.50", ", \"n\": 1e5", ", \"n\": -0.0", ", \"n\": 12345678901234567890", ", \"n\": {\"a\": [1, 2.0, true, null]}", ", \"n\": \"\\u03b1\\/\\u2028\u{7F}\\u0001\"", ""])
            return row("p\(index)é中0123456", changed(text, &dice), location, more: more)
        }
        let end = dice.one(of: ["\n", "\n", "\n", "\n", "\r\n", "\r"])
        var item = Case("", rows)
        for (name, lines) in files { item.files[name] = Data((lines.joined(separator: end) + dice.one(of: [end, ""])).utf8) }
        if dice.chance(25) { item.arguments.append("--dry-run") }
        return item
    }
}
