import Foundation

/// The form in which the coverage check compares the text of a proposition with the manuscript, with
/// the place in the source of every character of it: math delimiters, spacing and structural macros,
/// comments and runs of white space are taken out, and a Greek letter or a math symbol is written as
/// its LaTeX command.
///
/// The port of `normalize_with_map` (plugins/propositions/scripts/_lib/normalize.py). The steps depend
/// on their order and are the same steps in the same order; `CoverageParityTests` compares the two, text
/// and places, on many texts.
struct MappedText {
    typealias Scalars = [Unicode.Scalar]

    private(set) var scalars: Scalars
    /// For each scalar the index of the source scalar it came from. A character that a step puts in has
    /// the place of the last one kept for the same match, or of the first one matched. Never decreasing.
    private(set) var places: [Int]

    init(_ source: Scalars) {
        scalars = source
        places = Array(source.indices)
        for step in Self.steps { step(&self) }
    }

    /// What a match is replaced with: a character, or a range of the text before the step.
    private enum Piece {
        case put(Unicode.Scalar), keep(Range<Int>)
    }

    private typealias Match = (end: Int, with: [Piece])

    /// Replaces every match, from left to right. `match` gives what begins at an index.
    private mutating func replace(_ match: (Scalars, Int) -> Match?) {
        var out = Scalars(), at: [Int] = []
        out.reserveCapacity(scalars.count)
        at.reserveCapacity(scalars.count)
        var index = 0
        while index < scalars.count {
            guard let (end, pieces) = match(scalars, index) else {
                out.append(scalars[index])
                at.append(places[index])
                index += 1
                continue
            }
            var anchor = places[index]
            for piece in pieces {
                switch piece {
                case let .put(scalar):
                    out.append(scalar)
                    at.append(anchor)
                case let .keep(range) where !range.isEmpty:
                    out += scalars[range]
                    at += places[range]
                    anchor = max(anchor, places[range.upperBound - 1])
                case .keep: break
                }
            }
            index = end
        }
        (scalars, places) = (out, at)
    }

    private mutating func strip() {
        guard let first = scalars.firstIndex(where: { !PythonText.isSpace($0) }),
              let last = scalars.lastIndex(where: { !PythonText.isSpace($0) }) else { (scalars, places) = ([], []); return }
        (scalars, places) = (Array(scalars[first...last]), Array(places[first...last]))
    }

    // MARK: - The steps

    private typealias Step = (inout MappedText) -> Void

