import Foundation

/// The mechanical part of `cite-check:cite-check` (issue 220; specification `cite-check`): whether the
/// records of a citation check cover the manuscript, whether each judgment rests on a full text that
/// was read, and which of them the author has to see. What a work says is judged by the readers.
struct CiteCheck {
    static let works = ["same", "different", "unconfirmed"]
    static let notices = ["none", "corrected", "retracted", "withdrawn", "unconfirmed"]
    static let access = ["available", "not available"]
    static let verdicts = ["supported", "partly supported", "not supported", "wrong place", "cannot tell", "unconfirmed"]
    /// Verdicts that point at a passage of the work.
    static let quoting: Set<String> = ["supported", "partly supported", "wrong place"]
    /// A shorter quotation, white space left out, is found in almost any text by chance.
    static let minimumQuote = 10

    /// C1 the shape of a record; C2 a record the manuscript has no place for; C3 a place without a
    /// record; C4 a passage that is not in the full text; C5 a judgment without what it rests on. The
    /// command adds C6, something of the manuscript that was not read (`CitationPlaces.notRead`).
    struct Problem: Equatable {
        let code: String
        /// The line of the record file; `nil` for a record that is not there.
        let line: Int?
        let message: String
        var rendered: String { "[\(code)] " + (line.map { "L\($0): " } ?? "") + CiteOrder.visible(message) }
    }

    /// One line of the table.
    struct Row {
        let key: String
        let place: String
        let claim: String
        /// What was found, each with a word for the count in the last line.
        let findings: [String]
        let passage: String
        let suggestion: String
        /// Whether the author has decided on it.
        let decided: Bool

        var isClear: Bool { findings.isEmpty }
        var needsAuthor: Bool { !findings.isEmpty && !decided }
    }

    private(set) var problems: [Problem] = []
    private(set) var rows: [Row] = []

    private let manuscript: CitationPlaces
    private var texts: FullTexts

    init(manuscript: CitationPlaces, records text: String, fulltext directory: String) {
        self.manuscript = manuscript
        texts = FullTexts(directory: directory)
        var entries: [JSONKey: (line: Int, record: JSONValue)] = [:]
        var citations: [(line: Int, record: JSONValue)] = []
        for (line, outcome) in TschemaCheck.records(text) {
            let record: JSONValue
            switch outcome {
            case let .failure(error): report("C1", line, error.description); continue
            case let .success(value):
                let repeated = Self.keysWrittenTwice(value)
                guard repeated.isEmpty else {
                    repeated.forEach { report("C1", line, "the key \(JSONValue.quoted($0)) is written twice in one object") }
                    continue
                }
                // A key that is `null` says as much as one that is not there.
                record = .object(value.members!.filter { $0.value != .null })
            }
            let shape = Self.shapeProblems(record)
            shape.forEach { report("C1", line, $0) }
            guard shape.isEmpty else { continue }
            guard record["kind"]!.string == "entry" else { citations.append((line, record)); continue }
            let key = record["key"]!.string!
            if let earlier = entries[JSONKey(key)] {
                report("C1", line, "a second entry record for \(key); the first is on line \(earlier.line)")
            } else {
                entries[JSONKey(key)] = (line, record)
            }
        }
        checkEntries(entries)
        checkCitations(citations, entries: entries.mapValues(\.record))
    }

    private mutating func report(_ code: String, _ line: Int?, _ message: String) {
        problems.append(Problem(code: code, line: line, message: message))
    }

    // MARK: - Shape (C1)

    /// A record that says two things under one key says neither.
    static func keysWrittenTwice(_ record: JSONValue) -> [String] {
        var repeated: [String] = []
        record.walk { value in
            var seen = Set<JSONKey>()
            for member in value.members ?? [] where !seen.insert(JSONKey(member.key)).inserted { repeated.append(member.key) }
        }
        return repeated
    }

