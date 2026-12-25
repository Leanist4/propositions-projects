import Foundation
import Testing
@testable import PropositionsKit

/// `propositions flow cite-split`, `cite-works`, `cite-quotes`, `cite-apply` and `cite-report` (#145).
/// Spec: openspec/specs/flow-citations/spec.md. Every flow, work and page here is invented.
struct FlowCiteTests {
    static let flow = [
        "# A ferry timetable study: the flow", "",
        "# Section 2. Setting", "",
        "## K3 Why the timetable changed", "> point: The timetable changed because the second ferry was withdrawn.",
        "- K3.1 | question | Why did the timetable change?",
        "- K3.2 | claim | The second ferry was withdrawn in March (Harbour Office, 2025).",
        "- K3.3 | support | Two crossings are the most (Doe, 1983, Eq. 21):",
        "  one early crossing and",
        "  one evening crossing.", "",
        "# Appendix B. Proofs", "## B1 The most crossings", "> point: Two crossings a day are the most.",
        "- B1.1 | claim | One ferry runs at most two crossings a day.",
    ]
    static let sources = [
        "> version: 3", "", "# Section 2. Setting", "- K3.1 | new", "- K3.2 | cited work: harbour2025; v3: reworded (2026-12-02, version 3)",
        "- K3.3 | ledger: 0198f3a2; v2: added (2026-11-30, version 2)", "", "# Appendix B. Proofs", "- B1.1 | new",
    ]
    static let entry = "2026-12-05, version 3"

    /// The two works; the bytes of a PDF are any bytes here, and the text comes from the reader of the test.
    static let files = ["doe.pdf": Data("the bytes of doe".utf8), "harbour.pdf": Data("the bytes of harbour".utf8)]
    static let pages: [String: FlowCite.Pages] = [
        "doe.pdf": FlowCite.Pages(
            layout: ["Title page", "236\nThe most cross-\nings a ferry can run in one day is two (21) and the fare falls by \u{2212}0.45 euros", "The proof goes on over the page to a sec-"],
            order: ["Title page", "236\nThe most crossings a ferry can run in one day is two (21)", "The proof goes on over the page to a sec-", "ond ferry and its timetable. Table 3 lists the winter.\n238"]),
        "harbour.pdf": FlowCite.Pages(layout: ["left column  right column", ""], order: ["12\nThe second ferry was with-\ndrawn on 4 March.", ""]),
    ]
    static let reader: FlowCite.Reader = { url in pages[url.lastPathComponent].map { .success($0) } ?? .failure(.unreadable) }

    static let bib = """
        @string{jan = "January"}
        @article{doe-1983, author = {Doe, J{\\"o}rg and Roe, Ann}, title = {The {M}ost {Crossings of a {Ferry}} in a Day}, year = 1983, doi = {https://doi.org/10.1000/ABC.1}}
        @report{harbour, author = {{Harbour Office}}, title = "Timetables of {March}", date = {2025-03-04}}
        @book{lost2001, author = {Ann van der Berg}, title = {Lost Ferries}, year = {2001}}
        """
    static let library = """
        [{"citekey": "doe1983most", "title": "The most crossings of a ferry in a day", "date": "1983-05", "doi": ["10.1000/abc.1"], "authors": [{"key": "doe-j"}], "akashic": {"sources": ["sha256:\(FlowApprovals.sha256(files["doe.pdf"]!))"]}},
         {"citekey": "harbour2025", "title": "Timetables of March", "year": 2025, "authors": ["Harbour Office"], "akashic": {"sources": ["sha256:\(FlowApprovals.sha256(files["harbour.pdf"]!))"]}}]
        """

    static func box() throws -> FlowBox {
        let box = try FlowBox()
        try box.write(FlowCase.text(flow), to: "FLOW.md")
        try box.write(FlowCase.text(sources), to: "SOURCES.md")
        try box.write("## 2026-12-02, version 3\n\n- Author's words:\n\n## \(entry)\n\n- Author's words:\n", to: "DECISIONS.md")
        for name in ["pdf", "answers"] { try FileManager.default.createDirectory(at: box.url.appendingPathComponent(name), withIntermediateDirectories: false) }
        for (name, data) in files { try box.write(data, to: "pdf/\(name)") }
        try box.write(bib, to: "refs.bib")
        try box.write(library, to: "library.json")
        return box
    }

    static func answer(_ box: FlowBox, _ positions: String) throws -> String { "{\"flow\": \"\(try box.sha("FLOW.md"))\", \"positions\": [\(positions)]}" }

    static let section2 = """
        {"id": "K3.1", "verdict": "exempt: structure"},
        {"id": "K3.2", "verdict": "needs a place", "content": "The second ferry was withdrawn in March (Harbour Office, 2025, p. 12).",
         "citations": [{"work": "harbour2025", "quote": "The second ferry was withdrawn on 4 March", "page": 1, "printed": "12", "locator": "p. 12"}]},
        {"id": "K3.3", "verdict": "needs a place", "content": "Two crossings are the most (Doe, 1983, Eq. 21, p. 236):\\none early crossing and\\none evening crossing.",
         "citations": [{"work": "doe-1983", "quote": "the most crossings a ferry can run in one day is two", "page": 2, "printed": "236", "locator": "Eq. 21, p. 236"}],
         "missing": ["Lost (2001)"]}
        """
    static let appendix = #"{"id": "B1.1", "verdict": "weaker source", "note": "Doe says it of calm days only."}"#

    static func answered(_ box: FlowBox, section: String = section2) throws {
        try box.write(answer(box, section), to: "answers/section-2.json")
        try box.write(answer(box, appendix), to: "answers/appendix-b.json")
    }

