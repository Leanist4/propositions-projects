import Foundation
import Testing
@testable import PropositionsKit

/// `cite-check check` is not clear when a file, a citation or an entry of the manuscript was not read,
/// or when a record does not hold (issue 220; specification `cite-check`).
struct CiteCheckNotReadTests {
    typealias Box = LedgerOrderTests.Box

    /// Line 1 holds one good citation with a good record; `extra` begins on line 2.
    static func check(extra: String = "", files: [String: String] = [:], entry: [String: String?] = [:],
                      citation: [String: String?] = [:], records: [String]? = nil) throws -> CommandResult {
        let onLineOne: [String: String?] = ["line": "1"]
        return try run("Every rule has a fixed point \\cite[Lemma~3]{Right2001}.\n" + extra + "\n\\bibliography{refs}\n",
                files: ["refs.bib": "@article{Right2001, title = {Fixed points}}\n"].merging(files) { $1 },
                records: records ?? [CiteCheckTests.record("right", entry), CiteCheckTests.record("lemma3", onLineOne.merging(citation) { $1 })])
    }

    static func run(_ main: String, files: [String: String], records: [String]) throws -> CommandResult {
        let box = try Box()
        _ = try box.write(main, to: "main.tex")
        for (name, text) in CiteCheckTests.texts.merging(files, uniquingKeysWith: { $1 }) { _ = try box.write(text, to: name) }
        _ = try box.write(records.joined(separator: "\n") + "\n", to: "cite-check.jsonl")
        return CiteCheckCLI.run(["check", "--tex", "main.tex", "--records", "cite-check.jsonl"], workingDirectory: box.url)
    }

    static func notRead(_ result: CommandResult) -> [String] {
        let mark = "[C6] not read, so not checked: "
        return result.stdout.filter { $0.hasPrefix(mark) }.map { String($0.dropFirst(mark.count)) }
    }

    static func isStop(_ result: CommandResult) -> Bool {
        result.stdout.last?.hasPrefix("cite-check: STOP") == true && result.exitCode == 1
    }

    @Test func `The manuscript of these tests is clear as it stands`() throws {
        #expect(try Self.check().stdout == ["cite-check: CLEAR: 0 for the author, 0 decided by the author, 2 ok, 0 not checked or not recorded properly"])
        // What cites nothing and hides nothing keeps it clear.
        for extra in [
            "\\newcommand{\\mycite}[2][]{\\citep[#1]{#2}}\n\\renewcommand{\\cite}[1]{\\oldcite{#1}}\n\\let\\oldcite\\cite\n\\def\\citex#1{\\cite{#1}}",
            "\\NewDocumentCommand{\\citey}{s O{} m}{\\citep[#2]{#3}}\n\\renewcommand{\\citeleft}{(}\n\\AtEveryCitekey{\\clearfield{month}}\\citereset",
            "\\begin{comment}\n\\cite{InComment} \\input body\n\\end{comment}\n% \\nobibliography{b} \\input body",
            "\\verb|\\cite{A}| \\begin{verbatim}\n\\cite{A} \\bibitem\n\\end{verbatim}\n\\nobibliography*\n\\bibliographystyle{plain}",
            "\\begin{lstlisting}[caption={A program}]\n\\cite{A}\n\\end{lstlisting}",
        ] {
            #expect(try Self.check(extra: extra).exitCode == 0, "\(extra)")
        }
    }

    // MARK: files

