import Foundation

/// A paragraph of the body of a manuscript, as a sequence of marks: what its sentences are made of,
/// without the layout around them (issue 219).
struct BodyParagraph {
    enum Kind: Equatable {
        /// A character of the paragraph's own text.
        case letter(Character)
        /// A character in the argument of a command this reader does not know: it may be printed or not.
        case foreign(Character)
        case space
        /// A space at which no sentence ends: `~`, `\ ` and the thin spaces.
        case tie
        /// `\@`: after a period it says that no sentence ends there, before one that a sentence does.
        case pin
        /// Inline math. `ends`: its last character is a period.
        case math(ends: Bool)
        /// A citation, a reference, text printed as it is written, or a command without an argument.
        case reference
        case display(ends: Bool)
        /// A list that stands inside the paragraph, with no empty line before it.
        case list
    }

    struct Mark {
        let kind: Kind
        /// The characters of `BodyReader.code` it stands for.
        let range: Range<Int>
    }

    let marks: [Mark]
    /// The innermost environment around the paragraph that is not only layout: `proof`, `abstract`.
    let context: String?
}

/// Reads the body paragraphs of one file of a manuscript.
///
/// A paragraph is a run of lines that are not blank. It also ends at `\par`, a heading, and at the
/// start and the end of a statement and of an environment such as `proof`. A page break set by hand
/// does not end it, though TeX ends the paragraph there: it is about the pages of a draft, and the
/// author wrote the lines around it as one run. Statements, the
/// items of lists and floats are passed over whole. An empty line in a verbatim environment ends no
/// paragraph, and a line that holds only a comment is not blank: TeX reads neither as an empty line.
struct BodyReader {
    let code: [Character]
    private let offsets: [Int]
    private let source: Audit.Source
    private let names: EnvironmentNames
    private(set) var paragraphs: [BodyParagraph] = []
    /// The environments that have no end in this file: name and line.
    private(set) var unclosed: [(name: String, line: Int)] = []
    /// The lines on which the reader met an `\input`, with the environment around it.
    private(set) var includes: [Int: String?] = [:]
    private var contexts: [String]
    private var marks: [BodyParagraph.Mark] = []
    private var ended = false
    /// How many arguments of unknown commands the reader is in, one inside another.
    private var depth = 0
    private static let deepest = 20

    init(_ source: Audit.Source, names: EnvironmentNames, context: String?) {
        self.source = source
        self.names = names
        let expanded = names.expanded(source.code)
        code = expanded.chars
        offsets = expanded.offsets
        contexts = context.map { [$0] } ?? []
        walk(BodyReader.bodyStart(code)..<code.count, foreign: false)
        flush()
    }

    func line(of index: Int) -> Int { source.line(of: offsets[index]) }

    /// After `\begin{document}`, or the start of a file that has none.
    private static func bodyStart(_ code: [Character]) -> Int {
        for command in LatexText.commands(code) where command.name == "begin" {
            if let (name, after) = LatexText.environmentName(code, from: command.end), name == "document" { return after }
        }
        return 0
    }

    // MARK: marks

    private mutating func add(_ kind: BodyParagraph.Kind, _ range: Range<Int>) {
        marks.append(BodyParagraph.Mark(kind: kind, range: range))
    }

    private mutating func flush() {
        let blank = { (mark: BodyParagraph.Mark) in mark.kind == .space || mark.kind == .tie }
        let kept = Array(marks.drop(while: blank).reversed().drop(while: blank).reversed())
        if !kept.isEmpty { paragraphs.append(BodyParagraph(marks: kept, context: contexts.last)) }
        marks = []
    }

    /// Whether nothing but white space stands before the line end at `index` on its line, as written.
    private func isBlankLine(at index: Int) -> Bool {
        let offset = offsets[index]
        let start = source.lineStarts[source.line(of: offset) - 1]
        return source.text[start..<offset].allSatisfy(\.isWhitespace)
    }

    // MARK: reading

    private mutating func walk(_ range: Range<Int>, foreign: Bool) {
        var index = range.lowerBound
        while index < range.upperBound, !ended {
            let ch = code[index]
            switch ch {
            case "\\":
                index = command(at: index, foreign: foreign)
                continue
            case "\n":
                if isBlankLine(at: index) { flush() } else { add(.space, index..<(index + 1)) }
            case "~":
                add(.tie, index..<(index + 1))
            case "$":
                index = dollar(at: index)
                continue
            case "{":
                if let after = switchHeading(at: index) { index = after; continue }
            case "}":
                break
            case LatexText.opaque:
                add(.reference, index..<(index + 1))
            default:
                add(ch.isWhitespace ? .space : foreign ? .foreign(ch) : .letter(ch), index..<(index + 1))
            }
            index += 1
        }
    }

