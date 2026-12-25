import Foundation

/// What a citation prints (issue 145; specification `flow-citations`): the places it names, the work it
/// stands for, and what a changed citation says that no quotation stands for.
extension FlowCite {
    // MARK: words

    /// A word or a number of a text. A point belongs to it before a digit, after another digit or a
    /// single capital letter, as in `4.2` and `B.1`.
    struct Token {
        let text: String
        let range: Range<Int>
        /// What two spellings share: a number in lower case, a word also without its accents.
        let key: String
        var isNumber: Bool { text.contains(where: \.isNumber) }
    }

    static func tokens(_ chars: [Character]) -> [Token] {
        func word(_ index: Int) -> Bool { chars.indices.contains(index) && (chars[index].isLetter || chars[index].isNumber) }
        var found: [Token] = []
        var index = 0
        while index < chars.count {
            guard word(index) else { index += 1; continue }
            let start = index
            while index < chars.count {
                if word(index) { index += 1; continue }
                let capital = index == start + 1 && chars[start].isUppercase
                guard chars[index] == ".", chars[index - 1].isNumber || capital, word(index + 1), chars[index + 1].isNumber else { break }
                index += 1
            }
            let text = String(chars[start..<index])
            found.append(Token(text: text, range: start..<index, key: text.contains(where: \.isNumber) ? text.lowercased() : BibFile.folded(text)))
        }
        return found
    }

    static func keys(_ text: String) -> [String] { tokens(Array(text)).map(\.key) }

    /// Where `part` stands in `text` as words of its own: `p. 23` does not stand in `p. 236`.
    static func ranges(of part: String, in text: [Character]) -> [Range<Int>] {
        let part = Array(part)
        guard let first = part.first, let last = part.last, part.count <= text.count else { return [] }
        func word(_ ch: Character) -> Bool { ch.isLetter || ch.isNumber }
        return (0...(text.count - part.count)).compactMap { start -> Range<Int>? in
            let end = start + part.count
            guard text[start] == first, text[start..<end].elementsEqual(part) else { return nil }
            if start > 0, word(first), word(text[start - 1]) { return nil }
            if end < text.count, word(last) {
                if word(text[end]) { return nil }
                if last.isNumber, text[end] == ".", end + 1 < text.count, text[end + 1].isNumber { return nil }
            }
            return start..<end
        }
    }

    // MARK: places

    /// A page, or a numbered thing such as a table.
    struct Place: Hashable {
        let kind: String
        /// In lower case.
        let number: String
        var shown: String { "\(kind.prefix(1).uppercased())\(kind.dropFirst()) \(number)" }
    }

    /// The words that name a kind of place, and whether each is a plural.
    private static let placeWords: [String: (kind: String, many: Bool)] = {
        let words: [(kind: String, one: [String], many: [String])] = [
            ("page", ["p", "page"], ["pp", "pages"]),
            ("equation", ["eq", "eqn", "equation"], ["eqs", "eqns", "equations"]),
            ("table", ["table"], ["tables"]),
            ("figure", ["fig", "figure"], ["figs", "figures"]),
            ("theorem", ["theorem"], ["theorems"]),
            ("lemma", ["lemma"], ["lemmas"]),
            ("proposition", ["proposition"], ["propositions"]),
            ("corollary", ["corollary"], ["corollaries"]),
            ("definition", ["definition"], ["definitions"]),
            ("algorithm", ["algorithm"], ["algorithms"]),
        ]
        var all: [String: (kind: String, many: Bool)] = [:]
        for entry in words {
            for word in entry.one { all[word] = (entry.kind, false) }
            for word in entry.many { all[word] = (entry.kind, true) }
        }
        return all
    }()

    /// A capital `P` is an initial, and not the word page.
    static func placeWord(_ token: Token) -> (kind: String, many: Bool)? {
        if ["p", "pp"].contains(token.key), token.text != token.key { return nil }
        return placeWords[token.key]
    }

