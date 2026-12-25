import Foundation
import Testing
@testable import PropositionsKit

/// `--report <file>` of the checks that were Swift already, and what holds for every command that has it (issue 68; specification `check-report`).
struct CheckReportCommandTests {
    typealias Box = LedgerOrderTests.Box

    /// A report as it was written, read back.
    struct Written {
        let value: JSONValue

        struct Rule {
            let value: JSONValue
            func list(_ key: String) -> [String] { value[key]?.array?.compactMap(\.string) ?? [] }
            var examined: [String] { list("examined") }
            var nothing: [String] { list("nothing_to_compare") }
            var scope: [String] { list("scope") }
            var skipped: [String: String] {
                Dictionary(uniqueKeysWithValues: (value["skipped"]?.array ?? []).map { ($0["unit"]?.string ?? "", $0["reason"]?.string ?? "") })
            }
            /// `unit severity: message`.
            var findings: [String] {
                (value["findings"]?.array ?? []).map { "\($0["unit"]?.string ?? "") \($0["severity"]?.string ?? ""): \($0["message"]?.string ?? "")" }
            }
            /// Every unit of the three lists, once for each time it is there.
            var units: [String] { (examined + nothing + skipped.keys).sorted() }
            var notRun: String? { value["not_run"]?.string }
        }

        func rule(_ id: String) throws -> Rule {
            Rule(value: try #require(value["rules"]?.array?.first { $0["id"]?.string == id }))
        }

        var inputs: [String: String] {
            Dictionary(uniqueKeysWithValues: (value["inputs"]?.array ?? []).map { ($0["path"]?.string ?? "", $0["sha256"]?.string ?? "") })
        }
        var mode: [String: String] {
            Dictionary(uniqueKeysWithValues: (value["mode"]?.members ?? []).map { ($0.key, $0.value.string ?? "") })
        }
    }

    /// Runs a command without the option and with it, and compares what the two print. The digests are
    /// those of the files, and no finding is on a unit that was not examined.
    func run(_ arguments: [String], _ files: [String: String], in given: Box? = nil) throws -> (result: CommandResult, report: Written) {
        let box = try given ?? Box()
        for (name, text) in files { _ = try box.write(text, to: name) }
        let plain = PropositionsCLI.run(arguments, workingDirectory: box.url)
        let result = PropositionsCLI.run(arguments + ["--report", "report.json"], workingDirectory: box.url)
        #expect(result == plain)
        let bytes = try Data(contentsOf: box.url.appendingPathComponent("report.json"))
        #expect(bytes.last == 0x0A)
        let report = Written(value: try JSONValue.parse(String(decoding: bytes, as: UTF8.self)))
        for (path, digest) in report.inputs {
            #expect(digest == CheckReport.digest(try Data(contentsOf: box.url.appendingPathComponent(path))), "\(path)")
        }
        for item in report.value["rules"]?.array ?? [] {
            let rule = Written.Rule(value: item)
            #expect(Set(rule.units).count == rule.units.count)
            for finding in item["findings"]?.array ?? [] { #expect(rule.examined.contains(finding["unit"]?.string ?? "")) }
        }
        return (result, report)
    }

    static let retired = #""retired": {"since": "2026-11-01", "mechanism": "removed", "match": "exact", "reason": "cut"}"#

    static func row(_ id: String, _ location: String, _ more: String = "") -> String {
        #"{"id": "\#(id)", "location": "\#(location)""# + (more.isEmpty ? "" : ", " + more) + "}"
    }

    // MARK: every command

    // spec-example: check-report / the report cannot be written
    @Test func `A report that cannot be written hides nothing and exits with 2`() throws {
        let box = try Box()
        _ = try box.write("x\n{PENDING: the figure}\n", to: "main.tex")
        let plain = PropositionsCLI.run(["placeholders", "--tex", "main.tex"], workingDirectory: box.url)
        #expect(plain.exitCode == 1)
        for (path, why) in [("no/r.json", "the report no/r.json cannot be written"),
                            ("main.tex", "the report main.tex would be written over a file that the command reads")] {
            #expect(PropositionsCLI.run(["placeholders", "--tex", "main.tex", "--report", path], workingDirectory: box.url)
                == CommandResult(stdout: plain.stdout, stderr: plain.stderr + ["error: \(why)"], exitCode: 2))
        }
        #expect(try String(contentsOf: box.url.appendingPathComponent("main.tex"), encoding: .utf8) == "x\n{PENDING: the figure}\n")
    }

