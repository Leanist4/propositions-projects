import Foundation

/// The mechanical steps of a check of the citations of a flow (issue 145; specification
/// `flow-citations`): the files the readers are given, the table of the works, the quotations looked
/// for page by page, and the changes that only add to a citation. What a work says, and whether it
/// supports a position, is judged by the readers.
enum FlowCite {
    /// The nine verdicts of a reader: four kinds of position that needs no source, and five others.
    static let verdicts: [(name: String, meaning: String)] = [
        ("exempt: structure", "the position asks, connects or tells the reader where something is, and states nothing a source could support"),
        ("exempt: own result", "the position states what this article proves, computes or finds"),
        ("exempt: own definition", "the position fixes a term or a symbol of this article"),
        ("exempt: common knowledge", "every reader of the field knows it, and the author agrees that it is left without a source"),
        ("complete", "the works cited support the position as it is worded, with their places"),
        ("needs a place", "the work is cited and supports the position, and its page or number is missing"),
        ("needs a citation", "a work at hand supports the position and is not cited"),
        ("weaker source", "the work says less than the position does"),
        ("no source", "no work at hand supports the position"),
    ]
    /// The verdicts that can come with a changed content.
    static let changing: Set<String> = ["needs a place", "needs a citation"]

    /// A position as the two files give it.
    struct Position {
        let id: String
        let role: String
        /// The content: the text after the role, and each continuation line without its two spaces.
        let content: [String]
        /// The indices, in the lines of `FLOW.md`, of the lines the content stands on.
        let lines: [Int]
        /// What stands after the id in the source line.
        let sources: String
    }

    struct Section {
        /// `section-2`, `appendix-b`: the name of the reader's file and of the reader's answer.
        let name: String
        let line: String
        /// Each idea of the section with its point.
        var ideas: [(line: String, point: String, positions: [Position])]
        var positions: [Position] { ideas.flatMap(\.positions) }
    }

    /// The sections of a flow that hold a position, in its order.
    static func sections(_ flow: FlowDirectory) -> [Section] {
        let lines = flow.flow.lines.map { FlowBytes.text($0) ?? "" }
        let sources = flow.sources.lines.map { FlowBytes.text($0) ?? "" }
        let byLine = Dictionary(uniqueKeysWithValues: flow.positions.map { ($0.line, $0) })
        var found: [Section] = []
        var names: [String: Int] = [:]
        for (index, line) in lines.enumerated() {
            if let position = byLine[index] {
                let fields = cut(line)
                var content = [fields.content], at = [index]
                for next in (index + 1)..<max(index + 1, lines.count) {
                    if lines[next].hasPrefix("  "), !lines[next].allSatisfy(\.isWhitespace) {
                        content.append(String(lines[next].dropFirst(2)))
                        at.append(next)
                    } else if !lines[next].allSatisfy(\.isWhitespace) { break }
                }
                let source = sources[position.sourceLine]
                let entry = Position(id: position.id, role: fields.role, content: content, lines: at,
                                     sources: source.range(of: " | ").map { String(source[$0.upperBound...]) } ?? "")
                guard let last = found.indices.last, let idea = found[last].ideas.indices.last else { continue }
                found[last].ideas[idea].positions.append(entry)
            } else if line.hasPrefix("## ") {
                guard let last = found.indices.last else { continue }
                found[last].ideas.append((line, index + 1 < lines.count ? lines[index + 1] : "", []))
            } else if line.hasPrefix("# "), index > 0 {
                let words = line.dropFirst(2).prefix { $0 != "." }.split(separator: " ")
                let base = words.joined(separator: "-").lowercased()
                names[base, default: 0] += 1
                // Two sections of one number keep two names.
                found.append(Section(name: names[base]! == 1 ? base : "\(base)-\(names[base]!)", line: line, ideas: []))
            }
        }
        return found.filter { !$0.positions.isEmpty }
    }

    private static func cut(_ line: String) -> (role: String, content: String) {
        let parts = line.components(separatedBy: " | ")
        return (parts.count > 1 ? parts[1] : "", parts.dropFirst(2).joined(separator: " | "))
    }

    // MARK: JSON

