import Foundation

/// What the environments of a manuscript are to the reader of its paragraphs. A name the manuscript
/// declares itself (`\newtheorem{rule}{Rule}`), or in a style file of its own, is known by its declaration.
struct EnvironmentNames {
    enum Kind: Equatable {
        /// A theorem-like environment: a statement, not body text.
        case statement
        case list
        case display
        case inlineMath
        /// A float, a table, a picture, the bibliography: no body text.
        case passedOver
        /// Layout only: the text goes on through it.
        case layout
        /// Any other environment: its text is body text, in paragraphs of its own.
        case block(takesArguments: Bool)
    }

    private var statements: Set<String> = [
        "theorem", "lemma", "proposition", "corollary", "definition", "remark", "example", "conjecture",
        "claim", "fact", "observation", "assumption", "axiom", "hypothesis", "condition", "notation",
        "property", "problem", "question", "exercise", "criterion", "convention", "principle",
        // The short names a class or a package outside the input tree declares.
        "thm", "lem", "prop", "cor", "coro", "defn", "defi", "dfn", "rem", "rmk", "exa", "exm", "conj", "assump", "obs",
        // thm-restate: a statement that is printed again later.
        "restatable",
    ]
    private static let lists: Set<String> = [
        "itemize", "enumerate", "description", "list", "trivlist", "compactitem", "compactenum", "compactdesc",
        "inparaenum", "inparaitem", "asparaenum", "asparaitem", "tasks", "questions", "highlights",
    ]
    private static let displays: Set<String> = [
        "equation", "align", "gather", "multline", "eqnarray", "displaymath", "flalign", "alignat", "xalignat",
        "xxalignat", "dmath", "dgroup", "darray", "IEEEeqnarray", "empheq", "mathpar", "prooftree", "tikzcd",
    ]
    private static let passedOver: Set<String> = [
        "figure", "table", "sidewaysfigure", "sidewaystable", "wrapfigure", "wraptable", "SCfigure", "SCtable",
        "algorithm", "algorithmic", "algorithm2e", "tikzpicture", "pgfpicture", "pspicture", "picture", "tabular",
        "tabularx", "tabulary", "tabbing", "longtable", "threeparttable", "thebibliography", "CCSXML", "array",
        "tblr", "longtblr", "talltblr", "xltabular", "supertabular", "mpsupertabular", "tabu", "longtabu", "NiceTabular", "NiceTabularX",
    ]
    private static let layouts: Set<String> = [
        "quote", "quotation", "displayquote", "verse", "center", "flushleft", "flushright", "subequations",
        "small", "footnotesize", "scriptsize", "normalsize", "large", "spacing", "singlespace", "onehalfspace",
        "doublespace", "sloppypar", "minipage", "multicols", "adjustwidth",
    ]
    /// Blocks whose text can begin with a group: a brace after `\begin{proof}` is not an argument. They
    /// stay what they are when a class declares them with a list, as many do for the space around them.
    private static let withoutArguments: Set<String> = ["proof", "abstract", "document", "acknowledgements", "acknowledgments", "acknowledgement", "acknowledgment"]

    /// Environments declared as another one: `\newenvironment{steps}{\begin{enumerate}}{…}`.
    private var environments: [String: String] = [:]
    /// Commands declared as the start or the end of an environment: `\newcommand{\be}{\begin{equation}}`.
    private var shorthands: [String: [Character]] = [:]

    init(_ sources: [Audit.Source], styles: [[Character]] = []) {
        for style in styles { declare(style) }
        for source in sources { declare(source.code.chars) }
        statements.subtract(["proof", "Proof"])
    }

    func kind(_ written: String) -> Kind {
        var name = written
        for _ in 0..<4 {
            guard let other = environments[name], other != name else { break }
            name = other
        }
        if statements.contains(name) { return .statement }
        let base = name.hasSuffix("*") ? String(name.dropLast()) : name
        if base == "math" { return .inlineMath }
        if statements.contains(base) || statements.contains(base.lowercased()) { return .statement }
        if EnvironmentNames.lists.contains(base) || listNames.contains(base) { return .list }
        if EnvironmentNames.displays.contains(base) { return .display }
        if EnvironmentNames.passedOver.contains(base) { return .passedOver }
        if EnvironmentNames.layouts.contains(base) { return .layout }
        return .block(takesArguments: !EnvironmentNames.withoutArguments.contains(base))
    }

    /// Lists declared with `\newlist`.
    private var listNames: Set<String> = []

