import Foundation

/// Rules R2 and R2-bis: a label of another document leaked into a citation, and the keys the
/// manuscript cites against the entries of its bibliography.
///
/// The Swift successor of `audit-citations.py`. It reads every file of the input tree, the entries
/// written there with `\bibitem`, and the bibliography files the manuscript declares
/// (`\bibliography`, `\addbibresource` and the like); only when it declares none and holds no
/// `\bibitem` does it read `refs.bib` in the manuscript root, as the Python tool did.
enum AuditCitations {
    struct Entry {
        let key: String
        let file: String
        let line: Int
        /// Whether it is a `\bibitem` of the manuscript, not an entry of a bibliography file.
        var isItem = false
        /// The entry as it is written, each run of white space one space.
        var text = ""
    }

    struct Bibliography {
        /// Each bibliography file read, as a report names it. A file of the manuscript that holds
        /// `\bibitem` is not among them.
        var files: [String] = []
        /// Those files with the bytes they were read with.
        var inputs: [CheckReport.Input] = []
        /// Entries that could not be read: for the report file (issue 68).
        var unread: [String] = []
        /// The places of `\bibitem` without a key after it, as in a `\let`.
        var keyless: [String] = []
        /// The files of the manuscript that hold a `\bibitem`.
        var itemFiles: [String] = []
        /// Every entry, in the order of the files and of the entries in them.
        var entries: [Entry] = []
        var keys: Set<[UInt32]> = []
    }