    /// A value written over several lines, with the members in the order they are given.
    static func written(_ value: JSONValue, indent: Int = 0) -> String {
        let inner = String(repeating: "  ", count: indent + 1), outer = String(repeating: "  ", count: indent)
        switch value {
        case .null: return "null"
        case let .bool(flag): return flag ? "true" : "false"
        case let .number(number): return number.literal
        case let .string(text): return JSONValue.quoted(text)
        case let .array(items):
            return items.isEmpty ? "[]" : "[\n" + items.map { inner + written($0, indent: indent + 1) }.joined(separator: ",\n") + "\n\(outer)]"
        case let .object(members):
            return members.isEmpty ? "{}"
                : "{\n" + members.map { inner + JSONValue.quoted($0.key) + ": " + written($0.value, indent: indent + 1) }.joined(separator: ",\n") + "\n\(outer)}"
        }
    }

    static func object(_ members: [(String, JSONValue?)]) -> JSONValue {
        .object(members.compactMap { key, value in value.map { JSONMember(key: key, value: $0) } })
    }

    static func number(_ value: Int) -> JSONValue { (try? JSONValue.parse(String(value))) ?? .null }

    static func integer(_ value: JSONValue?) -> Int? {
        guard case let .number(number)? = value else { return nil }
        return Int(number.literal)
    }

    /// A file read as JSON, or why it cannot be.
    static func json(_ url: URL, shown: String) -> Result<JSONValue, FlowDirectory.Failure> {
        guard let text = Audit.text(of: url) else { return .failure(FlowDirectory.Failure(messages: ["cannot read \(CiteOrder.visible(shown))"])) }
        do { return .success(try JSONValue.parse(text)) } catch {
            return .failure(FlowDirectory.Failure(messages: ["\(CiteOrder.visible(shown)) is not JSON: \((error as? JSONError)?.description ?? "\(error)")"]))
        }
    }

    // MARK: the works

    /// One work: a full text, an entry of the bibliography of the article, or both.
    struct Work: Equatable {
        /// The name of the PDF in the directory of full texts, and its SHA-256.
        var file: String?
        var sha256: String?
        var citekey: String?
        var bibkey: String?
        var author: String?
        var year: String?
        var title: String?

        /// The names a reader can call the work by.
        var names: [String] { [citekey, bibkey].compactMap { $0 } }

        var json: JSONValue {
            object([("file", file), ("sha256", sha256), ("citekey", citekey), ("bibkey", bibkey), ("author", author), ("year", year), ("title", title)]
                .map { ($0.0, $0.1.map { JSONValue.string($0) } ?? .null) })
        }

        init(file: String? = nil, sha256: String? = nil, citekey: String? = nil, bibkey: String? = nil, author: String? = nil, year: String? = nil, title: String? = nil) {
            (self.file, self.sha256, self.citekey, self.bibkey, self.author, self.year, self.title) = (file, sha256, citekey, bibkey, author, year, title)
        }

        init(_ value: JSONValue) {
            func text(_ key: String) -> String? { value[key]?.nonEmptyString }
            self.init(file: text("file"), sha256: text("sha256"), citekey: text("citekey"), bibkey: text("bibkey"),
                      author: text("author"), year: text("year"), title: text("title"))
        }
    }

    /// An entry as the command line of the bibliography prints it: `akashic get-entry --json`, or an
    /// item of `akashic query --json`.
    struct LibraryEntry {
        let citekey: String
        let title: String?
        let year: String?
        let author: String?
        let dois: [String]
        let sources: Set<String>

        init?(_ value: JSONValue) {
            guard let key = value["citekey"]?.nonEmptyString else { return nil }
            citekey = key
            title = value["title"]?.nonEmptyString
            year = integer(value["year"]).map(String.init) ?? value["year"]?.nonEmptyString ?? value["date"]?.nonEmptyString.flatMap(BibFile.year)
            let first = value["authors"]?.array?.first
            // An author known to the library by a key only has no name here.
            author = (first?.nonEmptyString ?? first?["literal"]?.nonEmptyString)
                .map { BibFile.Record(key: "", fields: ["author": $0]).firstFamily ?? $0 }
            dois = (value["doi"]?.array?.compactMap(\.nonEmptyString) ?? [value["doi"]?.nonEmptyString].compactMap { $0 }).compactMap(BibFile.doi)
            sources = Set(((value["akashic"]?["sources"] ?? value["sources"])?.array ?? []).compactMap(\.nonEmptyString))
        }
    }