    private mutating func declare(_ code: [Character]) {
        for command in LatexText.commands(code) {
            switch command.name {
            case "newtheorem", "declaretheorem", "spnewtheorem", "newmdtheoremenv", "newtcbtheorem", "newshadetheorem":
                guard let group = LatexReading.firstBraced(code, from: command.end) else { continue }
                for name in String(code[group.range]).split(separator: ",") {
                    statements.insert(name.trimmingCharacters(in: .whitespaces))
                }
            case "newlist":
                if let group = LatexReading.firstBraced(code, from: command.end) {
                    listNames.insert(String(code[group.range]).trimmingCharacters(in: .whitespaces))
                }
            case "newenvironment", "renewenvironment":
                guard let name = LatexReading.firstBraced(code, from: command.end),
                      let body = LatexReading.firstBraced(code, from: name.end) else { continue }
                let declared = String(code[name.range]).trimmingCharacters(in: .whitespaces)
                if EnvironmentNames.withoutArguments.contains(declared) { continue }
                // The first environment it begins that is more than layout says what it is.
                let content = Array(code[body.range])
                for inner in LatexText.commands(content) where inner.name == "begin" {
                    guard let (other, _) = LatexText.environmentName(content, from: inner.end) else { continue }
                    if case .block = kind(other) { continue }
                    if kind(other) == .layout { continue }
                    environments[declared] = other
                    break
                }
            case "newcommand", "renewcommand", "providecommand", "def":
                shorthand(code, from: command.end)
            default: continue
            }
        }
    }

    private mutating func shorthand(_ code: [Character], from start: Int) {
        var at = start
        while at < code.count, code[at] == "*" || code[at] == "{" || code[at].isWhitespace { at += 1 }
        guard at < code.count, code[at] == "\\" else { return }
        let nameStart = at + 1
        at = nameStart
        while at < code.count, code[at].isLetter { at += 1 }
        let name = String(code[nameStart..<at])
        while at < code.count, code[at] == "}" || code[at].isWhitespace { at += 1 }
        guard !name.isEmpty, at < code.count, code[at] == "{", let body = LatexText.group(code, at: at) else { return }
        let content = Array(String(code[body.range]).trimmingCharacters(in: .whitespacesAndNewlines))
        let text = String(content)
        if text == "\\[" || text == "\\]" { shorthands[name] = content; return }
        guard text.hasPrefix("\\begin") || text.hasPrefix("\\end"),
              let (_, after) = LatexText.environmentName(content, from: text.hasPrefix("\\begin") ? 6 : 4), after == content.count
        else { return }
        shorthands[name] = content
    }

    /// The text with every such command replaced by what it stands for, outside the commands that
    /// define it. Each new character has the place of the command.
    func expanded(_ piece: Audit.Piece) -> Audit.Piece {
        guard !shorthands.isEmpty else { return piece }
        var out = Audit.Piece()
        var copied = 0
        for command in LatexText.commands(piece.chars) {
            guard let content = shorthands[command.name], !LatexReading.isDefined(piece.chars, at: command.start) else { continue }
            out.chars += piece.chars[copied..<command.start]
            out.offsets += piece.offsets[copied..<command.start]
            out.chars += content
            out.offsets += Array(repeating: piece.offsets[command.start], count: content.count)
            copied = command.end
        }
        out.chars += piece.chars[copied...]
        out.offsets += piece.offsets[copied...]
        return out
    }
}

