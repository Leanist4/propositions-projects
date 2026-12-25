import Foundation

/// What one left-to-right pass over a manuscript file, or over the text of a proposition, finds: which
/// characters are code, where a display opened with `$$` opens and closes, and where the comments are
/// (issue 110). The port of `_scan_tex` in refresh-prop-locations.py.
///
/// It reads as TeX does, as far as delimiters need it: comments, control symbols (`\\`, `\$`), what
/// `LatexLiteral` names, and math mode (`$`, `$$`, `\[…\]`, `\(…\)`; an empty line ends it). The text of a
/// box in a formula is read by the same rules from text mode on, and the mode around it returns with its
/// closing brace.
struct LocationScan {
    typealias Scalars = [Unicode.Scalar]

    /// The lines, joined with line feeds.
    let text: Scalars
    let lineStarts: [Int]
    /// Whether a character is code: in no comment, and not literal text.
    private(set) var live: [Bool]
    private(set) var startsControl: [Bool]
    /// The offset of each `$$` that is a delimiter, and whether it opens a display.
    private(set) var displays: [Int: Bool] = [:]
    /// The offset of each comment, and where it ends.
    private(set) var comments: [Int: Int] = [:]

    private enum Mode { case text, inline, display, bracket, paren }

    init(_ lines: [Scalars]) {
        var text = Scalars(), starts: [Int] = []
        for (index, line) in lines.enumerated() {
            if index > 0 { text.append("\n") }
            starts.append(text.count)
            text += line
        }
        self.text = text
        lineStarts = starts
        live = [Bool](repeating: false, count: text.count)
        startsControl = live
        read()
    }

    /// The line, counted from 1, that holds an offset.
    func line(of offset: Int) -> Int {
        var low = 0, high = lineStarts.count
        while low < high {
            let middle = (low + high) / 2
            if lineStarts[middle] <= offset { low = middle + 1 } else { high = middle }
        }
        return low
    }

    private mutating func markLive(_ range: Range<Int>) { for index in range { live[index] = true } }

    private mutating func read() {
        let s = text, n = s.count
        var mode = Mode.text
        var boxes: [(depth: Int, mode: Mode)] = []  // open text boxes: brace depth inside, mode around
        var depth = 0
        var i = 0
        while i < n {
            switch s[i] {
            case "%":
                let end = Self.next("\n", in: s, from: i) ?? n
                comments[i] = end
                i = end
                continue
            case "\n":
                if Self.isEmptyLine(s, after: i) { mode = .text }  // an empty line ends any math mode
                i += 1
                continue
            case "\\":
                i = control(at: i, &mode, &boxes, &depth)
                continue
            default: break
            }
            live[i] = true
            if !boxes.isEmpty {
                if s[i] == "{" { depth += 1 }
                if s[i] == "}" { if depth > 0 { depth -= 1 } else { (depth, mode) = boxes.removeLast() } }
            }
            if s[i] == "$" {
                let isDouble = i + 1 < n && s[i + 1] == "$"
                switch mode {
                case .text where isDouble: (displays[i], mode) = (true, .display)
                case .text: mode = .inline
                case .inline: mode = .text
                case .display where isDouble: (displays[i], mode) = (false, .text)
                default: break
                }
                if isDouble, displays[i] != nil {
                    live[i + 1] = true
                    i += 1
                }
            }
            i += 1
        }
    }

