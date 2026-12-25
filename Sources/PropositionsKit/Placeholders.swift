import Foundation

/// The placeholders of a whole manuscript (issue 81; specification `placeholders`): what
/// `propositions:prop-write` leaves as `{PENDING: <what is to be supplied>}`.
///
/// The command says that nothing is left, so it leaves out only what is surely a comment, and it
/// says what it left out.
enum Placeholders {
    struct Occurrence: Equatable {
        let line: Int
        /// What is to be supplied, each run of white space one space; `nil` when no brace closes
        /// the placeholder before the next empty line.
        let missing: String?
    }

    /// A command that names a file to read which is not in the input tree.
    struct Unread: Equatable {
        let line: Int
        let command: String
    }

    /// Besides those of `LatexText`: an environment in which a `%` can be printed.
    static let printedEnvironments: Set<String> = ["alltt"]

    /// Commands of the packages `import` and `subfiles`, and LaTeX's own test for a file.
    static let otherImports: Set<String> = [
        "import", "subimport", "inputfrom", "subinputfrom", "includefrom", "subincludefrom", "subfile", "subfileinclude",
        "InputIfFileExists",
    ]

    /// One file: its text, and the same text with every comment and every text that is printed as
    /// it is written made opaque.
    struct Reading {
        let text: [Character]
        let lineStarts: [Int]
        var masked: [Character]
        var comments = IndexSet()
        var literal: [Range<Int>] = []

        init(_ lines: [String]) {
            let characters = Array(lines.joined(separator: "\n"))
            text = characters
            lineStarts = [0] + characters.indices.filter { characters[$0] == "\n" }.map { $0 + 1 }
            masked = text
            read()
            for index in comments { masked[index] = LatexText.opaque }
            for range in literal { for index in range { masked[index] = LatexText.opaque } }
        }

        func line(of offset: Int) -> Int { lineStarts.partitioningIndex(where: { $0 > offset }) }

        private mutating func leaveOut(_ range: Range<Int>) { if !range.isEmpty { comments.insert(integersIn: range) } }

        /// Finds the comments. What is not known to be one is not left out: an environment without
        /// its end, and the text of a command that prints it as it is written.
        private mutating func read() {
            var index = 0
            while index < text.count {
                if text[index] == "%" {
                    let end = text[index...].firstIndex(of: "\n") ?? text.count
                    leaveOut(index..<end)
                    index = end
                    continue
                }
                guard text[index] == "\\", index + 1 < text.count else { index += 1; continue }
                guard text[index + 1].isLetter else { index += 2; continue }
                var end = index + 1
                while end < text.count, text[end].isLetter { end += 1 }
                index = skip(String(text[(index + 1)..<end]), from: index, nameEnd: end)
            }
        }

        /// The index after a command, its literal text and its comment included.
        private mutating func skip(_ name: String, from start: Int, nameEnd: Int) -> Int {
            var at = nameEnd
            func option() { if at < text.count, text[at] == "[", let group = LatexText.group(text, at: at) { at = group.end } }
            switch name {
            case "begin":
                guard let (environment, after) = LatexText.environmentName(text, from: nameEnd) else { return nameEnd }
                let base = environment.hasSuffix("*") ? String(environment.dropLast()) : environment
                let printed = Placeholders.printedEnvironments.contains(base) ? true : LatexText.literalEnvironments[base]
                guard let printed, let close = LatexText.endOfEnvironment(text, environment, from: after, ownLine: false) else { return nameEnd }
                if printed { literal.append(after..<close.0) } else { leaveOut(start..<close.1) }
                return close.1
            case "verb", "Verb", "lstinline", "mintinline":
                if at < text.count, text[at] == "*" { at += 1 }
                option()
                if name == "mintinline", at < text.count, text[at] == "{", let language = LatexText.group(text, at: at) { at = language.end }
            case "string":
                // A command after it is typeset.
                let (starts, stop) = LatexLiteral.tokens(1, in: text, from: nameEnd)
                guard let token = starts.first, text[token] == "\\" else { return nameEnd }
                literal.append(token..<stop)
                return stop
            case "url", "path", "nolinkurl", "href":
                option()
                at = LatexText.skipSpace(text, from: at)
            default:
                return nameEnd
            }
            guard at < text.count, !text[at].isLetter, !text[at].isWhitespace else { return nameEnd }
            if text[at] == "{", name != "verb", let group = LatexText.group(text, at: at) {
                literal.append(group.range)
                return group.end
            }
            guard let close = text[(at + 1)...].firstIndex(where: { $0 == text[at] || $0 == "\n" }), text[close] == text[at] else { return nameEnd }
            literal.append((at + 1)..<close)
            return close + 1
        }
    }

