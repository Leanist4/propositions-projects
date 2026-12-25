import Foundation

/// `propositions overlap`: two live propositions whose text takes the same words of the manuscript
/// (issue 138). The ledger validator's R1 asks only whether each text is in the manuscript.
///
/// A text is found with every run of white space read as one space, so that it is found where its
/// lines break in another place too, and never in a comment. A text that stands in several places is placed by its
/// `location`: the one place whose lines lie in it. Where that leaves none or several, the
/// proposition is named in a warning and compared with nothing.
enum Overlap {
    struct Placed { let id: String; let range: Range<Int>; let unit: String }

    struct Result {
        var overlaps: [String] = []
        /// Propositions whose place is not settled.
        var unsettled: [String] = []
        /// Propositions whose text is not in the manuscript as written: R1 judges those.
        var absent: [String] = []
        var placed = 0
        /// Which propositions were compared and which were not, for the report file (issue 68).
        var units = CheckReport.Rule("overlap", unit: .proposition)
    }

    static func find(ledger: Data, files: [Revise.ManuscriptFile], order: ReadingOrder) throws -> Result {
        var result = Result()
        var placed = [[Placed]](repeating: [], count: files.count)
        let collapsedFiles = files.map { Relocate.collapsed($0.text) }
        let lines = try ReviseLedger.lines(ledger)
        let objects = lines.filter { $0.members != nil }
        let names = Dictionary(uniqueKeysWithValues: zip(objects.map(\.number), CheckReport.names(of: objects.map {
            ($0.number, $0.id, Ledger.retires($0.retired))
        })))
        // The propositions that are not retired and were passed over: one of them can overlap one that was examined.
        var passed: [String] = []
        for line in lines {
            guard let members = line.members else {
                if line.isValue { result.units.skipped.append(.init("line \(line.number)", "not a JSON object")) }
                continue
            }
            let unit = names[line.number]!
            if line.isRetired {
                if !Ledger.retires(line.retired) { passed.append(unit) }
                result.units.skipped.append(.init(unit, Ledger.retires(line.retired) ? "it is retired" : "it has a retired key, whose block is not well formed"))
                continue
            }
            let id = CiteOrder.visible(line.id ?? "?")
            let text = Relocate.trimmed(Array((members.last { $0.key == "text" }?.value.string ?? "").unicodeScalars))
            guard !text.isEmpty else { throw Revise.Failure(message: "the proposition \(id) on line \(line.number) has no text") }
            let short = Relocate.collapsed(text).scalars
            let found = files.indices.flatMap { file -> [Relocate.Occurrence] in
                let (scalars, spans) = collapsedFiles[file]
                return Relocate.occurrences(of: short, in: files[file],
                                            map: { spans[$0.lowerBound].lowerBound..<spans[$0.upperBound - 1].upperBound },
                                            haystack: scalars).map { Relocate.Occurrence(file: file, range: $0) }
            }
            guard !found.isEmpty else {
                result.absent.append(id)
                passed.append(unit)
                result.units.skipped.append(.init(unit, "its text is not in the manuscript as written"))
                continue
            }
            var here = found
            if found.count > 1 {
                here = found.filter { place in
                    guard let claimed = line.location else { return false }
                    let file = files[place.file]
                    return file.name == (order.name(of: claimed.file) ?? "main.tex")
                        && file.line(of: place.range.lowerBound) >= claimed.start
                        && file.line(of: place.range.upperBound - 1) <= claimed.end
                }
            }
            guard here.count == 1 else {
                let places = found.map { files[$0.file].location(of: $0.range) }
                passed.append(unit)
                result.units.skipped.append(.init(unit, "its text stands at \(places.joined(separator: ", ")), and its location does not settle which"))
                result.unsettled.append("\(id): its text stands at \(places.map(CiteOrder.visible).joined(separator: ", ")), and its location does not settle which")
                continue
            }
            placed[here[0].file].append(Placed(id: id, range: here[0].range, unit: unit))
            result.units.examined.append(unit)
            result.placed += 1
        }
        if !passed.isEmpty {
            result.units.scope.append("the propositions examined, each with the others; not compared with: \(passed.joined(separator: ", "))")
        }
        for (index, file) in files.enumerated() {
            let notes = footnotes(file)
            let sorted = placed[index].enumerated().sorted {
                ($0.element.range.lowerBound, $0.offset) < ($1.element.range.lowerBound, $1.offset)
            }.map(\.element)
            for (at, first) in sorted.enumerated() {
                for second in sorted[(at + 1)...] {
                    guard second.range.lowerBound < first.range.upperBound else { break }
                    // The one exception: a footnote's own text, beside the sentence that carries the footnote whole.
                    if notes.contains(where: { holds(first.range, $0) && holds($0, second.range) }) { continue }
                    let shared = second.range.lowerBound..<min(first.range.upperBound, second.range.upperBound)
                    let words = "\(CiteOrder.visible(file.location(of: shared))): \(shown(file.string(shared)))"
                    result.overlaps.append("overlap \(first.id) and \(second.id): \(words)")
                    for (one, other) in [(first, second), (second, first)] {
                        result.units.findings.append(.init(one.unit, "error", "it takes the same words as \(other.unit), at \(words)"))
                    }
                }
            }
        }
        return result
    }