    /// Reads the control sequence at `i` with its literal text, and gives the index after both.
    private mutating func control(at i: Int, _ mode: inout Mode, _ boxes: inout [(depth: Int, mode: Mode)], _ depth: inout Int) -> Int {
        let s = text, n = s.count
        var end = Self.endOfLetters(s, i + 1)
        let isWord = end > i + 1
        // A `\` at the end of a line leaves the line end to the scan.
        if !isWord, !(end < n && s[end] == "\n") { end = min(i + 2, n) }
        startsControl[i] = true
        markLive(i..<end)
        guard isWord else {
            switch end == i + 2 ? s[i + 1] : " " {
            case "[" where mode == .text: mode = .bracket
            case "]" where mode == .bracket: mode = .text
            case "(" where mode == .text: mode = .paren
            case ")" where mode == .paren: mode = .text
            default: break
            }
            return end
        }
        let name = s[(i + 1)..<end].asText
        let argument = LatexLiteral.commands[name]
        // After `\verb` or `\url` a `%` is a character.
        var at = Self.skipSpaces(s, end, comments: name != "verb" && !(argument == .address && name != "href"))
        func holds(_ scalar: Unicode.Scalar) -> Bool { at < n && s[at] == scalar }
        switch argument {
        case .tokens(let count):
            for token in 0..<count {
                if token > 0 {
                    at = Self.skipSpaces(s, at)
                    if holds("=") { at = Self.skipSpaces(s, at + 1) }
                }
                at = Self.skipToken(s, at)
            }
            return at
        case .quote:
            if name == "verb" || name == "Verb", holds("*") { at += 1 }
            if name != "verb", holds("[") { at = Self.skipSpaces(s, Self.skipBracket(s, at)) }
            if name == "mintinline", holds("{") { at = Self.skipSpaces(s, Self.skipGroup(s, at)) }
            return Self.skipDelimited(s, at)
        case .address where name == "href":
            if holds("[") { at = Self.skipSpaces(s, Self.skipBracket(s, at)) }
            return holds("{") ? Self.skipGroup(s, at) : end
        case .address:
            return Self.skipDelimited(s, at)
        case nil: break
        }
        if name == "begin", let environment = Self.environment(s, at) {
            let bare = environment.name.last == "*" ? environment.name.dropLast() : environment.name[...]
            guard LatexLiteral.environments[bare.asText] != nil else { return end }
            let marker = Array("\\end{".unicodeScalars) + environment.name + ["}"]
            guard let close = Self.find(marker, in: s, from: environment.end) else { return n }
            startsControl[close] = true
            markLive(close..<(close + marker.count))
            return close + marker.count
        }
        if mode != .text, Self.textBoxes.contains(name) {
            at = Self.boxArgument(s, name, at)
            if holds("{") {
                boxes.append((depth, mode))
                (mode, depth) = (.text, 0)
                return at + 1
            }
        }
        return end
    }

    // MARK: - Where things end

    private static let textBoxes: Set<String> = [
        "text", "mbox", "hbox", "textrm", "textit", "textbf", "textsf", "texttt", "textnormal", "intertext",
        "fbox", "makebox", "framebox", "parbox", "textup", "textsc", "textsl", "textmd", "shortintertext",
    ]

    static func next(_ scalar: Unicode.Scalar, in s: Scalars, from start: Int) -> Int? {
        var at = start
        while at < s.count { if s[at] == scalar { return at }; at += 1 }
        return nil
    }

    static func find(_ word: Scalars, in s: Scalars, from start: Int) -> Int? {
        var at = start
        while at + word.count <= s.count { if MappedText.holds(s, word, at: at) != nil { return at }; at += 1 }
        return nil
    }

    static func endOfLetters(_ s: Scalars, _ start: Int) -> Int {
        var at = start
        while at < s.count, MappedText.isLetter(s[at]) { at += 1 }
        return at
    }

    private static func isBlank(_ scalar: Unicode.Scalar) -> Bool { scalar == " " || scalar == "\t" }

    private static func skipBlanks(_ s: Scalars, _ start: Int) -> Int {
        var at = start
        while at < s.count, isBlank(s[at]) { at += 1 }
        return at
    }

    /// Whether the line after the line end at `i` is empty, or the text ends there.
    private static func isEmptyLine(_ s: Scalars, after i: Int) -> Bool {
        let at = skipBlanks(s, i + 1)
        return at >= s.count || s[at] == "\n"
    }

    /// The end of the braced group that opens at `i`: its matching `}`, `\{` and `\}` not counting; the end
    /// of the text if it never closes.
    static func skipGroup(_ s: Scalars, _ i: Int) -> Int {
        var depth = 0, at = i
        while at < s.count {
            switch s[at] {
            case "\\": at += 1
            case "{": depth += 1
            case "}":
                depth -= 1
                if depth == 0 { return at + 1 }
            default: break
            }
            at += 1
        }
        return s.count
    }