    /// A label: a word with at least one underscore, escaped or not.
    static let label = try! NSRegularExpression(pattern: #"\A[a-zA-Z][a-zA-Z0-9]*(?:\\?_[a-zA-Z0-9]+)+\z"#)
    static let directives: Set<String> = ["string", "comment", "preamble"]
    /// Commands that have "cite" in their name and take no keys. `\citetext` and the hooks of
    /// biblatex hold text or code, and the citations inside it are read on their own.
    static let notCiting: Set<String> = [
        "citestyle", "citeindextrue", "citeindexfalse", "citeindextype", "citesetup", "citetext", "citenamefont",
        "citereset", "citetrackertrue", "citetrackerfalse", "AtEveryCite", "AtEveryCitekey", "AtNextCite", "AtNextCitekey",
    ]
    /// The commands and environments of csquotes that quote a work and cite it. Those whose name
    /// begins with `foreign`, `hyphen` or `hybrid` take a language in braces first.
    static let quoting: Set<String> = [
        "textcquote", "foreigntextcquote", "hyphentextcquote", "blockcquote", "foreignblockcquote", "hyphenblockcquote",
        "hybridblockcquote", "displaycquote", "foreigndisplaycquote", "hyphendisplaycquote",
    ]

    static func scalars(_ text: String) -> [UInt32] { text.unicodeScalars.map(\.value) }

    static func sortedKeys(_ keys: some Sequence<String>) -> [String] {
        keys.sorted { scalars($0).lexicographicallyPrecedes(scalars($1)) }
    }

    // MARK: the syntax of a citation command

    struct Syntax {
        let start: Int
        /// The index after the name, and after a `*`.
        let nameEnd: Int
        /// What stands inside each `[…]`, `<…>` and `(…)`, and the volume of `\volcite`.
        let optionals: [Range<Int>]
        /// Each `{…}` of keys, braces included.
        let keyGroups: [Range<Int>]
        let end: Int
    }

    /// Commands that define or configure citation commands, not cite: their names begin so.
    static let defining = ["declare", "def", "new", "renew", "provide", "set"]

    static func isCitation(_ name: String) -> Bool {
        let lower = name.lowercased()
        // `\newcite` cites, in the styles of the ACL; `\newcites` of multibib defines.
        return lower.contains("cite") && !notCiting.contains(name) && (name == "newcite" || !defining.contains { lower.hasPrefix($0) })
    }

    /// The name of a command that cites, and the index after what comes before its optional
    /// arguments; `nil` for any other command.
    static func citing(_ chars: [Character], _ command: (start: Int, name: String, end: Int)) -> (name: String, end: Int)? {
        if isCitation(command.name) { return (command.name, command.end) }
        var name = command.name, shown = command.name, end = command.end
        if name == "begin", let (environment, after) = LatexText.environmentName(chars, from: end) {
            name = environment
            shown = "begin{\(environment)}"
            end = after
        }
        guard quoting.contains(name) else { return nil }
        if ["foreign", "hyphen", "hybrid"].contains(where: { name.hasPrefix($0) }) {
            var at = LatexText.skipSpace(chars, from: end)
            if at < chars.count, chars[at] == "*" { at = LatexText.skipSpace(chars, from: at + 1) }
            if at < chars.count, chars[at] == "{", let language = LatexText.group(chars, at: at) { end = language.end }
        }
        return (shown, end)
    }

    /// The citation commands a text uses: not the name in a definition, and not what a style writes
    /// into the label of a `\bibitem` (`\citeauthoryear`). The syntax is `nil` when no keys can be read.
    static func commands(citingIn chars: [Character]) -> [(start: Int, name: String, syntax: Syntax?)] {
        let commands = LatexText.commands(chars)
        let labels = commands.filter { $0.name == "bibitem" }.compactMap { item -> Range<Int>? in
            let at = LatexText.skipSpace(chars, from: item.end)
            return at < chars.count && chars[at] == "[" ? LatexText.group(chars, at: at)?.range : nil
        }
        return commands.compactMap { command in
            guard let (name, end) = citing(chars, command), !LatexReading.isDefined(chars, at: command.start),
                  !labels.contains(where: { $0.contains(command.start) }) else { return nil }
            return (command.start, name, syntax(chars, start: command.start, name: name, end: end))
        }
    }

    /// Reads a citation command: a note in `<…>` (apacite) and up to two optional arguments before its
    /// keys; a command whose name ends in `s` (`\cites`, `\parencites` …) may have up to two `(…)`
    /// notes and then several groups. `nil` when no group of keys follows.
    static func syntax(_ chars: [Character], start: Int, name: String, end: Int) -> Syntax? {
        var at = end
        let starred = LatexText.skipSpace(chars, from: end)
        if starred < chars.count, chars[starred] == "*" { at = starred + 1 }
        let nameEnd = at
        let multiple = name.hasSuffix("s")
        // `\volcite[pre]{volume}[page]{key}` and its kin: the first braced argument is a volume.
        let volume = name.lowercased().contains("volcite")
        var optionals: [Range<Int>] = []
        var groups: [Range<Int>] = []
        if multiple {
            for _ in 0..<2 {
                let next = LatexText.skipSpace(chars, from: at)
                guard next < chars.count, chars[next] == "(", let group = LatexText.group(chars, at: next) else { break }
                optionals.append(group.range)
                at = group.end
            }
        }
        while true {
            var next = LatexText.skipSpace(chars, from: at)
            var count = 0
            var round: [Range<Int>] = []
            if groups.isEmpty, next < chars.count, chars[next] == "<", let group = LatexText.group(chars, at: next) {
                round.append(group.range)
                at = group.end
                next = LatexText.skipSpace(chars, from: at)
            }
            if volume {
                if next < chars.count, chars[next] == "[", let group = LatexText.group(chars, at: next) {
                    round.append(group.range)
                    at = group.end
                    next = LatexText.skipSpace(chars, from: at)
                }
                guard next < chars.count, chars[next] == "{", let number = LatexText.group(chars, at: next) else { break }
                round.append(number.range)
                at = number.end
                next = LatexText.skipSpace(chars, from: at)
                count = 1
            }
            while count < 2, next < chars.count, chars[next] == "[", let group = LatexText.group(chars, at: next) {
                round.append(group.range)
                count += 1
                at = group.end
                next = LatexText.skipSpace(chars, from: at)
            }
            guard next < chars.count, chars[next] == "{", let group = LatexText.group(chars, at: next) else {
                if !groups.isEmpty { at = round.first.map { _ in at } ?? at }
                break
            }
            optionals += round
            groups.append(next..<group.end)
            at = group.end
            if !multiple { break }
            let after = LatexText.skipSpace(chars, from: at)
            guard after < chars.count, chars[after] == "[" || chars[after] == "{" else { break }
        }
        guard let last = groups.last else { return nil }
        return Syntax(start: start, nameEnd: nameEnd, optionals: optionals, keyGroups: groups, end: last.upperBound)
    }

    /// Whether the text is `\texttt{<label>}`, with white space allowed around and inside.
    static func holdsLabel(_ chars: [Character], _ range: Range<Int>, only: Bool) -> Bool {
        let part = Array(chars[range])
        for command in LatexText.commands(part) where command.name == "texttt" {
            let at = LatexText.skipSpace(part, from: command.end)
            guard at < part.count, part[at] == "{", let group = LatexText.group(part, at: at) else { continue }
            // A brace that only groups does not change the printed label.
            let word = String(part[group.range].filter { $0 != "{" && $0 != "}" }).trimmingCharacters(in: .whitespacesAndNewlines)
            guard label.firstMatch(in: word, range: NSRange(word.startIndex..., in: word)) != nil else { continue }
            if !only { return true }
            let before = String(part[..<command.start]).trimmingCharacters(in: .whitespacesAndNewlines)
            let after = String(part[group.end...]).trimmingCharacters(in: .whitespacesAndNewlines)
            return before.isEmpty && after.isEmpty
        }
        return false
    }

    /// Whether the text holds a macro's parameter: a `#` that no backslash escapes.
    static func holdsParameter(_ chars: [Character], _ range: Range<Int>) -> Bool {
        var at = range.lowerBound
        while at < range.upperBound {
            if chars[at] == "\\" { at += 2; continue }
            if chars[at] == "#" { return true }
            at += 1
        }
        return false
    }

    // MARK: the bibliography

    struct Declared {
        var names: [(name: String, place: String)] = []
        var remote = 0
        /// The remote files, and the commands that name none: for the report file (issue 68).
        var unread: [String] = []
        var notes: [String] = []
    }

    /// The files the manuscript declares, each with the place it is declared.
    static func declared(_ manuscript: Audit.Manuscript) -> Declared {
        var declared = Declared()
        for source in manuscript.sources {
            let chars = source.code.chars
            for command in LatexText.commands(chars) {
                let place = "\(source.shown):\(source.line(of: source.code.offsets[command.start]))"
                var at = LatexText.skipSpace(chars, from: command.end)
                switch command.name {
                case "bibliography":
                    guard at < chars.count, chars[at] == "{", let group = LatexText.group(chars, at: at) else {
                        declared.unread.append("\\\(command.name) at \(place), which is followed by no name in braces")
                        continue
                    }
                    for part in String(chars[group.range]).split(separator: ",") {
                        let name = LedgerOrder.stripped(String(part))
                        if !name.isEmpty { declared.names.append((name.hasSuffix(".bib") ? name : name + ".bib", place)) }
                    }
                case "addbibresource", "bibresource", "addglobalbib", "addsectionbib":
                    var options = ""
                    if at < chars.count, chars[at] == "[", let group = LatexText.group(chars, at: at) {
                        options = String(chars[group.range])
                        at = LatexText.skipSpace(chars, from: group.end)
                    }
                    guard at < chars.count, chars[at] == "{", let group = LatexText.group(chars, at: at) else {
                        declared.unread.append("\\\(command.name) at \(place), which is followed by no name in braces")
                        continue
                    }
                    let name = LedgerOrder.stripped(String(chars[group.range]))
                    let flat = String(options.filter { !$0.isWhitespace && $0 != "{" && $0 != "}" })
                    if flat.split(separator: ",").contains("location=remote") {
                        declared.remote += 1
                        declared.unread.append("the remote bibliography \(name) at \(place)")
                        declared.notes.append("[warn] remote bibliography \(CiteOrder.visible(name)) at \(CiteOrder.visible(place)) is not read")
                    } else if !name.isEmpty {
                        declared.names.append((name, place))
                    }
                default:
                    continue
                }
            }
        }
        return declared
    }

    /// The end of a BibTeX record that opens at `start` with `{` or `(`: braces nest, and a `"` at
    /// the record's own level opens a value in which only braces count.
    static func record(_ text: [Character], at start: Int) -> (range: Range<Int>, end: Int)? {
        let close: Character = text[start] == "{" ? "}" : ")"
        var braces = 0
        var quoted = false
        var index = start + 1
        while index < text.count {
            let ch = text[index]
            if ch == "{" { braces += 1 }
            else if ch == "}" {
                if braces == 0, close == "}" { return ((start + 1)..<index, index + 1) }
                braces = max(0, braces - 1)
            } else if ch == "\"", braces == 0 { quoted.toggle() }
            else if ch == ")", close == ")", braces == 0, !quoted { return ((start + 1)..<index, index + 1) }
            index += 1
        }
        return nil
    }

    /// The entries of a BibTeX file: each `@type{key, …}` or `@type(key, …)` read as a whole, so
    /// that an entry written inside `@comment{…}` or a field is not one. A key is followed by a
    /// comma or by the end of the record. Text between records is ignored. The offset is the `@`'s.
    static func entries(in text: [Character]) -> [(key: String, offset: Int)] {
        var unread: [Int] = []
        return entries(in: text, unread: &unread)
    }

    /// The same. `unread` gets the offset of a record without its end, and of one without a key that can be read.
    static func entries(in text: [Character], unread: inout [Int]) -> [(key: String, offset: Int)] {
        var found: [(String, Int)] = []
        var index = 0
        while index < text.count {
            guard text[index] == "@" else { index += 1; continue }
            var at = LatexText.skipSpace(text, from: index + 1)
            let typeStart = at
            while at < text.count, text[at].isLetter || text[at].isNumber || "_-:.".contains(text[at]) { at += 1 }
            let type = String(text[typeStart..<at]).lowercased()
            let open = LatexText.skipSpace(text, from: at)
            guard !type.isEmpty, open < text.count, text[open] == "{" || text[open] == "(" else { index += 1; continue }
            guard let body = record(text, at: open) else {
                unread.append(index)
                index += 1
                continue
            }
            if !directives.contains(type) {
                let keyStart = LatexText.skipSpace(text, from: open + 1)
                var keyEnd = keyStart
                while keyEnd < body.range.upperBound, text[keyEnd] != ",", !text[keyEnd].isWhitespace { keyEnd += 1 }
                let after = LatexText.skipSpace(text, from: keyEnd)
                if keyEnd > keyStart, after >= body.range.upperBound || text[after] == "," {
                    found.append((String(text[keyStart..<keyEnd]), index))
                } else {
                    unread.append(index)
                }
            }
            index = body.end
        }
        return found
    }

    /// White space collapsed, so that an entry reads as one line.
    static func collapsed(_ chars: some Sequence<Character>) -> String {
        String(Array(chars)).split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// The text of the file that a range of its source stands for: what the source holds as opaque,
    /// such as the address of `\url`, as it is written.
    static func written(_ source: Audit.Source, _ piece: Audit.Piece, _ range: Range<Int>) -> String {
        collapsed(range.flatMap { index -> [Character] in
            guard piece.chars[index] == LatexText.opaque else { return [piece.chars[index]] }
            let start = piece.offsets[index], next = index + 1 < piece.offsets.count ? piece.offsets[index + 1] : start + 1
            return Array(source.text[start..<max(start + 1, next)])
        })
    }

    /// What stands in the braces of a `\bibitem` whose name ends at `end`, past its label, and the index after them.
    static func itemArgument(_ chars: [Character], from end: Int) -> (text: String, end: Int)? {
        var at = LatexText.skipSpace(chars, from: end)
        if at < chars.count, chars[at] == "[", let label = LatexText.group(chars, at: at) {
            at = LatexText.skipSpace(chars, from: label.end)
        }
        guard at < chars.count, chars[at] == "{", let group = LatexText.group(chars, at: at) else { return nil }
        return (LedgerOrder.stripped(String(chars[group.range])), group.end)
    }

    /// The key in that argument; nil when it is empty or a macro's parameter.
    static func itemKey(_ argument: (text: String, end: Int)?) -> (key: String, end: Int)? {
        guard let argument, !argument.text.isEmpty, !argument.text.contains("#") else { return nil }
        return (argument.text, argument.end)
    }

    /// The entries the manuscript writes itself: each `\bibitem[label]{key}`, with the text up to the
    /// next one or the end of the list. A key with `#` is the parameter of a definition, and the name
    /// that a definition gives (`\renewcommand\bibitem{…}`) is no entry.
    static func items(_ manuscript: Audit.Manuscript, keyless: inout [String]) -> [Entry] {
        var without: [String] = []
        defer { keyless = without }
        return manuscript.sources.flatMap { source -> [Entry] in
            let chars = source.code.chars
            let commands = LatexText.commands(chars)
            return commands.enumerated().compactMap { index, command in
                guard command.name == "bibitem", !LatexReading.isDefined(chars, at: command.start) else { return nil }
                guard let argument = itemArgument(chars, from: command.end) else {
                    without.append("\\bibitem at \(source.shown):\(source.line(of: source.code.offsets[command.start]))")
                    return nil
                }
                guard let item = itemKey(argument) else { return nil }
                let end = commands[(index + 1)...].first { $0.name == "bibitem" || $0.name == "end" }?.start ?? chars.count
                return Entry(key: item.key, file: source.shown, line: source.line(of: source.code.offsets[command.start]), isItem: true,
                             text: item.end < end ? written(source, source.code, item.end..<end) : "")
            }
        }
    }

    /// The entries the manuscript writes itself, and the bibliography its declarations name. The
    /// warnings of the declarations are the caller's to print, before a file that cannot be read
    /// stops the audit.
    static func bibliography(_ manuscript: Audit.Manuscript, declared: Declared) throws -> Bibliography {
        var bibliography = Bibliography()
        var urls: [(url: URL, place: String?)] = declared.names.map { item in
            let url = item.name.hasPrefix("/") ? URL(fileURLWithPath: item.name)
                : manuscript.mainDirectory.appendingPathComponent(item.name)
            return (url.standardizedFileURL, item.place)
        }
        for item in items(manuscript, keyless: &bibliography.keyless) {
            bibliography.entries.append(item)
            bibliography.keys.insert(scalars(item.key))
            if !bibliography.itemFiles.contains(item.file) { bibliography.itemFiles.append(item.file) }
        }
        if declared.names.isEmpty && declared.remote == 0 && bibliography.entries.isEmpty {
            let fallback = manuscript.root.appendingPathComponent("refs.bib")
            if FileManager.default.fileExists(atPath: fallback.path) { urls = [(fallback.standardizedFileURL, nil)] }
        }
        var seen = Set<String>()
        for item in urls where seen.insert(item.url.resolvingSymlinksInPath().path).inserted {
            let shown = Audit.shown(item.url, root: manuscript.root, rootShown: manuscript.rootShown)
            guard let content = Audit.text(of: item.url, manuscript.files) else {
                let declaredAt = item.place.map { ", declared at \(CiteOrder.visible($0))" } ?? ""
                throw Audit.Failure(message: "cannot read the bibliography file \(CiteOrder.visible(shown))\(declaredAt)")
            }
            bibliography.files.append(shown)
            bibliography.inputs += manuscript.files.inputs([(shown, item.url)])
            let text = Array(LatexLine.splitLines(content).joined(separator: "\n"))
            var starts = [0]
            for (offset, ch) in text.enumerated() where ch == "\n" { starts.append(offset + 1) }
            func line(of offset: Int) -> Int { starts.lastIndex { $0 <= offset }.map { $0 + 1 } ?? 1 }
            var unread: [Int] = []
            let entries = entries(in: text, unread: &unread)
            bibliography.unread += unread.map { "the entry at \(shown):\(line(of: $0)), which has no end or no key that can be read" }
            for entry in entries {
                let line = line(of: entry.offset)
                let open = text[entry.offset...].firstIndex { $0 == "{" || $0 == "(" }!
                let end = record(text, at: open)?.end ?? text.count
                bibliography.entries.append(Entry(key: entry.key, file: shown, line: line, text: collapsed(text[entry.offset..<end])))
                bibliography.keys.insert(scalars(entry.key))
            }
        }
        return bibliography
    }

    // MARK: the citations

    /// The keys of a citation command as they are written, a macro's parameter among them.
    static func writtenKeys(_ chars: [Character], _ syntax: Syntax) -> [String] {
        syntax.keyGroups.flatMap { group in
            String(chars[(group.lowerBound + 1)..<(group.upperBound - 1)]).split(separator: ",")
                .map { LedgerOrder.stripped(String($0)) }.filter { !$0.isEmpty }
        }
    }

    /// The keys of a citation command. A key with `#` is a macro's parameter, in a definition, not a key.
    static func keys(_ chars: [Character], _ syntax: Syntax) -> [String] {
        writtenKeys(chars, syntax).filter { !$0.contains("#") }
    }

    struct Citation {
        let name: String
        let keys: [String]
        let source: Int
        let offset: Int
        let position: [Int]

        var place: (position: [Int], offset: Int) { (position, offset) }
    }

    /// What the two rules looked at, for the report file (issue 68).
    struct Looked {
        var commands = 0
        /// Commands with "cite" in their name that no keys follow.
        var keyless: [String] = []
        /// Citations whose key is a macro's parameter: the keys given to the macro are not read there.
        var parameters: [String] = []
        /// Citations with a note that holds a macro's parameter: the notes given to the macro are not read there.
        var notes: [String] = []
        var keys = 0
        /// The places of `\nocite{*}`, by which every entry counts as cited.
        var everything: [String] = []
    }

    static func findings(_ manuscript: Audit.Manuscript, bibliography: Bibliography) -> (findings: [Audit.Finding], looked: Looked) {
        var looked = Looked()
        var leaks: [(place: (position: [Int], offset: Int), finding: Audit.Finding)] = []
        var citations: [Citation] = []
        for (sourceIndex, source) in manuscript.sources.enumerated() {
            for piece in [source.code] + source.options {
                let chars = piece.chars
                for command in commands(citingIn: chars) {
                    let offset = piece.offsets[command.start]
                    let line = source.line(of: offset)
                    let place = "\\\(command.name) at \(source.shown):\(line)"
                    guard let syntax = command.syntax else {
                        looked.keyless.append(place)
                        continue
                    }
                    let keys = keys(chars, syntax)
                    looked.commands += 1
                    if writtenKeys(chars, syntax).contains(where: { $0.contains("#") }) { looked.parameters.append(place) }
                    if command.name == "nocite", keys.contains("*") { looked.everything.append(place) }
                    let position = manuscript.position(source: sourceIndex, offset: offset)
                    citations.append(Citation(name: command.name, keys: keys, source: sourceIndex, offset: offset, position: position))
                    var leaked = syntax.optionals.contains { holdsLabel(chars, $0, only: false) }
                    var parameter = syntax.optionals.contains { holdsParameter(chars, $0) }
                    var end = syntax.end
                    let next = LatexText.skipSpace(chars, from: syntax.end)
                    if next < chars.count, chars[next] == "(", let group = LatexText.group(chars, at: next) {
                        if holdsParameter(chars, group.range) { parameter = true }
                        if holdsLabel(chars, group.range, only: true) {
                            leaked = true
                            end = group.end
                        }
                    }
                    if parameter { looked.notes.append(place) }
                    if leaked {
                        leaks.append(((position, offset), Audit.Finding(
                            rule: "R2", severity: "likely", file: source.shown, line: line,
                            match: String(chars[command.start..<end]), context: Audit.context(source.lines, line: line),
                            proposedFix: "替換 snake_case label 為 content-based 描述,e.g. `Theorem on $\\eta = f(s)$ case`")))
                    }
                }
            }
        }
        // The first citation of a key is the first in reading order, whichever file it is in.
        var first: [[UInt32]: (key: String, citation: Citation)] = [:]
        var everything = false
        for citation in citations.sorted(by: { Audit.Manuscript.precedes($0.place, $1.place) }) {
            for key in citation.keys {
                if key == "*" && citation.name == "nocite" { everything = true; continue }
                if first[scalars(key)] == nil { first[scalars(key)] = (key, citation) }
            }
        }
        let listed = bibliography.files + bibliography.itemFiles
        let bibNames = listed.isEmpty ? "the bibliography (none was read)" : listed.joined(separator: ", ")
        var findings = leaks.sorted { Audit.Manuscript.precedes($0.place, $1.place) }.map(\.finding)
        for key in sortedKeys(first.values.map(\.key)) where !bibliography.keys.contains(scalars(key)) {
            let citation = first[scalars(key)]!.citation
            let source = manuscript.sources[citation.source]
            let shown = CiteOrder.visible(key)
            findings.append(Audit.Finding(
                rule: "R2-bis", severity: "definite", file: source.shown, line: source.line(of: citation.offset), match: key,
                context: "\\cite*{\(shown)} but \(shown) not in \(bibNames)",
                proposedFix: "加 \(shown) 條目到 bibliography,或修正 cite key typo"))
        }
        if !everything {
            let orphans = bibliography.entries.filter { first[scalars($0.key)] == nil }
            for entry in orphans.sorted(by: { scalars($0.key).lexicographicallyPrecedes(scalars($1.key)) }) {
                let shown = CiteOrder.visible(entry.key)
                findings.append(Audit.Finding(
                    rule: "R2-bis", severity: "FYI", file: entry.file, line: entry.line, match: entry.key,
                    context: (entry.isItem ? "\\bibitem{\(shown)}" : "@type{\(shown), ...}") + " in \(entry.file) but never cited",
                    proposedFix: "考慮刪除 \(shown) 條目,或確認是否預期但漏 cite"))
            }
        }
        looked.keys = first.count
        return (findings, looked)
    }

    /// The article as each of the two rules looked at it.
    static func units(_ looked: Looked, _ bibliography: Bibliography, declared: Declared) -> [CheckReport.Rule] {
        let article = CheckReport.article
        var labels = CheckReport.Rule("R2", unit: .article)
        labels.scope = ["the notes in square brackets of \(looked.commands) citation command(s), and a parenthesis that follows one"]
        if looked.commands == 0 { labels.nothingToCompare = [article] } else { labels.examined = [article] }
        labels.findings = looked.notes.map {
            CheckReport.Finding(article, "warning", "not read: the notes given to a macro that holds \($0)")
        }
        var keys = CheckReport.Rule("R2-bis", unit: .article)
        keys.scope = ["\(looked.keys) cited key(s) against \(bibliography.entries.count) entr\(bibliography.entries.count == 1 ? "y" : "ies") of the bibliography, and each entry against the cited keys"]
        if !looked.everything.isEmpty { keys.scope.append("every entry counts as cited: \(looked.everything.joined(separator: ", "))") }
        let unread = looked.parameters.map { "the keys given to a macro that holds \($0)" } + (declared.unread + bibliography.unread)
        let findings = unread.map { CheckReport.Finding(article, "warning", "not read: \($0)") }
        if looked.keys == 0, bibliography.entries.isEmpty, findings.isEmpty {
            keys.nothingToCompare = [article]
        } else {
            keys.examined = [article]
            keys.findings = findings
        }
        if !looked.keyless.isEmpty {
            let phrase = "not read as a citation, because no keys follow: \(looked.keyless.joined(separator: ", "))"
            labels.scope.append(phrase)
            keys.scope.append(phrase)
        }
        if !bibliography.keyless.isEmpty {
            keys.scope.append("not read as an entry, because no key follows: \(bibliography.keyless.joined(separator: ", "))")
        }
        return [labels, keys]
    }
}