    static func shapeProblems(_ record: JSONValue) -> [String] {
        var problems: [String] = []
        func text(_ key: String, among allowed: [String]? = nil) {
            guard let value = record[key]?.string, !PythonText.stripped(value).isEmpty else {
                problems.append("\(key) is missing or empty")
                return
            }
            if let allowed, !allowed.contains(value) { problems.append("\(key) \(JSONValue.quoted(value)) is not one of: \(allowed.joined(separator: ", "))") }
        }
        guard let kind = record["kind"]?.string, ["entry", "citation"].contains(kind) else { return ["kind is not entry or citation"] }
        text("key")
        if kind == "entry" {
            text("work", among: works)
            text("notice", among: notices)
            text("access", among: access)
            if let differences = record["differences"] {
                let complete = differences.array?.allSatisfy { item in ["field", "listed", "printed"].allSatisfy { item[$0]?.string != nil } }
                if complete != true { problems.append("differences is not a list of objects with field, listed and printed") }
            }
            if record.has("notice_on"), !isDate(record["notice_on"]) { problems.append("notice_on is not a date YYYY-MM-DD") }
        } else {
            text("file")
            text("claim")
            text("verdict", among: verdicts)
            if record["line"].flatMap(number) == nil { problems.append("line is not a line number") }
            if record["note"]?.string == nil { problems.append("note is not a string; it is \"\" when the citation has no optional argument") }
        }
        if let page = record["page"], number(page) == nil { problems.append("page is not a page number, counted from 1") }
        for key in ["fulltext", "quote", "reason", "suggestion", "challenge", "version", "without", "notice_source"] {
            if let value = record[key], value.string == nil { problems.append("\(key) is not a string") }
        }
        if let decision = record["decision"], !filled(decision, "words") || !isDate(decision["on"]) {
            problems.append("decision does not hold the author's words and the date, as words and on")
        }
        return problems
    }

    /// A whole number from 1 on.
    private static func number(_ value: JSONValue) -> Int? {
        guard case let .number(number) = value, number.isPositiveInteger, number.exponent < 10 else { return nil }
        return Int(number.digits + String(repeating: "0", count: number.exponent))
    }

    /// A day of the calendar written `YYYY-MM-DD`.
    static func isDate(_ value: JSONValue?) -> Bool {
        guard let text = value?.string, text.utf8.count == 10 else { return false }
        let parts = text.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.map(\.utf8.count) == [4, 2, 2], parts.allSatisfy({ $0.utf8.allSatisfy { (0x30...0x39).contains($0) } }) else { return false }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return DateComponents(calendar: calendar, year: Int(parts[0]), month: Int(parts[1]), day: Int(parts[2])).isValidDate
    }

    private static func filled(_ record: JSONValue, _ key: String) -> Bool {
        record[key]?.string.map { !PythonText.stripped($0).isEmpty } ?? false
    }

    // MARK: - The bibliography

    private mutating func checkEntries(_ records: [JSONKey: (line: Int, record: JSONValue)]) {
        for (line, record) in records.values.sorted(by: { $0.line < $1.line }) where !manuscript.isListed(record["key"]!.string!) {
            report("C2", line, "the bibliography has no entry \(record["key"]!.string!)")
        }
        let uncited = Set(manuscript.uncited.map { JSONKey($0.key) })
        for entry in manuscript.entries {
            let place = "\(entry.file):L\(entry.line)"
            let unused = uncited.contains(JSONKey(entry.key)) ? ["listed, not cited"] : []
            guard let (line, record) = records[JSONKey(entry.key)] else {
                report("C3", nil, "no record for the entry \(entry.key) (\(place))")
                if !unused.isEmpty { rows.append(Row(key: entry.key, place: place, claim: "", findings: unused, passage: "", suggestion: "", decided: false)) }
                continue
            }
            let work = record["work"]!.string!, notice = record["notice"]!.string!, access = record["access"]!.string!
            if work != "unconfirmed" {
                // `printed`: the lines of the work that give its authors, title and so on.
                checkPassage(record, "quote", of: record["fulltext"]?.string, line: line)
            }
            let differences = record["differences"]?.array ?? []
            if (work == "different") == differences.isEmpty { report("C5", line, "work is \(work), and differences \(differences.isEmpty ? "names none" : "names some")") }
            if notice != "unconfirmed", !Self.filled(record, "notice_source") || !record.has("notice_on") {
                report("C5", line, "notice \(notice) needs notice_source, where it was looked up, and notice_on, the day")
            }
            if work == "unconfirmed" || notice == "unconfirmed" || access == "not available", !Self.filled(record, "reason") {
                report("C5", line, "what is unconfirmed or not available needs a reason")
            }
            let findings = (work == "same" ? [] : ["entry \(work)"]) + (notice == "none" ? [] : [notice == "unconfirmed" ? "notice unconfirmed" : notice])
                + (access == "available" ? [] : ["not available to readers"]) + unused
            if !findings.isEmpty, !Self.filled(record, "suggestion") { report("C5", line, "an entry the author has to see needs a suggestion") }
            let listed = differences.map { "\($0["field"]!.string!): \($0["listed"]!.string!) → \($0["printed"]!.string!)" }
            let source = notice == "none" || notice == "unconfirmed" ? [] : ["\(notice): \(record["notice_source"]?.string ?? ""), \(record["notice_on"]?.string ?? "")"]
            rows.append(Row(key: entry.key, place: place, claim: "", findings: findings,
                            passage: (listed + source + [record["reason"]?.string ?? ""]).filter { !$0.isEmpty }.joined(separator: "; "),
                            suggestion: record["suggestion"]?.string ?? "", decided: record.has("decision")))
        }
    }