    /// The commands and the rules each reports on.
    static let commands: [(name: String, arguments: [String], rules: [String])] = [
        ("cite-order", ["cite-order", "--jsonl", "l.jsonl", "--tex", "main.tex"], ["order:cites"]),
        ("ledger-order", ["ledger-order", "--jsonl", "l.jsonl", "--tex", "main.tex"], ["order:ledger"]),
        ("overlap", ["overlap", "--jsonl", "l.jsonl", "--tex", "main.tex"], ["overlap"]),
        ("comparison-groups", ["comparison-groups", "--jsonl", "gone.jsonl"], ["comparison-groups"]),
        ("placement", ["placement", "--jsonl", "l.jsonl"], ["placement:hypothesis", "placement:interpretation"]),
        ("placeholders", ["placeholders", "--tex", "main.tex"], ["placeholder:left"]),
        ("audit symbols", ["audit", "symbols", "--manuscript-root", "."], ["R1"]),
        ("audit citations", ["audit", "citations", "--manuscript-root", "."], ["R2", "R2-bis"]),
        ("audit code", ["audit", "code", "--manuscript-root", ".", "--code-root", "gone"], ["R3", "R3/references", "R3/definitions", "R3/files"]),
        ("validate coverage", ["validate", "coverage", "--tex", "main.tex", "--jsonl", "l.jsonl", "--lines", "1-9"], ["coverage:text", "coverage:propositions"]),
        ("validate ledger", ["validate", "ledger", "--jsonl", "l.jsonl", "--tex", "main.tex"], LedgerValidator.ruleNames.map(\.id)),
        ("validate verification", ["validate", "verification", "--records", "gone.jsonl", "--ledger", "l.jsonl"], VerificationCheck.ruleNames.map(\.id)),
        ("validate structure", ["validate", "structure", "--jsonl", "l.jsonl"], StructureReport.blocks.map(\.id)),
    ]

    // spec-example: check-report / a run that stops
    @Test func `A run that stops leaves a report in which no rule ran`() throws {
        for command in Self.commands {
            let (result, report) = try run(command.arguments, ["l.jsonl": Self.row("a", "L1") + "\n", "main.tex": "\\input{gone}\n"])
            #expect(result.exitCode == 2, "\(command)")
            #expect(report.value["command"]?.string == command.name)
            #expect(report.value["rules"]?.array?.map { $0["id"]?.string } == command.rules)
            for id in command.rules {
                let rule = try report.rule(id)
                #expect(rule.notRun?.isEmpty == false && result.stderr.last?.hasSuffix(rule.notRun ?? "?") == true)
                #expect(rule.units.isEmpty)
            }
        }
    }

    @Test func `The document names every command with its rules, and its example is a report`() throws {
        let text = try String(contentsOf: repositoryRoot.appendingPathComponent("plugins/propositions/docs/CHECK-REPORT.md"), encoding: .utf8)
        for command in Self.commands {
            let row = try #require(text.components(separatedBy: "\n").first { $0.hasPrefix("| `propositions \(command.name)`") }, "\(command.name)")
            let rules = command.rules.reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
            #expect(row.contains("| \(rules.map { "`\($0)`" }.joined(separator: ", ")) |"))
        }
        let block = try #require(text.components(separatedBy: "```json\n").last?.components(separatedBy: "\n```").first)
        let example = Written(value: try JSONValue.parse(block))
        let (_, real) = try run(Self.order, ["l/main.jsonl": Self.row("a", "L1") + "\n", "m/main.tex": "x\n"])
        #expect(example.value.members?.map(\.key) == real.value.members?.map(\.key))
        for key in (real.value.members ?? []).map(\.key) + ["not_run", "scope", "examined", "nothing_to_compare", "skipped", "findings"] {
            #expect(text.contains("`\(key)`"), "\(key)")
        }
        #expect(try example.rule("order:cites").units == ["p1", "p2", "p3", "p4"])
    }