    /// The places a text names, in its order, and the words that belong to none. A list or a range after a
    /// word is read whole: `Tables 3 and 4`, `pp. 236, 240`. After a word in the singular a list is read
    /// only with `lists`: in `Table 3, 238 crossings` the text of a page names one table.
    static func places(in text: String, lists: Bool) -> (places: [Place], other: [String]) {
        let chars = Array(text), found = tokens(chars)
        var places: [Place] = [], other: [String] = []
        var word: (kind: String, many: Bool)?
        var written = ""
        var last: String?
        for (index, token) in found.enumerated() {
            if let next = placeWord(token) {
                if word != nil, last == nil { other.append(written) }
                word = next
                written = token.text
                last = nil
                continue
            }
            guard let open = word else { other.append(token.text); continue }
            let number = token.text.lowercased()
            guard let before = last else {
                places.append(Place(kind: open.kind, number: number))
                last = number
                continue
            }
            if token.key == "and", open.many || lists { continue }
            let between = chars[found[index - 1].range.upperBound..<token.range.lowerBound]
            let range = between.contains { "-\u{2212}\u{2013}\u{2014}".contains($0) } && (token.isNumber || number.allSatisfy { "ivxlcdm".contains($0) })
            guard range || (token.isNumber && (open.many || lists)) else {
                word = nil
                last = nil
                other.append(token.text)
                continue
            }
            // Each table of `Tables 3-5` is named; of a range of pages, the first and the last. What stands
            // between `B.1` and `B.3` is not known.
            if range, open.kind != "page" {
                if let from = Int(before), let to = Int(number), from < to, to - from < 100 {
                    for middle in (from + 1)..<to { places.append(Place(kind: open.kind, number: String(middle))) }
                } else {
                    other.append("\(before)-\(number)")
                }
            }
            places.append(Place(kind: open.kind, number: number))
            last = number
        }
        if word != nil, last == nil { other.append(written) }
        return (places, other)
    }

    /// Whether the text of a page names a numbered thing: an equation by its number in parentheses, any
    /// other by its word and its number.
    static func stands(_ place: Place, on texts: [String]) -> Bool {
        texts.contains { text in
            place.kind == "equation" ? text.lowercased().contains("(\(place.number))") : places(in: text, lists: false).places.contains(place)
        }
    }

    // MARK: the work a citation stands for

    /// A year, with the letter that tells two works of one year apart; the year of a work when it is given.
    static func isYear(_ token: Token, of year: String? = nil) -> Bool {
        let digits = String(token.key.prefix(4)), rest = token.key.dropFirst(4)
        guard digits.count == 4, digits.allSatisfy({ $0.isASCII && $0.isNumber }), rest.isEmpty || (rest.count == 1 && rest.allSatisfy(\.isLetter)) else { return false }
        if let year { return digits == year }
        return digits >= "1000" && digits < "2200"
    }

    /// The indices of the years that stand for a work: the year is its own, and of the first authors of all
    /// the works the last one named before it is its own. In `Doe (1990) and Zed (1983)` the second year is
    /// not Doe's, also when no work of Zed is known.
    static func cited(_ work: Work, in tokens: [Token], works: [Work]) -> [Int] {
        guard let author = work.author, let year = work.year else { return [] }
        let own = keys(author)
        guard !own.isEmpty else { return [] }
        let words = tokens.map(\.key)
        let names = Set((works + [work]).compactMap { $0.author.map { keys($0) } }.filter { !$0.isEmpty })
        // The index after each name that stands in the text.
        var ends: [(end: Int, name: [String])] = []
        for name in names where name.count <= words.count {
            for start in 0...(words.count - name.count) where Array(words[start..<(start + name.count)]) == name { ends.append((start + name.count, name)) }
        }
        return tokens.indices.filter { index in
            guard isYear(tokens[index], of: year) else { return false }
            let last = ends.filter { $0.end <= index }.max { ($0.end, $0.name.count) < ($1.end, $1.name.count) }
            guard let last, last.name == own else { return false }
            var dated = false
            for token in tokens[last.end..<index] {
                if isYear(token) { dated = true }
                else if dated, !token.isNumber, token.text.first?.isUppercase == true, placeWord(token) == nil { return false }
            }
            return true
        }
    }

    /// One part of what a pair of parentheses holds, cut at its semicolons, and the text before it.
    struct Piece {
        let text: String
        let before: String
    }