    /// The placeholders of a file, and the lines on which one stands in a comment.
    static func occurrences(in reading: Reading) -> (found: [Occurrence], inComments: [Int]) {
        let marker = Array(WriteParagraph.placeholder), text = reading.text
        var found: [Occurrence] = [], inComments: [Int] = []
        for at in text.indices where text[at] == marker[0] && text[at...].starts(with: marker) {
            if reading.comments.contains(at) { inComments.append(reading.line(of: at)); continue }
            // Inside a text that is printed as it is written, the braces are those of that text.
            var characters = reading.masked
            if let range = reading.literal.first(where: { $0.contains(at) }) { characters = Array(text[..<range.upperBound]) }
            var missing: String?
            if let group = LatexText.group(characters, at: at) {
                let lines = characters[group.range].split(separator: "\n", omittingEmptySubsequences: false).dropFirst().dropLast()
                if !lines.contains(where: { $0.allSatisfy(\.isWhitespace) }) {
                    let content = ((at + marker.count)..<(group.end - 1)).filter { !reading.comments.contains($0) }.map { text[$0] }
                    missing = content.split(whereSeparator: \.isWhitespace).map { String($0) }.joined(separator: " ")
                }
            }
            found.append(Occurrence(line: reading.line(of: at), missing: missing))
        }
        return (found, inComments)
    }

    /// What `\let` takes in a text: where its tokens are, which are not carried out, and the names it
    /// gives to `\input` or `\include` (`\let\read=\input`).
    private static func letTokens(in code: [Character]) -> (tokens: Set<Int>, inputs: Set<String>) {
        func name(_ start: Int) -> String { String(code[(start + 1)...].prefix(while: \.isLetter)) }
        var tokens = Set<Int>(), inputs = Set<String>()
        for command in LatexText.commands(code) where command.name == "let" {
            let starts = LatexLiteral.tokens(2, in: code, from: command.end).starts
            tokens.formUnion(starts)
            guard starts.count == 2, starts.allSatisfy({ code[$0] == "\\" }), ["input", "include"].contains(name(starts[1])) else { continue }
            inputs.insert(name(starts[0]))
        }
        return (tokens, inputs.subtracting(["", "input", "include"]))
    }

    /// The names that `\let` gives to `\input` or `\include` in any file of the manuscript.
    static func inputNames(_ readings: [Reading]) -> Set<String> {
        readings.reduce(into: []) { $0.formUnion(letTokens(in: $1.masked).inputs) }
    }

    /// The commands that name a file which the input tree does not hold. `isRead` says whether the
    /// tree holds the file that `\input` or `\include` names; `inputNames` are other names of the two.
    static func unread(in reading: Reading, inputNames: Set<String>, isRead: (String) -> Bool) -> [Unread] {
        let code = reading.masked
        let quoted = letTokens(in: code).tokens
        return LatexText.commands(code).compactMap { command in
            let own = command.name == "input" || command.name == "include" || inputNames.contains(command.name)
            guard own || otherImports.contains(command.name), !quoted.contains(command.start),
                  !LatexReading.isDefined(code, at: command.start) else { return nil }
            var end = command.end
            if end < code.count, code[end] == "*" { end += 1 }
            var at = LatexText.skipSpace(code, from: end)
            var names: [String] = []
            while names.count < (own || command.name.hasPrefix("subfile") || command.name == "InputIfFileExists" ? 1 : 2),
                  at < code.count, code[at] == "{", let group = LatexText.group(code, at: at) {
                names.append(LatexText.content(code, group.range).trimmingCharacters(in: .whitespacesAndNewlines))
                end = group.end
                at = LatexText.skipSpace(code, from: end)
            }
            if names.isEmpty {
                guard own else { return nil }
                let name = code[at...].prefix { !$0.isWhitespace && $0 != "}" && $0 != "{" }
                guard !name.isEmpty else { return nil }
                names = [String(name)]
            }
            if own, isRead(names[0]) { return nil }
            return Unread(line: reading.line(of: command.start), command: "\\" + command.name + names.map { "{\($0)}" }.joined())
        }
    }

