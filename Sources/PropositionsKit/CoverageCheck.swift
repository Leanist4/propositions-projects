import ArgumentParser
import Foundation

/// The text of a line range that no proposition covers.
///
/// The port of `plugins/propositions/scripts/check-extraction-coverage.py` (issue 68). R1 of the ledger
/// validator asks whether the text of every proposition is in the manuscript; this check asks the
/// converse for one range: every piece of text there is covered by some proposition, or belongs to one
/// of seven kinds of structure that are not extracted. Coverage is counted by character, so that a
/// clause left out of a sentence is found. What a run prints and its exit code are the same as the
/// script's, except for the differences the specification `proposition-extraction` lists.
enum CoverageCheck {
    typealias Scalars = [Unicode.Scalar]

    struct Failure: Error { let message: String }

    struct Run: Equatable { let start: Int, end: Int, excerpt: String }
    /// `text` is that of a step heading, which a run prints so that a sentence taken for one is seen.
    struct Structure: Equatable { let kind: String, start: Int, end: Int, text: String? }
    struct Warning: Equatable { let id: String, message: String }

    struct Outcome {
        var candidates = 0
        var uncovered: [Run] = []
        var excluded: [Structure] = []
        var warnings: [Warning] = []
        var rules: [CheckReport.Rule] = []
    }

    /// A row of the ledger: its line in the file, and the object.
    typealias Row = (line: Int, value: JSONValue)

    /// The text of a file with the offset of each line start.
    struct Source {
        let text: Scalars
        let starts: [Int]

        init(_ text: Scalars) {
            self.text = text
            starts = (text.isEmpty ? [] : [0]) + text.indices.dropLast().filter { text[$0] == "\n" }.map { $0 + 1 }
        }

        func line(of offset: Int) -> Int {
            var low = 0, high = starts.count
            while low < high {
                let mid = (low + high) / 2
                if starts[mid] <= offset { low = mid + 1 } else { high = mid }
            }
            return low
        }

        /// The offsets of the lines `start` to `end`.
        func span(_ start: Int, _ end: Int) -> Range<Int> { starts[start - 1]..<(end < starts.count ? starts[end] : text.count) }
    }

    /// `START-END`, both lines of a file of `count` lines.
    static func range(_ spec: String, lines count: Int) throws(Failure) -> ClosedRange<Int> {
        let parts = PythonText.stripped(spec).unicodeScalars.split(separator: "-", omittingEmptySubsequences: false)
        let shown = PythonText.repr(.string(spec))
        guard parts.count == 2, parts.allSatisfy({ part in !part.isEmpty && part.allSatisfy { $0.properties.numericType == .decimal } }) else {
            throw Failure(message: "invalid --lines \(shown): expected START-END, e.g. 12-30")
        }
        // A number too large to hold is past the end of every file.
        let numbers = parts.map { part in
            part.reduce(0) { value, digit in
                let (tens, over) = value.multipliedReportingOverflow(by: 10)
                return over || tens > Int.max - 9 ? Int.max / 10 : tens + Int(digit.properties.numericValue ?? 0)
            }
        }
        guard numbers[0] >= 1, numbers[1] >= numbers[0], numbers[1] <= count else {
            throw Failure(message: "invalid --lines \(shown): the file has \(count) lines")
        }
        return numbers[0]...numbers[1]
    }

    static func rows(_ text: Scalars, shown: String) throws(Failure) -> [Row] {
        var rows: [Row] = []
        for (index, raw) in PythonText.lines(text.asText).enumerated() {
            let bare = PythonText.stripped(raw)
            if bare.isEmpty || bare.unicodeScalars.starts(with: "//".unicodeScalars) { continue }
            guard let value = try? JSONValue.parse(raw) else { throw Failure(message: "\(shown) line \(index + 1): invalid JSON") }
            guard value.isObject else { throw Failure(message: "\(shown) line \(index + 1): not a JSON object") }
            rows.append((index + 1, value))
        }
        return rows
    }

    // MARK: - Structure that is not extracted

    private static func at(_ text: Scalars, _ word: String, _ index: Int) -> Int? { MappedText.holds(text, Array(word.unicodeScalars), at: index) }

    /// The offset after the brace group that opens at `open`, or the end of the text.
    private static func braceEnd(_ text: Scalars, _ open: Int) -> Int {
        var depth = 0
        for index in open..<text.count where index == 0 || text[index - 1] != "\\" {
            if text[index] == "{" { depth += 1 }
            if text[index] == "}" {
                depth -= 1
                if depth == 0 { return index + 1 }
            }
        }
        return text.count
    }