    /// The entries of a file: a list, one object, or one object on each line.
    static func library(_ text: String) -> [LibraryEntry]? {
        if let value = try? JSONValue.parse(text) {
            let items = value.array ?? [value]
            let entries = items.compactMap(LibraryEntry.init)
            return entries.count == items.count ? entries : nil
        }
        var entries: [LibraryEntry] = []
        for line in text.split(whereSeparator: \.isNewline) where !line.allSatisfy(\.isWhitespace) {
            guard let value = try? JSONValue.parse(String(line)), let entry = LibraryEntry(value) else { return nil }
            entries.append(entry)
        }
        return entries.isEmpty ? nil : entries
    }

    /// The table of the works, and what could not be matched.
    static func works(files: [(name: String, sha256: String)], library: [LibraryEntry], bib: [BibFile.Record]) -> (works: [Work], problems: [String]) {
        var problems: [String] = []
        var used = Set<Int>()
        /// The entry of the article's bibliography for a work: by DOI, and otherwise by title and year.
        func record(_ entry: LibraryEntry) -> Int? {
            var found = bib.indices.filter { bib[$0].doi.map(entry.dois.contains) == true }
            if found.isEmpty, let title = entry.title.map(BibFile.folded), !title.isEmpty {
                found = bib.indices.filter { index in
                    guard bib[index].title.map(BibFile.folded) == title else { return false }
                    guard let a = bib[index].year, let b = entry.year else { return true }
                    return a == b
                }
            }
            if found.count > 1 {
                problems.append("\(entry.citekey): \(found.count) entries of the bibliography fit: \(found.map { bib[$0].key }.joined(separator: ", "))")
                return nil
            }
            return found.first
        }
        var works: [Work] = []
        for file in files {
            let entries = library.filter { $0.sources.contains("sha256:" + file.sha256) }
            guard entries.count == 1, let entry = entries.first else {
                problems.append(entries.isEmpty ? "\(file.name): no entry of the library holds this file"
                    : "\(file.name): \(entries.count) entries of the library hold this file: \(entries.map(\.citekey).joined(separator: ", "))")
                works.append(Work(file: file.name, sha256: file.sha256))
                continue
            }
            let match = record(entry)
            if let match { used.insert(match) } else { problems.append("\(entry.citekey): not in the bibliography of the article") }
            let own = match.map { bib[$0] }
            works.append(Work(file: file.name, sha256: file.sha256, citekey: entry.citekey, bibkey: own?.key,
                              author: own?.firstFamily ?? entry.author, year: own?.year ?? entry.year, title: own?.title ?? entry.title))
        }
        for (index, own) in bib.enumerated() where !used.contains(index) {
            works.append(Work(bibkey: own.key, author: own.firstFamily, year: own.year, title: own.title))
        }
        return (works, problems)
    }

    // MARK: quotations

    /// Letters and digits in lower case. Line ends, hyphens and ligatures differ between a page and a
    /// quotation of it. A minus sign before a number and a point inside one are kept: without them
    /// `-0.45` and `0.45`, or `12.3` and `123`, would be the same.
    static func letters(_ text: String) -> [Character] {
        let chars = Array(text.precomposedStringWithCompatibilityMapping.lowercased())
        let minus: Set<Character> = ["-", "\u{2212}", "\u{2013}", "\u{2010}", "\u{2011}"]
        func digit(_ index: Int) -> Bool { chars.indices.contains(index) && chars[index].isNumber }
        var out: [Character] = []
        for (index, ch) in chars.enumerated() {
            if ch.isLetter || ch.isNumber { out.append(ch) }
            else if ch == ".", digit(index - 1), digit(index + 1) { out.append(".") }
            else if minus.contains(ch), digit(index + 1) || (chars.indices.contains(index + 1) && chars[index + 1] == "." && digit(index + 2)),
                    index == 0 || !(chars[index - 1].isLetter || chars[index - 1].isNumber || chars[index - 1].isNewline) { out.append("-") }
        }
        return out
    }

    static func holds(_ page: [Character], _ quote: [Character]) -> Bool {
        guard let first = quote.first, page.count >= quote.count else { return false }
        for start in 0...(page.count - quote.count) where page[start] == first {
            if page[start..<(start + quote.count)].elementsEqual(quote) { return true }
        }
        return false
    }

    /// A shorter quotation is found on almost any page by chance.
    static let minimumQuote = 10

    /// The pages of a PDF, each as `pdftotext` gives it: with the layout kept, and in reading order.
    /// A page of two columns is read right in only one of the two.
    struct Pages: Sendable, Equatable {
        let layout: [String]
        let order: [String]
        var count: Int { max(layout.count, order.count) }