    /// Whether the input tree holds the file that `\input` or `\include` names.
    static func isRead(_ name: String, in manuscript: Audit.Manuscript) -> Bool {
        let directory = manuscript.mainDirectory
        let child = directory.appendingPathComponent(name.hasSuffix(".tex") ? name : name + ".tex").resolvingSymlinksInPath().standardizedFileURL
        return manuscript.order.files.contains(ReadingOrder.relativePath(of: child, from: directory))
    }

    /// The files that commands name and the input tree does not hold, by the index of the source.
    static func unread(_ manuscript: Audit.Manuscript, _ readings: [Reading]) -> [[Unread]] {
        let names = inputNames(readings)
        return readings.map { unread(in: $0, inputNames: names, isRead: { isRead($0, in: manuscript) }) }
    }
}

private extension Array where Element == Int {
    /// The first index whose element satisfies `predicate`, in an array the predicate splits in two.
    func partitioningIndex(where predicate: (Int) -> Bool) -> Int {
        var low = 0, high = count
        while low < high {
            let mid = (low + high) / 2
            if predicate(self[mid]) { high = mid } else { low = mid + 1 }
        }
        return low
    }
}

/// `propositions placeholders`. Exit codes: 0 no placeholder; 1 a placeholder, or a command that
/// names a file which is not read; 2 the input tree cannot be read.
public enum PlaceholdersRun {
    public static func run(tex: String, report path: String? = nil, workingDirectory: URL) -> CommandResult {
        let files = FilesRead()
        let (result, report) = judge(tex: tex, read: files, workingDirectory: workingDirectory)
        return result.reporting(report ?? .stopped("placeholders", rules: [("placeholder:left", .article)], reason: result.reason),
                                to: path, workingDirectory: workingDirectory, inputs: files.asked)
    }

    /// The result, and what was judged; no report when the run stopped before that.
    private static func judge(tex: String, read: FilesRead, workingDirectory: URL) -> (CommandResult, CheckReport?) {
        let main = WriteParagraphRun.resolve(tex, workingDirectory).resolvingSymlinksInPath().standardizedFileURL
        let directory = main.deletingLastPathComponent()
        let manuscript: Audit.Manuscript
        do {
            manuscript = try Audit.read(root: directory, rootShown: ".", main: main, files: read)
        } catch {
            return (CommandResult(stderr: ["error: \((error as? Audit.Failure)?.message ?? CiteOrder.visible("\(error)"))"], exitCode: 2), nil)
        }
        let files = manuscript.order.files, readings = manuscript.sources.map { Placeholders.Reading($0.lines) }
        let notRead = Placeholders.unread(manuscript, readings)
        var found: [String] = [], comments: [String] = [], unread: [String] = []
        for (index, name) in files.enumerated() {
            let shown = CiteOrder.visible(name), reading = readings[index]
            let places = Placeholders.occurrences(in: reading)
            found += places.found.map { place in
                let what = place.missing.map { $0.isEmpty ? "a placeholder that does not say what is to be supplied" : "to be supplied: \(CiteOrder.visible($0))" }
                    ?? "a placeholder without a closing brace before the next empty line"
                return "\(shown):L\(place.line): \(what)"
            }
            comments += places.inComments.map { "in a comment, not counted: \(shown):L\($0)" }
            unread += notRead[index].map { "not read: \(shown):L\($0.line): \(CiteOrder.visible($0.command))" }
        }
        var last = "\(found.count) placeholder(s) in \(files.count) file(s)"
        if !comments.isEmpty { last += ", \(comments.count) in a comment" }
        if !unread.isEmpty { last += ", \(unread.count) file(s) not read" }
        var rule = CheckReport.Rule("placeholder:left", unit: .article)
        rule.scope = ["every file of the input tree, with what LaTeX prints as it is written"] + comments
        rule.examined = [CheckReport.article]
        rule.findings = found.map { .init(CheckReport.article, "error", $0) } + unread.map { .init(CheckReport.article, "warning", $0) }
        let inputs = read.inputs(FilesRead.tree(manuscript.order, main: WriteParagraphRun.resolve(tex, workingDirectory), given: tex))
        return (CommandResult(stdout: found + comments + unread + [last], exitCode: found.isEmpty && unread.isEmpty ? 0 : 1),
                CheckReport(command: "placeholders", inputs: inputs, rules: [rule]))
    }
}
