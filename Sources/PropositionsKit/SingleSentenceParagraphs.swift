import Foundation

/// The body paragraphs of a manuscript that hold one sentence (issue 219).
///
/// The number of propositions is not the number of sentences: a proposition can be a clause, or
/// more than one sentence. So a ledger says where a sentence may end (at the end of a proposition),
/// and a proposition that does not end as a sentence ends goes on in the next one.
enum SingleSentenceParagraphs {
    enum Answer: Equatable {
        /// One sentence, as the propositions divide it.
        case ledger
        /// One sentence, by the punctuation of the TeX.
        case estimate
        /// The propositions give one sentence, and the text inside one of them looks like more. Not
        /// listed: a ledger often holds a passage of several sentences as one proposition.
        case disputed
        case no
    }

    /// The propositions of a ledger that are not retired, by the text they hold.
    struct LedgerText {
        /// White space as one space, comments taken away; by the first characters.
        private var byStart: [String: [[Character]]] = [:]
        private static let keyLength = 6

        init(jsonl text: String, name: String, names: EnvironmentNames) throws {
            let lines = text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
            for (index, raw) in lines.enumerated() {
                let body = LedgerOrder.stripped(raw)
                if body.isEmpty || body.hasPrefix("//") { continue }
                guard let value = try? JSONValue.parse(raw), value.isObject else {
                    throw Audit.Failure(message: "\(name) line \(index + 1): not a JSON object")
                }
                guard !value.has("retired"), let text = value["text"]?.string else { continue }
                let piece = names.expanded(LatexText.tokenize(Array(text)).code)
                let chars = LedgerText.collapsed(piece.chars, 0..<piece.chars.count).chars
                guard !chars.isEmpty else { continue }
                byStart[String(chars.prefix(LedgerText.keyLength)), default: []].append(chars)
            }
        }

        /// The characters of a range with each run of white space as one space and none at the ends,
        /// each with its index.
        static func collapsed(_ code: [Character], _ range: Range<Int>) -> (chars: [Character], indices: [Int]) {
            var chars: [Character] = []
            var indices: [Int] = []
            for index in range {
                if code[index].isWhitespace {
                    if let last = chars.last, last != " " { chars.append(" "); indices.append(index) }
                } else {
                    chars.append(code[index])
                    indices.append(index)
                }
            }
            if chars.last == " " { chars.removeLast(); indices.removeLast() }
            return (chars, indices)
        }

        /// The length of the longest proposition that stands at `start`.
        func longest(at start: Int, in chars: [Character]) -> Int {
            var best = 0
            for length in 1...LedgerText.keyLength where start + length <= chars.count {
                for text in byStart[String(chars[start..<(start + length)])] ?? []
                where text.count > best && (length == LedgerText.keyLength || text.count == length)
                    && start + text.count <= chars.count && chars[start..<(start + text.count)].elementsEqual(text) {
                    best = text.count
                }
            }
            return best
        }

        /// The marks of a paragraph as the propositions divide them, in order, or `nil` when they do
        /// not hold every word and every formula of it. What a heading or a label says is not asked for.
        func pieces(of paragraph: BodyParagraph, code: [Character]) -> [ArraySlice<BodyParagraph.Mark>]? {
            let marks = paragraph.marks
            guard let first = marks.first, let last = marks.last else { return nil }
            let (chars, indices) = LedgerText.collapsed(code, first.range.lowerBound..<last.range.upperBound)
            var pieces: [ArraySlice<BodyParagraph.Mark>] = []
            var from = 0        // in `chars`: where the next proposition can start
            var next = 0        // the first mark not yet held
            while let wanted = marks[next...].firstIndex(where: { SentenceCount.isText($0) || SentenceCount.isDisplay($0) }) {
                // The proposition has to start before the word ends; markup can stand before the word.
                guard let limit = indices[from...].firstIndex(where: { $0 >= marks[wanted].range.lowerBound }) else { return nil }
                var found: (start: Int, length: Int)?
                // A display can be a proposition without its delimiters.
                let latest = SentenceCount.isDisplay(marks[wanted])
                    ? (indices[from...].firstIndex { $0 >= marks[wanted].range.upperBound } ?? indices.count) - 1 : limit
                for start in from...max(from, latest) where found == nil {
                    let length = longest(at: start, in: chars)
                    if length > 0, start + length > limit { found = (start, length) }
                }
                guard let found else { return nil }
                from = found.start + found.length
                let end = indices[from - 1]
                var after = wanted + 1
                while after < marks.count, marks[after].range.lowerBound <= end { after += 1 }
                pieces.append(marks[next..<after])
                next = after
            }
            guard var closing = pieces.popLast() else { return nil }
            closing = marks[closing.startIndex...]
            return pieces + [closing]
        }
    }