    /// The offset after the brace group that opens at `open`, or nil when it never closes.
    private static func groupEnd(_ text: Scalars, _ open: Int) -> Int? {
        var depth = 0, index = open
        while index < text.count {
            if text[index] == "\\" { index += 2; continue }
            if text[index] == "{" { depth += 1 }
            if text[index] == "}" { depth -= 1 }
            index += 1
            if depth == 0 { return index }
        }
        return nil
    }

    /// The text with each comment written as spaces, so that every offset stays.
    private static func withoutComments(_ text: Scalars) -> Scalars {
        var code = text
        for range in comments(text) { for index in range { code[index] = " " } }
        return code
    }

    /// The offset after `[…]` when one opens at `index`, and `index` otherwise.
    private static func afterOption(_ text: Scalars, _ index: Int) -> Int {
        guard index < text.count, text[index] == "[", let close = text[index...].firstIndex(of: "]") else { return index }
        return close + 1
    }

    /// The ranges that `match` gives the end of, from left to right, none inside another.
    private static func matches(_ text: Scalars, _ match: (Int) -> Int?) -> [Range<Int>] {
        var found: [Range<Int>] = [], index = 0
        while index < text.count {
            if text[index] == "\\", let end = match(index) { found.append(index..<end); index = end } else { index += 1 }
        }
        return found
    }

    private static func comments(_ text: Scalars) -> [Range<Int>] {
        var found: [Range<Int>] = [], backslashes = 0
        for index in text.indices {
            if text[index] == "%", backslashes % 2 == 0 { found.append(index..<(text[index...].firstIndex(of: "\n") ?? text.count)) }
            backslashes = text[index] == "\\" ? backslashes + 1 : 0
        }
        return found
    }

    private static func environmentMarkers(_ text: Scalars) -> [Range<Int>] {
        matches(text) { index in
            guard let name = at(text, "\\begin{", index) ?? at(text, "\\end{", index), let close = text[name...].firstIndex(of: "}") else { return nil }
            return afterOption(text, close + 1)
        }
    }

    /// Each figure or table with its `\end`. One without an `\end` stays text.
    private static func floats(_ text: Scalars) -> [(kind: String, range: Range<Int>)] {
        text.indices.compactMap { index in
            guard text[index] == "\\", let kind = ["table", "table*", "figure", "figure*"].first(where: { at(text, "\\begin{\($0)}", index) != nil })
            else { return nil }
            let close = Array("\\end{\(kind)}".unicodeScalars)
            var end = index
            while end < text.count {
                if text[end] == "\\", let after = MappedText.holds(text, close, at: end) { return (kind, index..<after) }
                end += 1
            }
            return nil
        }
    }

    /// Each `\addcontentsline` with its three arguments. One with fewer, or with one that never closes, stays
    /// text, and one inside a comment is none.
    private static func contentsLines(_ source: Scalars) -> [Range<Int>] {
        let text = withoutComments(source)
        func blanks(_ index: Int) -> Int { index + text[index...].prefix { $0 == " " || $0 == "\t" }.count }
        return matches(text) { index in
            guard var end = at(text, "\\addcontentsline", index), end == text.count || !MappedText.isLetter(text[end]) else { return nil }
            for _ in 0..<3 {
                var open = blanks(end)
                if open < text.count, text[open] == "\n" { open = blanks(open + 1) }
                guard open < text.count, text[open] == "{", let close = groupEnd(text, open) else { return nil }
                end = close
            }
            return end
        }
    }