        init(layout: [String], order: [String]) { (self.layout, self.order) = (layout, order) }

        func texts(_ page: Int) -> [String] { [layout, order].compactMap { (1...max(1, $0.count)).contains(page) && !$0.isEmpty ? $0[page - 1] : nil } }

        /// Whether the quotation is on the page or begins there and runs on to the next.
        func holds(_ quote: [Character], on page: Int) -> Bool {
            guard page >= 1, page <= count else { return false }
            return [layout, order].contains { text in
                guard page <= text.count else { return false }
                let here = FlowCite.letters(text[page - 1])
                if FlowCite.holds(here, quote) { return true }
                guard page < text.count else { return false }
                let next = FlowCite.letters(text[page])
                let joined = here.suffix(quote.count - 1) + next.prefix(quote.count - 1)
                return FlowCite.holds(Array(joined), quote)
            }
        }
    }

    /// Reads the text of a PDF. A test gives its own.
    typealias Reader = @Sendable (URL) -> Result<Pages, ReadFailure>
    enum ReadFailure: Error, Equatable { case noProgram, unreadable }

    /// `pdftotext` of Poppler, run once for each of the two ways of reading a page.
    static let pdftotext: Reader = { url in
        var texts: [[String]] = []
        for flags in [["-layout"], []] {
            let process = Process(), pipe = Pipe()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
            // The path is absolute, so a file whose name begins with a hyphen is no option.
            process.arguments = ["pdftotext", "-q", "-enc", "UTF-8"] + flags + [url.standardizedFileURL.path, "-"]
            process.standardOutput = pipe
            process.standardError = FileHandle.nullDevice
            process.standardInput = FileHandle.nullDevice
            do { try process.run() } catch { return .failure(.noProgram) }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            if process.terminationStatus == 127 { return .failure(.noProgram) }
            guard process.terminationStatus == 0 else { return .failure(.unreadable) }
            // Each page ends with a form feed.
            var pages = String(decoding: data, as: UTF8.self).split(separator: "\u{0C}", omittingEmptySubsequences: false).map(String.init)
            if pages.last?.allSatisfy(\.isWhitespace) == true { pages.removeLast() }
            texts.append(pages)
        }
        return .success(Pages(layout: texts[0], order: texts[1]))
    }

    // MARK: additions to a citation

    /// Whether `new` is `old` with something added inside parentheses and nothing taken out.
    ///
    /// Every character of `old` stands in `new` in its order. What is added is inside a pair of
    /// parentheses, and never beside a letter or a digit of `old` that it would make another word or
    /// number of. A pair that is itself added holds nothing of `old`; the space before it is added with it.
    static func addsOnly(_ old: String, _ new: String) -> Bool {
        let old = Array(old), new = Array(new)
        guard new.count >= old.count else { return false }
        // For each character of `new`, whether it is inside parentheses or one of the pair.
        var depth = 0
        var inside = [Bool](repeating: false, count: new.count)
        for (index, ch) in new.enumerated() {
            if ch == "(" { depth += 1; inside[index] = true }
            else if ch == ")" { inside[index] = depth > 0; depth = max(0, depth - 1) }
            else { inside[index] = depth > 0 }
        }
        guard depth == 0 else { return false }
        for index in new.indices.dropLast() where new[index] == " " && new[index + 1] == "(" { inside[index] = true }
        func word(_ ch: Character) -> Bool { ch.isLetter || ch.isNumber }
        // The states after each character of `new`: how much of `old` is matched, whether the last
        // character was added, and how many added parentheses are open.
        var states: Set<[Int]> = [[0, 0, 0]]
        for (index, ch) in new.enumerated() {
            var next: Set<[Int]> = []
            let joins = index > 0 && word(new[index - 1]) && word(ch)
            for state in states {
                let (matched, added, open) = (state[0], state[1] == 1, state[2])
                if open == 0, matched < old.count, old[matched] == ch, !(joins && added) { next.insert([matched + 1, 0, 0]) }
                guard inside[index], !(joins && !added) else { continue }
                if ch == "(" { next.insert([matched, 1, open + 1]) }
                else if ch == ")" { if open > 0 { next.insert([matched, 1, open - 1]) } }
                else { next.insert([matched, 1, open]) }
            }
            states = next
            if states.isEmpty { return false }
        }
        return states.contains { $0[0] == old.count && $0[2] == 0 }
    }
}