    /// The end of the argument that opens at `i` and closes with `close` outside braces, comments left out;
    /// `i` when it does not close before an empty line.
    private static func skipArgument(_ s: Scalars, _ i: Int, _ close: Unicode.Scalar) -> Int {
        var depth = 0, at = i + 1
        while at < s.count {
            if s[at] == "%" { at = next("\n", in: s, from: at) ?? s.count; continue }
            if s[at] == close, depth == 0 { return at + 1 }
            if s[at] == "\n", isEmptyLine(s, after: at) { return i }
            if s[at] == "{" { depth += 1 }
            if s[at] == "}" { depth -= 1 }
            at += s[at] == "\\" ? 2 : 1
        }
        return i
    }

    /// The end of a literal argument at `i`: a braced group, or up to the next copy of the delimiter on the
    /// line, or the end of the line when there is none.
    private static func skipDelimited(_ s: Scalars, _ i: Int) -> Int {
        guard i < s.count, s[i] != "\n" else { return i }
        if s[i] == "{" { return skipGroup(s, i) }
        var at = i + 1
        while at < s.count, s[at] != "\n" { if s[at] == s[i] { return at + 1 }; at += 1 }
        return at
    }

    /// TeX skips spaces after a control word before it reads the argument, and one line end with the spaces
    /// after it, unless the next line is empty. A comment goes with its line end, and any number of them may
    /// follow; without `comments` a `%` is a character.
    private static func skipSpaces(_ s: Scalars, _ start: Int, comments: Bool = true) -> Int {
        var i = start
        while true {
            i = skipBlanks(s, i)
            let isComment = comments && i < s.count && s[i] == "%"
            guard let end = isComment ? next("\n", in: s, from: i) : i, end < s.count, s[end] == "\n" else { return i }
            let after = skipBlanks(s, end + 1)
            if after >= s.count || s[after] == "\n" { return i }
            i = after
            if !isComment, !(comments && s[i] == "%") { return i }
        }
    }

    /// The end of the token at `start`: a control sequence, one character, or the `\par` that TeX makes of
    /// an empty line. `start` is a place `skipSpaces` gave, so the line after a comment or a line end there
    /// is empty.
    private static func skipToken(_ s: Scalars, _ start: Int) -> Int {
        var i = start
        if i < s.count, s[i] == "%" { i = next("\n", in: s, from: i) ?? s.count }
        guard i < s.count else { return i }
        if s[i] == "\n" { return next("\n", in: s, from: i + 1) ?? s.count }
        guard s[i] == "\\" else { return i + 1 }
        let end = endOfLetters(s, i + 1)
        return end == i + 1 && !(end < s.count && s[end] == "\n") ? min(i + 2, s.count) : end
    }

    /// The end of the optional `[…]` at `i`: the first `]` on its line outside braces, or the line end.
    private static func skipBracket(_ s: Scalars, _ i: Int) -> Int {
        var depth = 0, at = i + 1
        while at < s.count, s[at] != "\n" {
            switch s[at] {
            case "\\": at += 1
            case "{": depth += 1
            case "}" where depth > 0: depth -= 1
            case "]" where depth == 0: return at + 1
            default: break
            }
            at += 1
        }
        return at
    }

    /// Where the text of the box `name` starts: past the optional arguments of a box that takes them, and
    /// past the width of `\parbox`, a braced one or a length such as `\linewidth`.
    private static func boxArgument(_ s: Scalars, _ name: String, _ start: Int) -> Int {
        var i = start
        if ["makebox", "framebox", "parbox"].contains(name) {
            while i < s.count, s[i] == "[", case let end = skipArgument(s, i, "]"), end > i { i = skipSpaces(s, end) }
        }
        guard name == "parbox", i < s.count else { return i }
        if s[i] == "{" { return skipSpaces(s, skipArgument(s, i, "}")) }
        if s[i] == "\\", case let end = endOfLetters(s, i + 1), end > i + 1 { return skipSpaces(s, end) }
        return i
    }

    /// The name in the braces at `i`, letters and perhaps a star, and the index after them.
    static func environment(_ s: Scalars, _ i: Int) -> (name: Scalars, end: Int)? {
        guard i < s.count, s[i] == "{", case var end = endOfLetters(s, i + 1), end > i + 1 else { return nil }
        if end < s.count, s[end] == "*" { end += 1 }
        return end < s.count && s[end] == "}" ? (Array(s[(i + 1)..<end]), end + 1) : nil
    }
}