    /// Each step heading of a proof (issue 214): a line inside `proof` that holds only `\emph{…}` or
    /// `\textit{…}`, whose text ends in a period or a colon, and which begins a paragraph: an empty line or
    /// the `\begin{proof}` stands before it. Comments are left out first; a line that holds only one is not
    /// there for TeX and is no empty line.
    private static func stepHeadings(_ text: Scalars) -> [Range<Int>] {
        let code = withoutComments(text)
        var marks: [(end: Int, depth: Int)] = []
        for index in code.indices where code[index] == "\\" {
            if let end = at(code, "\\begin{proof}", index) { marks.append((end, (marks.last?.depth ?? 0) + 1)) }
            if let end = at(code, "\\end{proof}", index) { marks.append((end, max((marks.last?.depth ?? 0) - 1, 0))) }
        }
        func blanks(_ index: Int) -> Int { index + code[index...].prefix { $0 == " " || $0 == "\t" }.count }
        func isBlank(_ range: Range<Int>, _ lines: Scalars) -> Bool { lines[range].allSatisfy(PythonText.isSpace) }
        var found: [Range<Int>] = []
        var lineStart = 0
        /// The last line before this one that is more than a comment; empty at the start and after an empty line.
        var previous = 0..<0
        while lineStart < code.count {
            let lineEnd = code[lineStart...].firstIndex(of: "\n") ?? code.count
            let before = previous, line = lineStart..<lineEnd
            defer {
                if !isBlank(line, code) { previous = line } else if isBlank(line, text) { previous = lineEnd..<lineEnd }
                lineStart = lineEnd + 1
            }
            let start = blanks(lineStart)
            guard let word = at(code, "\\emph", start) ?? at(code, "\\textit", start),
                  case let open = blanks(word), open < code.count, code[open] == "{", let end = groupEnd(code, open),
                  (marks.last { $0.end <= lineStart }?.depth ?? 0) > 0, before.isEmpty || beginsProof(code[before]) else { continue }
            let inner = code[(open + 1)..<(end - 1)]
            guard !inner.contains("\n"), isBlank(end..<(code[end...].firstIndex(of: "\n") ?? code.count), code),
                  let mark = inner.last(where: { !PythonText.isSpace($0) }), mark == "." || mark == ":" else { continue }
            found.append(start..<end)
        }
        return found
    }

    /// Whether a line holds a `\begin{proof}` alone, with its option and its label.
    private static func beginsProof(_ line: some Collection<Unicode.Scalar>) -> Bool {
        let text = Array(PythonText.stripped(Array(line).asText).unicodeScalars)
        guard let begin = at(text, "\\begin{proof}", 0) else { return false }
        // A bracket that does not close is no option.
        var index = MappedText.afterSpace(text, afterOption(text, begin))
        if let label = at(text, "\\label{", index), let close = text[label...].firstIndex(where: { $0 == "{" || $0 == "}" }), text[close] == "}" {
            index = close + 1
        }
        return index == text.count
    }

    private static let stepHeading = "step heading"

    /// Which characters are in one of the seven kinds of structure, and the floats and step headings, which a run names.
    static func excluded(_ text: Scalars) -> (mask: [Bool], named: [(kind: String, range: Range<Int>)]) {
        let named = (floats(text) + stepHeadings(text).map { (stepHeading, $0) }).sorted { $0.1.lowerBound < $1.1.lowerBound }
        let braced = (["label{"] + ["section", "subsection", "subsubsection", "paragraph"].flatMap { ["\($0){", "\($0)*{"] })
            .map { Array("\\\($0)".unicodeScalars) }
        let titles = text.indices.filter { text[$0] == "\\" }.compactMap { index in
            braced.lazy.compactMap { MappedText.holds(text, $0, at: index) }.first.map { index..<braceEnd(text, $0 - 1) }
        }
        var mask = [Bool](repeating: false, count: text.count)
        for range in comments(text) + titles + contentsLines(text) + environmentMarkers(text) + named.map(\.range) {
            for index in range { mask[index] = true }
        }
        return (mask, named)
    }

    // MARK: - Coverage

    /// Commands with no text of their own. The list is closed: an unlisted command is reported, so that a
    /// formula written in control words is not passed over.
    static let layoutCommands = ["appendix", "bigskip", "centering", "clearpage", "footnote", "footnotesize", "Huge", "huge", "item",
                                 "LARGE", "Large", "large", "maketitle", "medskip", "newpage", "noindent", "normalsize", "par",
                                 "scriptsize", "small", "smallskip", "tiny"]
    private static let layout = Set(layoutCommands.map { Array($0.unicodeScalars) })

    /// Whether a run holds a letter or a digit once the layout commands are taken out.
    static func hasText(_ piece: some Collection<Unicode.Scalar>) -> Bool {
        let piece = Array(piece)
        var index = 0
        while index < piece.count {
            if piece[index] == "\\" {
                let name = Array(piece[(index + 1)...].prefix(while: MappedText.isLetter))
                if layout.contains(name) { index += 1 + name.count; continue }
            } else if MappedText.isAlphanumeric(piece[index]) { return true }
            index += 1
        }
        return false
    }