    nonisolated(unsafe) private static let steps: [Step] = {
        func words(_ words: String...) -> Step {
            let words = words.map { Array($0.unicodeScalars) }
            return { text in
                for word in words { text.replace { s, i in holds(s, word, at: i).map { ($0, [.put(" ")]) } } }
            }
        }
        /// `\begin{equation}`, with or without a star.
        func equation(_ side: String) -> Step {
            let start = Array("\\\(side){equation".unicodeScalars)
            return { $0.replace { s, i in
                guard var at = holds(s, start, at: i) else { return nil }
                if at < s.count, s[at] == "*" { at += 1 }
                return at < s.count && s[at] == "}" ? (at + 1, [.put(" ")]) : nil
            } }
        }
        /// A command that is taken out, or a space where it stood; with the white space after it.
        func command(_ name: String, space: Bool) -> Step {
            let word = Array("\\\(name)".unicodeScalars)
            return { $0.replace { s, i in
                guard let end = holds(s, word, at: i), end == s.count || !isWord(s[end]) else { return nil }
                return space ? (end, [.put(" ")]) : (afterSpace(s, end), [])
            } }
        }
        /// `\name{X}` as `X`, up to the first closing brace.
        func unwrap(_ name: String, star: Bool = false, dropsDot: Bool = false) -> Step {
            let word = Array("\\\(name)".unicodeScalars)
            return { $0.replace { s, i in
                guard var at = holds(s, word, at: i) else { return nil }
                if star, at < s.count, s[at] == "*" { at += 1 }
                guard at < s.count, s[at] == "{", let end = s[at...].firstIndex(of: "}") else { return nil }
                return (end + 1, [.keep((at + 1)..<(dropsDot && end > at + 1 && s[end - 1] == "." ? end - 1 : end))])
            } }
        }
        /// The marker of an environment that is only layout here.
        func marker(_ side: String) -> Step {
            let word = Array("\\\(side){".unicodeScalars)
            return { $0.replace { s, i in
                guard let start = holds(s, word, at: i), let close = s[start...].firstIndex(of: "}") else { return nil }
                let name = s[start..<close], bare = name.last == "*" ? name.dropLast() : name
                guard environments.contains(Array(bare)) else { return nil }
                if side == "begin", close + 1 < s.count, s[close + 1] == "[", let option = s[close...].firstIndex(of: "]") {
                    return (option + 1, [])
                }
                return (close + 1, [])
            } }
        }
        let spaces: Step = { $0.replace { s, i in PythonText.isSpace(s[i]) ? (afterSpace(s, i), [.put(" ")]) : nil } }
        let tight: Step = { $0.replace { s, i in
            guard PythonText.isSpace(s[i]) else { return nil }
            let next = afterSpace(s, i)
            return next < s.count && ".,;:".unicodeScalars.contains(s[next]) ? (next + 1, [.keep(next..<(next + 1))]) : nil
        } }
        return [
            words("\\["), words("\\]"), equation("begin"), equation("end"), words("$$"), words("$"),
            command("quad", space: true), command("qquad", space: true),
            { $0.replace { s, i in s[i] == "\\" && i + 1 < s.count && ",;!:".unicodeScalars.contains(s[i + 1]) ? (i + 2, [.put(" ")]) : nil } },
            unwrap("text"), unwrap("paragraph", dropsDot: true), unwrap("subsection"), unwrap("section", star: true),
            unwrap("textbf", dropsDot: true), unwrap("emph"), unwrap("textit"),
            { $0.replace(comment) },
            command("item", space: false), command("noindent", space: false), marker("begin"), marker("end"),
            { $0.replace { s, i in  // `&=`
                guard s[i] == "&", case let next = afterSpace(s, i + 1), next < s.count, s[next] == "=" else { return nil }
                return (next + 1, [.put("=")])
            } },
            { $0.replace { s, i in s[i] == "\\" && i + 1 < s.count && s[i + 1] == "\\" ? (afterSpace(s, i + 2), [.put(" ")]) : nil } },
            { $0.replace { s, i in
                guard i + 2 < s.count, s[i + 1] == "&", PythonText.isSpace(s[i]), PythonText.isSpace(s[i + 2]) else { return nil }
                return (i + 3, [.put(" ")])
            } },
            { $0.replace { s, i in label(s, i, wordLabel) } },
            { $0.replace { s, i in label(s, i, symbolLabel) } },
            { $0.strip() }, spaces, tight,
            { $0.replace { s, i in s[i].value < 0x80 ? nil : macros[s[i]].map { (i + 1, $0.map(Piece.put)) } } },
            spaces, { $0.strip() }, tight,
        ]
    }()

    /// A comment up to its line end, which stays. A `%` after an odd run of backslashes is a percent sign.
    private static func comment(_ s: Scalars, _ start: Int) -> Match? {
        guard s[start] == "%" || s[start] == "\\", start == 0 || s[start - 1] != "\\" else { return nil }
        var at = start
        while at + 1 < s.count, s[at] == "\\", s[at + 1] == "\\" { at += 2 }
        guard at < s.count, s[at] == "%", let end = s[at...].firstIndex(of: "\n") else { return nil }
        return (end + 1, [.keep(start..<at), .put("\n")])
    }

    /// The colon of a label at the start of the text or of a sentence is taken out (`Case A: x` as `Case A x`).
    private static func label(_ s: Scalars, _ start: Int, _ body: (Scalars, Int) -> Int?) -> Match? {
        /// The end of the match whose label begins at `first`, and the index of its colon.
        func match(_ first: Int) -> (colon: Int, end: Int)? {
            guard let colon = body(s, first), colon < s.count, s[colon] == ":" else { return nil }
            let end = afterSpace(s, colon + 1)
            return end > colon + 1 && end < s.count && (s[end] == "\\" || isLetter(s[end])) ? (colon, end) : nil
        }
        if start == 0, let (colon, end) = match(0) { return (end, [.keep(0..<colon), .put(" ")]) }
        guard s[start] == ".", case let first = afterSpace(s, start + 1), first > start + 1, let (colon, end) = match(first) else { return nil }
        return (end, [.keep(start..<first), .keep(first..<colon), .put(" ")])
    }