    // MARK: - The citations

    private struct Spot: Hashable {
        let key: JSONKey, file: JSONKey, line: Int, note: JSONKey
    }

    private mutating func checkCitations(_ records: [(line: Int, record: JSONValue)], entries: [JSONKey: JSONValue]) {
        var expected: [Spot: Int] = [:]
        for place in manuscript.places { expected[Self.spot(place.key, place.file, place.line, place.note), default: 0] += 1 }
        // The claims recorded for each place: a record written twice, or one claim in two records, is one.
        var given: [Spot: (records: Int, claims: Set<String>)] = [:]
        for (line, record) in records {
            let key = record["key"]!.string!, file = record["file"]!.string!, note = record["note"]!.string!
            let spot = Self.spot(key, file, Self.number(record["line"]!)!, note)
            guard expected[spot] != nil else {
                report("C2", line, "\(file):L\(spot.line) does not cite \(key)" + (note.isEmpty ? " without an optional argument" : " with \(note)"))
                continue
            }
            given[spot, default: (0, [])].records += 1
            given[spot]!.claims.insert(PythonText.normalized(record["claim"]!.string!))
            checkCitation(record, line: line, place: "\(file):L\(spot.line)", entry: entries[JSONKey(key)])
        }
        // A citation may carry several claims, so there may be more claims than citations, not fewer.
        var reported = Set<Spot>()
        for place in manuscript.places {
            let spot = Self.spot(place.key, place.file, place.line, place.note)
            let (records, claims) = given[spot] ?? (0, [])
            let missing = expected[spot]! - claims.count
            guard missing > 0, reported.insert(spot).inserted else { continue }
            let once = records > claims.count ? "; records of one claim count once" : ""
            report("C3", nil, "no record for \(missing == 1 ? "a citation" : "\(missing) citations") of \(place.key)\(place.note.isEmpty ? "" : " " + place.note) at \(place.at)\(once)")
        }
        for place in manuscript.unlisted {
            rows.append(Row(key: place.key, place: place.at, claim: "", findings: ["cited, not listed"], passage: "", suggestion: "", decided: false))
        }
    }

    private static func spot(_ key: String, _ file: String, _ line: Int, _ note: String) -> Spot {
        Spot(key: JSONKey(key), file: JSONKey(file), line: line, note: JSONKey(note))
    }