    // MARK: cite-order

    static let order = ["cite-order", "--jsonl", "l/main.jsonl", "--tex", "m/main.tex"]

    // spec-example: check-report / the citations of a ledger
    @Test func `Every line of a ledger is in one list of the citation order`() throws {
        let rows = [
            Self.row("later", "L9", #""cites": ["first"]"#),                         // 1 examined
            Self.row("first", "L1", #""cites": []"#),                                // 2 nothing to compare
            Self.row("forward", "L2", #""cites": ["later", "gone", "old"]"#),        // 3 examined: a warning, two not compared
            Self.row("dangling", "L3", #""cites": ["gone"]"#),                       // 4 skipped
            Self.row("old", "L3", Self.retired),                                     // 5 skipped
            Self.row("bad", "L3", #""retired": null, "cites": ["first"]"#),          // 6 examined: the block retires nothing
            Self.row("nowhere", "12"),                                               // 7 skipped
            Self.row("other", "gone.tex:L1"),                                        // 8 skipped
            Self.row("text", "L4", #""cites": "first""#),                            // 9 skipped
            "[1]", #"{"location": "L1"}"#, "", "// a comment",                       // 10, 11 skipped
            Self.row("twice", "L1"), Self.row("twice", "L8"),                        // 14, 15 nothing to compare
            Self.row("shared", "L5", #""cites": ["twice"]"#),                        // 16 examined, one of the two not compared
            Self.row("same", "L5", #""cites": ["shared"]"#),                         // 17 skipped
            Self.row("lost", "L6", #""cites": ["nowhere"]"#),                        // 18 skipped
        ]
        let (result, report) = try run(Self.order, ["l/main.jsonl": rows.joined(separator: "\n") + "\n", "m/main.tex": lines(9)])
        #expect(result.exitCode == 1)
        let rule = try report.rule("order:cites")
        #expect(rule.examined == ["later", "forward", "bad", "shared"])
        #expect(rule.nothing == ["first", "line 14", "line 15"])
        #expect(rule.skipped == [
            "dangling": "no citation was compared: the cited gone is no proposition of the ledger",
            "old": "it is retired",
            "nowhere": "its location is '12', not [<file>.tex:]L<a>[-L<b>]",
            "other": "its location names gone.tex, which the input tree does not hold",
            "text": "its cites is not a list of strings",
            "line 10": "not a JSON object", "line 11": "it has no id that is a non-empty string",
            "same": "no citation was compared: the cited shared starts on the same line, so its location does not say which comes first",
            "lost": "no citation was compared: the cited nowhere has a location that cannot be used",
        ])
        #expect(rule.findings == [
            "forward warning: at L2 it cites later (L9), which comes later",
            "forward warning: not compared: the cited gone is no proposition of the ledger",
            "forward warning: not compared: the cited old is retired",
            "shared warning: not compared: the cited twice is the id of 2 propositions, on the lines 14, 15; only the first with a location that can be used was compared",
        ])
        #expect(report.value["command"]?.string == "cite-order")
        #expect(report.mode.isEmpty)
        #expect(report.inputs.keys.sorted() == ["l/main.jsonl", "m/main.tex"])
    }

    @Test func `The files by which a forward citation is no warning are the mode, and what they lack is said`() throws {
        let rows = [Self.row("a", "L1", #""cites": ["d"]"#), Self.row("b", "L2", #""cites": ["d"]"#),
                    Self.row("c", "L3", #""cites": ["d"]"#), Self.row("d", "m/sub.tex:L1")]
        let structure = #"{"structure_version": "2.0", "sections": [{"id": "s", "heading": "Abstract", "role": "abstract", "first_prop": "a"}, "#
            + #"{"id": "t", "heading": "T", "role": "introduction", "first_prop": "b"}]}"#
        let files = [
            "l/main.jsonl": rows.joined(separator: "\n") + "\n", "l/structure.json": structure,
            "d.jsonl": #"{"prop_id": "b", "opens": [{"id": "p", "kind": "plan"}]}"# + "\nnot JSON\n",
            "m/main.tex": "one\ntwo\nthree\n\\input{m/sub}\n\\subimport{x/}{y}\n", "m/m/sub.tex": "four\n",
        ]
        let (_, report) = try run(Self.order + ["--discourse", "d.jsonl"], files)
        let rule = try report.rule("order:cites")
        #expect(rule.findings == [
            "a info: at L1 it cites d (m/sub.tex:L1), which comes later, in a citation made in the abstract",
            "b info: at L2 it cites d (m/sub.tex:L1), which comes later, and the sentence announces what comes later",
            "c warning: at L3 it cites d (m/sub.tex:L1), which comes later",
        ])
        #expect(rule.scope == ["not read: what \\subimport, \\subfile or \\import names at main.tex:5",
                               "an announcement would not be known: discourse line 2: not a JSON object"])
        #expect(report.mode == ["discourse": "d.jsonl", "structure": "l/structure.json"])
        #expect(report.inputs.keys.sorted() == ["d.jsonl", "l/main.jsonl", "l/structure.json", "m/m/sub.tex", "m/main.tex"])

        let (_, unusable) = try run(Self.order, files.merging(["l/structure.json": "{}"]) { $1 })
        #expect(unusable.mode.isEmpty)
        #expect(try unusable.rule("order:cites").scope.last == "the abstract is not known: the structure file does not have the structure version 2.0")
    }

    // MARK: ledger-order

    @Test func `The order of a ledger names what was placed and what was not`() throws {
        let rows = [Self.row("b", "L5"), Self.row("old", "L1", Self.retired), "7", Self.row("a", "L2"), Self.row("c", "L2"),
                    Self.row("half", "L9", #""retired": {}"#)]
        let ledger = rows.joined(separator: "\n") + "\n"
        let (result, report) = try run(["ledger-order", "--jsonl", "l.jsonl"], ["l.jsonl": ledger])
        #expect(result.exitCode == 1)
        let rule = try report.rule("order:ledger")
        #expect(rule.examined == ["article"])
        #expect(rule.scope == [
            "the line on which the location of each of 3 proposition(s) starts",
            "kept behind the proposition before it, or at the head of the file, because it is retired: old",
            "kept behind the proposition before it, or at the head of the file, because it is no JSON object: line 3",
        ])
        #expect(rule.findings == [
            "article error: 6 line(s) of the ledger are not in reading order",
            "article warning: not judged: the order of the propositions that start on line 2: a, c",
            "article warning: not judged: the place of half, whose retired block is not well formed",
        ])
        #expect(report.mode.isEmpty)
        let (_, tree) = try run(["ledger-order", "--jsonl", "l.jsonl", "--tex", "main.tex"],
                                ["l.jsonl": Self.row("a", "L1") + "\n", "main.tex": "x\n\\input{s}\n", "s.tex": "y\n"])
        #expect(tree.mode == ["tex": "main.tex"])
        #expect(tree.inputs.keys.sorted() == ["l.jsonl", "main.tex", "s.tex"])
        #expect(try tree.rule("order:ledger").findings.isEmpty)
        let (_, none) = try run(["ledger-order", "--jsonl", "l.jsonl"], ["l.jsonl": Self.row("old", "L1", Self.retired) + "\n"])
        #expect(try none.rule("order:ledger").nothing == ["article"])
        let (_, half) = try run(["ledger-order", "--jsonl", "l.jsonl"], ["l.jsonl": rows[5] + "\n"])
        #expect(try half.rule("order:ledger").skipped == ["article": "not judged: the place of half, whose retired block is not well formed"])
    }

    @Test func `A report is of a dry run`() throws {
        let box = try Box()
        let ledger = Self.row("b", "L5") + "\n" + Self.row("a", "L2") + "\n"
        let url = try box.write(ledger, to: "l.jsonl")
        let result = PropositionsCLI.run(["ledger-order", "--jsonl", "l.jsonl", "--write", "--report", "r.json"], workingDirectory: box.url)
        #expect(result.exitCode == 2 && result.stderr.first?.contains("--report is of a dry run") == true)
        #expect(try String(contentsOf: url, encoding: .utf8) == ledger)
    }

    // MARK: overlap

    @Test func `Every record is in one list of the overlaps`() throws {
        func text(_ id: String, _ location: String, _ text: String, _ more: String = "") -> String {
            Self.row(id, location, #""text": \#(JSONValue.quoted(text))"# + (more.isEmpty ? "" : ", " + more))
        }
        let rows = [text("a", "L1", "One is odd. Two"), text("b", "L1", "Two is even."), text("c", "L3", "Three is odd."),
                    text("again", "L9", "So it is."), text("absent", "L1", "Not there."), text("old", "L1", "x", Self.retired),
                    text("half", "L1", "x", #""retired": {}"#), "[]", "// a comment",
                    text("twice", "L4", "Four is even."), text("twice", "L5", "Five is odd.")]
        let (result, report) = try run(["overlap", "--jsonl", "l.jsonl", "--tex", "main.tex"], [
            "l.jsonl": rows.joined(separator: "\n") + "\n",
            "main.tex": "One is odd. Two is even.\nSo it is. So it is.\nThree is odd.\nFour is even.\nFive is odd.\n",
        ])
        #expect(result.exitCode == 1)
        let rule = try report.rule("overlap")
        #expect(rule.examined == ["a", "b", "c", "line 10", "line 11"])
        #expect(rule.nothing.isEmpty)
        #expect(rule.skipped == [
            "again": "its text stands at main.tex:L2, main.tex:L2, and its location does not settle which",
            "absent": "its text is not in the manuscript as written", "old": "it is retired",
            "half": "it has a retired key, whose block is not well formed", "line 8": "not a JSON object",
        ])
        #expect(rule.findings == ["a error: it takes the same words as b, at main.tex:L1: Two",
                                  "b error: it takes the same words as a, at main.tex:L1: Two"])
        // The retired one is not among them: it has no text in the manuscript.
        #expect(rule.scope == ["the propositions examined, each with the others; not compared with: again, absent, half"])
        #expect(report.inputs.keys.sorted() == ["l.jsonl", "main.tex"])

        let (_, whole) = try run(["overlap", "--jsonl", "l.jsonl", "--tex", "main.tex"], [
            "l.jsonl": [rows[0], rows[2], rows[5]].joined(separator: "\n") + "\n", "main.tex": "One is odd. Two is even.\nThree is odd.\n",
        ])
        #expect(try whole.rule("overlap").scope.isEmpty)
    }