    /// Reads the command whose backslash is at `start`; the index after it.
    private mutating func command(at start: Int, foreign: Bool) -> Int {
        let next = start + 1
        guard next < code.count else { return next }
        guard code[next].isLetter else { return controlSymbol(at: start, foreign: foreign) }
        var end = next
        while end < code.count, code[end].isLetter { end += 1 }
        let name = String(code[next..<end])
        if end < code.count, code[end] == "*" { end += 1 }
        switch name {
        case "begin": return begin(at: start, after: end)
        case "end": return self.end(at: start, after: end)
        case "input", "include":
            includes[line(of: start)] = .some(contexts.last)
            return skipArguments(from: end, 1)
        case "endinput":
            ended = true
            return end
        case "iffalse": return LatexReading.endOfConditional(code, from: end)
        case "if" where LatexReading.isNeverTrue(code, at: end): return LatexReading.endOfConditional(code, from: end)
        case "textsuperscript" where isRightAfterStop:
            let after = LatexReading.endOfAdjacentGroups(code, from: end)
            add(.reference, start..<after)
            return after
        case "def", "gdef", "edef", "xdef": return LatexReading.endOfDefinition(code, from: end)
        default: break
        }
        if CommandTable.headings.contains(name) {
            flush()
            return skipArguments(from: end, 1)
        }
        if CommandTable.breaks.contains(name) { flush(); return end }
        if let count = CommandTable.withoutText[name] { return skipArguments(from: end, count) }
        if CommandTable.glue.contains(name) { return LatexReading.endOfGlue(code, from: end) }
        if CommandTable.layout.contains(name) { return end }
        if CommandTable.spaces.contains(name) { add(.space, start..<end); return end }
        if CommandTable.letters.contains(name) {
            add(foreign ? .foreign(name.first!) : .letter(name.first!), start..<end)
            return end
        }
        if let leading = CommandTable.withText[name] {
            let at = skipArguments(from: end, leading)
            return CommandTable.fontCommands.contains(name) ? heading(at: at) ?? at : at
        }
        if CommandTable.isReference(name) {
            let after = LatexReading.endOfAdjacentGroups(code, from: end)
            add(.reference, start..<after)
            return after
        }
        return unknown(start..<end)
    }

    /// A command this reader does not know: its arguments may be text, and it may print something.
    private mutating func unknown(_ range: Range<Int>) -> Int {
        var at = range.upperBound
        var walked = false
        while at < code.count, code[at] == "{" || code[at] == "[", let group = LatexText.group(code, at: at) {
            if code[at] == "{", depth < BodyReader.deepest {
                depth += 1
                walk(group.range, foreign: true)
                depth -= 1
                walked = true
            }
            at = group.end
        }
        if !walked { add(.reference, range.lowerBound..<at) }
        return at
    }

    private mutating func controlSymbol(at start: Int, foreign: Bool) -> Int {
        let end = start + 2
        switch code[start + 1] {
        case "(": return math(start, contentFrom: end, close: ")", display: false)
        case "[": return math(start, contentFrom: end, close: "]", display: true)
        case "\\":
            add(.space, start..<end)
            var at = end
            if at < code.count, code[at] == "*" { at += 1 }
            if at < code.count, code[at] == "[", let group = LatexText.group(code, at: at) { at = group.end }
            return at
        case " ", "\n", "\t", ",", ";", ":", "!", ">": add(.tie, start..<end)
        case "@": add(.pin, start..<end)
        case "&", "%", "#", "_", "$", "{", "}":
            add(foreign ? .foreign(code[start + 1]) : .letter(code[start + 1]), start..<end)
        default: break   // an accent, a hyphenation point, an italic correction
        }
        return end
    }

    // MARK: math

    private mutating func dollar(at start: Int) -> Int {
        let display = start + 1 < code.count && code[start + 1] == "$"
        let from = display ? start + 2 : start + 1
        guard let close = LatexReading.closingDollar(code, from: from) else {
            add(.reference, start..<from)
            return from
        }
        let end = display && close + 1 < code.count && code[close + 1] == "$" ? close + 2 : close + 1
        addMath(from..<close, whole: start..<end, display: display)
        return end
    }