    private mutating func checkCitation(_ record: JSONValue, line: Int, place: String, entry: JSONValue?) {
        let verdict = record["verdict"]!.string!
        if verdict != "unconfirmed" {
            let file = record["fulltext"]?.string ?? entry?["fulltext"]?.string
            if Self.quoting.contains(verdict) || Self.filled(record, "quote") {
                checkPassage(record, "quote", of: file, line: line)
            } else if let problem = texts.problem(file) {
                report("C4", line, "\(verdict), and \(problem)")
            }
            if !Self.filled(record, "challenge") { report("C5", line, "\(verdict) needs a challenge: what the second reader tried against the verdict, and found") }
        }
        if verdict != "supported" {
            if !Self.filled(record, "reason") { report("C5", line, "\(verdict) needs a reason") }
            if !Self.filled(record, "suggestion") { report("C5", line, "\(verdict) needs a suggestion") }
        }
        if let entry {
            if entry["access"]!.string == "not available", !Self.filled(record, "without") {
                report("C5", line, "readers cannot get the work: without has to give a wording that stands without the citation")
            }
            if ["retracted", "withdrawn"].contains(entry["notice"]!.string!), !record["note"]!.string!.isEmpty, !Self.filled(record, "version") {
                report("C5", line, "the work is \(entry["notice"]!.string!): version has to say which version the place in the citation is numbered by")
            }
        }
        let passage = [Self.number(record["page"] ?? .null).map { "p. \($0)" } ?? "", record["quote"]?.string ?? "", record["reason"]?.string ?? ""]
        let suggestion = [record["suggestion"]?.string ?? "", record["version"]?.string.map { "numbered by: \($0)" } ?? "",
                          record["without"]?.string.map { "without the citation: \($0)" } ?? ""]
        rows.append(Row(key: record["key"]!.string!, place: place, claim: record["claim"]!.string!, findings: verdict == "supported" ? [] : [verdict],
                        passage: passage.filter { !$0.isEmpty }.joined(separator: "; "), suggestion: suggestion.filter { !$0.isEmpty }.joined(separator: "; "),
                        decided: record.has("decision")))
    }

    // MARK: - The full text (C4)

    private mutating func checkPassage(_ record: JSONValue, _ key: String, of file: String?, line: Int) {
        if let problem = texts.problem(file) { report("C4", line, problem); return }
        let quote = FullTexts.normalized(record[key]?.string ?? "")
        guard quote.unicodeScalars.count >= Self.minimumQuote else {
            report("C4", line, "\(key) holds fewer than \(Self.minimumQuote) characters of the work, white space and the hyphens inside words left out")
            return
        }
        let pages = texts.pages(file!)!
        let holding = FullTexts.pages(holding: quote, in: pages)
        guard !holding.isEmpty else { report("C4", line, "\(key) is not in \(file!)"); return }
        guard pages.count > 1 || record.has("page") else { return }
        guard let page = record["page"].flatMap(Self.number) else {
            report("C4", line, "page is missing; \(key) is on page \(holding.map(String.init).joined(separator: ", ")) of \(file!)")
            return
        }
        if !holding.contains(page) {
            report("C4", line, "\(key) is on page \(holding.map(String.init).joined(separator: ", ")) of \(file!), not on page \(page)")
        }
    }

    /// The texts of the works, each read once.
    struct FullTexts {
        let directory: String
        private var read: [JSONKey: (pages: [Compared]?, refusal: String?)] = [:]

        init(directory: String) { self.directory = directory }

        /// Why there is no text to compare with, or nil when there is one.
        mutating func problem(_ file: String?) -> String? {
            guard let file, !PythonText.stripped(file).isEmpty else { return "no fulltext is named; without the full text the verdict is unconfirmed" }
            if PythonText.isAbsolute(file) || PythonText.parts(file).contains("..") { return "fulltext \(file) does not stay inside the directory of the full texts" }
            let loaded = load(file)
            if let refusal = loaded.refusal { return "fulltext \(file) \(refusal)" }
            guard let pages = loaded.pages else { return "fulltext \(file) cannot be read as text" }
            return pages.allSatisfy(\.text.isEmpty) ? "fulltext \(file) holds no text" : nil
        }

        /// The pages of a text, normalized; nil when it cannot be read.
        mutating func pages(_ file: String) -> [Compared]? { load(file).pages }

        private mutating func load(_ file: String) -> (pages: [Compared]?, refusal: String?) {
            let key = JSONKey(file)
            if let known = read[key] { return known }
            let text = TschemaCheck.sourceText(file, in: directory)
            let loaded = (pages: text.flatMap { Self.pages(of: $0, json: PythonText.suffix(file) == ".json") }, refusal: text.flatMap(Self.refusal))
            read[key] = loaded
            return loaded
        }