    static func quotes(_ box: FlowBox, only: [String] = []) -> CommandResult {
        FlowRun.citeQuotes(directory: ".", works: "works.json", fulltext: "pdf", answers: "answers", sections: only, out: "results.json", workingDirectory: box.url, reader: reader)
    }

    static func ready(section: String = section2) throws -> FlowBox {
        let box = try box()
        #expect(box.run(["cite-works", "--library", "library.json", "--bib", "refs.bib", "--fulltext", "pdf", "--out", "works.json"]).exitCode == 0)
        try answered(box, section: section)
        return box
    }

    // MARK: cite-split

    // spec-example: flow-citations / the files of the readers
    @Test func `Each section with positions gets one file, with every line of a position and its sources`() throws {
        let box = try Self.box()
        let result = box.run(["cite-split", ".", "--out", "readers-in"])
        #expect(result == CommandResult(stdout: [
            "section-2.md: 3 positions; the answer goes to section-2.json", "appendix-b.md: 1 positions; the answer goes to appendix-b.json",
            "flow cite-split: version 3, 4 positions in 2 files",
        ], exitCode: 0))
        let text = try box.text("readers-in/section-2.md")
        #expect(text.contains("- K3.3 | support | Two crossings are the most (Doe, 1983, Eq. 21):\n  one early crossing and\n  one evening crossing.\n  = sources: ledger: 0198f3a2; v2: added (2026-11-30, version 2)\n"), "\(text)")
        #expect(text.contains("FLOW.md: \(try box.sha("FLOW.md"))") && text.contains("> point: The timetable changed"))
        #expect(box.run(["cite-split", ".", "--out", "readers-in"]).stderr == ["flow cite-split: readers-in is there already and is not an empty directory"])
    }

    // MARK: cite-works

    // spec-example: flow-citations / how a full text finds its entries
    @Test func `A full text is matched by its bytes, and an entry by its DOI or its title and year`() throws {
        let box = try Self.box()
        let result = box.run(["cite-works", "--library", "library.json", "--bib", "refs.bib", "--fulltext", "pdf", "--out", "works.json"])
        #expect(result.stdout == [
            "file\tcitekey\tbib key\tauthor\tyear\ttitle",
            "doe.pdf\tdoe1983most\tdoe-1983\tDoe\t1983\tThe Most Crossings of a Ferry in a Day",
            "harbour.pdf\tharbour2025\tharbour\tHarbour Office\t2025\tTimetables of March",
            "-\t-\tlost2001\tvan der Berg\t2001\tLost Ferries",
            "flow cite-works: 2 full texts, 3 entries in the bibliography, 1 of them without a full text, 0 not matched",
        ], "\(result)")
        #expect(result.exitCode == 0)
        // One changed byte, and no entry holds the file.
        try box.write("other bytes", to: "pdf/doe.pdf")
        let other = box.run(["cite-works", "--library", "library.json", "--bib", "refs.bib", "--fulltext", "pdf"])
        #expect(other.exitCode == 1 && other.stdout.contains("not matched | doe.pdf: no entry of the library holds this file"), "\(other.stdout)")
        #expect(box.run(["cite-works", "--library", "library.json", "--bib", "refs.bib", "--fulltext", "pdf", "--out", "works.json"]).exitCode == 2)
    }

    @Test(arguments: [
        ("Doe, John and Roe, A.", "Doe"), ("John Doe", "Doe"), ("Ann van der Berg", "van der Berg"), ("{World Health Organization}", "World Health Organization"),
        ("M{\\\"u}ller, K.", "Muller"), ("{\\O}rsted, H. C.", "Orsted"),
    ])
    func `The family name of the first author is read without markup`(author: String, family: String) {
        #expect(BibFile.Record(key: "k", fields: ["author": author]).firstFamily == family)
    }

    @Test func `Nested braces do not let one entry take the fields of the next`() {
        let records = BibFile.records(Array("@book{a, title = {One {two {three}}}, note = \"x {\"} y\" # jan}\n@book{b, title = {Next}, year = {1999}}"))
        #expect(records.map(\.key) == ["a", "b"] && records.last?.year == "1999" && records.first?.fields["note"] == "x {\"} yjan", "\(records)")
    }

    // MARK: cite-quotes

    // spec-example: flow-citations / where a quotation is
    @Test(arguments: [
        ("a ferry can run in one day is two", 2, "on the page"),
        ("THE MOST CROSSINGS a ferry can run", 2, "on the page"),
        ("goes on over the page to a second ferry", 3, "on the page"),
        ("a ferry can run in one day is two", 3, "on page 2"),
        ("a ferry can run in one day is three", 2, "not found"),
        ("falls by -0.45 euros", 2, "on the page"),
        ("falls by 0.45 euros", 2, "not found"),
        ("0.45 euros", 2, "the quotation is too short to look for"),
        ("ings a ferry can run in one day", 2, "not found"),
        ("one day is two (21) and the fare falls by -0.4", 2, "not found"),
        ("run in one day is two, and the fare", 2, "not found"),
        ("is two", 2, "the quotation is too short to look for"),
        ("a ferry can run in one day is two", 9, "the file has 4 pages"),
    ])
    func `A quotation is looked for on its page, in both ways of reading it`(quote: String, page: Int, expected: String) throws {
        let position = #"{"id": "B1.1", "verdict": "complete", "citations": [{"work": "doe1983most", "quote": "\#(quote)", "page": \#(page)}]}"#
        let box = try Self.ready()
        try box.write(Self.answer(box, position), to: "answers/appendix-b.json")
        let result = Self.quotes(box, only: ["appendix-b"])
        #expect(try box.text("results.json").contains("\"result\": \"\(expected)\""), "\(result)")
        #expect(result.exitCode == (expected == "on the page" ? 0 : 1))
        #expect(result.stdout.contains { $0.hasPrefix("citation | B1.1 | doe1983most, page \(page) | \(expected)") } == (expected != "on the page"), "\(result.stdout)")
    }

    // spec-example: flow-citations / the place printed in the text
    @Test func `The place printed in the text is compared with the page of the quotation`() throws {
        func run(_ locator: String, printed: String, extra: String = "") throws -> [String] {
            let box = try Self.ready()
            let position = #"{"id": "B1.1", "verdict": "needs a place", "content": "One ferry runs at most two crossings a day (Doe, 1983, \#(locator)).", "citations": [{"work": "doe1983most", "quote": "ferry and its timetable. Table 3 lists", "page": 4, "printed": "\#(printed)", "locator": "\#(locator)"}\#(extra)]}"#
            try box.write(Self.answer(box, position), to: "answers/appendix-b.json")
            return Self.quotes(box, only: ["appendix-b"]).stdout
        }
        #expect(try run("Table 3, p. 238", printed: "238").count == 1)
        #expect(try run("Table 4, p. 238", printed: "238").first == "citation | B1.1 | doe1983most, page 4 | on the page; Table 4 is not on the page")
        #expect(try run("pp. 238-239", printed: "238").first == "citation | B1.1 | doe1983most, page 4 | on the page; no quotation is given from page 239")
        let second = #", {"work": "doe1983most", "quote": "a ferry can run in one day is two", "page": 2, "printed": "235"}"#
        #expect(try run("p. 238", printed: "238", extra: second).contains { $0.hasPrefix("pages | doe1983most | the printed page less the page of the file is not one number: ") })
    }

    // spec-example: flow-citations / answers that are taken and refused
    @Test func `Only finished answers about the present text are taken`() throws {
        let box = try Self.ready()
        try FileManager.default.moveItem(at: box.url.appendingPathComponent("answers/appendix-b.json"), to: box.url.appendingPathComponent("answers/appendix-b.json.partial"))
        #expect(Self.quotes(box) == CommandResult(stderr: ["flow cite-quotes: appendix-b: the reader has not finished: appendix-b.json.partial is there"], exitCode: 2))
        try FileManager.default.removeItem(at: box.url.appendingPathComponent("answers/appendix-b.json.partial"))
        #expect(Self.quotes(box) == CommandResult(stderr: ["flow cite-quotes: appendix-b: no answer appendix-b.json"], exitCode: 2))
        try box.write(#"{"flow": "0", "positions": []}"#, to: "answers/appendix-b.json")
        #expect(Self.quotes(box).stderr == ["flow cite-quotes: appendix-b.json: flow is not the SHA-256 of FLOW.md as it is now: the answer is about another text"])
        try box.write(Self.answer(box, #"{"id": "B1.1", "verdict": "fine"}, {"id": "K3.1", "verdict": "complete"}"#), to: "answers/appendix-b.json")
        #expect(Self.quotes(box).stderr == ["flow cite-quotes: appendix-b.json: B1.1: \"fine\" is not one of the nine verdicts", "flow cite-quotes: appendix-b.json: K3.1: no position of appendix-b"])
        #expect(try !box.names().contains("results.json"))
        // A verdict that a work supports the position rests on a quotation of it.
        for (missing, shown) in [(#"Lost (2001)\nZed (1990)"#, #"Lost (2001)\\u{A}Zed (1990)"#), ("Lost (2001); Zed (1990)", "Lost (2001); Zed (1990)")] {
            try box.write(Self.answer(box, "{\"id\": \"B1.1\", \"verdict\": \"no source\", \"missing\": [\"\(missing)\"]}"), to: "answers/appendix-b.json")
            #expect(Self.quotes(box).stderr == ["flow cite-quotes: appendix-b.json: B1.1: missing holds \"\(shown)\", with a semicolon, a line break or another character that cannot stand in a source line"])
        }
        for verdict in ["complete", "needs a citation"] {
            let content = verdict == "complete" ? "" : #", "content": "One ferry runs at most two crossings a day (Doe, 1983).""#
            try box.write(Self.answer(box, "{\"id\": \"B1.1\", \"verdict\": \"\(verdict)\"\(content)}"), to: "answers/appendix-b.json")
            #expect(Self.quotes(box).stderr == ["flow cite-quotes: appendix-b.json: B1.1: \"\(verdict)\" says that a work supports the position, and needs a citation with a quotation"])
        }
        try box.write(Self.answer(box, #"{"id": "B1.1", "verdict": "no source", "verdict": "exempt: structure"}"#), to: "answers/appendix-b.json")
        #expect(Self.quotes(box).stderr == ["flow cite-quotes: appendix-b.json: the key \"verdict\" is written twice in one object"])
        #expect(try !box.names().contains("results.json"))
    }

    @Test func `The results of other sections are not lost`() throws {
        let box = try Self.ready()
        #expect(Self.quotes(box).exitCode == 0)
        let before = try box.text("results.json")
        #expect(Self.quotes(box, only: ["appendix-b"]) == CommandResult(stderr: ["flow cite-quotes: results.json holds the results of section-2 too, which would be lost: leave out --section, or give another --out"], exitCode: 2))
        #expect(try box.text("results.json") == before)
    }

    /// The first line of the results of one answer for `B1.1`.
    static func first(_ position: String, works: ((String) -> String)? = nil) throws -> String {
        let box = try ready()
        if let works { try box.write(works(box.text("works.json")), to: "works.json") }
        try box.write(answer(box, position), to: "answers/appendix-b.json")
        return quotes(box, only: ["appendix-b"]).stdout.first ?? ""
    }

    @Test func `A minus sign counts at the beginning of a line too`() {
        let pages = FlowCite.Pages(layout: ["the fare falls by\n\u{2212}0.45 euros in 5-10 of the years"], order: [])
        #expect(pages.holds(FlowCite.plain("falls by -0.45 euros"), on: 1) && !pages.holds(FlowCite.plain("falls by 0.45 euros"), on: 1))
        #expect(pages.holds(FlowCite.plain("in 5\u{2013}10 of the"), on: 1) && !pages.holds(FlowCite.plain("in 510 of the years"), on: 1))
    }

    @Test func `The printed page is the number on the page of the file`() throws {
        let position = #"{"id": "B1.1", "verdict": "complete", "citations": [{"work": "doe-1983", "quote": "a ferry can run in one day is two", "page": 2, "printed": "PRINTED"}]}"#
        #expect(try Self.first(position.replacingOccurrences(of: "PRINTED", with: "236")).hasPrefix("flow cite-quotes: "))
        #expect(try Self.first(position.replacingOccurrences(of: "PRINTED", with: "23")) == "citation | B1.1 | doe-1983, page 2 | on the page; the number 23 is not printed on the page, nor the next number on the page beside it")
        // A page without a number, beside one that has the next.
        let pages = FlowCite.Pages(layout: ["The first page", "Journal of Ferries   237", "- 238 -"], order: [])
        // The number of all pages is not that of the page.
        let headed = FlowCite.Pages(layout: ["Ferries   Page 3 of 12", "4/12\nThe text."], order: [])
        #expect(headed.isPrinted("3", on: 1) && !headed.isPrinted("12", on: 1) && headed.isPrinted("4", on: 2) && !headed.isPrinted("12", on: 2))
        #expect(pages.isPrinted("236", on: 1) && pages.isPrinted("237", on: 2) && pages.isPrinted("238", on: 3) && !pages.isPrinted("235", on: 1) && !pages.isPrinted("236", on: 3))
    }

    @Test func `A place in the text that no locator gives is named`() throws {
        let position = #"{"id": "B1.1", "verdict": "needs a citation", "content": "One ferry runs at most two crossings a day (Doe, 1983, Table 3, p. 238).", "citations": [{"work": "doe-1983", "quote": "ferry and its timetable. Table 3 lists", "page": 4, "printed": "238", "locator": "Table 3"}]}"#
        #expect(try Self.first(position) == "content | B1.1 | Page 238 is in no locator")
        #expect(try Self.first(position.replacingOccurrences(of: #""locator": "Table 3""#, with: #""locator": "Table 3, p. 23""#)).hasPrefix(#"citation | B1.1 | doe-1983, page 4 | on the page; the place "Table 3, p. 23" is not in the content"#))
        let two = position.replacingOccurrences(of: "Table 3, p. 238", with: "Table 3; Zed, 1990")
        #expect(try Self.first(two) == "content | B1.1 | (Zed, 1990) cites a work without a quotation")
        #expect(try Self.first(two.replacingOccurrences(of: #""content":"#, with: #""missing": ["Zed (1990)"], "content":"#)).hasPrefix("flow cite-quotes: "))
        // The year alone does not say which work is missing.
        #expect(try Self.first(two.replacingOccurrences(of: #""content":"#, with: #""missing": ["Lost (1990)"], "content":"#)) == "content | B1.1 | (Zed, 1990) cites a work without a quotation")
        // A page given for one work says nothing about the page of another.
        let shared = #"{"id": "B1.1", "verdict": "needs a citation", "content": "One ferry runs at most two crossings a day (Doe, 1983, p. 12; Harbour Office, 2025, p. 12).", "citations": [{"work": "doe-1983", "quote": "ferry and its timetable. Table 3 lists", "page": 4}, {"work": "harbour", "quote": "The second ferry was withdrawn on 4 March", "page": 1, "printed": "12", "locator": "p. 12"}]}"#
        #expect(try Self.first(shared) == "content | B1.1 | Page 12 is in no locator")
        // The place of another work, and a place of a kind that is not compared.
        let other = position.replacingOccurrences(of: "(Doe, 1983, Table 3, p. 238)", with: "(Doe, 1983; Harbour Office, 2025, Table 3)")
        #expect(try Self.first(other) == #"citation | B1.1 | doe-1983, page 4 | on the page; the place "Table 3" does not stand with the author and the year of the work"#)
        let section = position.replacingOccurrences(of: "Table 3, p. 238", with: "Section 3").replacingOccurrences(of: #""locator": "Table 3""#, with: #""locator": "Section 3""#)
        #expect(try Self.first(section) == #"citation | B1.1 | doe-1983, page 4 | on the page; the place "Section 3" holds more than pages and numbered things such as tables, which are all that is checked; the author adds any other place, such as a section or a chapter, with flow:flow-revise"#)
    }

    @Test func `Two full texts of one work are told apart by the file`() throws {
        let position = #"{"id": "B1.1", "verdict": "complete", "citations": [{"work": "doe-1983", "quote": "a ferry can run in one day is two", "page": 2}]}"#
        let second: (String) -> String = { $0.replacingOccurrences(of: "\"works\": [", with: "\"works\": [{\"file\": \"preprint.pdf\", \"sha256\": \"0\", \"citekey\": \"doe1983most\", \"bibkey\": \"doe-1983\"},") }
        #expect(try Self.first(position, works: second) == "citation | B1.1 | doe-1983, page 2 | more than one full text or work of that name: file has to say which")
        #expect(try Self.first(position.replacingOccurrences(of: #""page": 2"#, with: #""page": 2, "file": "doe.pdf""#), works: second).hasPrefix("flow cite-quotes: "))
    }

    @Test func `A page number written as a number, and null for what is not known, are taken`() throws {
        let position = #"{"id": "B1.1", "verdict": "complete", "note": null, "citations": [{"work": "doe-1983", "quote": "a ferry can run in one day is two", "page": 2, "printed": 236, "locator": null, "file": null}]}"#
        #expect(try Self.first(position).hasPrefix("flow cite-quotes: "))
        #expect(try Self.first(position.replacingOccurrences(of: "236", with: "true")).isEmpty)
    }

    // MARK: places and works

    @Test(arguments: [
        ("p. 236", ["Page 236"], []), ("pp. 236, 240", ["Page 236", "Page 240"], []), ("pp. 236-238", ["Page 236", "Page 238"], []),
        ("Tables 3 and 4", ["Table 3", "Table 4"], []), ("Tables 3-5, p. xii", ["Table 3", "Table 4", "Table 5", "Page xii"], []),
        ("Eq. (21)", ["Equation 21"], []), ("Theorem B.1", ["Theorem b.1"], []), ("Theorems B.1-B.3", ["Theorem b.1", "Theorem b.3"], ["b.1-b.3"]), ("p. 236 ff.", ["Page 236"], ["ff"]), ("chap. 4", [], ["chap", "4"]), ("p.", [], ["p"]),
    ] as [(String, [String], [String])])
    func `A place is read whole, and what is none is named`(locator: String, places: [String], other: [String]) {
        let found = FlowCite.places(in: locator, lists: true)
        #expect(found.places.map(\.shown) == places && found.other == other, "\(found)")
    }

    @Test func `A numbered thing is found on a page by its whole word`() {
        let theorem = FlowCite.Place(kind: "theorem", number: "3"), table = FlowCite.Place(kind: "table", number: "4")
        #expect(!FlowCite.stands(theorem, on: ["the 3 groups"]) && FlowCite.stands(theorem, on: ["THEOREM 3. Two crossings"]))
        #expect(FlowCite.stands(table, on: ["Tables 3 and 4 list"]) && !FlowCite.stands(table, on: ["Table 3, 4 ferries"]) && !FlowCite.stands(table, on: ["Table 4.1"]))
        #expect(FlowCite.stands(table, on: ["TABLE IV"]) && !FlowCite.stands(table, on: ["TABLE VI"]))
        #expect(FlowCite.stands(FlowCite.Place(kind: "figure", number: "2a"), on: ["Fig. 2 shows"]) && !FlowCite.stands(FlowCite.Place(kind: "table", number: "2a"), on: ["Table 2 shows"]))
    }

    static let doe = FlowCite.Work(file: "doe.pdf", bibkey: "doe-1983", author: "Doe", year: "1983", authors: ["Doe", "Roe"])
    static let harbour = FlowCite.Work(file: "harbour.pdf", bibkey: "harbour", author: "Harbour Office", year: "2025", authors: ["Harbour Office"])

    // spec-example: flow-citations / what a citation may add
    @Test(arguments: [
        ("as shown (Doe, 1983).", "as shown (Doe, 1983, p. 236).", true),
        ("as Doe (1983) shows.", "as Doe (1983, p. 236) shows.", true),
        ("as shown.", "as shown (see Doe & Roe, 1983a, p. 236; Harbour Office, 2025).", true),
        ("as shown (Doe, 1983).", "as shown (Doe, 1983, pp. 236, 240).", false),
        ("as shown (Doe, 1983).", "as shown (Doe, 1983, p. 23).", false),
        ("as shown (Doe, 1983, Table 3).", "as shown (Doe, 1983, Tables 3 and 4).", false),
        ("as shown (Doe, 1983).", "as shown (Doe, 1983, p. 236; Zed, 1990).", false),
        ("as shown (Doe, 1983).", "as shown (Doe, 1983, p. 236; Zed, 1983).", false),
        ("as shown.", "as shown (Harbour Office, 2025, p. 236).", false),
        ("as shown (Doe, 1983).", "as shown (Doe, 1983, p. 236, on calm days).", false),
        ("as shown.", "as shown (p. 236).", false),
        // A sign is no word, and it changes a number.
        ("Doe (1983) finds a fall (b = 0.45).", "Doe (1983, p. 236) finds a fall (b = \u{2212}0.45).", false),
        ("Doe (1983) uses f(x).", "Doe (1983, p. 236) uses f(-x).", false),
        ("Doe (1983) finds it (p < .05).", "Doe (1983, p. 236) finds it (p !< .05).", false),
        ("a fall (b = 0.45, Doe, 1983).", "a fall (b = \u{2212}0.45, Doe, 1983, p. 236).", false),
        ("a fall (b = 45, Doe, 1983).", "a fall (b = .45, Doe, 1983, p. 236).", false),
        ("a fall (b = 0.45).", "a fall (b = 0.45, Doe, 1983, p. 236).", true),
        ("as shown (Doe, 1983, 236 days).", "as shown (Doe, 1983, p. 236 days).", false),
        // One year, with its first author.
        ("as shown.", "as shown (Doe, 1983a, 1983b).", false),
        ("as shown (Doe, 1983).", "as shown (Doe, 1983, p. 236, 1983b).", false),
        ("Doe's rule was confirmed.", "Doe's rule was confirmed (Roe, 1983).", false),
        ("Doe and Roe prove it.", "Doe and Roe (1983, p. 236) prove it.", true),
        ("as shown.", "as shown (J. Doe & A. Roe, 1983).", true),
        // A parenthesis without its partner hides nothing after it.
        ("in (0, 1] as shown (Doe, 1983).", "in (0, 1] as shown (Doe, 1983, p. 236).", true),
        ("in (0, 1] as shown (Doe, 1983).", "in (0, 1] as shown (Doe, 1983, p. 99).", false),
    ])
    func `Only what a quotation stands for is added`(old: String, new: String, taken: Bool) {
        let citations: [(work: FlowCite.Work, locator: String?)] = [(Self.doe, "p. 236"), (Self.harbour, nil)]
        #expect(FlowCite.unchecked(old: old, new: new, citations: citations, works: [Self.doe, Self.harbour]).isEmpty == taken)
    }

    @Test(arguments: [
        ("Doe (1983)", true), ("Doe and Roe (1979, 1983)", true), ("as he does in 1983", false), ("Does (1983)", false), ("Doe (1990) and Zed (1983)", false),
        ("Harbour Office (2025) and 1983", false),
    ])
    func `A work is cited by its author as a whole word and by the year after it`(text: String, cited: Bool) {
        #expect(FlowCite.cited(Self.doe, in: FlowCite.tokens(Array(text)), works: [Self.doe, Self.harbour]).isEmpty != cited)
    }

    @Test func `An entry with another DOI is another work, also under one title and year`() {
        let bib = BibFile.records(Array("@article{a, title = {Ferries}, year = 1983, doi = {10.1000/other}}\n@article{b, title = {Boats}, year = 1983}"))
        let library = FlowCite.library(#"[{"citekey": "one", "title": "Ferries", "year": 1983, "doi": ["10.1000/one"], "sources": ["sha256:1"]}, {"citekey": "two", "title": "Boats", "year": 1983, "doi": ["10.1000/two"], "sources": ["sha256:2"]}]"#)
        let table = FlowCite.works(files: [("1.pdf", "1"), ("2.pdf", "2")], library: library ?? [], bib: bib)
        #expect(table.works.map(\.bibkey) == [nil, "b", "a"])
        #expect(table.problems == ["one: a has its title, and another DOI", "one: not in the bibliography of the article"])
    }

    @Test func `A program that does not end is ended`() {
        #expect(FlowCite.output(of: ["sleep", "30"], within: 1) == .failure(.slow))
        #expect(FlowCite.output(of: ["printf", "page"], within: 30) == .success(Data("page".utf8)))
        #expect(FlowCite.output(of: ["no-program-of-this-name"], within: 30) == .failure(.noProgram))
    }

    @Test func `A changed answer is named when the results are made again`() throws {
        let box = try Self.ready()
        #expect(Self.quotes(box) == CommandResult(stdout: ["flow cite-quotes: version 3, 4 positions, 2 quotations: 2 on the page"], exitCode: 0))
        try box.write(Self.answer(box, #"{"id": "B1.1", "verdict": "no source", "note": "none at hand"}"#), to: "answers/appendix-b.json")
        #expect(Self.quotes(box).stdout.prefix(2) == ["changed | appendix-b.json is not the answer that was taken before", "changed | B1.1 | weaker source -> no source"])
        try box.write("{}", to: "results.json")
        #expect(Self.quotes(box).exitCode == 2)
        #expect(try box.text("results.json") == "{}")
    }

    // MARK: cite-apply

    // spec-example: flow-citations / what only adds to a citation
    @Test(arguments: [
        ("as shown (1983, Eq. 21).", "as shown (1983, Eq. 21, p. 236).", true),
        ("as shown.", "as shown (Doe, 1983).", true),
        ("as shown (Doe, 1983).", "as shown (Doe, 1983; Roe, 1990, p. 4).", true),
        ("as shown (1983).", "as shown (1983, p. 236).", true),
        ("as shown (1983).", "as was shown (1983).", false),
        ("as shown (1983, p. 236).", "as shown (1983).", false),
        ("as shown (p. 23).", "as shown (p. 236).", false),
        ("it is not shown.", "it is (not) shown.", false),
        ("as shown.", "as shown (Doe, 1983", false),
        ("as shown (Doe).", "as proved (Doe).", false),
        ("in (0, 1] so.", "in (0, 1] so.", true),
        ("in (0, 1] so.", "in (0, 1] so (Doe, 1983).", true),
        ("in (0, 1] so.", "in (0, 1, 2] so.", false),
        ("in (0, 1] so.", "in (0, 1] so).", false),
    ])
    func `Only additions inside parentheses are taken`(old: String, new: String, adds: Bool) {
        #expect(FlowCite.addsOnly(old, new) == adds)
    }

    // spec-example: flow-citations / the lines after a citation is added
    @Test func `A decided citation is added to the two files with its tag, and nothing else changes`() throws {
        let box = try Self.ready()
        #expect(Self.quotes(box).exitCode == 0)
        try box.write(#"{"apply": ["K3.2", "K3.3"]}"#, to: "decisions.json")
        let arguments = ["cite-apply", ".", "--results", "results.json", "--decisions", "decisions.json"]
        let before = try box.text("FLOW.md")
        let dry = box.run(arguments)
        #expect(dry.exitCode == 0 && dry.stdout.last == "flow cite-apply: 2 positions changed, 0 left as they are; dry run: nothing was written", "\(dry)")
        #expect(try box.text("FLOW.md") == before)
        let written = box.run(arguments + ["--entry", Self.entry, "--write"])
        #expect(written.exitCode == 0, "\(written)")
        let flow = try box.text("FLOW.md").split(separator: "\n", omittingEmptySubsequences: false).map(String.init), old = before.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        #expect(zip(old, flow).filter { $0 != $1 }.map(\.1) == [
            "- K3.2 | claim | The second ferry was withdrawn in March (Harbour Office, 2025, p. 12).",
            "- K3.3 | support | Two crossings are the most (Doe, 1983, Eq. 21, p. 236):",
        ])
        let sources = try box.text("SOURCES.md")
        #expect(sources.contains("- K3.2 | cited work: harbour2025; cited work: harbour, p. 12; v3: reworded (2026-12-02, version 3) and citation added (2026-12-05, version 3)\n"), "\(sources)")
        #expect(sources.contains("- K3.3 | ledger: 0198f3a2; cited work: doe-1983, Eq. 21, p. 236; cited work: Lost (2001), not read in full; v2: added (2026-11-30, version 2); v3: citation added (2026-12-05, version 3)\n"), "\(sources)")
        #expect(box.run(["check", "."]).exitCode == 0)
        // The results are about the text before the change.
        #expect(box.run(arguments).stderr == ["flow cite-apply: the results are about another FLOW.md or SOURCES.md: run cite-quotes again"])
    }

    // spec-example: flow-citations / decisions that are refused
    @Test func `Every changed content is decided, and a content that does more than add is refused`() throws {
        let rewritten = Self.section2.replacingOccurrences(of: "The second ferry was withdrawn in March (Harbour Office, 2025, p. 12).", with: "The ferry was withdrawn in March (Harbour Office, 2025, p. 12).")
        let box = try Self.ready(section: rewritten.replacingOccurrences(of: "can run in one day is two", with: "can run in one week is two"))
        _ = Self.quotes(box)
        func decide(_ text: String) throws -> [String] {
            try box.write(text, to: "decisions.json")
            return box.run(["cite-apply", ".", "--results", "results.json", "--decisions", "decisions.json"]).stderr
        }
        #expect(try decide(#"{"apply": ["K3.2"]}"#) == ["flow cite-apply: K3.3: not decided", "flow cite-apply: K3.2: the content does more than add inside parentheses"])
        #expect(try decide(#"{"apply": ["K3.3"], "leave": [{"id": "K3.2"}]}"#) == ["flow cite-apply: K3.2: left without a reason in why", "flow cite-apply: K3.3: 1 of its 1 quotations are not on their page, or their place does not agree: not found"])
        #expect(try decide(#"{"apply": [], "leave": [{"id": "K3.2", "why": "reworded"}, {"id": "K3.3", "why": "another edition"}]}"#).isEmpty)
        let entry = box.run(["cite-apply", ".", "--results", "results.json", "--decisions", "decisions.json", "--write", "--entry", "2026-12-09, version 3"])
        #expect(entry == CommandResult(stderr: ["flow cite-apply: DECISIONS.md holds no entry headed 2026-12-09, version 3"], exitCode: 2))
    }

    @Test func `A work without a quotation is not written, and one the content does not cite is named`() throws {
        func dry(_ from: String, _ to: String) throws -> CommandResult {
            let box = try Self.ready(section: Self.section2.replacingOccurrences(of: from, with: to))
            _ = Self.quotes(box)
            try box.write(#"{"apply": ["K3.2"], "leave": [{"id": "K3.3", "why": "later"}]}"#, to: "decisions.json")
            return box.run(["cite-apply", ".", "--results", "results.json", "--decisions", "decisions.json"])
        }
        #expect(try dry("2025, p. 12)", "2025, p. 12; Zed, 1990)") == CommandResult(stderr: ["flow cite-apply: K3.2: (Zed, 1990) belongs to no work with a quotation that was found"], exitCode: 2))
        let second = #""locator": "p. 12"}, {"work": "doe-1983", "quote": "a ferry can run in one day is two", "page": 2}"#
        let result = try dry(#""locator": "p. 12"}"#, second)
        #expect(result.exitCode == 1 && result.stdout.first == "not recorded | K3.2 | doe-1983: the content does not cite it by its first author and year", "\(result)")
        #expect(result.stdout.contains("sources | K3.2 | cited work: harbour2025; cited work: harbour, p. 12; v3: reworded (2026-12-02, version 3)"), "\(result)")
    }

    @Test func `Two works of one author and year are told apart by the file the reader names`() throws {
        let box = try Self.ready()
        let twin: (String) -> String = { $0.replacingOccurrences(of: "\"works\": [", with: "\"works\": [{\"citekey\": \"doe1983other\", \"bibkey\": \"doe-1983b\", \"author\": \"Doe\", \"year\": \"1983\"},") }
        try box.write(twin(box.text("works.json")), to: "works.json")
        try box.write(#"{"apply": ["K3.3"], "leave": [{"id": "K3.2", "why": "later"}]}"#, to: "decisions.json")
        let arguments = ["cite-apply", ".", "--results", "results.json", "--decisions", "decisions.json"]
        #expect(Self.quotes(box).exitCode == 0)
        #expect(box.run(arguments) == CommandResult(stderr: ["flow cite-apply: K3.3: doe-1983, doe-1983b have one author and year, and the content does not say which it cites: give file, the name of the PDF the quotation is from, in the citation of the reader's answer, and run cite-quotes again"], exitCode: 2))
        try Self.answered(box, section: Self.section2.replacingOccurrences(of: #""work": "doe-1983","#, with: #""work": "doe-1983", "file": "doe.pdf","#))
        _ = Self.quotes(box)
        let result = box.run(arguments)
        #expect(result.exitCode == 1 && result.stdout.first == "not told apart | K3.3 | doe-1983, doe-1983b: one author and year; the file of the quotation says doe-1983", "\(result)")
    }

    @Test func `A decision of the author that is still open is named`() throws {
        let box = try Self.box()
        try box.write(FlowCase.text(Self.sources).replacingOccurrences(of: "- K3.3 | ledger: 0198f3a2;", with: "- K3.3 | ledger: 0198f3a2; author to decide;"), to: "SOURCES.md")
        #expect(box.run(["cite-works", "--library", "library.json", "--bib", "refs.bib", "--fulltext", "pdf", "--out", "works.json"]).exitCode == 0)
        try Self.answered(box)
        _ = Self.quotes(box)
        try box.write(#"{"apply": ["K3.2", "K3.3"]}"#, to: "decisions.json")
        let result = box.run(["cite-apply", ".", "--results", "results.json", "--decisions", "decisions.json"])
        #expect(result.exitCode == 1 && result.stdout.filter { $0.hasPrefix("still open | ") } == ["still open | K3.3 | its source line holds author to decide: take the words out with flow:flow-revise when this citation is the author's decision"], "\(result)")
    }

    @Test func `Nothing is written when nothing changes, and neither file when one cannot be`() throws {
        let box = try Self.ready()
        #expect(Self.quotes(box).exitCode == 0)
        let before = try [box.text("FLOW.md"), box.text("SOURCES.md")], names = try box.names()
        func apply(_ decisions: String, _ steps: FlowWriteSteps) throws -> CommandResult {
            try box.write(decisions, to: "decisions.json")
            return FlowRun.citeApply(directory: ".", results: "results.json", decisions: "decisions.json", entry: Self.entry, write: true, workingDirectory: box.url, steps: steps)
        }
        let none = try apply(#"{"apply": [], "leave": [{"id": "K3.2", "why": "later"}, {"id": "K3.3", "why": "later"}]}"#, .system)
        #expect(none.exitCode == 0 && none.stdout.last == "flow cite-apply: 0 positions changed, 2 left as they are; nothing to write", "\(none)")
        var steps = FlowWriteSteps.system
        steps.rename = { from, to in to.hasSuffix("/FLOW.md") ? false : FlowWriteSteps.system.rename(from, to) }
        #expect(try apply(#"{"apply": ["K3.2", "K3.3"]}"#, steps) == CommandResult(stderr: ["flow cite-apply: not written: FLOW.md cannot be written; SOURCES.md was put back"], exitCode: 2))
        #expect(try [box.text("FLOW.md"), box.text("SOURCES.md")] == before)
        #expect(try Set(box.names()) == Set(names + ["decisions.json"]))
    }

    // MARK: cite-report

    // spec-example: flow-citations / the parts of the report
    @Test func `The report gives the author what to look at first`() throws {
        let box = try Self.ready()
        _ = Self.quotes(box)
        let report = box.run(["cite-report", "--results", "results.json"])
        #expect(report.stdout.filter { $0.hasPrefix("## ") } == ["## Positions that say more than their source", "## Not checked against a full text", "## Each position", "## Each citation", "## Works"])
        #expect(report.exitCode == 1)
        for line in ["| B1.1 | Doe says it of calm days only. |", "| K3.3 | Lost (2001) | not read in full |", "| B1.1 |  | weaker source, without a quotation |", "| harbour | Harbour Office | 2025 | Timetables of March |",
                     "| K3.3 | doe-1983 | 2 | 236 | Eq. 21, p. 236 | on the page |"] {
            #expect(report.stdout.contains(line), "\(report.stdout)")
        }
    }

    // MARK: the program and the specification

    static let hasPdftotext = ProcessInfo.processInfo.environment["PATH"]?.split(separator: ":").contains { FileManager.default.isExecutableFile(atPath: "\($0)/pdftotext") } ?? false

    /// Poppler is not on every machine; the other tests give the pages themselves.
    @Test(.enabled(if: hasPdftotext)) func `The pages of a real PDF are read`() throws {
        let box = try FlowBox()
        func page(_ text: String) -> String { "BT /F1 12 Tf 72 720 Td (\(text)) Tj ET" }
        let contents = [page("The first page holds the title."), page("The second ferry was withdrawn in March.")]
        var pdf = "%PDF-1.4\n1 0 obj <</Type/Catalog/Pages 2 0 R>> endobj\n2 0 obj <</Type/Pages/Kids[3 0 R 4 0 R]/Count 2>> endobj\n"
        for (index, content) in contents.enumerated() {
            pdf += "\(3 + index) 0 obj <</Type/Page/Parent 2 0 R/MediaBox[0 0 612 792]/Contents \(5 + index) 0 R/Resources<</Font<</F1 7 0 R>>>>>> endobj\n"
            pdf += "\(5 + index) 0 obj <</Length \(content.utf8.count)>> stream\n\(content)\nendstream endobj\n"
        }
        pdf += "7 0 obj <</Type/Font/Subtype/Type1/BaseFont/Helvetica>> endobj\ntrailer <</Root 1 0 R/Size 8>>\n%%EOF\n"
        let file = try box.write(Data(pdf.utf8), to: "-ferry.pdf")
        let pages = try FlowCite.pdftotext(file).get()
        #expect(pages.count == 2 && pages.holds(FlowCite.plain("second ferry was withdrawn"), on: 2) && !pages.holds(FlowCite.plain("second ferry was withdrawn"), on: 1))
        try box.write("no PDF", to: "other.pdf")
        #expect(FlowCite.pdftotext(box.url.appendingPathComponent("other.pdf")) == .failure(.unreadable))
    }

    // spec-example: flow-citations / the nine verdicts
    @Test func `The nine verdicts are those of the specification`() throws {
        let rows = try SecondReading.specExample("flow-citations", "the nine verdicts")
        #expect(rows == FlowCite.verdicts.map { ["`\($0.name)`", $0.meaning] })
    }
}