    private mutating func math(_ start: Int, contentFrom from: Int, close: Character, display: Bool) -> Int {
        var at = from
        while at + 1 < code.count {
            guard code[at] == "\\" else { at += 1; continue }
            if code[at + 1] == close {
                addMath(from..<at, whole: start..<(at + 2), display: display)
                return at + 2
            }
            at += 2
        }
        add(.reference, start..<from)
        return from
    }

    private mutating func addMath(_ content: Range<Int>, whole: Range<Int>, display: Bool) {
        let ends = LatexReading.endsWithPeriod(code[content])
        if display { add(.display(ends: ends), whole); return }
        let text = String(code[content]).trimmingCharacters(in: .whitespacesAndNewlines)
        // The sign that a proof is over is not part of a sentence.
        if CommandTable.endOfProofSigns.contains(text) { return }
        let isNoteMark = (text.hasPrefix("^") || text.hasPrefix("{}^")) && isRightAfterStop
        add(isNoteMark ? .reference : .math(ends: ends), whole)
    }

    /// Whether the text so far ends as a sentence ends, with no space after it. A superscript there is
    /// the mark of a note or a citation.
    private var isRightAfterStop: Bool {
        guard let last = marks.last, last.kind != .space, last.kind != .tie else { return false }
        return SentenceCount.isStopped(marks[...])
    }

    // MARK: environments

    private mutating func begin(at start: Int, after: Int) -> Int {
        guard let (written, content) = LatexText.environmentName(code, from: after) else { return after }
        let kind = names.kind(written)
        switch kind {
        case .statement, .list, .passedOver, .display, .inlineMath:
            guard let close = LatexReading.endOfEnvironment(code, written, from: content) else {
                unclosed.append((written, line(of: start)))
                return LatexReading.endOfAdjacentGroups(code, from: content)
            }
            switch kind {
            case .statement: flush()
            case .list: add(.list, start..<close.after)
            case .display, .inlineMath: addMath(content..<close.start, whole: start..<close.after, display: kind == .display)
            default: break   // a float or a picture: TeX goes on with the paragraph around it
            }
            return close.after
        case .layout:
            return LatexReading.endOfAdjacentGroups(code, from: content)
        case .block(let takesArguments):
            flush()
            contexts.append(written)
            var at = content
            if takesArguments { return LatexReading.endOfAdjacentGroups(code, from: at) }
            while at < code.count, code[at] == "[", let group = LatexText.group(code, at: at) { at = group.end }
            return at
        }
    }

    private mutating func end(at start: Int, after: Int) -> Int {
        guard let (written, end) = LatexText.environmentName(code, from: after) else { return after }
        if written == "document" { ended = true; return end }
        if case .block = names.kind(written) {
            flush()
            if let open = contexts.lastIndex(of: written) { contexts.removeSubrange(open...) }
        }
        return end
    }

    // MARK: headings set in the paragraph

    /// Whether the paragraph has no text yet.
    private var isAtStart: Bool {
        !marks.contains {
            switch $0.kind {
            case .space, .tie, .pin: return false
            default: return true
            }
        }
    }

    /// `\emph{Step one.}` at the start of a paragraph is its heading, not its first sentence: at most
    /// eight words that end with a period or a colon, inside the group or right after it. The index
    /// after it, or `nil`.
    private func heading(at open: Int) -> Int? {
        guard isAtStart, open < code.count, code[open] == "{", let group = LatexText.group(code, at: open) else { return nil }
        let text = String(code[group.range]).trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.contains(where: \.isLetter), text.split(whereSeparator: \.isWhitespace).count <= 8 else { return nil }
        if let last = text.last, last == "." || last == ":" { return group.end }
        if group.end < code.count, code[group.end] == "." || code[group.end] == ":" { return group.end + 1 }
        return nil
    }

    /// `{\bf Step one.}`, the older way to write the same.
    private func switchHeading(at open: Int) -> Int? {
        var at = LatexText.skipSpace(code, from: open + 1)
        guard at < code.count, code[at] == "\\" else { return nil }
        let start = at + 1
        at = start
        while at < code.count, code[at].isLetter { at += 1 }
        return CommandTable.fontSwitches.contains(String(code[start..<at])) ? heading(at: open) : nil
    }

    /// The index after `count` braced arguments and the bracketed ones between them.
    private func skipArguments(from start: Int, _ count: Int) -> Int {
        LatexReading.endOfArguments(code, from: start, count: count)
    }
}
