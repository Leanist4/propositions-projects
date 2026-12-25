import Foundation

/// The form in which the text of a proposition is compared with the manuscript: math delimiters, spacing
/// and structural macros, comments and runs of white space are taken out, and a Greek letter or a math
/// symbol is written as its LaTeX command.
///
/// The port of `normalize_for_match` (plugins/propositions/scripts/_lib/normalize.py). Its steps depend on
/// their order, and are the same steps here in the same order; `MatchTextTests` compares the two on many
/// texts. The text is handled as UTF-8 bytes, because a check compares thousands of propositions.
enum MatchText {
    typealias Bytes = [UInt8]

    static func normalized(_ text: String) -> Bytes { normalized(Bytes(text.utf8)) }

    static func normalized(_ text: Bytes) -> Bytes {
        var s = withoutDelimiters(text)
        s = unwrapped(s, "text")
        s = unwrapped(s, "paragraph", dropsDot: true)
        s = unwrapped(s, "subsection")
        s = unwrapped(s, "section", star: true)
        s = unwrapped(s, "textbf", dropsDot: true)
        s = unwrapped(s, "emph")
        s = unwrapped(s, "textit")
        s = withoutComments(s)
        s = withoutCommand(s, "item")
        s = withoutCommand(s, "noindent")
        s = withoutEnvironmentMarkers(s, "begin")
        s = withoutEnvironmentMarkers(s, "end")
        s = replacing(s, at: ampersand) { s, i in  // `&=`
            let next = afterSpace(s, i + 1)
            return next < s.count && s[next] == UInt8(ascii: "=") ? (next + 1, .byte(UInt8(ascii: "="))) : nil
        }
        s = replacing(s, at: backslash) { s, i in  // a line break
            i + 1 < s.count && s[i + 1] == backslash ? (afterSpace(s, i + 2), .byte(space)) : nil
        }
        s = withoutAlignment(s)
        s = withoutLabelColon(s, body: wordLabel)
        s = withoutLabelColon(s, body: symbolLabel)
        s = tight(collapsed(s))
        return tight(collapsed(withMacros(s)))
    }

    /// The form of a text whose lines are commented out: each `%` that begins a line is taken away first.
    static func uncommented(_ text: String) -> Bytes {
        let s = Bytes(text.utf8)
        var out: Bytes = []
        var i = 0
        while i < s.count {  // at the start of a line
            var at = i
            while at < s.count, s[at] == space || s[at] == 0x09 { at += 1 }
            if at < s.count, s[at] == percent {
                while at < s.count, s[at] == percent { at += 1 }
                i = at
            }
            let end = s[i...].firstIndex(of: lineFeed).map { $0 + 1 } ?? s.count
            out += s[i..<end]
            i = end
        }
        return normalized(out)
    }

    // MARK: - The steps

    private static let backslash = UInt8(ascii: "\\"), dollar = UInt8(ascii: "$"), percent = UInt8(ascii: "%")
    private static let ampersand = UInt8(ascii: "&"), open = UInt8(ascii: "{"), close = UInt8(ascii: "}")
    private static let space = UInt8(ascii: " "), lineFeed = UInt8(ascii: "\n"), dot = UInt8(ascii: "."), colon = UInt8(ascii: ":")

    private enum Replacement {
        case nothing, byte(UInt8), source(Range<Int>)
    }

    /// The text with each match that begins at the byte `mark` replaced, from left to right.
    private static func replacing(_ s: Bytes, at mark: UInt8, _ match: (Bytes, Int) -> (end: Int, with: Replacement)?) -> Bytes {
        guard var i = s.firstIndex(of: mark) else { return s }
        var out = Bytes()
        out.reserveCapacity(s.count)
        var last = 0
        while true {
            var from = i + 1
            if let (end, with) = match(s, i) {
                out += s[last..<i]
                switch with {
                case .nothing: break
                case let .byte(byte): out.append(byte)
                case let .source(range): out += s[range]
                }
                last = end
                from = end
            }
            guard from < s.count, let next = s[from...].firstIndex(of: mark) else { break }
            i = next
        }
        out += s[last...]
        return out
    }