    /// A letter, then 2 to 30 letters, digits, `_` or `-`.
    private static func wordLabel(_ s: Scalars, _ start: Int) -> Int? {
        guard start < s.count, isLetter(s[start]) else { return nil }
        let count = s[(start + 1)...].prefix(31) { isWord($0) || $0 == "-" }
        return (2...30).contains(count) ? start + 1 + count : nil
    }

    /// A σ, a ρ or a backslash, then 3 to 80 word characters, `-`, `,`, `+`, `\` or spaces.
    private static func symbolLabel(_ s: Scalars, _ start: Int) -> Int? {
        guard start < s.count, s[start] == "σ" || s[start] == "ρ" || s[start] == "\\" else { return nil }
        let count = s[(start + 1)...].prefix(81) { isWord($0) || "-, +\\".unicodeScalars.contains($0) }
        return (3...80).contains(count) ? start + 1 + count : nil
    }

    private static let environments = Set(["itemize", "enumerate", "center", "tabular", "lemma", "theorem", "proof", "abstract",
                                           "document", "align", "gather", "cases"].map { Array($0.unicodeScalars) })

    private static let macros: [Unicode.Scalar: Scalars] = [
        "α": "alpha", "β": "beta", "γ": "gamma", "δ": "delta", "ε": "varepsilon", "ζ": "zeta", "η": "eta", "θ": "theta",
        "ι": "iota", "κ": "kappa", "λ": "lambda", "μ": "mu", "ν": "nu", "ξ": "xi", "π": "pi", "ρ": "rho", "σ": "sigma",
        "τ": "tau", "υ": "upsilon", "φ": "varphi", "χ": "chi", "ψ": "psi", "ω": "omega",
        "Γ": "Gamma", "Δ": "Delta", "Θ": "Theta", "Λ": "Lambda", "Ξ": "Xi", "Π": "Pi", "Σ": "Sigma", "Φ": "Phi", "Ψ": "Psi", "Ω": "Omega",
        "≠": "neq", "≤": "leq", "≥": "geq", "≡": "equiv", "≈": "approx", "∼": "sim",
        "∈": "in", "∉": "notin", "⊂": "subset", "⊃": "supset", "⊆": "subseteq", "⊇": "supseteq", "∪": "cup", "∩": "cap", "∅": "emptyset",
        "→": "to", "←": "leftarrow", "↔": "leftrightarrow", "⇒": "Rightarrow", "⇐": "Leftarrow", "⇔": "Leftrightarrow", "↦": "mapsto",
        "∞": "infty", "∂": "partial", "∇": "nabla",
        "⋅": "cdot", "×": "times", "∘": "circ", "±": "pm", "∓": "mp", "·": "cdot",
    ].mapValues { (name: String) in Array("\\\(name) ".unicodeScalars) }

    // MARK: - Characters

    /// The index after `word` when it stands at `start`.
    static func holds(_ s: Scalars, _ word: Scalars, at start: Int) -> Int? {
        guard start + word.count <= s.count else { return nil }
        for offset in word.indices where s[start + offset] != word[offset] { return nil }
        return start + word.count
    }

    static func afterSpace(_ s: Scalars, _ start: Int) -> Int {
        var at = start
        while at < s.count, PythonText.isSpace(s[at]) { at += 1 }
        return at
    }

    static func isLetter(_ scalar: Unicode.Scalar) -> Bool { ("a"..."z").contains(scalar) || ("A"..."Z").contains(scalar) }

    /// `str.isalnum()` of one character: a letter or a number, and no combining mark.
    static func isAlphanumeric(_ scalar: Unicode.Scalar) -> Bool {
        if scalar.value < 0x80 { return isLetter(scalar) || ("0"..."9").contains(scalar) }
        switch scalar.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter: return true
        default: return scalar.properties.numericType != nil
        }
    }

    /// What `\w` matches.
    static func isWord(_ scalar: Unicode.Scalar) -> Bool { scalar == "_" || isAlphanumeric(scalar) }
}

extension Collection where Element == Unicode.Scalar {
    /// How many of the first `limit` scalars, counted from the first, pass the test one after another.
    fileprivate func prefix(_ limit: Int, _ passes: (Unicode.Scalar) -> Bool) -> Int {
        var count = 0
        for scalar in self {
            guard count < limit, passes(scalar) else { break }
            count += 1
        }
        return count
    }

    /// The scalars as a string.
    var asText: String {
        var view = String.UnicodeScalarView()
        view.append(contentsOf: self)
        return String(view)
    }
}