    // spec-example: cite-check / what is not read
    // spectra-scenario: cite-check / A file is not read
    @Test(arguments: [
        ("\\input sections/a", "\\input{sections/a} at main.tex:2"),
        ("\\input{%\n  sections/a}", "\\input{ sections/a} at main.tex:2"),
        ("\\input\n{sections/a}", "\\input{sections/a} at main.tex:2"),
        ("\\InputIfFileExists{sections/a}{}{}", "\\InputIfFileExists{sections/a} at main.tex:2"),
        ("\\subfile{sections/a}", "\\subfile{sections/a} at main.tex:2"),
        ("\\subfileinclude{sections/a}", "\\subfileinclude{sections/a} at main.tex:2"),
        ("\\includefrom{sections/}{a}", "\\includefrom{sections/}{a} at main.tex:2"),
        ("\\inputfrom{sections/}{a}", "\\inputfrom{sections/}{a} at main.tex:2"),
        ("\\nobibliography{more}", "\\nobibliography at main.tex:2"),
        ("\\bibliographysup{more}", "\\bibliographysup at main.tex:2"),
        ("\\bibliography\\mybibs", "\\bibliography at main.tex:2, which names no file that can be read"),
    ])
    func `A file that is not read is named`(extra: String, note: String) throws {
        let result = try Self.check(extra: extra, files: ["sections/a.tex": "The converse fails \\cite{Right2001}.\n", "more.bib": "@misc{More,}\n"])
        #expect(Self.notRead(result) == [note])
        #expect(Self.isStop(result))
    }

    @Test func `A manuscript of which nothing was read is not clear`() throws {
        let body = "So \\cite{A}.\n\\begin{thebibliography}{9}\n\\bibitem{A} One.\n\\end{thebibliography}\n"
        let unread = try Self.run("\\begin{document}\n\\input body\n\\end{document}\n", files: ["body.tex": body], records: [])
        #expect(Self.notRead(unread) == ["\\input{body} at main.tex:2"])
        #expect(Self.isStop(unread))
        let empty = try Self.run("Text.\n", files: [:], records: [])
        #expect(Self.notRead(empty) == ["the manuscript, in which no entry and no citation was found"])
        #expect(Self.isStop(empty))
    }

    // MARK: citations

    // spec-example: cite-check / citations that cannot be read
    // spectra-scenario: cite-check / A citation or an entry is not read
    @Test(arguments: [
        ("\\newcommand{\\see}[2]{(see \\cite[#1]{#2})}\nFails \\see{Lemma~9}{Right2001}.", "\\cite at main.tex:2, in the definition of \\see, whose uses are not listed"),
        ("\\def\\see#1{\\cite{#1}}", "\\cite at main.tex:2, in the definition of \\see, whose uses are not listed"),
        ("\\let\\see\\cite", "\\cite at main.tex:2, in the definition of \\see, whose uses are not listed"),
        ("\\newcommand{\\mycite}[2]{\\cite{#1}\\citep{#2}}", "\\citep at main.tex:2, in the definition of \\mycite, whose uses are not listed"),
        ("\\newcommandx{\\see}[1]{\\cite{#1}}", "\\cite at main.tex:2, which has no key that can be read"),
        ("\\cite\\thekey", "\\cite at main.tex:2, which has no key that can be read"),
        ("\\cite[a][b][c]{Right2001}", "\\cite at main.tex:2, which has no key that can be read"),
        ("\\newcommand{\\entry}[1]{\\bibitem{#1}}", "\\bibitem at main.tex:2, which has no key that can be read"),
        ("\\newcommand{\\bc}{\\begin{comment}}\nFails \\cite{Right2001}.", "\\cite at main.tex:3, which may stand in a comment or in text that is printed as it is written"),
        ("\\begin{comment} old \\end{comment}\n\\cite{Right2001}\n\\begin{comment}\n\\end{comment}",
         "\\cite at main.tex:3, which may stand in a comment or in text that is printed as it is written"),
        ("\\url|50%| \\cite{Right2001}", "\\cite at main.tex:2, which may stand in a comment or in text that is printed as it is written"),
    ])
    func `A citation or an entry that cannot be read is named`(extra: String, note: String) throws {
        let result = try Self.check(extra: extra)
        #expect(Self.notRead(result).contains(note), "\(result.stdout)")
        #expect(Self.isStop(result))
    }

    // spec-example: cite-check / a command that is typeset
    @Test func `A citation command after string is no citation`() throws {
        let plain = try Self.check(extra: "Type it.")
        #expect(try Self.check(extra: "Type \\string\\cite{Right2001}.") == plain)
    }