    // MARK: placement

    @Test func `Every proposition is in one list of each placement rule`() throws {
        let sections = [("intro", "introduction", "i"), ("method", "method", "m1"), ("disc", "discussion", "d1")]
            .map { #"{"id": "\#($0)", "heading": "H", "role": "\#($1)", "first_prop": "\#($2)"}"# }.joined(separator: ", ")
        let rows = [Self.row("i", "L1"), Self.row("m1", "L2", #""claim_type": "interpretation""#), Self.row("m2", "L3", #""claim_type": "claim""#),
                    Self.row("m3", "L4", #""claim_type": "guess""#), Self.row("d1", "L5"), Self.row("d2", "L6"), Self.row("d3", "L7"),
                    Self.row("d4", "L8"), Self.row("old", "L8", Self.retired), Self.row("half", "L8", #""retired": null"#)]
        var files = [
            "l.jsonl": rows.joined(separator: "\n") + "\n", "structure.json": #"{"structure_version": "2.0", "sections": [\#(sections)]}"#,
            "_meta.json": #"{"schema_version": "1.7", "profile": "empirical"}"#,
            "discourse.jsonl": [#"{"prop_id": "d1", "opens": [{"id": "h", "kind": "hypothesis"}]}"#, #"{"prop_id": "d2"}"#,
                                #"{"prop_id": "d3", "opens": 1}"#].joined(separator: "\n") + "\n",
        ]
        let command = ["placement", "--jsonl", "l.jsonl"], all = ["d1", "d2", "d3", "d4", "half", "i", "m1", "m2", "m3", "old"]
        let (_, report) = try run(command, files)
        let hypothesis = try report.rule("placement:hypothesis"), interpretation = try report.rule("placement:interpretation")
        #expect(hypothesis.units == all && interpretation.units == all)
        #expect(hypothesis.examined == ["d1", "d2"])
        #expect(hypothesis.nothing == ["i", "m1", "m2", "m3"])
        #expect(hypothesis.skipped == [
            "d3": "the opens of its discourse record is not a list of commitments", "d4": "it has no discourse record",
            "old": "it is retired", "half": "its retired block is not well formed, so its section cannot be read",
        ])
        #expect(hypothesis.findings == ["d1 warning: in the discussion section disc it opens the hypothesis h"])
        #expect(interpretation.examined == ["m1", "m2"])
        #expect(interpretation.nothing == ["i", "d1", "d2", "d3", "d4"])
        #expect(interpretation.skipped["m3"] == "its claim_type is not a value of the empirical profile")
        #expect(interpretation.findings == ["m1 warning: in the method section method it has the claim type interpretation"])
        #expect(report.inputs.keys.sorted() == ["_meta.json", "discourse.jsonl", "l.jsonl", "structure.json"])

        files["_meta.json"] = nil
        files["discourse.jsonl"] = nil
        let (_, bare) = try run(command, files)
        #expect(try bare.rule("placement:hypothesis").skipped["d1"] == "the discourse file is not there or cannot be read")
        #expect(try bare.rule("placement:hypothesis").units == all)
        #expect(try bare.rule("placement:interpretation").skipped["m1"] == "the ledger's profile is default, which has no claim type for an interpretation")
        #expect(try bare.rule("placement:interpretation").units == all)
        #expect(bare.inputs.keys.sorted() == ["l.jsonl", "structure.json"])
    }

    // MARK: the checks of a whole article

    // spec-example: check-report / a file that is not read
    @Test func `The placeholders of an article`() throws {
        let command = ["placeholders", "--tex", "m/main.tex"]
        let (_, report) = try run(command, ["m/main.tex": "a\n% {PENDING: b}\n{PENDING: c}\n\\import{x/}{y}\n\\input{s}\n", "m/s.tex": "d\n"])
        let rule = try report.rule("placeholder:left")
        #expect(rule.examined == ["article"])
        #expect(rule.scope == ["every file of the input tree, with what LaTeX prints as it is written", "in a comment, not counted: main.tex:L2"])
        #expect(rule.findings == ["article error: main.tex:L3: to be supplied: c", "article warning: not read: main.tex:L4: \\import{x/}{y}"])
        #expect(report.inputs.keys.sorted() == ["m/main.tex", "m/s.tex"])
        #expect(try run(command, ["m/main.tex": "a\n"]).report.rule("placeholder:left").findings.isEmpty)
    }

    @Test func `The working paths of an article`() throws {
        let command = ["audit", "symbols", "--manuscript-root", "m"]
        let (_, report) = try run(command, [
            "m/main.tex": "See analysis/fit.py and notes.tex.\n\\bibliography{notes.tex}\n\\subfile{part}\n", "m/notes.tex.bib": "",
        ])
        let rule = try report.rule("R1")
        #expect(rule.examined == ["article"])
        #expect(rule.scope.first == "paths that end in .py, .md, .tex, .sh, .rs, .swift, .R, .jl")
        #expect(rule.scope.last == "not reported, because it names a bibliography file: notes.tex at m/main.tex:1")
        #expect(rule.findings == ["article error: m/main.tex:1: analysis/fit.py", "article warning: not read: \\subfile{part} at m/main.tex:3"])
        #expect(report.inputs.keys.sorted() == ["m/main.tex"])
    }

    @Test func `The citations of an article`() throws {
        let command = ["audit", "citations", "--manuscript-root", "m"]
        let (_, report) = try run(command, [
            "m/main.tex": #"""
                \citep[Lemma~\texttt{main\_lemma}]{known} \cite{gone} \renewcommand{\citepunct}{;} \citepunct
                \newcommand{\src}[1]{\cite{#1}} \src{hidden} \let\olditem\bibitem
                \bibliography{refs} \addbibresource[location=remote]{https://example.org/a.bib}
                """# + "\n",
            "m/refs.bib": "@book{known, title={A}}\n@book{spare, title={B}}\n@book{no key}\n@book{open, title={C}\n",
        ])
        let labels = try report.rule("R2"), keys = try report.rule("R2-bis")
        #expect(labels.examined == ["article"] && keys.examined == ["article"])
        #expect(labels.findings == [#"article warning: m/main.tex:1: \citep[Lemma~\texttt{main\_lemma}]{known}"#])
        #expect(labels.scope == ["the notes in square brackets of 3 citation command(s), and a parenthesis that follows one",
                                 "not read as a citation, because no keys follow: \\citepunct at m/main.tex:1"])
        #expect(keys.scope == ["2 cited key(s) against 2 entries of the bibliography, and each entry against the cited keys",
                               "not read as a citation, because no keys follow: \\citepunct at m/main.tex:1",
                               "not read as an entry, because no key follows: \\bibitem at m/main.tex:2"])
        #expect(keys.findings == [
            "article error: m/main.tex:1: gone",
            "article info: m/refs.bib:2: spare (an entry that is never cited)",
            "article warning: not read: the keys given to a macro that holds \\cite at m/main.tex:2",
            "article warning: not read: the remote bibliography https://example.org/a.bib at m/main.tex:3",
            "article warning: not read: the entry at m/refs.bib:3, which has no end or no key that can be read",
            "article warning: not read: the entry at m/refs.bib:4, which has no end or no key that can be read",
        ])
        #expect(report.inputs.keys.sorted() == ["m/main.tex", "m/refs.bib"])

        let (_, all) = try run(command, ["m/main.tex": "\\nocite{*}\\bibliography{refs}\n", "m/refs.bib": "@book{spare, title={B}}\n"])
        #expect(try all.rule("R2-bis").scope.last == "every entry counts as cited: \\nocite at m/main.tex:1")
        #expect(try all.rule("R2-bis").findings.isEmpty)
        let (_, none) = try run(command, ["m/main.tex": "No citation.\n"])
        #expect(try none.rule("R2").nothing == ["article"])
        #expect(try none.rule("R2-bis").nothing == ["article"])
    }

    // spec-example: check-report / a note that is a macro's parameter
    @Test func `A note that is a macro's parameter was not read`() throws {
        let command = ["audit", "citations", "--manuscript-root", "m"]
        let (_, report) = try run(command, [
            "m/main.tex": ##"""
                \newcommand{\lem}[1]{\cite[#1]{known}} \lem{Lemma~\texttt{main\_lemma}}
                \newcommand{\both}[2]{\cite{#2} (#1)}
                \cite[no.~\#3]{known} \bibliography{refs}
                """## + "\n",
            "m/refs.bib": "@book{known, title={A}}\n",
        ])
        #expect(try report.rule("R2").examined == ["article"])
        #expect(try report.rule("R2").findings == [
            "article warning: not read: the notes given to a macro that holds \\cite at m/main.tex:1",
            "article warning: not read: the notes given to a macro that holds \\cite at m/main.tex:2",
        ])
        #expect(try report.rule("R2-bis").findings == [
            "article warning: not read: the keys given to a macro that holds \\cite at m/main.tex:2",
        ])
    }

    @Test func `A wrong format of the audit leaves the report that is there`() throws {
        let box = try Box()
        _ = try box.write("x\n", to: "main.tex")
        let command = ["audit", "symbols", "--manuscript-root", ".", "--report", "r.json"]
        #expect(PropositionsCLI.run(command, workingDirectory: box.url).exitCode == 0)
        let before = try Data(contentsOf: box.url.appendingPathComponent("r.json"))
        #expect(PropositionsCLI.run(command + ["--report-format", "xml"], workingDirectory: box.url)
            == CommandResult(stderr: ["error: --report-format is md or json"], exitCode: 2))
        #expect(try Data(contentsOf: box.url.appendingPathComponent("r.json")) == before)
    }
}