    private static func holds(_ outer: Range<Int>, _ inner: Range<Int>) -> Bool {
        outer.lowerBound <= inner.lowerBound && inner.upperBound <= outer.upperBound
    }

    /// The shared words, each run of white space one space, at most 80 characters.
    private static func shown(_ text: String) -> String {
        let words = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return CiteOrder.visible(words.count > 80 ? words.prefix(80) + "…" : words)
    }

    /// What each `\footnote{…}` holds between its braces.
    static func footnotes(_ file: Revise.ManuscriptFile) -> [Range<Int>] {
        let text = file.text
        let command = Array("\\footnote".unicodeScalars)
        var found: [Range<Int>] = []
        var at = 0
        while at + command.count < text.count {
            guard text[at] == command[0], !file.commented[at], text[at..<(at + command.count)].elementsEqual(command) else { at += 1; continue }
            var open = at + command.count
            at = open
            if text[open] == "[" { open = (text[open...].firstIndex(of: "]") ?? text.count - 1) + 1 }
            guard open < text.count, text[open] == "{" else { continue }
            var depth = 0
            var end = open
            while end < text.count {
                if text[end] == "\\" { end += 2; continue }
                if !file.commented[end] {
                    if text[end] == "{" { depth += 1 }
                    if text[end] == "}" { depth -= 1 }
                }
                if depth == 0 { found.append((open + 1)..<end); break }
                end += 1
            }
        }
        return found
    }
}

/// The command. Exit codes: 0 no overlap; 1 at least one; 2 a file cannot be read, a line is not
/// JSON, or a proposition has no text.
public enum OverlapRun {
    public static func run(jsonl: String, tex: String, report path: String? = nil, workingDirectory: URL) -> CommandResult {
        let read = FilesRead()
        let (result, report) = judge(jsonl: jsonl, tex: tex, read: read, workingDirectory: workingDirectory)
        return result.reporting(report ?? .stopped("overlap", rules: [("overlap", .proposition)], reason: result.reason),
                                to: path, workingDirectory: workingDirectory, inputs: read.asked)
    }

    /// The result, and what was judged; no report when the run stopped before that.
    private static func judge(jsonl: String, tex: String, read: FilesRead, workingDirectory: URL) -> (CommandResult, CheckReport?) {
        guard let snapshot = ReviseRun.readLedger(jsonl, workingDirectory) else {
            return (ReviseRun.refuse("ledger not found, or not a regular file that can be read: \(CiteOrder.visible(jsonl))"), nil)
        }
        let main = ReviseRun.resolve(tex, workingDirectory)
        let ledger = ReviseRun.resolve(jsonl, workingDirectory)
        read.take(snapshot.data, from: ledger)
        guard Audit.text(of: main, read) != nil else { return (ReviseRun.refuse("cannot read the main file \(CiteOrder.visible(tex))"), nil) }
        do {
            let (files, order, notes) = try Revise.manuscript(main: main, read: read)
            let result = try Overlap.find(ledger: snapshot.data, files: files, order: order)
            var units = result.units
            units.scope += order.skippedImports.map(CheckReport.unreadImport)
            let report = CheckReport(command: "overlap", inputs: read.inputs([(jsonl, ledger)] + FilesRead.tree(order, main: main, given: tex)),
                                     rules: [units])
            return (CommandResult(
                stdout: result.overlaps + result.unsettled.map { "[warn] \($0)" }
                    + result.absent.map { "[warn] \($0): its text is not in the manuscript as written, so it was not compared" }
                    + ["\(result.overlaps.count) overlap(s) among \(result.placed) proposition(s); \(result.unsettled.count) without a settled place, \(result.absent.count) not found as written"],
                stderr: notes, exitCode: result.overlaps.isEmpty ? 0 : 1), report)
        } catch let failure as Revise.Failure {
            return (ReviseRun.refuse(failure.message), nil)
        } catch {
            return (ReviseRun.refuse("the ledger could not be read"), nil)
        }
    }
}
