import Foundation
import Testing
@testable import PropositionsKit

/// `propositions validate coverage`, the port of `check-extraction-coverage.py` (issue 68).
struct CoverageCheckTests {
    typealias Runs = PythonToolRuns

    static func row(_ id: String, _ text: String, _ location: String, _ more: String = "") -> String {
        "{\"id\": \(JSONValue.quoted(id)), \"text\": \(Revise.quoted(text)), \"location\": \"\(location)\"\(more)}\n"
    }

    static func swift(_ box: Manuscript, _ arguments: [String]) -> CommandResult {
        PropositionsCLI.run(["validate", "coverage"] + arguments, workingDirectory: box.root)
    }

    /// Standard error without the words of Python's JSON parser, which the Swift command does not have.
    static func withoutParserWords(_ run: Runs.Run) -> Runs.Run {
        Runs.Run(stdout: run.stdout, stderr: run.stderr.replacing(#/invalid JSON \(.*\)/#, with: "invalid JSON"), exit: run.exit)
    }

    // MARK: both languages

    struct Case: CustomTestStringConvertible {
        let name: String
        let files: [String: String]
        let arguments: [String]
        var testDescription: String { name }

        init(_ name: String, _ tex: String, _ rows: [String] = [], lines: String, more: [String] = [], file: String = "main.tex", files: [String: String] = [:]) {
            self.name = name
            self.files = [file: tex, "main.jsonl": rows.joined()].merging(files) { $1 }
            arguments = ["--tex", file, "--lines", lines, "--jsonl", "main.jsonl"] + more
        }
    }

    static let two = "The sample was large. The effect was small."
    static let cases: [Case] = [
        Case("covered", two + "\n", [row("a", "The sample was large.", "main.tex:L1"), row("b", "The effect was small.", "L1")], lines: "1-1"),
        Case("a dropped clause", two + "\n", [row("a", "The sample was large.", "main.tex:L1")], lines: "1-1", more: ["--format", "json"]),
        Case("a paraphrase", two + "\n", [row("a", "The sample was big.", "main.tex:L1")], lines: "1-1"),
        Case("equally near", "It holds.\n\n\nIt holds.\n\n\nIt holds.\n", [row("a", "It holds.", "L4"), row("b", "It holds.", "L2-L3")], lines: "1-7"),
        Case("overlapping places", "aaa aaa\n", [row("a", "aa", "L1")], lines: "1-1"),
        Case("floats, headings and markers", "\\begin{proof}[Of it]\n\\emph{Step one.} % x\nA.\n\n\\textit{Trace:}\n\\end{proof}\n\\begin{table*}\nText\n\\end{table*}\n"
            + "\\section*{T}\\label{a}Rest\n\\addcontentsline{toc} {a}\n {b}\n", lines: "1-12"),
        Case("headings after the proof line, a comment and an empty line", "\\begin{proof}[Proof of \\ref{a}] \\label{p}\n  % a note\n\\emph{First step.}\nText.\n\n% a note\n"
            + "\\emph {Second \\} step.} % x\n\\end{proof}\n", lines: "1-8", more: ["--format", "json"]),
        Case("other emphasis in a proof", "\\begin{proof}\nThe maps are uniformly\n% a note\n\\emph{equicontinuous.}\n\\end{equation}\n\\emph{for every set.}\n\\begin{claim}\n"
            + "\\textit{It is closed.}\n\n\\emph{It never closes.\n\n\\begin{proof}[a\n\\emph{A.}\n\\begin{proof}\\label{{a}}\n\\emph{B.}\n\\end{proof}\n", lines: "1-16"),
        Case("lines for the table of contents that are none", "\\addcontentsline{toc}{section}{The effect was small.\n\n% \\addcontentsline{toc}{section}{Old\nThe sample was large.\n"
            + "\\addcontentsline{toc}{section}{A title \\\\} Rest.\n\\addcontentsline{toc}% x\n{section}{A \\} title} It holds.\n", lines: "1-7"),
        Case("a float with no end", "\\begin{figure}\nText.\n", lines: "1-2"),
        Case("a float across the bounds", "\\begin{figure*}\nA\nB\n\\end{figure*}\nC\n", lines: "2-3", more: ["--format", "json"]),
        Case("layout commands", "\\maketitle\\item[a] {\\small \\Largeish} \\alpha\n\\newpage*\n", lines: "1-2"),
        Case("only comments", "% a\n\\\\% b\n50\\% c\n", lines: "1-3"),
        Case("retired rows", "It holds.\n", [row("a", "It holds.", "L1", ", \"retired\": null")], lines: "1-1"),
        Case("values that are not strings", "None 1.5 ['a', True]\n", ["{\"id\": 7, \"text\": null, \"location\": \"L1\"}\n",
             "{\"text\": 1.50, \"location\": \"L1\"}\n", "{\"id\": null, \"text\": [\"a\", true], \"location\": \"L1\"}\n", "{\"id\": \"x\", \"location\": \"L1\"}\n",
             "{\"id\": \"y\", \"text\": \"z\", \"location\": 5}\n"], lines: "1-1"),
        Case("another file", "It holds.\n", [row("a", "It holds.", "main.tex:L1"), row("b", "It holds.", "parts/a.tex:L1"), row("c", "holds.", "x/../parts/a.tex:L1")],
             lines: "1-1", more: ["--main", "main.tex"], file: "parts/a.tex", files: ["main.tex": "\\input{parts/a}\n"]),
        Case("a path with a dot", "It holds.\n", lines: "1-1", more: ["--main", "./main.tex"]),
        Case("Windows line ends", "It\r\nholds.\r\rNow.\r\n", [row("a", "It holds.", "L1-L2")], lines: "1-4"),
        Case("a byte-order mark and separators", "\u{FEFF}It\u{2028}holds.\u{0C}\u{1C}x\u{85}\n", [row("a", "holds.", "L1")], lines: "1-1"),
        Case("rows between comments", "It holds.\n", ["// a\n", "\n", " // b\n", row("a", "It holds.", "L1")], lines: "1-1"),
        Case("a row that is no object", "x\n", ["[1]\n"], lines: "1-1"),
        Case("a row that is not JSON", "x\n", ["\n{oops\n"], lines: "1-1"),
        Case("an empty file", "", lines: "1-1"),
        Case("a comment line that a text leaves out, and one that holds it", "A b\n% c\nd.\nE f\n% g\nh.\n",
             [row("a", "A b\nd.", "L1-L3"), row("b", "E f\n% g\nh.", "L4-L6")], lines: "1-6"),
    ] + ["3", "0-1", "2-1", "1-9", "a-b", "1-2-3", " 1-1 ", "٠١-١", "1-99999999999999999999", "x'y-\"\u{200B}"].map { Case("the range \($0)", "x\n", lines: $0) }

    static func box(_ test: Case) throws -> Manuscript { try Manuscript(test.files) }

    // spec-example: proposition-extraction / the two coverage checks print the same
    @Test(.enabled(if: ParityTests.interpreter != nil)) func `The two versions print the same for every case`() throws {
        let boxes = try Self.cases.map(Self.box)
        let python = try Runs.python("check-extraction-coverage.py", zip(boxes, Self.cases).map { ($0.root, $1.arguments) })
        for ((test, box), expected) in zip(zip(Self.cases, boxes), python) {
            #expect(Runs.Run(Self.swift(box, test.arguments)) == Self.withoutParserWords(expected), "\(test.name)")
        }
        #expect(Set(python.map(\.exit)) == [0, 1, 2])
    }

    static let pieces = [
        "The sample was large.", "The effect was small, ", "but see ", "$\\alpha \\leq β$ ", "\\[ x = 1 \\]", "% note\n", "\\% of ", "\\\\% c\n", "\\\\", "\n", "\n\n",
        "  ", "\t", "\\begin{proof}\n", "\\end{proof}\n", "\\begin{proof}[Of it]", "\\emph{Step one.}\n", "\\textit{Trace:} % x\n", "\\emph{No}", "\\emph{a\nb.}",
        "\\section{A title}", "\\subsubsection*{P}", "\\paragraph{Affine.}", "\\label{x:y}", "\\begin{table}\n", "\\end{table}\n", "\\begin{figure*}", "\\end{figure*}",
        "\\addcontentsline{toc}{section}{T}", "\\addcontentsline{a}{b}", "\\addcontentsline{a}{b}{c", "% \\addcontentsline{a}{b}{c\n", "\\emph{Step two.}\n",
        "\n\\emph{Open.\n", "\\begin{proof}\\label{p}\n", "\\begin{claim}\n", "\n% only\n", "\\item ", "\\noindent ", "\\footnote{The effect was small.}", "{\\small ", "}", "{", "\\cite{a}",
        "\\quad", "\\qquad x", "\\quadx ", "\\,", "a & b", "&= 2", "Case A: x", ". Label-one: \\x", "σ-constant + log u, v: u", "\\sigma, b: \\y", "\\text{q}",
        "\\textbf{Bold.}", "\\begin{align*}", "\\begin{itemize}[a]", "\\begin{odd}[b]", "\u{2028}", "\u{0C}", "é", "e\u{301}", "中文", "²", "\u{200B}", "\r\n", "$$",
        "\\alpha \\le \\beta", " ,", " .", "\\begin{equation}", "\\end{equation*}", "x\\", "\\tiny*"]

    // spec-example: proposition-extraction / the two coverage checks print the same
    @Test(.enabled(if: ParityTests.interpreter != nil)) func `The two versions print the same for generated cases, and the report names every unit`() throws {
        var dice = Runs.Dice(state: 68)
        var boxes: [Manuscript] = [], arguments: [[String]] = []
        for _ in 0..<250 {
            let tex = (0..<dice.number(1...25)).map { _ in dice.one(of: Self.pieces) }.joined()
            let text = PythonFiles.withLineFeeds(tex), count = CoverageCheck.Source(text).starts.count
            let rows = (0..<dice.number(0...5)).map { index -> String in
                let start = dice.number(0...(text.count - 1)), end = min(text.count, start + dice.number(1...50))
                let line = max(1, text[..<start].filter { $0 == "\n" }.count + dice.one(of: [1, 1, 1, 2, 0]))
                var taken = text[start..<end].asText
                if dice.hits(4) { taken = MappedText(Array(text[start..<end])).scalars.asText }
                if dice.hits(12) { taken = dice.one(of: ["", " ", "nothing here"]) }
                return Self.row(dice.one(of: ["p\(index)", "p\(index)", "same"]), taken, dice.one(of: ["", "main.tex:", "./main.tex:", "b.tex:"]) + "L\(line)",
                                dice.hits(10) ? ", \"retired\": {}" : "")
            }
            let first = dice.number(1...max(count, 1)), last = dice.number(first...max(count, 1))
            boxes.append(try Manuscript(["main.tex": tex, "main.jsonl": rows.joined()]))
            arguments.append(["--tex", "main.tex", "--lines", dice.hits(12) ? "1-999" : "\(first)-\(last)", "--jsonl", "main.jsonl", "--format", dice.one(of: ["json", "text"])])
        }
        let python = try Runs.python("check-extraction-coverage.py", zip(boxes, arguments).map { ($0.root, $1) })
        #expect(python.filter { $0.exit < 2 }.count > 200)
        for ((box, arguments), expected) in zip(zip(boxes, arguments), python) {
            let result = Runs.Run(Self.swift(box, arguments + ["--report", "report.json"]))
            let tex = try String(contentsOf: box.main, encoding: .utf8)
            #expect(result == Self.withoutParserWords(expected), "\(tex.debugDescription) \(arguments)")
            let report = try Runs.report(box.root.appendingPathComponent("report.json"))
            if expected.exit == 2 { continue }
            // Every line that is not blank is in one paragraph, and every row is one proposition.
            let paragraphs = try Runs.rule(report, "coverage:text"), rows = try Runs.rule(report, "coverage:propositions")
            let lines = PythonFiles.withLineFeeds(tex).split(separator: "\n", omittingEmptySubsequences: false)
            let filled = lines.indices.filter { !lines[$0].allSatisfy(PythonText.isSpace) }.map { $0 + 1 }
            let named = ["examined", "nothing_to_compare", "skipped"].flatMap { Runs.units(paragraphs, $0) }.flatMap { unit -> [Int] in
                let location = Location.parse(unit)!
                return Array(location.start...location.end)
            }
            #expect(named.sorted() == filled, "\(tex.debugDescription)")
            let ledger = try String(contentsOf: box.root.appendingPathComponent("main.jsonl"), encoding: .utf8)
            #expect(["examined", "skipped"].flatMap { Runs.units(rows, $0) }.count == ledger.split(separator: "\n").count)
            #expect((paragraphs["findings"]?.array?.isEmpty == true) == (result.exit == 0))
        }
    }

    // spec-example: proposition-extraction / the normalization of the coverage check in both languages
    @Test(.enabled(if: ParityTests.interpreter != nil)) func `The normalized text and the place of each character are the same in both`() throws {
        var dice = Runs.Dice(state: 7)
        var texts = Self.pieces + ["", " ", "\\", "%", "% no line end", "a.  Bcd:\tx", "Bcd: x: y", "ab: x", "A\(String(repeating: "b", count: 31)): x", "α≤·", "\\text{a\\}b}"]
        for _ in 0..<800 { texts.append((0..<dice.number(2...12)).map { _ in dice.one(of: Self.pieces) }.joined()) }
        let fixtures = repositoryRoot.appendingPathComponent("tests/fixtures/_smoke_tests")
        for name in try FileManager.default.contentsOfDirectory(atPath: fixtures.path) where name.hasSuffix(".tex") {
            texts.append(try String(contentsOf: fixtures.appendingPathComponent(name), encoding: .utf8))
        }
        let answer = try ParityTests().python("""
            from _lib.normalize import normalize_with_map
            print(json.dumps([normalize_with_map(text) for text in json.load(sys.stdin)]))
            """, input: texts)
        for (text, row) in zip(texts, try #require(answer as? [[Any]])) {
            let swift = MappedText(Array(text.unicodeScalars))
            #expect(swift.scalars.asText.unicodeScalars.elementsEqual((row[0] as! String).unicodeScalars), "\(text.debugDescription)")
            #expect(swift.places == row[1] as! [Int], "\(text.debugDescription)")
        }
    }

    // spec-example: proposition-extraction / the two coverage checks print the same
    @Test(.enabled(if: ParityTests.interpreter != nil)) func `The two versions print the same for the fixtures`() throws {
        let directory = repositoryRoot.appendingPathComponent("tests/fixtures/_smoke_tests")
        let runs = try FileManager.default.contentsOfDirectory(atPath: directory.path).filter { $0.hasSuffix(".tex") }.sorted().map { name in
            let count = CoverageCheck.Source(try PythonFiles.text(Data(contentsOf: directory.appendingPathComponent(name)))).starts.count
            return (directory: directory, arguments: ["--tex", name, "--lines", "1-\(count)", "--jsonl", name.replacingOccurrences(of: ".tex", with: ".jsonl")])
        }
        #expect(runs.count >= 5)
        for (run, expected) in zip(runs, try Runs.python("check-extraction-coverage.py", runs)) {
            #expect(Runs.Run(PropositionsCLI.run(["validate", "coverage"] + run.arguments, workingDirectory: directory)) == expected, "\(run.arguments)")
        }
    }

    // MARK: the Swift command alone

    static let article = "\\section{Results}\n\n% to do\n\nThe sample was large. The effect was small.\n\\begin{table}\nMeans.\n\\end{table}\nMore text\nand more.\n\nLast.\n"

    // spec-example: proposition-extraction / the report of a coverage check
    @Test func `The report names each paragraph and each proposition once, with what was found`() throws {
        let rows = [Self.row("a", "The sample was large.", "main.tex:L5"), Self.row("b", "It was big.", "main.tex:L5"), Self.row("c", "Last.", "main.tex:L12"),
                    Self.row("d", "x", "main.tex:L5", ", \"retired\": {}"), Self.row("e", "x", "b.tex:L5"), Self.row("e", "x", "main.tex:5")]
        let box = try Manuscript(["main.tex": Self.article, "main.jsonl": rows.joined()])
        let plain = Self.swift(box, ["--tex", "main.tex", "--lines", "1-9", "--jsonl", "main.jsonl"])
        #expect(Self.swift(box, ["--tex", "main.tex", "--lines", "1-9", "--jsonl", "main.jsonl", "--report", "out.json"]) == plain)
        #expect(plain.stdout == ["coverage main.tex L1-L9: 2 candidate prop(s)", "  UNCOVERED L5-L5: The effect was small.", "  UNCOVERED L8-L9: More text",
                                 "  excluded table L6-L8", "  WARNING b: text not found in the range (paraphrased, or only partly inside the range)", "FAIL: 2 uncovered run(s)"])
        let report = try Runs.report(box.root.appendingPathComponent("out.json"))
        #expect(report["command"]?.string == "validate coverage")
        #expect(report["mode"]?["lines"]?.string == "1-9")
        #expect(report["inputs"]?.array?.map { $0["path"]?.string } == ["main.tex", "main.jsonl"])
        #expect(report["inputs"]?.array?.first?["sha256"]?.string == CheckReport.digest(Data(Self.article.utf8)))
        let text = try Runs.rule(report, "coverage:text"), propositions = try Runs.rule(report, "coverage:propositions")
        #expect(text["scope"]?.array?.last?.string == "left out: table at main.tex:L6-L8")
        #expect(Runs.units(text, "examined") == ["main.tex:L5-L9"])
        #expect(Runs.units(text, "nothing_to_compare") == ["main.tex:L1", "main.tex:L3"])
        #expect(Runs.units(text, "skipped") == ["main.tex:L10", "main.tex:L12"])
        #expect(text["findings"]?.array?.map { $0["message"]?.string } == ["no proposition covers main.tex:L5: The effect was small.", "no proposition covers main.tex:L8-L9: More text"])
        #expect(Runs.units(propositions, "examined") == ["a", "b"])
        #expect(propositions["skipped"]?.array?.map { "\($0["unit"]!.string!): \($0["reason"]!.string!)" } == [
            "c: its location is outside the lines checked", "d: it has a retired key", "line 5: its location names another file", "line 6: its location cannot be read"])
        #expect(propositions["findings"]?.array?.count == 1)
    }

    // spec-example: proposition-extraction / a report that is not written
    @Test func `The report takes the place of an earlier report only, and a run that stops leaves one that says so`() throws {
        let box = try Manuscript(["main.tex": "It holds.\n", "main.jsonl": "", "old.txt": "x"])
        let run = ["--tex", "main.tex", "--lines", "1-1", "--jsonl", "main.jsonl", "--report"]
        for (path, why) in [("main.jsonl", "would be written over a file that the command reads"), ("main.tex", "would be written over a file that the command reads"),
                            ("old.txt", "is there and is not a report"),
                            (".", "is there and is not a regular file"), ("no/r.json", "cannot be written")] {
            let result = Self.swift(box, run + [path])
            #expect(result.exitCode == 2 && result.stderr == ["error: the report \(path) \(why)"] && result.stdout.last == "FAIL: 1 uncovered run(s)")
        }
        #expect(try Data(contentsOf: box.root.appendingPathComponent("main.jsonl")).isEmpty)
        #expect(try String(contentsOf: box.main, encoding: .utf8) == "It holds.\n")
        #expect(Self.swift(box, run + ["r.json"]).exitCode == 1)
        let stopped = Self.swift(box, ["--tex", "main.tex", "--lines", "1-5", "--jsonl", "main.jsonl", "--report", "r.json"])
        #expect(stopped == CommandResult(stderr: ["error: invalid --lines '1-5': the file has 1 lines"], exitCode: 2))
        let report = try Runs.report(box.root.appendingPathComponent("r.json"))
        for id in ["coverage:text", "coverage:propositions"] {
            #expect(try Runs.rule(report, id)["not_run"]?.string == "invalid --lines '1-5': the file has 1 lines")
        }
    }

    @Test func `A row is named by its id where no other row that counts has the same`() throws {
        let old = ", \"retired\": {\"since\": \"2026-11-01\", \"mechanism\": \"removed\", \"match\": \"exact\", \"reason\": \"r\"}"
        let box = try Manuscript(["main.tex": "x\n", "main.jsonl": Self.row("a", "x", "L1") + Self.row("a", "x", "L1", old) + Self.row("b", "x", "L1", old)
            + Self.row("line 1", "x", "L1") + Self.row("", "x", "L1") + Self.row("c", "x", "L1", ", \"retired\": {}") + Self.row("c", "x", "L1")])
        #expect(Self.swift(box, ["--tex", "main.tex", "--lines", "1-1", "--jsonl", "main.jsonl", "--report", "r.json"]).exitCode == 0)
        let rule = try Runs.rule(Runs.report(box.root.appendingPathComponent("r.json")), "coverage:propositions")
        #expect(Runs.units(rule, "examined") == ["a", "line 4", "line 5", "line 7"])
        #expect(Runs.units(rule, "skipped") == ["line 2", "b", "line 6"])
    }

    // spec-example: proposition-extraction / where the two coverage checks differ
    @Test func `Where the two versions differ`() throws {
        let box = try Manuscript(["main.tex": "x\n", "main.jsonl": "{oops\n", "nan.jsonl": "{\"id\": NaN}\n"])
        try Data([0x78, 0xE9, 0x0A]).write(to: box.root.appendingPathComponent("latin.tex"))
        func run(_ arguments: String...) -> CommandResult { Self.swift(box, arguments) }
        #expect(run("--tex", "main.tex", "--lines", "1-1", "--jsonl", "main.jsonl").stderr == ["error: main.jsonl line 1: invalid JSON"])
        #expect(run("--tex", "main.tex", "--lines", "1-1", "--jsonl", "nan.jsonl").stderr == ["error: nan.jsonl line 1: invalid JSON"])
        try "".write(to: box.root.appendingPathComponent("main.jsonl"), atomically: true, encoding: .utf8)
        let latin = run("--tex", "latin.tex", "--lines", "1-1", "--jsonl", "main.jsonl")
        #expect(latin == CommandResult(stderr: ["error: cannot read latin.tex: 'utf-8' codec can't decode byte 0xe9 in position 1: invalid continuation byte"], exitCode: 2))
        for wrong in [["--tex", "main.tex"], ["--tex", "main.tex", "--lines", "1-1", "--jsonl", "main.jsonl", "--format", "xml"]] {
            let result = Self.swift(box, wrong)
            #expect(result.exitCode == 2 && result.stdout.isEmpty)
        }
    }
}
