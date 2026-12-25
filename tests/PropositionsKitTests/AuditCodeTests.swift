import Foundation
import Testing
@testable import PropositionsKit

/// `propositions audit code`, the port of `audit-code-manuscript.py` (issue 68).
struct AuditCodeTests {
    typealias Runs = PythonToolRuns

    /// Files in a temporary directory, as bytes; a value that begins with `->` is a symbolic link.
    static func box(_ files: [String: Data]) throws -> Manuscript {
        let box = try Manuscript(["m/.keep": "", "code/.keep": ""])
        for (name, data) in files {
            let url = box.root.appendingPathComponent(name)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            if data.starts(with: Data("->".utf8)) {
                try FileManager.default.createSymbolicLink(atPath: url.path, withDestinationPath: String(decoding: data.dropFirst(2), as: UTF8.self))
            } else { try data.write(to: url) }
        }
        return box
    }

    static func box(_ files: [String: String]) throws -> Manuscript { try box(files.mapValues { Data($0.utf8) }) }

    static let roots = ["--manuscript-root", "m", "--code-root", "code"]

    static func swift(_ box: Manuscript, _ arguments: [String]) -> CommandResult {
        PropositionsCLI.run(["audit", "code"] + arguments, workingDirectory: box.root)
    }

    /// The run without what the specification lists as different: the two keys that name the tool, the last
    /// line end of JSON, the words after the line of a syntax error, and, with `sorted`, the order of the
    /// names that one script defines, which Python takes from a set.
    static func comparable(_ run: Runs.Run, sorted: Bool) -> [String] {
        var text = run.stdout.replacing(#/"tool": "[^"]*",\n  "version": "[^"]*"/#, with: "")
        while text.hasSuffix("\n") { text.removeLast() }
        var blocks = [text]
        if sorted {
            blocks = text.replacing(#/### FR3-FYI-\d+/#, with: "### FR3-FYI").replacing("\n    },", with: "\n    }")
                .components(separatedBy: text.hasPrefix("{") ? "\n    {\n" : "\n### ").map { $0.trimmingCharacters(in: .newlines) }
            // The first block is the head, and stays; so does the count of each heading, at the end of a block.
            blocks = [blocks[0]] + blocks.dropFirst().map { $0.replacingOccurrences(of: "\n  ]\n}", with: "") }.sorted()
        }
        return blocks + [run.stderr.replacing(#/(syntax error at line \w+): .*/#) { String($0.output.1) }, "exit \(run.exit)"]
    }

    static func compare(_ cases: [(name: String, box: Manuscript, arguments: [String])], sorted: Bool, codes: Set<Int32>) throws {
        let python = try Runs.python("audit-code-manuscript.py", cases.map { ($0.box.root, $0.arguments) })
        for (test, expected) in zip(cases, python) {
            #expect(comparable(Runs.Run(swift(test.box, test.arguments)), sorted: sorted) == comparable(expected, sorted: sorted), "\(test.name)")
        }
        #expect(Set(python.map(\.exit)) == codes)
    }

    // spec-example: manuscript-audit / the two code passes print the same
    @Test(.enabled(if: ParityTests.interpreter != nil), arguments: ["md", "json"]) func `The two versions print the same`(format: String) throws {
        let bibliography = "@software{key_soft,}\n@ Misc ( key_misc , x=\"a)b\")\n@string{key_string = \"x\"}\n@comment{@article{key_comment,}}\n@online{key_online}\n@article{key_open, "
        let cases: [(String, [String: Data], [String])] = [
            ("nothing", [:], []),
            ("names on both sides", ["m/docs/a.md": Data("See `fit_model`, `no_such` and `noSuch`.\n`word` `ab` `The`\n".utf8), "code/a.py": Data("def fit_model(): pass\n".utf8),
                                     "code/b.py": Data("unused_name = 1\n".utf8), "code/test_x.py": Data("test_name = 1\n".utf8)], []),
            ("a short name, asked for", ["code/a.py": Data("mse = 1\n".utf8)], ["--fyi-min-length", "3"]),
            ("LaTeX names", ["m/docs/a.md": Data("`thm_one` `key_a` `key_b` `key_soft` `key_misc` `key_string` `key_comment` `key_online` `key_open` `note_key`\n".utf8),
                             "m/s/a.tex": Data("\\label{ thm_one }\\citep[p.~1]{key_a, key_b}\\cite{}".utf8), "m/refs.bib": Data(bibliography.utf8),
                             "m/more.bib": Data("@misc{no_comma title={x}}\n@book{quo_ted, title = \"a ) b\"}\n@book(par_en, title = \"a ) b\", year=1)\n@article{open_one, title={x}\n".utf8), "m/docs/b.md": Data("`no_comma` `quo_ted` `par_en` `open_one`\n".utf8),
                             "references/n.tex": Data("\\label{note_key}\u{FFFD}".utf8)], []),
            ("another LaTeX directory", ["m/docs/a.md": Data("`note_key`\n".utf8), "references/n.tex": Data("\\label{note_key}".utf8)], ["--latex-source-root", "code"]),
            ("fences and records", ["m/docs/a.md": Data("```\n`in_fence`\n~~~\n```\n~~~x\n`in_tilde`\n~~~\n`out_side`\u{2028}`next_line`\n".utf8),
                                    "m/docs/rounds/b.md": Data("`old_name`\n".utf8), "m/docs/sub/audit/c.md": Data("`sub_name`\n".utf8), "m/docs/.d.md": Data("`hidden_name`".utf8)], []),
            ("the order of the files", Dictionary(uniqueKeysWithValues: ["B", "a-b", "a/z", "a", "_c", "é/x"].enumerated().map { ("code/\($1).py", Data("name_of_\($0) = 1\n".utf8)) }), []),
            ("a link to nothing and one to a file", ["code/a.py": Data("->nowhere".utf8), "code/b.py": Data("->c.txt".utf8), "code/c.txt": Data("from_link = 1\n".utf8),
                                                     "code/dir.py/x.txt": Data(), "m/docs/a.md": Data("->nowhere".utf8)], []),
            ("a script that is not Python", ["code/a.py": Data("lost_name = 1\nx = (\n".utf8), "code/b.py": Data("print \"x\"\nlost_name = 1\n".utf8)], []),
            ("a declared encoding", ["code/a.py": Data("# -*- coding: latin-1 -*-\nfit_latin = '\u{E9}'\n".unicodeScalars.map { UInt8($0.value) }),
                                     "code/b.py": Data([0xEF, 0xBB, 0xBF]) + Data("fit_mark = 1\r\n".utf8)], []),
            ("bytes that are not UTF-8", ["code/a.py": Data("->nowhere".utf8), "code/b.py": Data([0x78, 0xFF])], []),
            ("an unknown encoding", ["code/a.py": Data("\n# coding=nope\n".utf8)], []),
            ("a script the system does not let us look at", ["code/a.py": Data("->\(String(repeating: "n", count: 300))".utf8), "code/b.py": Data([0x78, 0xFF])], []),
            ("a document the system does not let us look at", ["code/a.py": Data("->nowhere".utf8), "m/docs/a.md": Data("->\(String(repeating: "n", count: 300))".utf8)], []),
            ("a wrong first line", ["code/a.py": Data([0x23, 0xE9, 0x0A])], []),
            ("a mark and another encoding", ["code/a.py": Data([0xEF, 0xBB, 0xBF]) + Data("# coding: latin-1\n".utf8)], []),
            ("bytes outside ASCII", ["code/a.py": Data("# coding: ascii\nx = '\u{E9}'\n".utf8)], []),
            ("a document that is not UTF-8", ["code/a.py": Data("->nowhere".utf8), "m/docs/a.md": Data([0x61, 0xF0, 0x9F, 0x98, 0x61])], []),
            ("a document cut short", ["m/docs/a.md": Data([0x61, 0xE2, 0x82])], []),
        ]
        try Self.compare(try cases.map { ($0.0, try Self.box($0.1), Self.roots + ["--report-format", format] + $0.2) }
            + [("no manuscript", try Self.box([String: Data]()), ["--manuscript-root", "x/", "--code-root", "code"]),
               ("no code", try Self.box([String: Data]()), ["--manuscript-root", "./m/", "--code-root", "./y"])], sorted: false, codes: [0, 1, 2])
    }

    // spec-example: manuscript-audit / the two code passes print the same
    @Test(.enabled(if: ParityTests.interpreter != nil)) func `The two versions print the same for generated cases, and the report names every unit`() throws {
        var dice = Runs.Dice(state: 3)
        let names = ["fit_model", "computeAll", "x", "ab", "the", "And", "plain", "Capital", "main", "args", "_private", "__name__", "mse", "key2020", "a_label", "THM", "x1_y", "load_data"]
        func name() -> String { dice.one(of: names) }
        var cases: [(name: String, box: Manuscript, arguments: [String])] = []
        for index in 0..<120 {
            var files: [String: String] = [:]
            for path in ["code/a.py", "code/b.py", "code/sub/c.py", "code/test_d.py"] where !dice.hits(3) {
                files[path] = (0..<dice.number(0...5)).map { _ in
                    dice.one(of: ["def \(name())(a, b=1):\n    class \(name()): pass\n    inner_name = 2\n", "\(name()) = \(name()) = 3; \(name()): int\n", "(\(name())), other = 1, 2\n",
                                  "from m import (\(name()) as \(name()), \(name()),)\n", "import \(name()).sub, q as \(name())\n", "if 1:\n    \(name()) = 1\n", "\"\"\"doc\n\(name()) = 1\n\"\"\"\n",
                                  "x = f\"{a!r:>{w}} {b['k']}\"  # \(name()) = 1\n", dice.hits(6) ? "x = (\n" : "@dec\nasync def \(name())(): await z\n"])
                }.joined()
            }
            for path in ["m/docs/a.md", "m/docs/s/b.md", "m/docs/legacy/c.md"] where !dice.hits(4) {
                files[path] = (0..<dice.number(0...6)).map { _ in dice.one(of: ["See `\(name())` and `\(name())`.\n", "```\n", "~~~\n", "``\(name())``\n", "`\(name())()` `\(name())`\n", "x`\(name())`\(name())`\n"]) }.joined()
            }
            files["m/a.tex"] = "\\label{\(name())}\\citet*{\(name()), \(name())}\\cite[a][b]{\(name())}"
            files["m/r.bib"] = "@book{\(name()), note={@misc{\(name()),}}}\n@a-b.c:d_e{\(name()) ,}"
            cases.append(("case \(index): \(files)", try Self.box(files), Self.roots + ["--report-format", dice.one(of: ["md", "json"]), "--fyi-min-length=\(dice.number(-1...8))"]))
        }
        try Self.compare(cases, sorted: true, codes: [0, 1])
        for test in cases {
            _ = Self.swift(test.box, test.arguments + ["--report", "r.json"])
            let report = try Runs.report(test.box.root.appendingPathComponent("r.json"))
            let files = try Runs.rule(report, "R3/files"), lists = ["examined", "nothing_to_compare", "skipped"]
            let there = try FileManager.default.subpathsOfDirectory(atPath: test.box.root.path).filter { path in [".py", ".md", ".tex", ".bib"].contains { path.hasSuffix($0) } }
            #expect(lists.flatMap { Runs.units(files, $0) }.sorted() == there.sorted(), "\(test.name)")
            let mentioned = Set(try there.filter { $0.hasSuffix(".md") && !$0.contains("legacy") }.flatMap {
                AuditCode.references(try String(contentsOf: test.box.root.appendingPathComponent($0), encoding: .utf8)).map(\.name)
            })
            let references = try Runs.rule(report, "R3/references")
            #expect(Set(lists.flatMap { Runs.units(references, $0) }) == mentioned || references["not_run"] != nil, "\(test.name)")
        }
    }

    // spec-example: manuscript-audit / the two code passes print the same
    @Test(.enabled(if: ParityTests.interpreter != nil)) func `The two versions print the same for this repository`() throws {
        let box = try Self.box([String: Data]())
        for name in ["plugins", "tests"] {
            try FileManager.default.createSymbolicLink(atPath: box.root.path + "/" + name, withDestinationPath: repositoryRoot.path + "/" + name)
        }
        try Self.compare([("the plugin", box, ["--manuscript-root", "plugins/propositions", "--code-root", "plugins/propositions/scripts"]),
                          ("the tests", box, ["--manuscript-root", "plugins/propositions", "--code-root", "tests", "--report-format", "json"])], sorted: true, codes: [1])
    }

    // spec-example: manuscript-audit / encodings that stop the code pass
    @Test(.enabled(if: ParityTests.interpreter != nil)) func `An encoding that cannot be used stops both versions`() throws {
        let boxes = try ["rot13", "undefined", "hex"].map { try Self.box(["code/a.py": "# coding: \($0)\nx = 1\n"]) }
        for (box, python) in zip(boxes, try Runs.python("audit-code-manuscript.py", boxes.map { ($0.root, Self.roots) })) {
            let swift = Runs.Run(Self.swift(box, Self.roots))
            #expect(swift.exit == 2 && python.exit == 2 && swift.stdout == python.stdout)
            #expect(swift.stderr.hasPrefix("error: cannot read code/a.py: ") && python.stderr.hasPrefix("error: cannot read code/a.py: "))
        }
    }

    // MARK: reading a script

    static let scripts: [(name: String, text: String, names: [String]?)] = [
        ("definitions at any depth", "def a_1():\n    def b():\n        class C: x = 1\n    async def d(): pass\n", ["C", "a_1", "b", "d"]),
        ("targets", "a = b = 1\nc, d = 1, 2\n(e) = 1; f: int; g: int = 2\ni.j = k[0] = 1\nl += 1\n((m)) = 3\nn, = o\n", ["a", "b", "e", "f", "g", "m"]),
        ("only the top level", "if x:\n    a = 1\nelse: b = 2\nfor c in d: e = 1\nwith f as g: h = 1\ntry:\n  i = 1\nfinally: j = 2\nk = 3\n", ["k"]),
        ("imports", "import a.b, c.d as e\nfrom . import (f as g,\n  h,)\nfrom ...i import j\nfrom k import *\ndef l():\n  import m\n", ["*", "a", "e", "g", "h", "j", "l"]),
        ("a lambda with a default", "a = lambda b=1, c=2: b == c\nd = [e for e in f if (g := 1)]\n", ["a", "d"]),
        ("strings", "a = '''\nb = 1\n''' \"c = 1\" r'\\\\'\nd = f'{e!r:>{f}} {{g = 1}} {h[\"i\"]}'\nj = f\"{k:{l}}\" + Rb''.x + r'x' '\\\nm = 1'\n", ["a", "d", "j"]),
        ("an f-string that holds its own quotes", "a = f\"{b[\"c\"] + f\"{d}\"}\"\n", ["a"]),
        ("a named character", "a = f'\\N{LATIN SMALL LETTER A}{b}'\nc = rf'\\{d}'\n", ["a", "c"]),
        ("joined lines", "a = \\\n  1\nb = (\n1,\n  # c = 1\n)\nd = 1 # e = 1\n", ["a", "b", "d"]),
        ("words that are names elsewhere", "match = 1\ntype = 2\nmatch match:\n    case 1 | -1: case = 3\n    case {'a': b}: pass\ntype X = int\n", ["match", "type"]),
        ("numbers", "a = 0x1F + 1_0.5e-3j + .5 + 1.\nb = 1if a else 2\nc = 0_0 + 00\n", ["a", "b", "c"]),
        ("letters outside ASCII", "é = 1\nﬁ = 2\n変数 = 3\n", ["fi", "é", "変数"]),
        ("tabs and form feeds", "if a:\n\tb = 1\n        c = 1\n\u{0C}d = 1\n", nil),
        ("a form feed before a statement", "a = 1\n\u{0C}b = 1\n", ["a", "b"]),
        ("no line at all", "# a = 1\n\n", []),
        ("Python 2", "a = 1\nprint 'x'\n", nil), ("a mark of a merge", "a = 1\n<<<<<<< HEAD\n", nil), ("an octal number", "a = 0777\n", nil), ("a long number", "a = 10L\n", nil),
        ("a string that does not end", "a = 'x\nb = 1\n", nil), ("a text that does not end", "a = '''x\n", nil), ("a bracket that does not close", "a = (1\nb = 2\n", nil),
        ("brackets that do not match", "a = (1]\n", nil), ("a block that is missing", "if a:\nb = 1\n", nil), ("a block at the end", "def a():\n", nil),
        ("an indent too many", "a = 1\n  b = 1\n", nil), ("an indent that fits nothing", "if a:\n    b = 1\n  c = 1\n", nil), ("a character of no language", "a = 1 × 2\n", nil),
        ("a backslash inside a line", "a = \\ 1\n", nil), ("an f-string that does not close", "a = f'{b'\n", nil),
    ]

    // spec-example: manuscript-audit / the names of a script
    @Test func `The names of a script are read from its tokens`() throws {
        for (name, text, names) in Self.scripts {
            #expect((try? PythonCode.definitions(PythonFiles.withLineFeeds(text))) == names, "\(name)")
        }
        // Python before 3.15 calls a lazy import an error, so this case is not among those it is asked about.
        let lazy = "lazy import a.b, c as d\nlazy from ...e import f as g, h\nlazy = 1; lazy import i\n"
        #expect(try PythonCode.definitions(Array(lazy.unicodeScalars)) == ["a", "d", "g", "h", "i", "lazy"])
        // An error that only the grammar shows is not seen, and the script is read.
        #expect(try PythonCode.definitions(Array("a = f(b=1, 2)\nreturn\n".unicodeScalars)) == ["a"])
    }

    /// Python's own parser on the same scripts, and on every script of this repository and of a part of the
    /// standard library.
    // spec-example: manuscript-audit / the names of a script
    @Test(.enabled(if: ParityTests.interpreter != nil)) func `Python's parser finds the same names`() throws {
        let program = """
            import importlib.util, pathlib, os, contextlib, io, sysconfig, warnings
            warnings.simplefilter("ignore")
            spec = importlib.util.spec_from_file_location("a", "plugins/propositions/scripts/audit-code-manuscript.py")
            a = importlib.util.module_from_spec(spec); sys.modules["a"] = a; spec.loader.exec_module(a)
            given, out = json.load(sys.stdin), []
            library = pathlib.Path(os.__file__).parent
            for path in given + [str(p) for n in ("asyncio", "json", "email", "collections", "importlib") for p in sorted((library / n).rglob("*.py"))]:
                err = io.StringIO()
                with contextlib.redirect_stderr(err):
                    names = sorted(a.extract_code_symbols(pathlib.Path(path)))
                out.append([path, None if "syntax error" in err.getvalue() else names])
            print(json.dumps(out))
            """
        let box = try Manuscript(Dictionary(uniqueKeysWithValues: Self.scripts.enumerated().map { ("s\($0.offset).py", $0.element.text) }))
        let own = try FileManager.default.subpathsOfDirectory(atPath: repositoryRoot.path).filter { $0.hasSuffix(".py") && !$0.contains(".build") }.map { repositoryRoot.path + "/" + $0 }
        let answer = try ParityTests().python(program, input: Self.scripts.indices.map { box.root.path + "/s\($0).py" } + own)
        let rows = try #require(answer as? [[Any]])
        #expect(rows.count > Self.scripts.count + own.count + 50)
        for row in rows {
            let path = row[0] as! String
            let text = try PythonScript.text(Data(contentsOf: URL(fileURLWithPath: path)), shown: path)
            // A quote of the string itself inside its expression is an error before Python 3.12.
            if row[1] is NSNull, text.asText.contains("b[\"c\"]") { continue }
            #expect((try? PythonCode.definitions(text)) == row[1] as? [String], "\(path)")
        }
    }

    // MARK: the report

    // spec-example: manuscript-audit / the report of the code pass
    @Test func `The report says which names were compared, which were passed over, and which files were read`() throws {
        let box = try Self.box([
            "code/a.py": "def fit_model(): pass\n_hidden = 1\nmse = 1\nunused_name = 1\n", "code/bad.py": "x = (\n", "code/empty.py": "", "code/test_a.py": "",
            "m/docs/a.md": "`fit_model` `no_such` `word` `ab` `thm_one`\n", "m/docs/b.md": "No name.\n", "m/docs/legacy/c.md": "`old_name`\n", "m/main.tex": "\\label{thm_one}"])
        let plain = Self.swift(box, Self.roots)
        #expect(Self.swift(box, Self.roots + ["--report", "r.json"]) == plain)
        #expect(plain.exitCode == 1 && plain.stderr == ["warning: code/bad.py: syntax error at line 1: '(' was never closed"])
        let report = try Runs.report(box.root.appendingPathComponent("r.json"))
        #expect(report["command"]?.string == "audit code" && report["mode"]?.members?.isEmpty == true)
        #expect(report["inputs"]?.array?.map { $0["path"]!.string! } == ["code/a.py", "code/bad.py", "code/empty.py", "m/main.tex", "m/docs/a.md", "m/docs/b.md"])
        func shown(_ id: String) throws -> [[String]] {
            let rule = try Runs.rule(report, id)
            return ["examined", "nothing_to_compare", "skipped"].map { Runs.units(rule, $0) } + [rule["findings"]!.array!.map { "\($0["severity"]!.string!) \($0["unit"]!.string!): \($0["message"]!.string!)" }]
        }
        let definite = "no_such: m/docs/a.md:1: no script under code defines it", label = "thm_one: m/docs/a.md:1: a label, a citation key or a key of a bibliography"
        let unused = "unused_name: code/a.py defines it and no document mentions it"
        #expect(try shown("R3/references") == [["fit_model", "no_such", "thm_one"], [], ["word", "ab"], ["error \(definite)", "info \(label)"]])
        #expect(try shown("R3/definitions") == [["fit_model", "unused_name"], [], ["_hidden", "mse"], ["info \(unused)"]])
        #expect(try shown("R3/files") == [["code/a.py", "m/main.tex", "m/docs/a.md"], ["code/empty.py", "m/docs/b.md"], ["code/bad.py", "code/test_a.py", "m/docs/legacy/c.md"], []])
        #expect(try shown("R3") == [["article"], [], [], ["error article: \(definite)", "info article: \(label)", "info article: \(unused)",
                                                               "warning article: no name taken from code/bad.py: syntax error at line 1"]])
    }

    // spec-example: manuscript-audit / a code pass with no documents, and one that stops
    @Test func `A rule that had no document to read says so, and a run that stops judges nothing`() throws {
        let box = try Self.box(["code/a.py": "short = 1\n"])
        #expect(Self.swift(box, Self.roots + ["--report", "r.json"]).exitCode == 0)
        var report = try Runs.report(box.root.appendingPathComponent("r.json"))
        #expect(try Runs.rule(report, "R3/references")["not_run"]?.string == "there is no m/docs")
        #expect(try Runs.units(Runs.rule(report, "R3"), "nothing_to_compare") == ["article"])
        try Data([0xFF]).write(to: box.root.appendingPathComponent("code/b.py"))
        let stopped = Self.swift(box, Self.roots + ["--report", "r.json"])
        #expect(stopped.exitCode == 2 && stopped.stdout.isEmpty)
        report = try Runs.report(box.root.appendingPathComponent("r.json"))
        for rule in try #require(report["rules"]?.array) { #expect(rule["not_run"]?.string?.hasPrefix("cannot read code/b.py: ") == true) }
    }
}