    /// Whether the paragraph is of the kind that is counted at all: it has a word of its own, ends as
    /// text ends, holds no list, and is not a sentence with a display and more text after it.
    static func isCandidate(_ paragraph: BodyParagraph) -> Bool {
        let marks = paragraph.marks
        let ownWord = marks.contains { if case .letter(let ch) = $0.kind { return ch.isLetter } else { return false } }
        guard ownWord, !marks.contains(where: { $0.kind == .list }), let last = SentenceCount.lastWord(marks[...]) else { return false }
        if let display = marks.firstIndex(where: SentenceCount.isDisplay), marks[..<display].contains(where: SentenceCount.isText),
           marks[display...].contains(where: SentenceCount.isText) { return false }
        if SentenceCount.isDisplay(marks[last]) || SentenceCount.isStopped(marks[...]) { return true }
        return SentenceCount.letter(marks[last].kind).map { ":：…".contains($0) } ?? false
    }

    /// Whether the paragraph is one sentence, and whether the ledger was what counted it.
    static func judge(_ paragraph: BodyParagraph, code: [Character], ledger: LedgerText?) -> (answer: Answer, byLedger: Bool) {
        let marks = paragraph.marks[...]
        let pieces = ledger?.pieces(of: paragraph, code: code)
        guard isCandidate(paragraph) else { return (.no, pieces != nil) }
        let stops = marks.indices.filter { SentenceCount.ends(at: $0, in: marks) }
        let isOne = SentenceCount.sentences(marks, stops: stops) == 1
        guard let pieces else { return (isOne ? .estimate : .no, false) }
        let ledgerStops = pieces.dropLast().filter { SentenceCount.isStopped($0) && !SentenceCount.goesOn(marks, from: $0.endIndex) }
            .map { $0.endIndex - 1 }
        guard SentenceCount.sentences(marks, stops: ledgerStops) == 1 else { return (.no, true) }
        return (isOne ? .ledger : .disputed, true)
    }
}

/// `propositions single-sentence-paragraphs`. Exit codes: 0 the paragraphs were listed, there are
/// none, or the check is off; 2 a file cannot be read or is not in its format.
public enum SingleSentenceParagraphsRun {
    public static func run(tex: String, jsonl: String?, article: String?, workingDirectory: URL) -> CommandResult {
        do {
            if let article {
                guard let data = LedgerOrder.read(WriteParagraphRun.resolve(article, workingDirectory))?.data else {
                    throw Audit.Failure(message: "cannot read \(CiteOrder.visible(article))")
                }
                if try !Article.parse(data).singleSentenceParagraphs {
                    return CommandResult(stdout: ["not checked: \(Article.fileName) sets single_sentence_paragraphs to false"], exitCode: 0)
                }
            }
            return try report(tex: tex, jsonl: jsonl, workingDirectory: workingDirectory)
        } catch let failure as Audit.Failure {
            return CommandResult(stderr: ["error: \(failure.message)"], exitCode: 2)
        } catch let failure as Article.Failure {
            return CommandResult(stderr: ["error: \(failure.message)"], exitCode: 2)
        } catch {
            return CommandResult(stderr: ["error: the inputs could not be read"], exitCode: 2)
        }
    }