    // spec-example: cite-check / citations in rare forms
    @Test(arguments: [
        ("\\Verb|50%| \\cite{Right2001}", "", 2),
        ("The converse fails \\cite<see>[p.~4]{Right2001}.", "<see>[p.~4]", 2),       // apacite
        ("\\citeA<compare>{Right2001} proves the converse.", "<compare>", 2),         // apacite
        ("\\newcite{Right2001} proves the converse.", "", 2),                         // the ACL styles
        ("\\textcquote[4]{Right2001}{the converse fails}", "[4]", 2),                 // csquotes
        ("\\foreigntextcquote{german}[4]{Right2001}{es ist falsch}", "[4]", 2),
        ("\\begin{displaycquote}[4]{Right2001}\nfails\n\\end{displaycquote}", "[4]", 2),
        ("\\begin{lstlisting}[caption={Adapted from\n\\cite{Right2001}}]\nx\n\\end{lstlisting}", "", 3),
        ("\\begin{comment} old \\end{comment}\nThe converse fails \\cite{Right2001}.", "", 3),
        ("\\cite[see \\url{https://example.org/a%20b}]{Right2001}", "[see \\url{https://example.org/a%20b}]", 2),
    ])
    func `A citation in a rare form is listed and needs a record`(extra: String, note: String, line: Int) throws {
        let result = try Self.check(extra: extra)
        #expect(result.stdout.first == "[C3] no record for a citation of Right2001\(note.isEmpty ? "" : " " + note) at main.tex:L\(line)")
        #expect(Self.notRead(result) == [])
        #expect(Self.isStop(result))
    }

    // MARK: entries

    static let items = #"""
        Rules \cite{Right2001}.
        \begin{thebibliography}{9}
        \bibitem{Right2001} A. Right, 2001, \url{https://example.org/1%20a}, \verb|x|.
        \end{thebibliography}
        """#

    @Test func `A second entry with the same key is named`() throws {
        let records = [CiteCheckTests.record("right"), CiteCheckTests.record("lemma3", ["line": "1", "note": #""""#])]
        #expect(try Self.run(Self.items, files: [:], records: records).exitCode == 0)
        let twice = Self.items.replacingOccurrences(of: "\\end{the", with: "\\bibitem{Right2001} Z. Wrong, 1999.\n\\end{the")
        let result = try Self.run(twice, files: [:], records: records)
        #expect(Self.notRead(result) == ["a second entry Right2001 at main.tex:4; the first is at main.tex:3"])
        #expect(Self.isStop(result))
    }

    @Test func `The list shows an entry as it is written, and says what was not read`() throws {
        let box = try Box()
        _ = try box.write(Self.items + "\n\\input body\n", to: "main.tex")
        let result = CiteCheckCLI.run(["list", "--tex", "main.tex"], workingDirectory: box.url)
        #expect(result.stdout.contains(#"  main.tex:L3  Right2001  A. Right, 2001, \url{https://example.org/1%20a}, \verb|x|."#))
        #expect(result.stderr == ["[warn] not read: \\input{body} at main.tex:5"])
        #expect(result.exitCode == 1)
    }

    // MARK: records

