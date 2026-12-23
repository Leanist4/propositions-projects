import Foundation
import Testing
@testable import PropositionsKit

/// `propositions single-sentence-paragraphs` (issue 219). Every text here is made up.
struct SingleSentenceParagraphsTests {
    static let preamble = """
        \\documentclass{article}
        \\usepackage{amsmath}
        \\newtheorem{theorem}{Theorem}
        \\newtheorem*{rule}{Rule}
        \\title{The harbour. A survey.}
        \\begin{document}

        """
    /// The number of lines before the body that `run(body:)` gives the command.
    static let offset = 6

    static func run(files: [String: String], arguments: [String] = []) throws -> CommandResult {
        let manuscript = try Manuscript(files)
        return PropositionsCLI.run(["single-sentence-paragraphs", "--tex", "main.tex"] + arguments, workingDirectory: manuscript.root)
    }

    static func run(body: String, ledger: [String]? = nil) throws -> CommandResult {
        var files = ["main.tex": preamble + body + "\n\\end{document}\n"]
        guard let ledger else { return try run(files: files) }
        files["main.jsonl"] = ledger.enumerated().map { row("p\($0.offset)", $0.element) }.joined()
        return try run(files: files, arguments: ["--jsonl", "main.jsonl"])
    }

    static func row(_ id: String, _ text: String, retired: Bool = false) -> String {
        var object: [String: Any] = ["id": id, "text": text, "location": "main.tex:L1"]
        if retired { object["retired"] = ["since": "2026-11-01", "mechanism": "removed", "match": "exact", "reason": "r"] }
        return String(decoding: try! JSONSerialization.data(withJSONObject: object), as: UTF8.self) + "\n"
    }

    /// What is listed: the lines before the summary, without the file name.
    static func listed(_ body: String, ledger: [String]? = nil) throws -> [String] {
        let result = try run(body: body, ledger: ledger)
        #expect(result.exitCode == 0 && result.stderr.isEmpty, "\(result)")
        return result.stdout.dropLast().map { $0.replacingOccurrences(of: "main.tex:", with: "") }
    }

    static func estimate(_ line: Int, _ text: String, in context: String? = nil) -> String {
        "L\(line + offset): [estimate\(context.map { ", in \($0)" } ?? "")] \(text)"
    }

    static let two = "The ferry left early. Nobody had been told."

    // MARK: the report