    static func check(tex: Scalars, range spec: String, resolved: (String?) -> String, target: String, shown: String,
                      rows: [Row]) throws(Failure) -> Outcome {
        let source = Source(tex)
        let range = try self.range(spec, lines: source.starts.count)
        let span = source.span(range.lowerBound, range.upperBound)
        let norm = MappedText(Array(tex[span]))
        func line(_ index: Int) -> Int { source.line(of: span.lowerBound + norm.places[index]) }
        let (mask, named) = excluded(tex)
        let masked = norm.places.map { mask[span.lowerBound + $0] }
        var covered = [Bool](repeating: false, count: norm.scalars.count)
        var outcome = Outcome()
        var placing = CheckReport.Rule("coverage:propositions", unit: .proposition)

        let names = CheckReport.names(of: rows.map { ($0.line, $0.value["id"]?.string, Ledger.retires($0.value["retired"])) })
        for (row, unit) in zip(rows, names) {
            if row.value.has("retired") { placing.skipped.append(.init(unit, "it has a retired key")); continue }
            let written = python(row.value["location"], or: "")
            guard let location = Location.parse(written) else { placing.skipped.append(.init(unit, "its location cannot be read")); continue }
            let file = location.file == "main.tex" ? nil : location.file
            guard resolved(file) == target else { placing.skipped.append(.init(unit, "its location names another file")); continue }
            guard location.start <= range.upperBound, location.end >= range.lowerBound else {
                placing.skipped.append(.init(unit, "its location is outside the lines checked"))
                continue
            }
            outcome.candidates += 1
            placing.examined.append(unit)
            let needle = MappedText(Array(python(row.value["text"], or: "").unicodeScalars)).scalars
            switch place(needle, in: norm.scalars, near: location.start, line: line) {
            case let .at(start): for index in start..<(start + needle.count) { covered[index] = true }
            case let .none(why):
                outcome.warnings.append(Warning(id: python(row.value["id"], or: "?"), message: why))
                placing.findings.append(.init(unit, "warning", why))
            }
        }

        var runs: [Range<Int>] = [], index = 0
        while index < norm.scalars.count {
            if covered[index] || masked[index] { index += 1; continue }
            let start = index
            while index < norm.scalars.count, !covered[index], !masked[index] { index += 1 }
            if hasText(norm.scalars[start..<index]) { runs.append(start..<index) }
        }
        outcome.uncovered = runs.map {
            Run(start: line($0.lowerBound), end: line($0.upperBound - 1), excerpt: PythonText.stripped(norm.scalars[$0].asText))
        }
        outcome.excluded = named.map { item in
            Structure(kind: item.kind, start: source.line(of: item.range.lowerBound), end: source.line(of: item.range.upperBound - 1),
                      text: item.kind == stepHeading ? tex[item.range].asText : nil)
        }
            .filter { $0.start <= range.upperBound && $0.end >= range.lowerBound }
        outcome.rules = [paragraphs(source, range, shown: shown, norm: norm.scalars, lines: norm.scalars.indices.map(line), masked: masked,
                                    runs: Array(zip(runs, outcome.uncovered)), excluded: outcome.excluded), placing]
        return outcome
    }

    /// The rule that judges the text, one paragraph at a time. A paragraph is a run of lines that are not
    /// blank, cut where the lines checked begin and end, so that a paragraph is either inside or outside.
    private static func paragraphs(_ source: Source, _ range: ClosedRange<Int>, shown: String, norm: Scalars, lines: [Int], masked: [Bool],
                                   runs: [(Range<Int>, Run)], excluded: [Structure]) -> CheckReport.Rule {
        var rule = CheckReport.Rule("coverage:text", unit: .paragraph)
        func name(_ start: Int, _ end: Int) -> String { "\(shown):" + (start == end ? "L\(start)" : "L\(start)-L\(end)") }
        rule.scope = ["the text of \(name(range.lowerBound, range.upperBound)), without comments, labels, section titles, environment "
            + "markers, lines for the table of contents, floats and step headings of a proof"]
            + excluded.map { "left out: \($0.kind) at \(name($0.start, $0.end))" + ($0.text.map { ": \($0)" } ?? "") }
        let filled = (1...source.starts.count).filter { !source.text[source.span($0, $0)].allSatisfy(PythonText.isSpace) }
        var parts: [ClosedRange<Int>] = []
        for line in filled {
            if let last = parts.last, last.upperBound == line - 1, line != range.lowerBound, line != range.upperBound + 1 {
                parts[parts.count - 1] = last.lowerBound...line
            } else {
                parts.append(line...line)
            }
        }
        // The lines never decrease along the text, so each paragraph has one stretch of it.
        func stretch(_ part: ClosedRange<Int>, in whole: Range<Int>) -> Range<Int> {
            let start = lines[whole].firstIndex { $0 >= part.lowerBound } ?? whole.upperBound
            return start..<(lines[start..<whole.upperBound].firstIndex { $0 > part.upperBound } ?? whole.upperBound)
        }
        for part in parts {
            let unit = name(part.lowerBound, part.upperBound)
            guard range.contains(part.lowerBound) else { rule.skipped.append(.init(unit, "outside the lines checked")); continue }
            let here = runs.filter { run, _ in hasText(norm[stretch(part, in: run)]) }
            let whole = stretch(part, in: 0..<norm.count)
            let kept = whole.split(whereSeparator: { masked[$0] })
            if here.isEmpty, !kept.contains(where: { hasText(norm[$0.first!...$0.last!]) }) { rule.nothingToCompare.append(unit); continue }
            rule.examined.append(unit)
            rule.findings += here.map { _, run in
                .init(unit, "error", "no proposition covers \(name(run.start, run.end)): \(run.excerpt)")
            }
        }
        return rule
    }

