import Foundation

/// `propositions overlap`: two live propositions whose text takes the same words of the manuscript
/// (issue 138). The ledger validator's R1 asks only whether each text is in the manuscript.
///
/// A text is found as `revise relocate` finds it: as written, or else with every run of white space
/// read as one space, never in a comment. A text that stands in several places is placed by its
/// `location`: the one place whose lines lie in it. Where that leaves none or several, the
/// proposition is named in a warning and compared with nothing.
enum Overlap {
    struct Placed { let id: String; let range: Range<Int> }

    struct Result {
        var overlaps: [String] = []
        /// Propositions whose place is not settled.
        var unsettled: [String] = []
        /// Propositions whose text is not in the manuscript as written: R1 judges those.
        var absent: [String] = []
        var placed = 0
    }

    static func find(ledger: Data, files: [Revise.ManuscriptFile], order: ReadingOrder) throws -> Result {
        var result = Result()
        var placed = [[Placed]](repeating: [], count: files.count)
        let collapsedFiles = files.map { Relocate.collapsed($0.text) }
        for line in try ReviseLedger.lines(ledger) {
            guard let members = line.members, !line.isRetired else { continue }
            let id = CiteOrder.visible(line.id ?? "?")
            let text = Relocate.trimmed(Array((members.last { $0.key == "text" }?.value.string ?? "").unicodeScalars))
            guard !text.isEmpty else { throw Revise.Failure(message: "the proposition \(id) on line \(line.number) has no text") }
            var found = files.indices.flatMap { file in
                Relocate.occurrences(of: text, in: files[file]).map { Relocate.Occurrence(file: file, range: $0) }
            }
            if found.isEmpty {
                let short = Relocate.collapsed(text).scalars
                found = files.indices.flatMap { file -> [Relocate.Occurrence] in
                    let (scalars, spans) = collapsedFiles[file]
                    return Relocate.occurrences(of: short, in: files[file],
                                                map: { spans[$0.lowerBound].lowerBound..<spans[$0.upperBound - 1].upperBound },
                                                haystack: scalars).map { Relocate.Occurrence(file: file, range: $0) }
                }
            }
            guard !found.isEmpty else { result.absent.append(id); continue }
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
                result.unsettled.append("\(id): its text stands at \(places.map(CiteOrder.visible).joined(separator: ", ")), and its location does not settle which")
                continue
            }
            placed[here[0].file].append(Placed(id: id, range: here[0].range))
            result.placed += 1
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
                    result.overlaps.append("overlap \(first.id) and \(second.id): \(CiteOrder.visible(file.location(of: shared))): \(shown(file.string(shared)))")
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
    public static func run(jsonl: String, tex: String, workingDirectory: URL) -> CommandResult {
        guard let snapshot = ReviseRun.readLedger(jsonl, workingDirectory) else {
            return ReviseRun.refuse("ledger not found, or not a regular file that can be read: \(CiteOrder.visible(jsonl))")
        }
        let main = ReviseRun.resolve(tex, workingDirectory)
        guard Audit.text(of: main) != nil else { return ReviseRun.refuse("cannot read the main file \(CiteOrder.visible(tex))") }
        do {
            let (files, order, notes) = try Revise.manuscript(main: main)
            let result = try Overlap.find(ledger: snapshot.data, files: files, order: order)
            return CommandResult(
                stdout: result.overlaps + result.unsettled.map { "[warn] \($0)" }
                    + result.absent.map { "[warn] \($0): its text is not in the manuscript as written, so it was not compared" }
                    + ["\(result.overlaps.count) overlap(s) among \(result.placed) proposition(s); \(result.unsettled.count) without a settled place, \(result.absent.count) not found as written"],
                stderr: notes, exitCode: result.overlaps.isEmpty ? 0 : 1)
        } catch let failure as Revise.Failure {
            return ReviseRun.refuse(failure.message)
        } catch {
            return ReviseRun.refuse("the ledger could not be read")
        }
    }
}