    /// Math delimiters and spacing macros, each a space.
    private static func withoutDelimiters(_ s: Bytes) -> Bytes {
        let marked = replacing(s, at: backslash) { s, i in
            guard i + 1 < s.count else { return nil }
            switch s[i + 1] {
            case UInt8(ascii: "["), UInt8(ascii: "]"), UInt8(ascii: ","), UInt8(ascii: ";"), UInt8(ascii: "!"), colon:
                return (i + 2, .byte(space))
            case UInt8(ascii: "b"), UInt8(ascii: "e"):
                guard let name = holds(s, "\\begin{equation", at: i) ?? holds(s, "\\end{equation", at: i) else { return nil }
                let end = name < s.count && s[name] == UInt8(ascii: "*") ? name + 1 : name
                return end < s.count && s[end] == close ? (end + 1, .byte(space)) : nil
            case UInt8(ascii: "q"):
                guard let end = holds(s, "\\quad", at: i) ?? holds(s, "\\qquad", at: i), !isWord(s, at: end) else { return nil }
                return (end, .byte(space))
            default: return nil
            }
        }
        return replacing(marked, at: dollar) { s, i in (i + 1 < s.count && s[i + 1] == dollar ? i + 2 : i + 1, .byte(space)) }
    }

    /// `\name{X}` as `X`, up to the first closing brace.
    private static func unwrapped(_ s: Bytes, _ name: String, star: Bool = false, dropsDot: Bool = false) -> Bytes {
        let command = Bytes("\\\(name)".utf8)
        return replacing(s, at: backslash) { s, i in
            guard var at = holds(s, command, at: i) else { return nil }
            if star, at < s.count, s[at] == UInt8(ascii: "*") { at += 1 }
            guard at < s.count, s[at] == open, let end = s[at...].firstIndex(of: close) else { return nil }
            let kept = dropsDot && end - 1 > at && s[end - 1] == dot ? end - 1 : end
            return (end + 1, .source((at + 1)..<kept))
        }
    }

    /// A comment up to its line end, which stays. A `%` after an odd run of backslashes is a percent sign.
    private static func withoutComments(_ s: Bytes) -> Bytes {
        replacing(s, at: percent) { s, i in
            var run = i
            while run > 0, s[run - 1] == backslash { run -= 1 }
            guard (i - run) % 2 == 0, let end = s[i...].firstIndex(of: lineFeed) else { return nil }
            return (end + 1, .byte(lineFeed))
        }
    }

    private static func withoutCommand(_ s: Bytes, _ name: String) -> Bytes {
        let command = Bytes("\\\(name)".utf8)
        return replacing(s, at: backslash) { s, i in
            guard let end = holds(s, command, at: i), !isWord(s, at: end) else { return nil }
            return (afterSpace(s, end), .nothing)
        }
    }

    private static let environments = Set(["itemize", "enumerate", "center", "tabular", "lemma", "theorem", "proof", "abstract",
                                           "document", "align", "gather", "cases"].map { Bytes($0.utf8) })

    private static func withoutEnvironmentMarkers(_ s: Bytes, _ word: String) -> Bytes {
        let command = Bytes("\\\(word){".utf8)
        return replacing(s, at: backslash) { s, i in
            guard let start = holds(s, command, at: i) else { return nil }
            var end = start
            while end < s.count, (0x61...0x7A).contains(s[end]) { end += 1 }
            guard environments.contains(Bytes(s[start..<end])) else { return nil }
            if end < s.count, s[end] == UInt8(ascii: "*") { end += 1 }
            guard end < s.count, s[end] == close else { return nil }
            end += 1
            if word == "begin", end < s.count, s[end] == UInt8(ascii: "["), let option = s[end...].firstIndex(of: UInt8(ascii: "]")) {
                end = option + 1
            }
            return (end, .nothing)
        }
    }

    /// An `&` with white space on both sides, and that white space, as one space.
    private static func withoutAlignment(_ s: Bytes) -> Bytes {
        guard s.contains(ampersand) else { return s }
        var out = Bytes()
        out.reserveCapacity(s.count)
        var last = 0
        for i in s.indices where s[i] == ampersand && i > last {
            var before = i - 1
            while before > last, s[before] & 0xC0 == 0x80 { before -= 1 }
            guard spaceLength(s, before) == i - before, i + 1 < s.count, case let after = spaceLength(s, i + 1), after > 0 else { continue }
            out += s[last..<before]
            out.append(space)
            last = i + 1 + after
        }
        return out + s[last...]
    }

    /// The colon of a label at the start of the text or of a sentence (`Case A: x` as `Case A x`). `body`
    /// gives the index of the colon when a label begins at the index.
    private static func withoutLabelColon(_ s: Bytes, body: (Bytes, Int) -> Int?) -> Bytes {
        guard s.contains(colon) else { return s }
        /// The end of the match whose label begins at `start`, and the index of its colon.
        func label(_ start: Int) -> (colon: Int, end: Int)? {
            guard let at = body(s, start), at < s.count, s[at] == colon else { return nil }
            let end = afterSpace(s, at + 1)
            guard end > at + 1, end < s.count, s[end] == backslash || isLetter(s[end]) else { return nil }
            return (at, end)
        }
        var out = Bytes()
        out.reserveCapacity(s.count)
        var last = 0
        func take(_ found: (colon: Int, end: Int)) {
            out += s[last..<found.colon]
            out.append(space)
            last = found.end
        }
        if let found = label(0) { take(found) }
        var i = last
        while i < s.count, let at = s[i...].firstIndex(of: dot) {
            i = at + 1
            let start = afterSpace(s, i)
            if start > i, let found = label(start) {
                take(found)
                i = last
            }
        }
        return out + s[last...]
    }