    private enum Place { case at(Int), none(String) }

    /// The occurrence whose line is nearest to `near`.
    private static func place(_ needle: Scalars, in norm: Scalars, near: Int, line: (Int) -> Int) -> Place {
        guard let first = needle.first else { return .none("text is empty after normalization") }
        var best: (distance: Int, starts: [Int]) = (Int.max, [])
        for index in norm.indices where norm[index] == first && MappedText.holds(norm, needle, at: index) != nil {
            let distance = abs(line(index) - near)
            if distance < best.distance { best = (distance, [index]) } else if distance == best.distance { best.starts.append(index) }
        }
        if best.starts.isEmpty { return .none("text not found in the range (paraphrased, or only partly inside the range)") }
        guard best.starts.count == 1 else { return .none("\(best.starts.count) occurrences are equally near L\(near); not guessing") }
        return .at(best.starts[0])
    }

    /// `str(value)` of a field; `missing` when the key is not there.
    private static func python(_ value: JSONValue?, or missing: String) -> String {
        guard let value else { return missing }
        return value.string ?? PythonText.repr(value)
    }
}

/// `propositions validate coverage`. Exit codes: 0 nothing uncovered; 1 uncovered text; 2 bad input.
enum CoverageRun {
    static func run(tex: String, lines spec: String, jsonl: String, main: String?, json: Bool, report path: String?,
                    workingDirectory: URL) -> CommandResult {
        let command = "validate coverage", files = FilesRead()
        var mode: [String: String] = ["lines": spec]
        // The file from whose directory the locations of the ledger were taken.
        if let main { mode["main"] = main }
        let result: CommandResult, report: CheckReport
        do throws(CoverageCheck.Failure) {
            let judged = try judge(tex: tex, spec: spec, jsonl: jsonl, main: main, json: json, files, workingDirectory: workingDirectory)
            result = judged.0
            report = CheckReport(command: command, mode: mode, inputs: judged.1.inputs, rules: judged.1.rules)
        } catch {
            result = CommandResult(stderr: ["error: \(error.message)"], exitCode: 2)
            report = .stopped(command, mode: mode, rules: [("coverage:text", .paragraph), ("coverage:propositions", .proposition)], reason: error.message)
        }
        return result.reporting(report, to: path, workingDirectory: workingDirectory, inputs: files.asked)
    }

    private static func judge(tex: String, spec: String, jsonl: String, main: String?, json: Bool, _ files: FilesRead, workingDirectory: URL)
        throws(CoverageCheck.Failure) -> (CommandResult, (inputs: [CheckReport.Input], rules: [CheckReport.Rule])) {
        /// The bytes and the text of a file. The digest of the report is that of these bytes.
        func read(_ path: String) throws(CoverageCheck.Failure) -> (data: Data, text: [Unicode.Scalar]) {
            let url = PythonFiles.url(path, workingDirectory)
            guard PythonFiles.kind(url.path) == .file else { throw .init(message: "file not found: \(PythonText.path(path))") }
            do throws(PythonFiles.Unreadable) {
                let data = try PythonFiles.bytes(url.path, shown: path, files)
                return (data, try PythonFiles.text(data))
            } catch { throw .init(message: "cannot read \(PythonText.path(path)): \(error.reason)") }
        }
        let mainPath = PythonFiles.url(main ?? tex, workingDirectory).path
        guard PythonFiles.kind(mainPath) == .file else { throw .init(message: "file not found: \(PythonText.path(main ?? tex))") }
        let ledger = try read(jsonl)
        let rows = try CoverageCheck.rows(ledger.text, shown: PythonText.path(jsonl))
        let manuscript = try read(tex)
        let shown = PythonText.path(tex)
        let mainFile = ReadingOrder.following(mainPath)
        let directory = PythonText.parent(mainFile)
        let outcome = try CoverageCheck.check(
            tex: manuscript.text, range: spec, resolved: { file in
                file.map { ReadingOrder.following(PythonText.isAbsolute($0) ? $0 : directory + $0) } ?? mainFile
            }, target: ReadingOrder.following(PythonFiles.url(tex, workingDirectory).path), shown: shown, rows: rows)
        let inputs = [CheckReport.Input(path: tex, bytes: manuscript.data), CheckReport.Input(path: jsonl, bytes: ledger.data)]
        let range = try CoverageCheck.range(spec, lines: CoverageCheck.Source(manuscript.text).starts.count)
        return (CommandResult(stdout: json ? object(outcome, shown, range) : lines(outcome, shown, range),
                              exitCode: outcome.uncovered.isEmpty ? 0 : 1), (inputs, outcome.rules))
    }

