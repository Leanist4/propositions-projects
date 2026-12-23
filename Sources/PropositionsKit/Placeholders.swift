import Foundation

/// The placeholders of a whole manuscript (issue 81; specification `placeholders`): what
/// `propositions:prop-write` leaves as `{PENDING: <what is to be supplied>}`.
enum Placeholders {
    struct Occurrence: Equatable {
        let line: Int
        /// What is to be supplied, each run of white space one space; `nil` when no brace closes
        /// the placeholder before the next empty line.
        let missing: String?
    }

    /// The text of a file without its comments: what TeX reads as source, and what it prints as it
    /// is written (`\verb`, a verbatim environment, an address), in the order of the file.
    static func withoutComments(_ text: [Character]) -> Audit.Piece {
        let (code, displayed) = LatexText.tokenize(text)
        var offsets = Set(displayed.flatMap(\.offsets))
        for (ch, offset) in zip(code.chars, code.offsets) where ch != LatexText.opaque { offsets.insert(offset) }
        var piece = Audit.Piece()
        for offset in offsets.sorted() { piece.take(text, offset..<(offset + 1)) }
        return piece
    }

    static func occurrences(in lines: [String]) -> [Occurrence] {
        let text = Array(lines.joined(separator: "\n"))
        let piece = withoutComments(text)
        let marker = Array(WriteParagraph.placeholder)
        var found: [Occurrence] = []
        var line = 1, counted = 0
        var at = 0
        while at + marker.count <= piece.chars.count {
            guard piece.chars[at] == marker[0], piece.chars[at..<(at + marker.count)].elementsEqual(marker) else { at += 1; continue }
            while counted < piece.offsets[at] {
                if text[counted] == "\n" { line += 1 }
                counted += 1
            }
            var missing: String?
            if let group = LatexText.group(piece.chars, at: at) {
                let content = String(piece.chars[(at + marker.count)..<(group.end - 1)])
                let paragraphs = content.split(separator: "\n", omittingEmptySubsequences: false).dropFirst().dropLast()
                if !paragraphs.contains(where: { $0.allSatisfy(\.isWhitespace) }) {
                    missing = content.split(whereSeparator: \.isWhitespace).joined(separator: " ")
                }
            }
            found.append(Occurrence(line: line, missing: missing))
            at += marker.count
        }
        return found
    }
}

/// `propositions placeholders`. Exit codes: 0 no placeholder; 1 a placeholder, or a file that an
/// import command names and this command does not read; 2 a file cannot be read.
public enum PlaceholdersRun {
    public static func run(tex: String, workingDirectory: URL) -> CommandResult {
        let main = WriteParagraphRun.resolve(tex, workingDirectory)
        let manuscript: Audit.Manuscript
        do {
            manuscript = try Audit.read(root: main.deletingLastPathComponent(), rootShown: ".", main: main)
        } catch {
            return CommandResult(stderr: ["error: \((error as? Audit.Failure)?.message ?? CiteOrder.visible("\(error)"))"], exitCode: 2)
        }
        var out: [String] = []
        for source in manuscript.sources {
            out += Placeholders.occurrences(in: source.lines).map { found in
                let what = found.missing.map { $0.isEmpty ? "a placeholder that does not say what is to be supplied" : "to be supplied: \(CiteOrder.visible($0))" }
                    ?? "a placeholder without a closing brace before the next empty line"
                return "\(CiteOrder.visible(source.shown)):L\(found.line): \(what)"
            }
        }
        let skipped = manuscript.order.skippedImports.map { "not read: the file that the import command at \(CiteOrder.visible($0)) names" }
        out.append("\(out.count) placeholder(s) in \(manuscript.sources.count) file(s)" + (skipped.isEmpty ? "" : ", \(skipped.count) import(s) not read"))
        return CommandResult(stdout: skipped + out, exitCode: out.count == 1 && skipped.isEmpty ? 0 : 1)
    }
}