/// What the commands of LaTeX are to the reader of a manuscript's paragraphs.
enum CommandTable {
    static let headings: Set<String> = [
        "part", "chapter", "section", "subsection", "subsubsection", "paragraph", "subparagraph", "addsec", "addchap", "minisec",
    ]
    static let breaks: Set<String> = [
        "par", "maketitle", "tableofcontents", "listoffigures", "listoftables", "appendix",
    ]
    /// Commands none of whose arguments is body text, with the number of braced arguments they take.
    static let withoutText: [String: Int] = [
        "label": 1, "index": 1, "glossary": 1, "nocite": 1, "vspace": 1, "hspace": 1, "addvspace": 1, "includegraphics": 1,
        "bibliography": 1, "bibliographystyle": 1, "printbibliography": 0, "addbibresource": 1, "bibitem": 1,
        "addcontentsline": 3, "addtocontents": 2, "setcounter": 2, "addtocounter": 2, "stepcounter": 1,
        "refstepcounter": 1, "setlength": 2, "addtolength": 2, "pagestyle": 1, "thispagestyle": 1, "pagenumbering": 1,
        "markboth": 2, "markright": 1, "newcommand": 2, "renewcommand": 2, "providecommand": 2, "let": 2,
        "DeclareMathOperator": 2, "newtheorem": 2, "theoremstyle": 1, "newenvironment": 3, "renewenvironment": 3,
        "usepackage": 1, "RequirePackage": 1, "documentclass": 1, "hypersetup": 1, "definecolor": 3, "colorlet": 2, "color": 1,
        "fontsize": 2, "selectlanguage": 1, "footnote": 1, "footnotetext": 1, "footnotemark": 0, "marginpar": 1,
        "thanks": 1, "caption": 1, "captionof": 2, "captionsetup": 1, "title": 1, "subtitle": 1, "author": 1, "date": 1,
        "affil": 1, "affiliation": 1, "address": 1, "email": 1, "institute": 1, "keywords": 1, "subjclass": 1,
        "todo": 1, "includepdf": 1, "pagebreak": 0, "nopagebreak": 0, "linebreak": 0, "nolinebreak": 0,
        "enlargethispage": 1, "rule": 2, "graphicspath": 1, "tikzset": 1, "usetikzlibrary": 1, "pdfbookmark": 2,
        "bookmark": 1, "numberwithin": 2, "allowdisplaybreaks": 0, "newcounter": 1, "newlength": 1, "footcite": 1, "qedsymbol": 0,
        "endnote": 1, "endnotetext": 1, "endnotemark": 0, "sidenote": 1, "sidenotetext": 1, "sidenotemark": 0, "marginnote": 1, "tablefootnote": 1,
    ]
    /// Commands whose last argument is text, with the number of braced arguments before it.
    static let withText: [String: Int] = [
        "emph": 0, "textbf": 0, "textit": 0, "textsl": 0, "textsc": 0, "textsf": 0, "texttt": 0, "textrm": 0, "textup": 0,
        "textmd": 0, "textnormal": 0, "text": 0, "underline": 0, "uline": 0, "mbox": 0, "hbox": 0, "fbox": 0, "makebox": 0,
        "framebox": 0, "enquote": 0, "textsuperscript": 0, "textsubscript": 0, "MakeUppercase": 0, "MakeLowercase": 0,
        "uppercase": 0, "lowercase": 0, "centerline": 0, "hyperref": 0, "textcolor": 1, "href": 1, "hypertarget": 1,
        "hyperlink": 1, "foreignlanguage": 1, "parbox": 1, "colorbox": 1, "raisebox": 1,
        // Accents written with a letter for their name.
        "c": 0, "v": 0, "H": 0, "u": 0, "k": 0, "r": 0, "b": 0, "d": 0, "t": 0,
    ]
    /// Of those, the ones a heading set in the paragraph is written with.
    static let fontCommands: Set<String> = ["emph", "textbf", "textit", "textsl", "textsc", "textsf", "underline"]
    /// Commands followed by a length that has no braces.
    static let glue: Set<String> = ["vskip", "hskip", "kern", "parindent", "parskip", "baselineskip", "hangindent"]
    static let fontSwitches: Set<String> = [
        "bf", "it", "em", "sl", "sc", "sf", "bfseries", "itshape", "slshape", "scshape", "sffamily",
    ]
    static let layout: Set<String> = fontSwitches.union([
        "rm", "tt", "rmfamily", "ttfamily", "upshape", "mdseries", "normalfont", "tiny", "scriptsize", "footnotesize",
        "small", "normalsize", "large", "Large", "LARGE", "huge", "Huge", "centering", "raggedright", "raggedleft",
        "noindent", "indent", "leavevmode", "sloppy", "fussy", "smallskip", "medskip", "bigskip", "hfill", "vfill", "hfil", "vfil",
        "hrulefill", "dotfill", "null", "relax", "protect", "ignorespaces", "unskip", "allowbreak", "nobreak", "qed", "qedhere",
        "phantomsection", "newpage", "clearpage", "cleardoublepage", "frenchspacing", "nonfrenchspacing", "item", "selectfont", "makeatletter", "makeatother",
        "frontmatter", "mainmatter", "backmatter", "singlespacing", "onehalfspacing", "doublespacing", "bgroup", "egroup",
        "begingroup", "endgroup", "FloatBarrier", "onecolumn", "twocolumn", "fi", "else", "iftrue", "strut", "hline", "boldmath",
    ])
    static let spaces: Set<String> = ["quad", "qquad", "newline", "space", "enspace", "textvisiblespace"]
    /// Letters written as a command; the first letter of the name says which case they have.
    static let letters: Set<String> = ["o", "O", "l", "L", "i", "j", "ss", "ae", "AE", "oe", "OE", "aa", "AA"]
    static let endOfProofSigns: Set<String> = ["\\square", "\\Box", "\\blacksquare", "\\qed", "\\Diamond", "\\diamond", "\\triangle"]

    static func isReference(_ name: String) -> Bool {
        let lower = name.lowercased()
        return lower.contains("cite") || lower.hasSuffix("ref") || lower == "url" || lower == "path" || lower == "nolinkurl" || lower == "gls" || lower == "tnote"
    }
}