    static func pieces(_ content: String) -> [Piece] {
        let chars = Array(content)
        var found: [Piece] = []
        var depth = 0, start = 0
        func close(_ end: Int) {
            let text = String(chars[start..<end]).trimmingCharacters(in: .whitespacesAndNewlines)
            found.append(Piece(text: text, before: String(chars[..<start])))
        }
        for (index, ch) in chars.enumerated() {
            if ch == "(" {
                depth += 1
                if depth == 1 { start = index + 1 }
            } else if ch == ")", depth > 0 {
                depth -= 1
                if depth == 0 { close(index) }
            } else if ch == ";", depth == 1 {
                close(index)
                start = index + 1
            }
        }
        return found
    }

    /// Whether a part of the parentheses belongs to the citation of a work: by the year in it, or, when it
    /// holds none, because the last work cited before it is this one.
    static func names(_ work: Work, _ piece: Piece, works: [Work]) -> Bool {
        let before = tokens(Array(piece.before)), own = tokens(Array(piece.text))
        let at = cited(work, in: before + own, works: works)
        if own.contains(where: { isYear($0) }) { return at.contains { $0 >= before.count } }
        guard let last = at.last else { return false }
        return works.allSatisfy { (cited($0, in: before, works: works).last ?? -1) <= last }
    }

    // MARK: what a changed citation adds

    /// Words that may stand in a citation beside what was checked.
    private static let joining: Set<String> = ["and", "et", "al", "see", "also", "cf", "e", "g"]

    /// What the new content says in its parentheses that neither the old content says there nor a quotation
    /// stands for. Each part that is not a part of the old content has to belong to one of the works whose
    /// quotations were found, and may add the names of its authors, its year and the places that were
    /// checked for it, with a few joining words. Everything else is named.
    static func unchecked(old: String, new: String, citations: [(work: Work, locator: String?)], works: [Work]) -> [String] {
        var left = pieces(old).map(\.text)
        var changed: [Piece] = []
        for piece in pieces(new) {
            if let index = left.firstIndex(of: piece.text) { left.remove(at: index) } else { changed.append(piece) }
        }
        var problems: [String] = []
        for piece in changed {
            let chars = Array(piece.text), own = tokens(chars), words = own.map(\.key)
            // The old part this one was made from: every word of it is there, in its order.
            var base: [String] = []
            let candidates = left.indices.filter { index in
                var rest = keys(left[index])[...]
                for word in words where rest.first == word { rest = rest.dropFirst() }
                return rest.isEmpty
            }
            if let index = candidates.max(by: { left[$0].count < left[$1].count }) { base = keys(left.remove(at: index)) }

            var fewest: [String]?
            for (work, _) in citations where names(work, piece, works: works) {
                var rest = base
                func take(_ word: String) -> Bool {
                    guard let index = rest.firstIndex(of: word) else { return false }
                    rest.remove(at: index)
                    return true
                }
                var checked = Set<Int>()
                for citation in citations where citation.work == work {
                    guard let locator = citation.locator else { continue }
                    for range in ranges(of: locator, in: chars) {
                        for (index, token) in own.enumerated() where range.contains(token.range.lowerBound) { checked.insert(index) }
                    }
                }
                // What a place holds cannot stand for a second number of the old part.
                for index in checked.sorted() { _ = take(own[index].key) }
                let authors = Set((work.authors + [work.author].compactMap { $0 }).flatMap { keys($0) })
                var open: [String] = []
                for (index, token) in own.enumerated() where !checked.contains(index) && !take(token.key) {
                    let year = isYear(token, of: work.year ?? "") && (index == 0 || placeWord(own[index - 1]) == nil)
                    if !year, !authors.contains(token.key), !joining.contains(token.key) { open.append(token.text) }
                }
                if open.count < (fewest?.count ?? Int.max) { fewest = open }
            }
            if let fewest {
                if !fewest.isEmpty { problems.append("no quotation stands for \(fewest.joined(separator: " ")) in (\(piece.text))") }
            } else {
                problems.append("(\(piece.text)) belongs to no work with a quotation that was found")
            }
        }
        return problems
    }
}