        /// The line before each page in what `cite-check pages` prints.
        static func pageLine(_ page: Int, of count: Int) -> String { "===== page \(page) of \(count) =====" }

        /// Why a text is none of a work, though it can be read: the check itself wrote it.
        static func refusal(_ text: String) -> String? {
            for line in PythonText.lines(text).map({ PythonText.stripped($0) }) {
                if line.utf8.first == UInt8(ascii: "="), line.wholeMatch(of: #/===== page [0-9]+ of [0-9]+ =====/#) != nil {
                    return "is the copy with the page numbers that cite-check pages prints; name the text it was made from"
                }
                if line.utf8.first == UInt8(ascii: "{"), let record = try? JSONValue.parse(line), record.has("key"),
                   ["entry", "citation"].contains(record["kind"]?.string) {
                    return "holds the records of a check, not the text of a work"
                }
            }
            return nil
        }

        /// The pages of `akashic fulltext text` (JSON: `pages`, each with `page` and `text`, numbered from
        /// 1 on), or of a plain text, in which `pdftotext` ends each page with a form feed.
        static func pages(of text: String, json: Bool) -> [Compared]? {
            written(text, json: json)?.map { compared($0) }
        }

        /// The same pages as they are written.
        static func written(_ text: String, json: Bool) -> [String]? {
            if json {
                guard let items = (try? JSONValue.parse(text))?["pages"]?.array else { return nil }
                var pages: [String] = []
                for item in items {
                    guard item["page"].flatMap(number) == pages.count + 1, let text = item["text"]?.string else { return nil }
                    pages.append(text)
                }
                return pages
            }
            var pages = text.split(separator: "\u{0C}", omittingEmptySubsequences: false).map(String.init)
            if pages.count > 1, normalized(pages.last!).isEmpty { pages.removeLast() }
            return pages
        }

        /// A text as it is compared, and where its words end.
        struct Compared: Equatable, Sendable {
            let text: String
            /// The places, as offsets of the UTF-8 of `text`, where white space or the hyphen between two
            /// parts of a word was left out. At any other place two characters stood side by side.
            let gaps: Set<Int>
        }

        /// Compatibility forms composed (a ligature reads as its letters), and left out: white space,
        /// and a hyphen that follows a letter and has a letter after it, since a line of the work may
        /// end inside a word. Any other hyphen counts: it can be a minus sign or stand in a range.
        static func compared(_ text: String) -> Compared {
            let scalars = Array(text.unicodeScalars)
            var kept = String.UnicodeScalarView()
            var index = 0
            while index < scalars.count {
                let scalar = scalars[index]
                index += 1
                let soft = scalar == "\u{AD}"
                guard soft || hyphens.contains(scalar) else { kept.append(scalar); continue }
                let after = scalars[index...].firstIndex { !PythonText.isSpace($0) }
                if let last = index > 1 ? scalars[index - 2] : nil, let after, isLetter(last), isLetter(scalars[after]) {
                    // `cross-` and `ings` on the next line are one word; `ferry-crossings` has two parts.
                    if scalars[index..<after].contains(where: { lineEnds.contains($0) }) { index = after } else if !soft { kept.append(" ") }
                } else if !soft {
                    kept.append("-")
                }
            }
            var out: [Unicode.Scalar] = []
            var gaps: Set<Int> = []
            var length = 0
            for scalar in PythonText.composed(String(kept)).unicodeScalars {
                if PythonText.isSpace(scalar) { gaps.insert(length); continue }
                out.append(scalar)
                length += width(scalar)
            }
            return Compared(text: PythonText.string(out), gaps: gaps)
        }

        static func normalized(_ text: String) -> String { compared(text).text }

        /// The bytes of a character in UTF-8.
        private static func width(_ scalar: Unicode.Scalar) -> Int {
            switch scalar.value {
            case ..<0x80: 1
            case ..<0x800: 2
            case ..<0x10000: 3
            default: 4
            }
        }

        private static let hyphens: Set<Unicode.Scalar> = ["-", "\u{2010}", "\u{2011}"]
        private static let lineEnds: Set<Unicode.Scalar> = ["\n", "\r", "\u{0B}", "\u{0C}", "\u{85}", "\u{2028}", "\u{2029}"]