    private static func report(tex: String, jsonl: String?, workingDirectory: URL) throws -> CommandResult {
        let main = WriteParagraphRun.resolve(tex, workingDirectory)
        let manuscript = try Audit.read(root: main.deletingLastPathComponent(), rootShown: ".", main: main)
        let local = LocalDeclarations(manuscript)
        let names = EnvironmentNames(manuscript.sources, styles: local.codes)
        var ledger: SingleSentenceParagraphs.LedgerText?
        if let jsonl {
            guard let text = Audit.text(of: WriteParagraphRun.resolve(jsonl, workingDirectory)) else {
                throw Audit.Failure(message: "ledger not found, or not UTF-8: \(CiteOrder.visible(jsonl))")
            }
            ledger = try SingleSentenceParagraphs.LedgerText(
                jsonl: text, name: CiteOrder.visible(URL(fileURLWithPath: jsonl).lastPathComponent), names: names)
        }
        var out: [String] = []
        var notes = manuscript.notes + local.notes
        var disputed: [String] = []
        var single = 0, total = 0, byLedger = 0
        // Where a file is read in, with the environment around it: a file read in at a place the
        // reader passed over (a statement, a list, a float, the preamble) is passed over too.
        var places: [[Int]: String?] = [:]
        for (index, source) in manuscript.sources.enumerated() {
            var context: String?
            // An included file called main.tex beside a main file of another name has no position of its
            // own (`ReadingOrder.position`): it is read as if it stood in the body.
            if index > 0, let position = manuscript.order.position(file: source.key, line: 1), position.count > 2 {
                guard let around = places[Array(position.dropLast(2))] else { continue }
                context = around
            }
            let reader = BodyReader(source, names: names, context: context)
            for (line, around) in reader.includes {
                if let place = manuscript.order.position(file: source.key, line: line) { places[place] = .some(around) }
            }
            let file = CiteOrder.visible(source.key ?? manuscript.order.mainName)
            notes += reader.unclosed.map {
                "[warn] \(file):L\($0.line): \\begin{\(CiteOrder.visible($0.name))} has no \\end in this file; the text after it is read as body text"
            }
            for paragraph in reader.paragraphs where paragraph.marks.contains(where: SentenceCount.isText) {
                total += 1
                let (answer, counted) = SingleSentenceParagraphs.judge(paragraph, code: reader.code, ledger: ledger)
                if counted { byLedger += 1 }
                let range = paragraph.marks[0].range.lowerBound..<paragraph.marks[paragraph.marks.count - 1].range.upperBound
                let place = "\(file):L\(reader.line(of: range.lowerBound))"
                var label = "ledger"
                switch answer {
                case .no: continue
                case .disputed: disputed.append(place); continue
                case .estimate: label = "estimate"
                case .ledger: break
                }
                single += 1
                if let context = paragraph.context { label += ", in \(CiteOrder.visible(context))" }
                // Text printed as it is written, and an address, are shown as one ellipsis.
                let text = SingleSentenceParagraphs.LedgerText.collapsed(reader.code, range).chars.reduce(into: "") { shown, ch in
                    if ch != LatexText.opaque { shown.append(ch) } else if shown.last != "…" { shown.append("…") }
                }
                out.append("\(place): [\(label)] \(CiteOrder.visible(text))")
            }
        }
        if !disputed.isEmpty {
            out.append("not listed, one sentence by the ledger and more by the punctuation inside a proposition: " + disputed.joined(separator: ", "))
        }
        out.append("\(single) paragraph(s) of one sentence among \(total) body paragraph(s) in "
            + "\(manuscript.sources.count) file(s); sentences counted from the ledger in \(byLedger) paragraph(s), "
            + "estimated from the TeX in \(total - byLedger)")
        return CommandResult(stdout: out, stderr: notes, exitCode: 0)
    }
}