    /// A letter and 2 to 30 letters, digits, `_` or `-`.
    private static func wordLabel(_ s: Bytes, _ start: Int) -> Int? {
        guard start < s.count, isLetter(s[start]) else { return nil }
        return run(s, from: start + 1, 2...30) { byte in byte == UInt8(ascii: "-") }
    }

    /// A σ, a ρ or a backslash, and 3 to 80 of those, of `,`, `+`, `-`, spaces and word characters.
    private static func symbolLabel(_ s: Bytes, _ start: Int) -> Int? {
        guard start < s.count else { return nil }
        let first: Int
        if s[start] == backslash { first = start + 1 }
        else if start + 1 < s.count, (s[start] == 0xCF && (s[start + 1] == 0x83 || s[start + 1] == 0x81)) { first = start + 2 }
        else { return nil }
        return run(s, from: first, 3...80) { byte in
            byte == space || (0x2B...0x2D).contains(byte) || byte == backslash  // `+`, `,` and `-`
        }
    }

    /// The end of the run of word characters and of the other bytes named, when it is of a length allowed.
    private static func run(_ s: Bytes, from start: Int, _ lengths: ClosedRange<Int>, _ other: (UInt8) -> Bool) -> Int? {
        var at = start, count = 0
        while at < s.count, count <= lengths.upperBound {
            if other(s[at]) { at += 1 } else if isWord(s, at: at) { at = scalar(s, at).next } else { break }
            count += 1
        }
        return lengths.contains(count) ? at : nil
    }

    /// Stripped, and each run of white space one space.
    private static func collapsed(_ s: Bytes) -> Bytes {
        var out = Bytes()
        out.reserveCapacity(s.count)
        var pending = false
        var i = 0
        while i < s.count {
            let length = spaceLength(s, i)
            if length > 0 {
                pending = !out.isEmpty
                i += length
                continue
            }
            if pending { out.append(space); pending = false }
            out.append(s[i])
            i += 1
        }
        return out
    }

    /// No space before a period, a comma, a semicolon or a colon, where every white space is one space.
    private static func tight(_ s: Bytes) -> Bytes {
        var out = Bytes()
        out.reserveCapacity(s.count)
        for i in s.indices {
            if s[i] == space, i + 1 < s.count {
                switch s[i + 1] {
                case dot, colon, UInt8(ascii: ","), UInt8(ascii: ";"): continue
                default: break
                }
            }
            out.append(s[i])
        }
        return out
    }

    private static let macros: [UInt32: Bytes] = {
        let names: [Unicode.Scalar: String] = [
        "α": "alpha", "β": "beta", "γ": "gamma", "δ": "delta", "ε": "varepsilon", "ζ": "zeta", "η": "eta",
        "θ": "theta", "ι": "iota", "κ": "kappa", "λ": "lambda", "μ": "mu", "ν": "nu", "ξ": "xi", "π": "pi",
        "ρ": "rho", "σ": "sigma", "τ": "tau", "υ": "upsilon", "φ": "varphi", "χ": "chi", "ψ": "psi", "ω": "omega",
        "Γ": "Gamma", "Δ": "Delta", "Θ": "Theta", "Λ": "Lambda", "Ξ": "Xi", "Π": "Pi", "Σ": "Sigma", "Φ": "Phi",
        "Ψ": "Psi", "Ω": "Omega", "≠": "neq", "≤": "leq", "≥": "geq", "≡": "equiv", "≈": "approx", "∼": "sim",
        "∈": "in", "∉": "notin", "⊂": "subset", "⊃": "supset", "⊆": "subseteq", "⊇": "supseteq", "∪": "cup",
        "∩": "cap", "∅": "emptyset", "→": "to", "←": "leftarrow", "↔": "leftrightarrow", "⇒": "Rightarrow",
        "⇐": "Leftarrow", "⇔": "Leftrightarrow", "↦": "mapsto", "∞": "infty", "∂": "partial", "∇": "nabla",
        "⋅": "cdot", "×": "times", "∘": "circ", "±": "pm", "∓": "mp", "·": "cdot",
        ]
        return Dictionary(uniqueKeysWithValues: names.map { ($0.key.value, Bytes("\\\($0.value) ".utf8)) })
    }()