    // spec-example: single-sentence-paragraphs / one paragraph of one sentence is listed
    @Test func `One paragraph of one sentence is listed`() throws {
        let result = try Self.run(body: "\(Self.two)\n\nThe pier was closed\nfor repairs.\n\n\(Self.two)")
        #expect(result == CommandResult(stdout: [
            "main.tex:L9: [estimate] The pier was closed for repairs.",
            "1 paragraph(s) of one sentence among 3 body paragraph(s) in 1 file(s); sentences counted from the ledger in 0 paragraph(s), estimated from the TeX in 3",
        ], exitCode: 0))
    }

    // spec-example: single-sentence-paragraphs / the files of the input tree are read
    @Test func `The files of the input tree are read, and one read inside an excluded place is not`() throws {
        let result = try Self.run(files: [
            "main.tex": Self.preamble + "\\input{sections/one}\n\n\\begin{theorem}\n\\input{sections/statement}\n\\end{theorem}\n\\begin{abstract}\n\\input{sections/abstract}\n\\end{abstract}\n\\end{document}\n\\input{sections/after}\n",
            "sections/one.tex": "\\section{One. Two.}\nA short crossing.\n\n\(Self.two)\n",
            "sections/statement.tex": "The tide is even.\n",
            "sections/abstract.tex": "We study a ferry.\n",
            "sections/after.tex": "Not in the document.\n",
        ])
        #expect(result.stdout.dropLast() == [
            "sections/one.tex:L2: [estimate] A short crossing.",
            "sections/abstract.tex:L1: [estimate, in abstract] We study a ferry.",
        ], "\(result)")
        #expect(result.exitCode == 0)
    }

    // spec-example: single-sentence-paragraphs / what cannot be read
    @Test func `What cannot be read is refused with exit 2`() throws {
        #expect(try Self.run(files: ["other.tex": "x"]).exitCode == 2)
        #expect(try Self.run(files: ["main.tex": "\\input{none}\n"]).exitCode == 2)
        let good = ["main.tex": Self.preamble + "\\end{document}\n"]
        #expect(try Self.run(files: good, arguments: ["--jsonl", "none.jsonl"]).exitCode == 2)
        #expect(try Self.run(files: good.merging(["l.jsonl": "{"]) { a, _ in a }, arguments: ["--jsonl", "l.jsonl"]).exitCode == 2)
        #expect(try Self.run(files: good, arguments: ["--article", "article.json"]).exitCode == 2)
        #expect(try Self.run(files: good, arguments: ["--nothing"]).exitCode == 2)
        #expect(try Self.run(files: good).exitCode == 0)
        let help = PropositionsCLI.run(["single-sentence-paragraphs", "--help"], workingDirectory: repositoryRoot)
        #expect(help.exitCode == 0 && help.stdout.joined().contains("--article"))
    }

    // spec-example: single-sentence-paragraphs / the switch in article.json
    @Test func `The switch in article json turns the check off`() throws {
        func run(_ article: String) throws -> CommandResult {
            try Self.run(files: ["main.tex": Self.preamble + "The pier was closed.\n\\end{document}\n", "article.json": article],
                         arguments: ["--article", "article.json"])
        }
        #expect(try run(#"{"single_sentence_paragraphs": false}"#)
            == CommandResult(stdout: ["not checked: article.json sets single_sentence_paragraphs to false"], exitCode: 0))
        for on in [#"{"single_sentence_paragraphs": true}"#, #"{"banned": []}"#] {
            #expect(try run(on).stdout.count == 2)
        }
        for bad in [#"{"single_sentence_paragraphs": "no"}"#, #"{"single_sentence_paragraphs": 0}"#, "[]"] {
            let result = try run(bad)
            #expect(result.exitCode == 2 && result.stderr.first?.contains("article.json") == true, "\(result)")
        }
    }

    // MARK: the four cases that are not listed

    // spec-example: single-sentence-paragraphs / the four cases that are not listed
    @Test func `A statement of a theorem-like environment is not listed`() throws {
        #expect(try Self.listed("\\begin{theorem}[Ferries]\\label{t}\nThe tide is even.\n\nThe pier holds.\n\\end{theorem}\n\n\\begin{rule}\nBoats wait.\n\\end{rule}\n\n\\begin{lemma}\nBoats move.\n\\end{lemma}").isEmpty)
    }

    @Test func `An item of a list is not listed`() throws {
        #expect(try Self.listed("\\begin{enumerate}[label=(\\roman*)]\n\\item Boats wait.\n\n\\item Boats move.\n\\begin{itemize}\n\\item Slowly.\n\n\\end{itemize}\n\nThey stop.\n\\end{enumerate}").isEmpty)
    }

    @Test func `A caption is not listed`() throws {
        #expect(try Self.listed("\\begin{figure}[t]\n\\includegraphics{pier.v2.pdf}\n\n\\caption{The pier at 3.5 m. It is old.}\n\\end{figure}\n\n\\begin{table*}\n\\caption{Boats.}\n\nOne boat.\n\\end{table*}\n\n\\captionof{figure}{A pier.}").isEmpty)
    }

    @Test func `A sentence with a display and text after it is not listed`() throws {
        #expect(try Self.listed("The load is\n\\[\n  w = 3,\n\\]\nwhere $w$ is in tonnes.").isEmpty)
        #expect(try Self.listed("The load is\n\\begin{equation}\\label{e}\n  w = 3.\n\\end{equation}\nThis is small.").isEmpty)
    }

    // MARK: what is close to the four cases and is listed

    @Test func `A sentence that ends in a display is listed`() throws {
        #expect(try Self.listed("The load is\n\\[ w = 3. \\]\n\nIt is\n\\begin{align*}\n w &= 3 \\\\\n v &= 4\n\\end{align*}\n\nIt is $$ w = 3 $$") == [
            Self.estimate(1, "The load is \\[ w = 3. \\]"),
            Self.estimate(4, "It is \\begin{align*} w &= 3 \\\\ v &= 4 \\end{align*}"),
            Self.estimate(10, "It is $$ w = 3 $$"),
        ])
    }

    @Test func `A sentence that leads to a list is listed only when an empty line ends it`() throws {
        let list = "\\begin{itemize}\n\\item Boats.\n\\end{itemize}"
        #expect(try Self.listed("Two things matter:\n\(list)").isEmpty)
        #expect(try Self.listed("Two things matter:\n\(list)\nBoth are known.").isEmpty)
        #expect(try Self.listed("Two things matter:\n\n\(list)") == [Self.estimate(1, "Two things matter:")])
        #expect(try Self.listed("\(list)\n\nBoth are known.") == [Self.estimate(5, "Both are known.")])
    }

    @Test func `A proof and an abstract of one sentence are listed with their environment`() throws {
        #expect(try Self.listed("\\begin{abstract}\nWe study a ferry.\n\\end{abstract}\n\\begin{proof}[Proof of it]\nThis is clear.\n\\end{proof}\nText goes on.") == [
            Self.estimate(2, "We study a ferry.", in: "abstract"),
            Self.estimate(5, "This is clear.", in: "proof"),
            Self.estimate(7, "Text goes on."),
        ])
    }

    @Test func `A sentence beside a theorem is a paragraph of its own`() throws {
        #expect(try Self.listed("The main result follows.\n\\begin{theorem}\nBoats wait.\n\\end{theorem}\nIt is sharp.") == [
            Self.estimate(1, "The main result follows."), Self.estimate(5, "It is sharp."),
        ])
    }

    // MARK: what is not body text

    // spec-example: single-sentence-paragraphs / what is not text of a body paragraph
    @Test(arguments: [
        "\\section{A title. Really.}\\label{s}",
        "\\section*{Harbours}\n\\addcontentsline{toc}{section}{Harbours.}",
        "\\maketitle\n\\tableofcontents",
        "\\newpage\n\\vspace{2em}\n\\noindent",
        "% A comment is not a paragraph.",
        "\\begin{verbatim}\nThis is code.\n\nMore code.\n\\end{verbatim}",
        "\\begin{comment}\nThis was cut.\n\\end{comment}",
        "\\begin{thebibliography}{9}\n\\bibitem{a}\nA.~B. Boat. \\emph{Ferries}. 1999.\n\n\\bibitem{b}\nC. Pier.\n\\end{thebibliography}",
        "\\footnotetext{A note.}",
        "\\mymacro{This is an argument.}",
        "\\mymacro",
        "\\renewcommand{\\pier}{A pier.}",
        "\\def\\pier#1{A pier.}",
        "\\iffalse\nThis was cut.\n\\fi",
        "\\if0\nThis was cut.\n\\fi",
        "\\if01 This was cut.\\else\\fi",
        "\\begin{longtblr}[caption={Boats}]{colspec={lX}}\nPier & It is old\\\\\nBoat & It leaks.\n\\end{longtblr}",
        "\\begin{NiceTabular*}{ll}\nA boat is old.\n\\end{NiceTabular*}",
        "\\[ w = 3. \\]",
        "\\begin{center}\n\\begin{tabular}{ll}\nA boat. & B\n\\end{tabular}\n\\end{center}",
        "\\begin{tikzpicture}\n\\node {A boat.};\n\n\\end{tikzpicture}",
        "\\textbf{Step 1.}",
        "Keywords: ferry, pier",
        "\\hspace*{1em}\\vskip 3pt plus 1pt",
    ])
    func `What is not text of a body paragraph is not listed`(body: String) throws {
        #expect(try Self.listed(body).isEmpty)
        #expect(try Self.listed("\(body)\n\nThe pier is old.").count == 1)
    }

    @Test func `Text on the lines of a heading or a layout command is read without it`() throws {
        #expect(try Self.listed("\\newpage\n\\paragraph{Piers.}\nThe pier is old.") == [Self.estimate(3, "The pier is old.")])
        #expect(try Self.listed("\\emph{Piers and boats.}\nThe pier is old.") == [Self.estimate(2, "The pier is old.")])
        #expect(try Self.listed("{\\bf Piers.} The pier is old.").count == 1)
        #expect(try Self.listed("\\textbf{Step 1}. The pier is old.").count == 1)
        #expect(try Self.listed("\\emph{(i)} The pier is old.").count == 1)
        #expect(try Self.listed("The pier is old.\\par The boat is new.").count == 2)
        #expect(try Self.listed("The pier is old.\\footnote{So is the boat. It leaks.}").count == 1)
        #expect(try Self.listed("\\textit{The pier that was built by the town is now old.}").count == 1)
    }

    @Test func `A comment line does not end a paragraph, and an empty line after one does`() throws {
        #expect(try Self.listed("The pier is old.\n% So. it is.\nThe boat is new.").isEmpty)
        #expect(try Self.listed("The pier is old. % So\n\nThe boat is new.\n%\n  \nIt leaks.").count == 3)
    }

    @Test func `A page break set by hand does not end a paragraph`() throws {
        #expect(try Self.listed("The load is\n\\[ w = 3. \\]\n\\newpage\nThis is small.").isEmpty)
        #expect(try Self.listed("The pier is old.\n\\clearpage\nThe boat is new.").isEmpty)
    }

    @Test func `A theorem-like environment that a package declares is known by its short name`() throws {
        #expect(try Self.listed("\\begin{thm}\nBoats wait.\n\\end{thm}\n\n\\begin{defn*}\nA boat is a boat.\n\\end{defn*}").isEmpty)
    }

    @Test func `A statement that is printed again, a capitalised name and the highlights are not listed`() throws {
        #expect(try Self.listed("\\begin{restatable}{theorem}{main}\nThe tide is even.\n\\end{restatable}\n\n\\begin{restatable*}[Tide]{theorem}{other}\nThe tide is odd.\n\\end{restatable*}").isEmpty)
        #expect(try Self.listed("\\begin{Lemma}\nBoats wait.\n\\end{Lemma}\n\n\\begin{highlights}\n\\item Boats wait.\n\\end{highlights}").isEmpty)
        #expect(try Self.listed("\\begin{Proof}\nThis is clear.\n\\end{Proof}") == [Self.estimate(2, "This is clear.", in: "Proof")])
    }

    // spec-example: single-sentence-paragraphs / declarations in a style file of the manuscript
    @Test func `A style file and a class beside the main file are read for what they declare`() throws {
        let body = "\\begin{mythm}\nThe tide is even.\n\\end{mythm}\n\nThe load is\n\\beq\nw = 3,\n\\eeq\nwhere $w$ is old.\n\n\\begin{proof}\nThis is clear.\n\\end{proof}\n"
        func run(_ files: [String: String]) throws -> CommandResult {
            try Self.run(files: files.merging(["main.tex": "\\documentclass{harbour}\n\\usepackage{amsmath,style/macros}\n\\begin{document}\n\(body)\\end{document}\n"]) { a, _ in a })
        }
        let clear = "main.tex:L15: [estimate, in proof] This is clear."
        let theorem = "\\newtheorem{mythm}{T}\nNot body text.\n"
        let shorthands = "\\newcommand{\\beq}{\\begin{equation}}\n\\newcommand{\\eeq}{\\end{equation}}\n"
        let proof = "\\newenvironment{proof}{\\begin{trivlist}\\item}{\\end{trivlist}}\n"
        // One file names the next, and two files name each other.
        let result = try run([
            "harbour.cls": proof + theorem, "style/macros.sty": "\\RequirePackage[a]{more}\n", "more.sty": "\\RequirePackage{style/macros}\n" + shorthands,
        ])
        #expect(result.stdout.dropLast() == [clear] && result.stderr.isEmpty, "\(result)")
        #expect(result.stdout.last?.contains("among 2 body paragraph(s) in 1 file(s)") == true)
        // Without them the names say nothing.
        #expect(try run([:]).stdout.count == 4)
    }

    @Test func `A style file in another encoding is read`() throws {
        let manuscript = try Manuscript(["main.tex": "\\usepackage{old}\n\\begin{document}\n\\begin{mythm}\nBoats wait.\n\\end{mythm}\n\\end{document}\n"])
        try (Data([0x25, 0xE9, 0x0A]) + Data("\\newtheorem{mythm}{T}\n".utf8)).write(to: manuscript.root.appendingPathComponent("old.sty"))
        let result = PropositionsCLI.run(["single-sentence-paragraphs", "--tex", "main.tex"], workingDirectory: manuscript.root)
        #expect(result.stdout.count == 1 && result.stderr.isEmpty, "\(result)")
    }

    @Test(arguments: ["endnote", "sidenote", "marginnote", "tablefootnote"])
    func `The text of a note is not text of the paragraph`(command: String) throws {
        #expect(try Self.listed("The pier is old.\\\(command){It is old. Boats wait.}") == [Self.estimate(1, "The pier is old.")])
    }

    @Test func `A conditional on a command is not taken for text switched off`() throws {
        #expect(try Self.listed("\\if0\\blind\nThe pier is old.\n\\fi").count == 1)
    }

    @Test func `Commands nested thousands deep are read without a crash`() throws {
        let nested = String(repeating: "\\foo{", count: 4000) + "x" + String(repeating: "}", count: 4000)
        #expect(try Self.listed("The pier \(nested) is old.").count == 1)
    }

    @Test func `An included file called main tex beside a main file of another name is read`() throws {
        let manuscript = try Manuscript(["paper.tex": "\\begin{document}\n\\input{main}\n\\end{document}\n", "main.tex": "The pier is old.\n"])
        let result = PropositionsCLI.run(["single-sentence-paragraphs", "--tex", "paper.tex"], workingDirectory: manuscript.root)
        #expect(result.stdout.first == "main.tex:L1: [estimate] The pier is old.")
    }

    @Test func `Text printed as it is written is shown as an ellipsis`() throws {
        #expect(try Self.listed("See \\url{https://example.org/a.b} and \\verb|a. B|.") == [Self.estimate(1, "See \\url{…} and ….")])
    }

    @Test func `A float inside a paragraph does not end it`() throws {
        #expect(try Self.listed("The pier is old.\n\\begin{figure}\n\\caption{A pier.}\n\\end{figure}\nThe boat is new.").isEmpty)
    }

    @Test func `Names a preamble gives to an environment are followed`() throws {
        let preamble = "\\newcommand{\\be}{\\begin{equation}}\n\\def\\ee{\\end{equation}}\n\\newenvironment{steps}{\\begin{enumerate}}{\\end{enumerate}}\n"
        func listed(_ body: String) throws -> [String] {
            Array(try Self.run(files: ["main.tex": preamble + "\\begin{document}\n" + body + "\n\\end{document}\n"]).stdout.dropLast())
        }
        #expect(try listed("The load is\n\\be\nw = 3.\n\\ee\nThis is small.").isEmpty)
        #expect(try listed("The load is\n\\be\nw = 3.\n\\ee").count == 1)
        #expect(try listed("\\begin{steps}\n\\item Boats wait.\n\n\\item Boats move.\n\\end{steps}").isEmpty)
    }

    @Test func `A file without a document environment is body text`() throws {
        let result = try Self.run(files: ["main.tex": "The pier is old.\n"])
        #expect(result.stdout.first == "main.tex:L1: [estimate] The pier is old.")
    }

    @Test func `An environment without its end is reported and does not hide what follows`() throws {
        let result = try Self.run(body: "\\begin{itemize}\n\\item Boats wait. Boats move.\n\nThe pier is old.")
        #expect(result.stdout.first == "main.tex:L10: [estimate] The pier is old.")
        #expect(result.stderr == [#"[warn] main.tex:L7: \begin{itemize} has no \end in this file; the text after it is read as body text"#])
    }

    // MARK: the estimate

    // spec-example: single-sentence-paragraphs / periods that end no sentence
    @Test(arguments: [
        "The pier, i.e.\\ the old one, is closed (cf. Section~2).",
        "The pier, i.e., the old one, e.g. in winter, is closed.",
        "This is due to A.~B. Boat and C.-D. Pier.",
        "This is due to J. K. Boat et al. (1999).",
        "By Lemma 3.1 and Fig. 2 the load is 3.5 tonnes.",
        "By Eq. \\eqref{a} and Thm. $3$ it holds.",
        "It is $w = 3.5$ at noon.",
        "It was seen by Boat~\\cite[Lem.~3.1]{boat}.",
        "It was seen \\cite[See this. And that.]{boat} at noon.",
        "It was seen by Smith et al.\\@ in the harbour.",
        "See \\href{https://example.org/a. b}{the page}.",
        "It is \\verb|a. B. c| at noon.",
        "Boats, piers, etc. are old.",
        "Is the pier old?",
        "The pier is old.''",
        "(The pier is old.)",
        "The load is $w = 3.$",
        "The pier is old.~\\cite{a}",
        "The pier is old. \\hfill $\\square$",
        "The caf\\'e is n\\'ee old.",
        "``Is it old?'' he asked.",
        "It costs \\$3.50 at noon.",
        "Boats of no. 3 wait.",
        "The limit exists for a.e. $x$ in the harbour.",
        "Choose $x$ s.t. $x > 0$ holds.",
        "The errors are i.i.d. with mean zero.",
        "W.l.o.g. $x = 0$ holds.",
        "By Alg. 1 the pier holds.",
        "By Alg. \\ref{a} the pier holds.",
        "By Ineq. (3) the pier holds.",
        "By Assump. 2 and Defn. 2 it holds.",
        "By Conj. 2 it holds.",
        "It holds with prob. $p$ here.",
        "By Theorem 1 (resp. Theorem 2) the pier holds.",
        "By App. A the pier holds.",
        "By Sec. 3 the pier holds.",
        "The town of the U.S. where it is old waits.",
        "The pier is old.$^{1}$",
        "The pier is old.\\textsuperscript{1}",
        "The pier is $w^{2}$ long.",
        "本研究では平均を用いた．",
        "船は古い｡",
        "値は３．５である。",
        "１．船は古い．",
        "「碼頭很舊。」他說。",
        "船（碼頭很舊。）在等。",
    ])
    func `Periods that end no sentence are not counted`(body: String) throws {
        #expect(try Self.listed(body).count == 1, "\(body)")
    }

    @Test(arguments: [
        "The pier is old. $w$ is small.",
        "The load is $w = 3.$ Boats wait.",
        "Is it old? It is.",
        "The answer is no. Boats wait.",
        "The load is\n$$ w = 3. $$\nBoats wait.",
        "``The pier is old.'' Boats wait.",
        "The pier is old.\\cite{a} Boats wait.",
        "Boats, piers, etc. The rest is new.",
        "See Appendix~A. The rest is new.",
        "It is class~C\\@. The rest is new.",
        "The pier is old. \\emph{Boats} wait.",
        "The pier is old.\\\\ Boats wait.",
        "The pier is old. (Boats wait.)",
        "\\[ w = 3. \\]\nThis is small.",
        "碼頭很舊。船在等。",
        "船は古い．船が待つ．",
        "合計は３．船が待つ．",
        "他說：「碼頭很舊。」 船在等。",
        "The errors are i.i.d. We assume that boats wait.",
        "It holds a.e. Boats wait.",
        "We built an app. Boats wait.",
        "The light lasted 500 ms. Boats then left.",
        "The light lasted $500$~ms. Boats then left.",
        "The bell rang for 5 sec. Boats then left.",
        "The boat is from the U.S. Piers are old.",
        "The pier is old.$^{1}$ Boats wait.",
        "The pier is old.\\textsuperscript{1,2} Boats wait.",
        "The pier is old.\\tnote{a} Boats wait.",
        "The pier is old.''$^{1}$ Boats wait.",
    ])
    func `Two sentences are two`(body: String) throws {
        #expect(try Self.listed(body).isEmpty, "\(body)")
    }

    // MARK: the ledger

    // spec-example: single-sentence-paragraphs / a paragraph the ledger holds
    @Test func `A paragraph is counted from the propositions that hold its text`() throws {
        // One sentence split into clauses.
        #expect(try Self.listed("The pier is old, and\nthe boat is new.", ledger: ["The pier is old", "and", "the boat is new."])
            == ["L7: [ledger] The pier is old, and the boat is new."])
        // A display that is a proposition of its own.
        #expect(try Self.listed("The load is\n\\begin{equation}\\label{e}\nw = 3.\n\\end{equation}", ledger: ["The load is", "w = 3."]).first?.hasPrefix("L7: [ledger]") == true)
        // The estimate takes K. for an initial; the ledger knows better.
        #expect(try Self.listed("We call it K. Boats wait.").count == 1)
        #expect(try Self.listed("We call it K. Boats wait.", ledger: ["We call it K.", "Boats wait."]).isEmpty)
        #expect(try Self.listed(Self.two, ledger: ["The ferry left early.", "Nobody had been told."]).isEmpty)
        #expect(try Self.listed("The pier is old.$^{1}$ The boat is new.", ledger: ["The pier is old.$^{1}$", "The boat is new."]).isEmpty)
    }

    // spec-example: single-sentence-paragraphs / a proposition that looks like two sentences
    @Test func `A paragraph whose one proposition looks like two sentences is named and not listed`() throws {
        let text = "It took 3 hrs. Boat says."
        #expect(try Self.listed(text).isEmpty)
        let result = try Self.run(body: text, ledger: [text])
        #expect(result.stdout == [
            "not listed, one sentence by the ledger and more by the punctuation inside a proposition: main.tex:L7",
            "0 paragraph(s) of one sentence among 1 body paragraph(s) in 1 file(s); sentences counted from the ledger in 1 paragraph(s), estimated from the TeX in 0",
        ])
    }

    // spec-example: single-sentence-paragraphs / a ledger behind its manuscript
    @Test func `A ledger behind its manuscript still counts the paragraphs that did not change`() throws {
        let result = try Self.run(files: [
            "main.tex": Self.preamble + "A new line. It moves the rest.\n\nThe pier is % closed\nold.\n\nThe boat is quite new.\n\\end{document}\n",
            "main.jsonl": Self.row("a", "The pier is old.") + "\n// a comment\n" + Self.row("b", "The boat is new.") + Self.row("c", "The boat is quite new.", retired: true),
        ], arguments: ["--jsonl", "main.jsonl"])
        #expect(result.stdout == [
            "main.tex:L9: [ledger] The pier is old.",
            "main.tex:L12: [estimate] The boat is quite new.",
            "2 paragraph(s) of one sentence among 3 body paragraph(s) in 1 file(s); sentences counted from the ledger in 1 paragraph(s), estimated from the TeX in 2",
        ])
    }

    @Test func `The four cases hold with a ledger too`() throws {
        #expect(try Self.listed("The load is\n\\[ w = 3, \\]\nwhere $w$ is in tonnes.\n\n\\begin{theorem}\nBoats wait.\n\\end{theorem}",
                                ledger: ["The load is \\[ w = 3, \\] where $w$ is in tonnes.", "Boats wait."]).isEmpty)
    }
}