    private static func lines(_ outcome: CoverageCheck.Outcome, _ tex: String, _ range: ClosedRange<Int>) -> [String] {
        let count = outcome.uncovered.count
        return ["coverage \(tex) L\(range.lowerBound)-L\(range.upperBound): \(outcome.candidates) candidate prop(s)"]
            + outcome.uncovered.map { "  UNCOVERED L\($0.start)-L\($0.end): \($0.excerpt)" }
            + outcome.excluded.map { "  excluded \($0.kind) L\($0.start)-L\($0.end)" + ($0.text.map { ": \($0)" } ?? "") }
            + outcome.warnings.map { "  WARNING \($0.id): \($0.message)" }
            + ["\(count == 0 ? "OK" : "FAIL"): \(count) uncovered run(s)"]
    }

    private static func object(_ outcome: CoverageCheck.Outcome, _ tex: String, _ range: ClosedRange<Int>) -> [String] {
        let number = PythonFiles.number
        return PythonFiles.dumps(PythonFiles.object([
            "tex": .string(tex), "lines": .array([number(range.lowerBound), number(range.upperBound)]), "candidates": number(outcome.candidates),
            "uncovered": .array(outcome.uncovered.map {
                PythonFiles.object(["start_line": number($0.start), "end_line": number($0.end), "excerpt": .string($0.excerpt)])
            }),
            "excluded": .array(outcome.excluded.map { item in
                .object([JSONMember(key: "kind", value: .string(item.kind)), JSONMember(key: "start_line", value: number(item.start)),
                         JSONMember(key: "end_line", value: number(item.end))] + (item.text.map { [JSONMember(key: "text", value: .string($0))] } ?? []))
            }),
            "warnings": .array(outcome.warnings.map { PythonFiles.object(["id": .string($0.id), "message": .string($0.message)]) }),
        ]), indent: 1)
    }
}

struct CoverageOptions: ResultCommand {
    static let configuration = CommandConfiguration(
        commandName: "coverage",
        abstract: "Report text in a line range that no proposition covers.",
        discussion: """
            The candidates are the propositions without the key retired whose location names the file \
            of --tex and lines of the range; a location without a file, or with main.tex, names the main \
            file. Left out are comments, \\label{...}, section titles, environment markers, floats, \
            \\addcontentsline with its arguments, and the step headings of a proof; floats and step \
            headings are listed. The report file names each paragraph that was checked, each that holds \
            nothing to check and each outside the range, and each proposition of the ledger.
            Exit codes: 0 nothing uncovered; 1 uncovered text; 2 a file cannot be read, a line of the \
            ledger is not a JSON object, or an argument is wrong.
            """)

    enum Format: String, ExpressibleByArgument, CaseIterable { case text, json }

    @Option(help: "The file that holds the range.")
    var tex: String

    @Option(help: "The first and the last line of the range, as START-END.")
    var lines: String

    @Option(help: "The ledger.")
    var jsonl: String

    @Option(help: "The manuscript's main file (default: the file of --tex).")
    var main: String?

    @Option(help: "text or json.")
    var format = Format.text

    @OptionGroup var report: ReportFileOption

    func result(workingDirectory: URL) -> CommandResult {
        CoverageRun.run(tex: tex, lines: lines, jsonl: jsonl, main: main, json: format == .json, report: report.path,
                        workingDirectory: workingDirectory)
    }
}