    /// Each Greek letter and math symbol as its command and a space.
    private static func withMacros(_ s: Bytes) -> Bytes {
        guard s.contains(where: { $0 >= 0x80 }) else { return s }
        var out = Bytes()
        out.reserveCapacity(s.count + s.count / 4)
        var i = 0
        while i < s.count {
            guard s[i] >= 0x80 else { out.append(s[i]); i += 1; continue }
            let (value, next) = scalar(s, i)
            if let macro = macros[value.value] { out += macro } else { out += s[i..<next] }
            i = next
        }
        return out
    }

    // MARK: - Characters

    /// The index after `word` when it stands at `start`.
    static func holds(_ s: Bytes, _ word: Bytes, at start: Int) -> Int? {
        guard start + word.count <= s.count else { return nil }
        for offset in word.indices where s[start + offset] != word[offset] { return nil }
        return start + word.count
    }

    static func holds(_ s: Bytes, _ word: StaticString, at start: Int) -> Int? {
        guard start + word.utf8CodeUnitCount <= s.count else { return nil }
        for offset in 0..<word.utf8CodeUnitCount where s[start + offset] != word.utf8Start[offset] { return nil }
        return start + word.utf8CodeUnitCount
    }

    static func isLetter(_ byte: UInt8) -> Bool { (0x41...0x5A).contains(byte) || (0x61...0x7A).contains(byte) }

    /// The scalar at the first byte of one.
    static func scalar(_ s: Bytes, _ i: Int) -> (value: Unicode.Scalar, next: Int) {
        let lead = UInt32(s[i])
        let length = lead < 0x80 ? 1 : lead < 0xE0 ? 2 : lead < 0xF0 ? 3 : 4
        guard length > 1, i + length <= s.count else { return (Unicode.Scalar(s[i]), i + 1) }
        var value = lead & (0xFF >> UInt32(length + 1))
        for offset in 1..<length { value = value << 6 | UInt32(s[i + offset] & 0x3F) }
        return (Unicode.Scalar(value) ?? "\u{FFFD}", i + length)
    }

    /// Whether a word character (`\w`) stands at the index: a letter, a number or `_`, and no combining mark.
    static func isWord(_ s: Bytes, at i: Int) -> Bool {
        guard i < s.count else { return false }
        if s[i] < 0x80 { return isLetter(s[i]) || (0x30...0x39).contains(s[i]) || s[i] == UInt8(ascii: "_") }
        return isWord(scalar(s, i).value)
    }

    static func isWord(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter: true
        default: scalar == "_" || scalar.properties.numericType != nil
        }
    }

    /// How many bytes the white-space character at the index takes, or 0 when none stands there.
    static func spaceLength(_ s: Bytes, _ i: Int) -> Int {
        let byte = s[i]
        if byte < 0x80 { return byte == space || (0x09...0x0D).contains(byte) || (0x1C...0x1F).contains(byte) ? 1 : 0 }
        guard byte == 0xC2 || (0xE1...0xE3).contains(byte) else { return 0 }
        let (value, next) = scalar(s, i)
        return PythonText.isSpace(value) ? next - i : 0
    }

    static func afterSpace(_ s: Bytes, _ start: Int) -> Int {
        var i = start
        while i < s.count, case let length = spaceLength(s, i), length > 0 { i += length }
        return i
    }
}

/// A run of bytes looked for in many texts (Horspool's search).
struct ByteNeedle {
    let bytes: [UInt8]
    private let shift: [Int]

    init(_ bytes: [UInt8]) {
        self.bytes = bytes
        var shift = [Int](repeating: max(bytes.count, 1), count: 256)
        for (index, byte) in bytes.dropLast().enumerated() { shift[Int(byte)] = bytes.count - 1 - index }
        self.shift = shift
    }

    /// Whether the text holds the bytes; every text holds the empty run.
    func isIn(_ text: [UInt8]) -> Bool {
        let length = bytes.count
        guard length > 0 else { return true }
        guard length <= text.count else { return false }
        return text.withUnsafeBufferPointer { text in
            bytes.withUnsafeBufferPointer { bytes in
                shift.withUnsafeBufferPointer { shift in
                    var end = length - 1
                    let last = bytes[length - 1]
                    while end < text.count {
                        let byte = text[end]
                        if byte == last {
                            var offset = length - 2
                            let start = end - length + 1
                            while offset >= 0, text[start + offset] == bytes[offset] { offset -= 1 }
                            if offset < 0 { return true }
                        }
                        end += shift[Int(byte)]
                    }
                    return false
                }
            }
        }
    }
}