    @Test func `A sign and a range count, a hyphen inside a word does not`() throws {
        func problems(_ text: String, _ quote: String) throws -> [String] {
            CiteCheckTests.problems(try Self.check(files: ["texts/r.txt": text], citation: ["fulltext": #""texts/r.txt""#, "page": nil, "quote": JSONValue.quoted(quote)]))
        }
        let missing = ["[C4] L2: quote is not in texts/r.txt"]
        #expect(try problems("The correlation was 0.45 in both samples.\n", "The correlation was -0.45 in both samples") == missing)
        #expect(try problems("The correlation was -0.45 in both samples.\n", "The correlation was 0.45 in both samples") == missing)
        #expect(try problems("The correlation was -0.45 in both samples.\n", "The correlation was -0.45 in both samples") == [])
        #expect(try problems("The items 10-19 were left out.\n", "The items 1019 were left out") == missing)
        #expect(try problems("The items 10-\n19 were left out.\n", "The items 10-19 were left out") == [])
        #expect(try problems("The difference a - b is positive.\n", "The difference a b is positive") == missing)
        #expect(try problems("A two-parameter mo-\ndel of re\u{AD}sponses.\n", "A two-parameter model of responses") == [])
        #expect(try problems("A two-param\u{2010}\neter model.\n", "A two-parameter model") == [])
    }

    // spec-example: cite-check / a passage that is cut inside a word or a number
    @Test(arguments: [
        ("The slope was 0.45 in both samples.", "The slope was 0.4", false),
        ("The slope was 0.45 in both samples.", "The slope was 0.45", true),
        ("The slope was -0.45 in both samples.", "0.45 in both samples", false),
        ("An insignificant difference was found.", "significant difference was found", false),
        ("A non-significant difference was found.", "significant difference was found", true),
        ("The crossings of two ferries\u{B9} were counted.", "The crossings of two ferries", true),
        ("\u{6E21}\u{3057}\u{8239}\u{306F}\u{4E00}\u{65E5}\u{306B}\u{4E8C}\u{56DE}\u{8D70}\u{308B}", "\u{8239}\u{306F}\u{4E00}\u{65E5}\u{306B}\u{4E8C}\u{56DE}", true),
    ])
    func `A passage is not cut inside a word or a number`(text: String, quote: String, found: Bool) {
        let page = CiteCheck.FullTexts.compared(text)
        #expect(CiteCheck.FullTexts.pages(holding: CiteCheck.FullTexts.normalized(quote), in: [page]).isEmpty != found)
    }

    @Test func `A word divided between two pages is found on the first`() throws {
        let pages = try #require(CiteCheck.FullTexts.pages(of: "The point is uni-\u{0C}que in every case.\u{0C}Lemma 7 fails.", json: false))
        #expect(CiteCheck.FullTexts.pages(holding: CiteCheck.FullTexts.normalized("The point is unique in every case"), in: pages) == [1])
    }

    // spec-example: cite-check / texts that are no full text
    @Test func `The copy with page numbers and the records themselves are no full text`() throws {
        let box = try Box()
        _ = try box.write(CiteCheckTests.texts["texts/right.txt"]!, to: "right.txt")
        let copy = CiteCheckCLI.run(["pages", "right.txt"], workingDirectory: box.url).stdout.joined(separator: "\n") + "\n"
        let pages = try Self.check(files: ["texts/right.pages.txt": copy], citation: ["fulltext": #""texts/right.pages.txt""#, "page": nil])
        #expect(CiteCheckTests.problems(pages) == [
            "[C4] L2: fulltext texts/right.pages.txt is the copy with the page numbers that cite-check pages prints; name the text it was made from",
        ])
        let records = try Self.check(citation: ["fulltext": #""cite-check.jsonl""#, "page": nil, "quote": #""a sentence no work contains""#])
        #expect(CiteCheckTests.problems(records) == ["[C4] L2: fulltext cite-check.jsonl holds the records of a check, not the text of a work"])
        #expect(Self.isStop(pages) && Self.isStop(records))
    }

    @Test func `A decision without words is none`() throws {
        let result = try Self.check(entry: ["notice": #""corrected""#, "suggestion": #""name the correction""#, "decision": #"{"words": " ", "on": "2026-12-25"}"#])
        #expect(CiteCheckTests.problems(result).first == "[C1] L1: decision does not hold the author's words and the date, as words and on")
        #expect(Self.isStop(result))
    }

    @Test func `A record that writes a key twice does not count`() throws {
        let good = CiteCheckTests.record("lemma3", ["line": "1"])
        let first = "{" + #""verdict": "not supported", "# + String(good.dropFirst())
        let last = String(good.dropLast()) + #", "verdict": null}"#
        for line in [first, last] {
            let result = try Self.check(records: [CiteCheckTests.record("right"), line])
            #expect(CiteCheckTests.problems(result) == [
                #"[C1] L2: the key "verdict" is written twice in one object"#, "[C3] no record for a citation of Right2001 [Lemma~3] at main.tex:L1",
            ])
            #expect(Self.isStop(result))
        }
    }
}
