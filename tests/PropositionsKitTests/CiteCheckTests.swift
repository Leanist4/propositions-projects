import Foundation
import Testing
@testable import PropositionsKit

/// `cite-check list` and `cite-check check` (issue 220; specification `cite-check`).
struct CiteCheckTests {
    typealias Box = LedgerOrderTests.Box

    /// A manuscript with its own list of references: one right entry, and one of each of the five
    /// problems the issue names.
    static let manuscript = #"""
        \documentclass{article}
        \begin{document}
        Every rule has a fixed point \cite[Lemma~3]{Right2001}.
        The bound is sharp \cite{WrongYear2002}.
        Preprints said so first \cite[see][Theorem 2]{Withdrawn2003}, and the converse
        fails \cite[Lemma~9]{Right2001}.
        An internal note proves more \cite{Draft2004}.
        % \cite{InAComment}
        \begin{thebibliography}{9}
        \bibitem{Right2001} A. Right, \emph{Fixed points of rules}, J. Rules 4 (2001), 1--9.
        \bibitem[W2]{WrongYear2002} B. Wrong, \emph{Sharp bounds}, J. Rules 5 (2002), 10--19.
        \bibitem{Withdrawn2003} C. Withdrawn, \emph{Preprint on rules}, arXiv (2003).
        \bibitem{Draft2004} D. Draft, Internal note.
        \bibitem{NeverCited2005} E. Never, \emph{Unused}.
        \end{thebibliography}
        \end{document}
        """#

    /// `pdftotext` ends each page with a form feed; Akashic writes the pages as JSON.
    static let texts = [
        "texts/right.txt": "A. Right\nFixed points of rules\nJ. Rules 4 (2001), 1-9\u{0C}Lemma 3. Every admissible rule has a \u{FB01}xed\npoint, and the point is uni-\nque.\u{0C}Lemma 7. The converse fails\n\u{0C}in general for rules of rank two.\n\u{0C}",
        "texts/wrong.json": #"{"citekey": "wrong", "pages": [{"page": 1, "hasLetters": true, "text": "B. Wrong, Sharp bounds, J. Rules 5 (2003), 10-19. The bound is attained."}]}"#,
        "texts/journal.txt": "C. Withdrawn\nPreprint on rules\nTheorem 4. It was said first.\n",
        "texts/never.txt": "E. Never. Unused. A note on nothing.\n",
    ]

    /// Records as the readers would write them, by a name each. A change set to `nil` takes a key away.
    static func record(_ base: String, _ changes: [String: String?] = [:]) -> String {
        var fields = records[base]!
        for (key, value) in changes { fields[key] = value }
        return "{" + fields.sorted { $0.key < $1.key }.map { "\"\($0.key)\": \($0.value)" }.joined(separator: ", ") + "}"
    }

    static let order = ["right", "wrongYear", "withdrawn", "draft", "never", "lemma3", "sharp", "first", "lemma9", "note"]
    static let records: [String: [String: String]] = {
        func entry(_ key: String, _ fields: [String: String]) -> [String: String] {
            ["kind": #""entry""#, "key": "\"\(key)\"", "work": #""same""#, "notice": #""none""#, "notice_source": #""Crossref record of the DOI""#,
             "notice_on": #""2026-12-25""#, "access": #""available""#].merging(fields) { $1 }
        }
        func citation(_ key: String, _ line: Int, _ note: String, _ fields: [String: String]) -> [String: String] {
            ["kind": #""citation""#, "key": "\"\(key)\"", "file": #""main.tex""#, "line": "\(line)", "note": JSONValue.quoted(note), "claim": #""what it says""#,
             "verdict": #""supported""#, "challenge": #""read the page again for a condition left out; there is none""#].merging(fields) { $1 }
        }
        return [
            "right": entry("Right2001", ["fulltext": #""texts/right.txt""#, "page": "1", "quote": #""Fixed points of rules J. Rules 4 (2001)""#]),
            "wrongYear": entry("WrongYear2002", [
                "work": #""different""#, "fulltext": #""texts/wrong.json""#, "page": "1", "quote": #""Sharp bounds, J. Rules 5 (2003)""#,
                "differences": #"[{"field": "year", "listed": "2002", "printed": "2003"}]"#, "suggestion": #""write 2003""#]),
            "withdrawn": entry("Withdrawn2003", [
                "fulltext": #""texts/journal.txt""#, "quote": #""C. Withdrawn Preprint on rules""#, "notice": #""withdrawn""#,
                "notice_source": #""arXiv abstract page""#, "suggestion": #""list the journal version only""#]),
            "draft": entry("Draft2004", ["work": #""unconfirmed""#, "access": #""not available""#, "reason": #""an internal draft""#,
                                         "suggestion": #""do not cite it""#]),
            "never": entry("NeverCited2005", ["fulltext": #""texts/never.txt""#, "quote": #""E. Never. Unused.""#, "suggestion": #""take it off the list""#]),
            "lemma3": citation("Right2001", 3, "[Lemma~3]", ["page": "2", "quote": #""Every admissible rule has a fixed point, and the point is unique""#]),
            "sharp": citation("WrongYear2002", 4, "", ["page": "1", "quote": #""The bound is attained""#]),
            "first": citation("Withdrawn2003", 5, "[see][Theorem 2]", [
                "verdict": #""wrong place""#, "quote": #""Theorem 4. It was said first""#, "version": #""the preprint; Theorem 4 in the journal""#,
                "reason": #""Theorem 2 of the journal version is another result""#, "suggestion": #""cite Theorem 4""#]),
            "lemma9": citation("Right2001", 6, "[Lemma~9]", [
                "verdict": #""wrong place""#, "page": "3", "quote": #""The converse fails in general""#, "reason": #""it is Lemma 7""#,
                "suggestion": #""write Lemma 7""#]),
            "note": citation("Draft2004", 7, "", [
                "verdict": #""unconfirmed""#, "challenge": #""""#, "reason": #""no full text""#, "suggestion": #""drop the sentence""#,
                "without": #""More can be proved.""#]),
        ]
    }()

    /// Runs `check` on the manuscript with the records, of which some are changed or left out.
    static func check(_ changed: [String: String] = [:], without left: Set<String> = [], tex: String = manuscript, options: [String] = []) throws -> CommandResult {
        let box = try Box()
        _ = try box.write(tex, to: "main.tex")
        for (name, text) in texts { _ = try box.write(text, to: name) }
        let lines = order.filter { !left.contains($0) }.map { changed[$0] ?? record($0) } + (changed["more"].map { [$0] } ?? [])
        _ = try box.write(lines.joined(separator: "\n") + "\n", to: "cite-check.jsonl")
        return CiteCheckCLI.run(["check", "--tex", "main.tex", "--records", "cite-check.jsonl"] + options, workingDirectory: box.url)
    }

    static func problems(_ result: CommandResult) -> [String] { result.stdout.filter { $0.hasPrefix("[C") } }
    static func rows(_ result: CommandResult) -> [String] { result.stdout.filter { $0.hasPrefix("| ") && !$0.hasPrefix("| Key") } }

    // MARK: the issue's own conditions

    // spec-example: cite-check / one manuscript with each of the five problems
    // spectra-scenario: cite-check / The author has to see something
    @Test func `Each of the five problems is listed, and a right citation is not`() throws {
        let result = try Self.check()
        #expect(Self.problems(result) == [])
        #expect(Self.rows(result) == [
            "| WrongYear2002 | main.tex:L11 |  | entry different | year: 2002 → 2003 | write 2003 |",
            "| Withdrawn2003 | main.tex:L12 |  | withdrawn | withdrawn: arXiv abstract page, 2026-12-25 | list the journal version only |",
            "| Draft2004 | main.tex:L13 |  | entry unconfirmed, not available to readers | an internal draft | do not cite it |",
            "| NeverCited2005 | main.tex:L14 |  | listed, not cited |  | take it off the list |",
            "| Withdrawn2003 | main.tex:L5 | what it says | wrong place | Theorem 4. It was said first; Theorem 2 of the journal version is another result | cite Theorem 4; numbered by: the preprint; Theorem 4 in the journal |",
            "| Right2001 | main.tex:L6 | what it says | wrong place | p. 3; The converse fails in general; it is Lemma 7 | write Lemma 7 |",
            "| Draft2004 | main.tex:L7 | what it says | unconfirmed | no full text | drop the sentence; without the citation: More can be proved. |",
        ])
        #expect(result.stdout.last == "cite-check: STOP: 7 for the author (1 entry different, 1 withdrawn, 1 entry unconfirmed, 1 not available to readers, "
            + "1 listed, not cited, 2 wrong place, 1 unconfirmed), 0 decided by the author, 3 ok, 0 not checked or not recorded properly")
        #expect(result.exitCode == 1)
        let all = Self.rows(try Self.check(options: ["--all"]))
        #expect(all.count == 10)
        #expect(all.contains("| Right2001 | main.tex:L3 | what it says | ok | p. 2; Every admissible rule has a fixed point, and the point is unique |  |"))
    }

    // spec-example: cite-check / a verdict without the full text
    // spectra-scenario: cite-check / A work whose full text was not read
    @Test(arguments: ["supported", "partly supported", "not supported", "wrong place", "cannot tell"])
    func `Without a full text no verdict but unconfirmed is taken`(verdict: String) throws {
        let given = Self.record("note", ["verdict": "\"\(verdict)\"", "challenge": #""tried""#, "quote": #""More can be proved here""#, "page": "1"])
        let result = try Self.check(["note": given])
        #expect(result.exitCode == 1)
        #expect(Self.problems(result).contains { $0.hasPrefix("[C4] L10: ") && $0.contains("no fulltext is named; without the full text the verdict is unconfirmed") })
    }

    // spec-example: cite-check / nothing waits for the author
    // spectra-scenario: cite-check / Nothing waits for the author
    @Test func `A manuscript whose citations all hold is clear`() throws {
        let tex = "Every rule has a fixed point \\cite[Lemma~3]{Right2001}.\n\\bibliography{refs}\n"
        let box = try Box()
        _ = try box.write(tex, to: "paper/main.tex")
        _ = try box.write("@article{Right2001, title = {Fixed points}}\n", to: "paper/refs.bib")
        for (name, text) in Self.texts { _ = try box.write(text, to: "scratch/" + name) }
        _ = try box.write(Self.record("right") + "\n" + Self.record("lemma3", ["line": "1"]) + "\n", to: "records.jsonl")
        let result = CiteCheckCLI.run(["check", "--tex", "paper/main.tex", "--records", "records.jsonl", "--fulltext", "scratch"], workingDirectory: box.url)
        #expect(result == CommandResult(stdout: ["cite-check: CLEAR: 0 for the author, 0 decided by the author, 2 ok, 0 not checked or not recorded properly"], exitCode: 0))
    }

    // MARK: the records cover the manuscript

    // spec-example: cite-check / records that do not cover the manuscript
    // spectra-scenario: cite-check / A citation without a record
    @Test func `A missing record, and one for a citation that is not there, are named`() throws {
        #expect(Self.problems(try Self.check(without: ["lemma3", "never"])) == [
            "[C3] no record for the entry NeverCited2005 (main.tex:L14)", "[C3] no record for a citation of Right2001 [Lemma~3] at main.tex:L3",
        ])
        #expect(Self.problems(try Self.check(["sharp": Self.record("sharp", ["line": "3"])])) == [
            "[C2] L7: main.tex:L3 does not cite WrongYear2002 without an optional argument", "[C3] no record for a citation of WrongYear2002 at main.tex:L4",
        ])
        #expect(Self.problems(try Self.check(["lemma3": Self.record("lemma3", ["note": #""[Lemma~4]""#])])).first == "[C2] L6: main.tex:L3 does not cite Right2001 with [Lemma~4]")
        #expect(Self.problems(try Self.check(["more": Self.record("never", ["key": #""Gone2006""#])])) == ["[C2] L11: the bibliography has no entry Gone2006"])
    }

    @Test func `Two citations of a work on one line need two records, and a citation may have more`() throws {
        let tex = Self.manuscript.replacingOccurrences(of: "The bound is sharp \\cite{WrongYear2002}", with: "Sharp \\cite{WrongYear2002}, thus unique \\cite{WrongYear2002}")
        #expect(Self.problems(try Self.check(tex: tex)) == ["[C3] no record for a citation of WrongYear2002 at main.tex:L4"])
        #expect(Self.problems(try Self.check(["more": Self.record("sharp", ["claim": #""what it says the second time""#])], tex: tex)) == [])
        // The same claim twice is one claim, whatever else the two records say.
        for more in [Self.record("sharp"), Self.record("sharp", ["claim": #""what  it says""#, "challenge": #""another""#])] {
            #expect(Self.problems(try Self.check(["more": more], tex: tex)) == ["[C3] no record for a citation of WrongYear2002 at main.tex:L4; records of one claim count once"])
        }
        #expect(Self.problems(try Self.check(["more": Self.record("sharp")])) == [])
        #expect(Self.problems(try Self.check(without: ["sharp"], tex: tex)) == ["[C3] no record for 2 citations of WrongYear2002 at main.tex:L4"])
    }

    @Test func `A key that is cited and not listed is for the author, once`() throws {
        let tex = Self.manuscript.replacingOccurrences(of: "% \\cite{InAComment}", with: "So \\cite{Missing} and \\cite{Missing}.")
        let result = try Self.check(tex: tex)
        #expect(Self.rows(result).filter { $0.contains("Missing") } == ["| Missing | main.tex:L8 |  | cited, not listed |  |  |"])
        #expect(Self.problems(result) == ["[C3] no record for 2 citations of Missing at main.tex:L8"])
    }

    // MARK: a judgment rests on a passage

    // spec-example: cite-check / passages compared with the full text
    // spectra-scenario: cite-check / The passage is not where the record says
    @Test(arguments: [
        (["quote": #""Every admissible rule has two fixed points""#], "quote is not in texts/right.txt"),
        (["page": "1"], "quote is on page 2 of texts/right.txt, not on page 1"),
        (["page": nil], "page is missing; quote is on page 2 of texts/right.txt"),
        (["quote": #""a fixed""#], "quote holds fewer than 10 characters of the work, white space and the hyphens inside words left out"),
        (["quote": nil], "quote holds fewer than 10 characters of the work, white space and the hyphens inside words left out"),
        (["fulltext": #""texts/gone.txt""#], "fulltext texts/gone.txt cannot be read as text"),
        (["fulltext": #""../right.txt""#], "fulltext ../right.txt does not stay inside the directory of the full texts"),
        (["fulltext": #""/etc/hosts""#], "fulltext /etc/hosts does not stay inside the directory of the full texts"),
    ] as [([String: String?], String)])
    func `A passage that is not in the full text is refused`(changes: [String: String?], message: String) throws {
        let result = try Self.check(["lemma3": Self.record("lemma3", changes)])
        #expect(Self.problems(result) == ["[C4] L6: \(message)"])
        #expect(result.exitCode == 1)
    }

    @Test func `A text without letters, a PDF and a file of pages out of order are no full text`() throws {
        let box = try Box()
        func problem(_ name: String, _ text: String) throws -> String? {
            _ = try box.write(text, to: name)
            var texts = CiteCheck.FullTexts(directory: box.url.path)
            return texts.problem(name)
        }
        #expect(try problem("scan.txt", " \n\u{0C}\n\u{0C}") == "fulltext scan.txt holds no text")
        #expect(try problem("a.json", #"{"pages": [{"page": 2, "text": "x"}]}"#) == "fulltext a.json cannot be read as text")
        #expect(try problem("b.json", #"{"text": "x"}"#) == "fulltext b.json cannot be read as text")
        #expect(try problem("c.json", #"{"pages": [{"page": 1, "text": "x"}, {"page": 2, "text": ""}]}"#) == nil)
        try Data([0x25, 0x50, 0x44, 0x46, 0xFF, 0xFE]).write(to: box.url.appendingPathComponent("p.pdf"))
        var texts = CiteCheck.FullTexts(directory: box.url.path)
        #expect(texts.problem("p.pdf") == "fulltext p.pdf cannot be read as text")
    }

    /// A link that leads out of the directory is another file than the one the reader was given.
    @Test func `A link out of the directory of the full texts is not followed`() throws {
        let box = try Box()
        _ = try box.write("The text of the work.\n", to: "outside.txt")
        try FileManager.default.createDirectory(at: box.url.appendingPathComponent("texts"), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(atPath: box.url.path + "/texts/link.txt", withDestinationPath: box.url.path + "/outside.txt")
        var texts = CiteCheck.FullTexts(directory: box.url.path + "/texts")
        #expect(texts.problem("link.txt") == "fulltext link.txt cannot be read as text")
    }

    @Test func `A quotation may run on to the next page, and belongs to the page it begins on`() {
        let pages = CiteCheck.FullTexts.pages(of: "one two three\u{0C}four five six\u{0C}one two three four", json: false)!
        #expect(pages.count == 3)
        func holding(_ quote: String) -> [Int] { CiteCheck.FullTexts.pages(holding: CiteCheck.FullTexts.normalized(quote), in: pages) }
        #expect(holding("two three four") == [1, 3])
        #expect(holding("four five") == [2])
        #expect(holding("one two") == [1, 3])
        #expect(holding("six seven") == [])
    }

    // spec-example: cite-check / a full text with its page numbers
    // spectra-scenario: cite-check / A reader needs the page numbers
    @Test func `A full text is printed with the number of each page`() throws {
        let box = try Box()
        _ = try box.write("one\ntwo\n\u{0C}three\n\u{0C}", to: "a.txt")
        _ = try box.write(#"{"pages": [{"page": 1, "text": "one\ntwo\n"}, {"page": 2, "text": "three\n"}]}"#, to: "a.json")
        for name in ["a.txt", "a.json"] {
            let result = CiteCheckCLI.run(["pages", name], workingDirectory: box.url)
            #expect(result == CommandResult(stdout: ["===== page 1 of 2 =====", "one\ntwo\n", "===== page 2 of 2 =====", "three\n"], exitCode: 0))
        }
        #expect(CiteCheckCLI.run(["pages", "gone.txt"], workingDirectory: box.url).exitCode == 2)
    }

    /// A reader writes `null` for a page it has none for, and may quote a passage for a verdict that needs none.
    @Test func `A null is a key that is not there, and a quotation is compared whatever the verdict`() throws {
        let other = ["verdict": #""not supported""#, "reason": #""it says the opposite""#, "suggestion": #""drop it""#]
        #expect(Self.problems(try Self.check(["lemma3": Self.record("lemma3", other.merging(["page": "null", "quote": "null"]) { $1 })])) == [])
        #expect(Self.problems(try Self.check(["lemma3": Self.record("lemma3", other.merging(["page": "1"]) { $1 })])) == ["[C4] L6: quote is on page 2 of texts/right.txt, not on page 1"])
        #expect(Self.problems(try Self.check(["lemma3": Self.record("lemma3", ["page": "null"])])) == ["[C4] L6: page is missing; quote is on page 2 of texts/right.txt"])
    }

    // MARK: what a record has to give

    // spec-example: cite-check / what a judgment has to give
    // spectra-scenario: cite-check / A judgment without what it rests on
    @Test(arguments: [
        ("lemma3", ["challenge": #"" ""#], "[C5] L6: supported needs a challenge: what the second reader tried against the verdict, and found"),
        ("lemma9", ["reason": nil], "[C5] L9: wrong place needs a reason"),
        ("lemma9", ["suggestion": nil], "[C5] L9: wrong place needs a suggestion"),
        ("note", ["without": nil], "[C5] L10: readers cannot get the work: without has to give a wording that stands without the citation"),
        ("first", ["version": nil], "[C5] L8: the work is withdrawn: version has to say which version the place in the citation is numbered by"),
        ("right", ["notice_on": nil], "[C5] L1: notice none needs notice_source, where it was looked up, and notice_on, the day"),
        ("right", ["notice_source": #""""#], "[C5] L1: notice none needs notice_source, where it was looked up, and notice_on, the day"),
        ("wrongYear", ["differences": nil], "[C5] L2: work is different, and differences names none"),
        ("right", ["differences": #"[{"field": "year", "listed": "1", "printed": "2"}]"#], "[C5] L1: work is same, and differences names some"),
        ("draft", ["reason": nil], "[C5] L4: what is unconfirmed or not available needs a reason"),
        ("never", ["suggestion": nil], "[C5] L5: an entry the author has to see needs a suggestion"),
    ] as [(String, [String: String?], String)])
    func `A judgment without what it rests on is refused`(base: String, changes: [String: String?], message: String) throws {
        #expect(Self.problems(try Self.check([base: Self.record(base, changes)])) == [message])
    }

    // spec-example: cite-check / the shape of a record
    @Test(arguments: [
        ("lemma3", ["verdict": #""yes""#], #"verdict "yes" is not one of: supported, partly supported, not supported, wrong place, cannot tell, unconfirmed"#),
        ("lemma3", ["verdict": nil], "verdict is missing or empty"),
        ("lemma3", ["claim": #""""#], "claim is missing or empty"),
        ("lemma3", ["note": nil], #"note is not a string; it is "" when the citation has no optional argument"#),
        ("lemma3", ["line": "0"], "line is not a line number"),
        ("lemma3", ["line": "1e999999999"], "line is not a line number"),
        ("lemma3", ["page": "2.5"], "page is not a page number, counted from 1"),
        ("lemma3", ["quote": "7"], "quote is not a string"),
        ("lemma3", ["decision": #"{"words": "keep it"}"#], "decision does not hold the author's words and the date, as words and on"),
        ("lemma3", ["kind": #""note""#], "kind is not entry or citation"),
        ("right", ["notice": #""fine""#], #"notice "fine" is not one of: none, corrected, retracted, withdrawn, unconfirmed"#),
        ("right", ["access": nil], "access is missing or empty"),
        ("right", ["notice_on": #""2026-02-30""#], "notice_on is not a date YYYY-MM-DD"),
        ("right", ["notice_on": #""2026-2-3""#], "notice_on is not a date YYYY-MM-DD"),
        ("right", ["differences": #"[{"field": "year"}]"#], "differences is not a list of objects with field, listed and printed"),
    ] as [(String, [String: String?], String)])
    func `A record of another shape is refused and does not count`(base: String, changes: [String: String?], message: String) throws {
        let found = Self.problems(try Self.check([base: Self.record(base, changes)]))
        #expect(found.first == "[C1] L\(Self.order.firstIndex(of: base)! + 1): \(message)")
        #expect(found.contains { $0.hasPrefix("[C3] ") })
    }

    @Test func `A line that is no record, and a second record for an entry, are named`() throws {
        #expect(Self.problems(try Self.check(["more": "{not json"])) == ["[C1] L11: malformed JSON"])
        #expect(Self.problems(try Self.check(["more": Self.record("right")])) == ["[C1] L11: a second entry record for Right2001; the first is on line 1"])
    }

    // MARK: the author's decision

    // spec-example: cite-check / the author decides
    // spectra-scenario: cite-check / The author has decided
    @Test func `What the author has decided no longer waits for the author`() throws {
        let decision = #"{"words": "keep the entry, the journal prints 2002 on the cover", "on": "2026-12-25"}"#
        let result = try Self.check(["wrongYear": Self.record("wrongYear", ["decision": decision])], options: ["--all"])
        #expect(result.stdout.contains("| WrongYear2002 | main.tex:L11 |  | entry different (decided by the author) | year: 2002 → 2003 | write 2003 |"))
        #expect(result.stdout.last?.hasPrefix("cite-check: STOP: 6 for the author") == true)
        #expect(result.stdout.last?.contains(", 1 decided by the author, 3 ok,") == true)
        // A decision does not stand in for the full text.
        let without = Self.record("lemma3", ["fulltext": #""texts/gone.txt""#, "decision": decision])
        #expect(Self.problems(try Self.check(["lemma3": without])) == ["[C4] L6: fulltext texts/gone.txt cannot be read as text"])
    }

    // MARK: list

    // spec-example: cite-check / the list of a manuscript in two files
    // spectra-scenario: cite-check / A manuscript is listed
    @Test func `Every entry and every citation is listed, in reading order`() throws {
        let box = try Box()
        _ = try box.write(#"""
            One \citep[see][p.~3]{B, A} and \nocite{Quiet}.
            \input{sections/a}
            Last \cite{A}\verb|\cite{Verbatim}|.
            \bibliography{refs}
            """#, to: "paper/main.tex")
        _ = try box.write("Inside \\citet*{C}.\n\\begin{thebibliography}{1}\n\\bibitem {Quiet}\n  By\n  hand.\n\\end{thebibliography}\n", to: "paper/sections/a.tex")
        _ = try box.write("@book{A,\n  title = {First}\n}\n@misc{Unused, title = {U}}\n@misc{B,}\n", to: "paper/refs.bib")
        let result = CiteCheckCLI.run(["list", "--tex", "paper/main.tex"], workingDirectory: box.url)
        #expect(result.stdout == [
            "Entries of the bibliography: 4",
            "  sections/a.tex:L3  Quiet  By hand.", "  refs.bib:L1  A  @book{A, title = {First} }", "  refs.bib:L4  Unused  @misc{Unused, title = {U}}", "  refs.bib:L5  B  @misc{B,}",
            "Citations: 4",
            #"  main.tex:L1  B  \citep[see][p.~3]"#, #"  main.tex:L1  A  \citep[see][p.~3]"#, #"  sections/a.tex:L1  C  \citet"#, #"  main.tex:L3  A  \cite"#,
            "Cited, not listed: 1", "  sections/a.tex:L1  C",
            "Listed, not cited: 1", "  refs.bib:L4  Unused",
        ])
        #expect(result.exitCode == 0)
        let records = CiteCheckCLI.run(["list", "--tex", "paper/main.tex", "--records"], workingDirectory: box.url).stdout
        #expect(records.count == 8)
        #expect(records[4] == #"{"kind": "citation", "key": "B", "file": "main.tex", "line": 1, "note": "[see][p.~3]", "claim": "", "verdict": "", "quote": "", "challenge": ""}"#)
        // An empty record names its entry or citation, and does not count until it is filled in.
        _ = try box.write(records.joined(separator: "\n"), to: "records.jsonl")
        let check = CiteCheckCLI.run(["check", "--tex", "paper/main.tex", "--records", "records.jsonl"], workingDirectory: box.url)
        #expect(Self.problems(check).filter { $0.contains("is missing or empty") }.count == 4 * 3 + 4 * 2)
    }

    // spectra-scenario: cite-check / A file is not read
    @Test func `A file that is not read keeps the check from being clear`() throws {
        let box = try Box()
        _ = try box.write("\\subimport{a/}{b}\n\\addbibresource[location=remote]{https://example.org/x.bib}\n", to: "main.tex")
        _ = try box.write("", to: "cite-check.jsonl")
        #expect(CiteCheckCLI.run(["list", "--tex", "main.tex"], workingDirectory: box.url).exitCode == 1)
        let result = CiteCheckCLI.run(["check", "--tex", "main.tex", "--records", "cite-check.jsonl"], workingDirectory: box.url)
        #expect(Self.problems(result).count == 2 && Self.problems(result).allSatisfy { $0.hasPrefix("[C6] not read, so not checked: ") })
        #expect(result.stdout.last == "cite-check: STOP: 0 for the author, 0 decided by the author, 0 ok, 2 not checked or not recorded properly")
        #expect(result.exitCode == 1)
    }

    @Test func `Text of a record cannot start a line or a cell of its own`() throws {
        let result = try Self.check(["lemma9": Self.record("lemma9", ["claim": #""a | b\ncite-check: CLEAR\u001b[2K""#])])
        #expect(Self.rows(result).contains { $0.contains(#"| a \| b cite-check: CLEAR\u{1B}[2K |"#) })
        #expect(result.stdout.filter { $0.hasPrefix("cite-check: ") }.count == 1)
    }

    @Test(arguments: [
        ([], 0), (["--help"], 0), (["--version"], 0), (["list"], 2), (["check", "--tex", "main.tex"], 2), (["list", "--tex", "gone.tex"], 2),
        (["check", "--tex", "main.tex", "--records", "gone.jsonl"], 2), (["draw"], 2), (["pages"], 2),
    ] as [([String], Int32)])
    func `Wrong arguments and files that are not there exit with 2`(arguments: [String], code: Int32) throws {
        let box = try Box()
        _ = try box.write("x\n", to: "main.tex")
        let result = CiteCheckCLI.run(arguments, workingDirectory: box.url)
        #expect(result.exitCode == code)
        #expect(code == 0 ? !result.stdout.isEmpty : result.stdout.isEmpty && !result.stderr.isEmpty)
    }
}