        private static func isLetter(_ scalar: Unicode.Scalar) -> Bool {
            scalar.properties.isAlphabetic || scalar.properties.generalCategory == .nonspacingMark
        }

        /// Two pages as one text; a word can be divided between them.
        private static func joined(_ page: Compared, _ next: Compared) -> Compared {
            let end = page.text.unicodeScalars.suffix(2)
            var text = page.text, divided = false
            if end.count == 2, end.last == "-", isLetter(end.first!), let start = next.text.unicodeScalars.first, isLetter(start) {
                text = String(page.text.unicodeScalars.dropLast())
                divided = true
            }
            let length = text.utf8.count
            var gaps = page.gaps.filter { $0 < length }.union(next.gaps.filter { $0 > 0 }.map { $0 + length })
            if !divided { gaps.insert(length) }
            return Compared(text: text + next.text, gaps: gaps)
        }

        /// The pages, counted from 1, on which the quotation begins; it may run on to the next page.
        static func pages(holding quote: String, in pages: [Compared]) -> [Int] {
            pages.indices.filter { index in
                if holds(pages[index], quote) { return true }
                guard index + 1 < pages.count, !holds(pages[index + 1], quote) else { return false }
                return holds(joined(pages[index], pages[index + 1]), quote)
            }.map { $0 + 1 }
        }

        /// Whether a text holds the quotation, and does not go on beside it with the same word or number:
        /// `0.4` is not in `0.45`, and `significant` is not in `insignificant`.
        static func holds(_ page: Compared, _ quote: String) -> Bool {
            let all = Data(page.text.utf8), part = Data(quote.utf8)
            guard !part.isEmpty else { return true }
            var from = 0
            while from < all.count, let range = all.range(of: part, in: from..<all.count) {
                if isWhole(range, of: page, all) { return true }
                from = range.lowerBound + 1
            }
            return false
        }

        private static func isWhole(_ range: Range<Int>, of page: Compared, _ all: Data) -> Bool {
            /// The character that ends at an offset, or begins there; nil when nothing stands directly there.
            func last(_ offset: Int) -> Unicode.Scalar? {
                guard offset > 0, !page.gaps.contains(offset) else { return nil }
                return String(decoding: all[max(0, offset - 4)..<offset], as: UTF8.self).unicodeScalars.last
            }
            func first(_ offset: Int) -> Unicode.Scalar? {
                guard offset < all.count, !page.gaps.contains(offset) else { return nil }
                return String(decoding: all[offset..<min(all.count, offset + 4)], as: UTF8.self).unicodeScalars.first
            }
            func digit(_ scalar: Unicode.Scalar?) -> Bool { scalar?.properties.numericType == .decimal }
            func point(_ scalar: Unicode.Scalar?) -> Bool { scalar == "." || scalar == "," }
            // Only a script with two cases parts its words by spaces.
            func cased(_ scalar: Unicode.Scalar?) -> Bool { scalar?.properties.isCased == true }
            let (start, end) = (range.lowerBound, range.upperBound)
            if let before = last(start) {
                let own = String(decoding: all[start..<min(all.count, start + 8)], as: UTF8.self).unicodeScalars
                let next = own.dropFirst().first
                if cased(before), cased(own.first) { return false }
                if digit(before), digit(own.first) || (point(own.first) && digit(next)) { return false }
                if digit(own.first) {
                    let earlier = last(start - width(before))
                    // A sign, and not the hyphen of a name such as `R-2`.
                    if ["-", "\u{2212}", "\u{2013}"].contains(before), !cased(earlier) { return false }
                    if point(before), earlier == nil || digit(earlier) { return false }
                }
            }
            if let after = first(end) {
                let own = String(decoding: all[max(0, end - 4)..<end], as: UTF8.self).unicodeScalars.last
                if cased(own), cased(after) { return false }
                if digit(own), digit(after) || (point(after) && digit(first(end + width(after)))) { return false }
                if point(own), digit(after), digit(last(end - 1)) { return false }
            }
            return true
        }
    }
}
