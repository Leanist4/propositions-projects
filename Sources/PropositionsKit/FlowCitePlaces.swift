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
    /// other by its word and its number. `Table 3` and `TABLE III` are one table, and `Figure 2` holds its
    /// part `2a`.
    static func stands(_ place: Place, on texts: [String]) -> Bool {
        if place.kind == "equation" { return texts.contains { $0.lowercased().contains("(\(place.number))") } }
        var numbers = [place.number]
        if place.kind == "figure", let last = place.number.last, last.isLetter, place.number.dropLast().last?.isNumber == true { numbers.append(String(place.number.dropLast())) }
        let values = numbers.compactMap { value($0) }
        return texts.contains { text in
            places(in: text, lists: false).places.contains { found in
                found.kind == place.kind && (numbers.contains(found.number) || value(found.number).map { values.contains($0) } == true)
            }
        }
    }

    /// The value of a number written in digits or in Roman numerals.
    private static func value(_ number: String) -> Int? {
        if let value = Int(number) { return value }
        let digits: [Character: Int] = ["i": 1, "v": 5, "x": 10, "l": 50, "c": 100, "d": 500, "m": 1000]
        let parts = number.compactMap { digits[$0] }
        guard !parts.isEmpty, parts.count == number.count else { return nil }
        var sum = 0
        for (index, part) in parts.enumerated() { sum += index + 1 < parts.count && part < parts[index + 1] ? -part : part }
        return sum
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

    /// For each parenthesis that has a partner, the index of the partner. One without a partner, as in
    /// `(0, 1]`, is a mark like any other.
    static func pairs(_ chars: [Character]) -> [Int: Int] {
        var open: [Int] = []
        var found: [Int: Int] = [:]
        for (index, ch) in chars.enumerated() {
            if ch == "(" {
                open.append(index)
            } else if ch == ")", let start = open.popLast() {
                found[start] = index
                found[index] = start
            }
        }
        return found
    }

    /// One part of what a pair of parentheses holds, cut at its semicolons, and the text before it.
    struct Piece {
        let text: String
        let before: String
    }

    static func pieces(_ content: String) -> [Piece] {
        let chars = Array(content)
        let partner = pairs(chars)
        var found: [Piece] = []
        var depth = 0, start = 0
        func close(_ end: Int) {
            let text = String(chars[start..<end]).trimmingCharacters(in: .whitespacesAndNewlines)
            found.append(Piece(text: text, before: String(chars[..<start])))
        }
        for (index, ch) in chars.enumerated() {
            if ch == "(", partner[index] != nil {
                depth += 1
                if depth == 1 { start = index + 1 }
            } else if ch == ")", partner[index] != nil {
                depth -= 1
                if depth == 0 { close(index) }
            } else if ch == ";", depth == 1 {
                close(index)
                start = index + 1
            }
        }
        return found
    }

    /// Words that may stand in a citation beside what was checked.
    private static let joining: Set<String> = ["and", "et", "al", "see", "also", "cf", "e", "g"]

    /// A word with a capital letter that can be a name.
    private static func isName(_ token: Token) -> Bool {
        !token.isNumber && token.text.first?.isUppercase == true && !joining.contains(token.key) && placeWord(token) == nil
    }

    private static func contains(_ words: [String], _ name: [String]) -> Bool {
        guard !name.isEmpty, name.count <= words.count else { return false }
        return (0...(words.count - name.count)).contains { Array(words[$0..<($0 + name.count)]) == name }
    }

    /// The indices, among the words of a part, of the years that stand for a work. A part that names
    /// somebody before the year stands for the work only when it names its first author: `(Roe, 1983)` is
    /// not the work of Doe and Roe, also after a sentence about Doe.
    static func dated(_ work: Work, in piece: Piece, works: [Work]) -> [Int] {
        let before = tokens(Array(piece.before)), own = tokens(Array(piece.text))
        let name = keys(work.author ?? "")
        return cited(work, in: before + own, works: works).filter { $0 >= before.count }.map { $0 - before.count }.filter { index in
            let head = own[..<index]
            return contains(head.map(\.key), name) || !head.contains(where: { isName($0) })
        }
    }

    /// Whether a part of the parentheses belongs to the citation of a work: by the year in it, or, when it
    /// holds none, because the last work cited before it is this one.
    static func names(_ work: Work, _ piece: Piece, works: [Work]) -> Bool {
        if tokens(Array(piece.text)).contains(where: { isYear($0) }) { return !dated(work, in: piece, works: works).isEmpty }
        let before = tokens(Array(piece.before))
        guard let last = cited(work, in: before, works: works).last else { return false }
        return works.allSatisfy { (cited($0, in: before, works: works).last ?? -1) <= last }
    }

    /// Whether the year at `index` of a part is that of a work the reader lists as missing: both give the
    /// year and the name. A work of the table can be listed by its key.
    static func isMissing(_ missing: [String], _ index: Int, of piece: Piece, works: [Work]) -> Bool {
        let own = tokens(Array(piece.text)), head = own[..<index]
        let near = head.contains(where: { isName($0) }) ? head.map(\.key) : tokens(Array(piece.before)).suffix(6).map(\.key)
        return missing.contains { entry in
            let known = works.first { $0.names.contains(entry) }.map { "\($0.author ?? "") \($0.year ?? "")" }
            let words = tokens(Array(known ?? entry))
            guard words.contains(where: { $0.key == own[index].key }), let name = words.first(where: { isName($0) }) else { return false }
            return near.contains(name.key)
        }
    }

    // MARK: what a changed citation adds

    /// What a part consists of: its words and numbers, and each other character but a space.
    private struct Item {
        let text: String
        let at: Int
        /// The index of the word among the words of the part.
        let word: Int?
    }

    private static func items(_ chars: [Character], _ words: [Token]) -> [Item] {
        var found: [Item] = []
        var index = 0, next = 0
        while index < chars.count {
            if next < words.count, words[next].range.lowerBound == index {
                found.append(Item(text: words[next].text, at: index, word: next))
                index = words[next].range.upperBound
                next += 1
            } else {
                if chars[index] != " " { found.append(Item(text: String(chars[index]), at: index, word: nil)) }
                index += 1
            }
        }
        return found
    }

    /// Whether a year that is added stands with the first author of its work: in the part before it, or
    /// directly before the parentheses, with nothing between but the other authors.
    private static func follows(_ work: Work, _ year: Int, of piece: Piece, _ own: [Token]) -> Bool {
        let name = keys(work.author ?? "")
        guard !name.isEmpty else { return false }
        if contains(own[..<year].map(\.key), name) { return true }
        guard own[..<year].allSatisfy({ isYear($0) || joining.contains($0.key) }), piece.before.last == "(" else { return false }
        let between = joining.union(["s", "colleagues"]).union(work.authors.flatMap { keys($0) })
        var words = keys(piece.before)
        while let last = words.last {
            if Array(words.suffix(name.count)) == name { return true }
            guard between.contains(last) else { return false }
            words.removeLast()
        }
        return false
    }

    /// Which items of a part may be an addition to the citation of a work: the names of its authors, one
    /// year, the places that were checked for it, joining words, and the marks that go with them. A sign
    /// that is neither is none, since it can change a number beside it. `cites` says whether the part holds
    /// a year of the work or a place that was checked.
    private static func citable(_ work: Work, _ piece: Piece, _ items: [Item], _ own: [Token], locators: [String], works: [Work]) -> (allowed: [Bool], cites: Bool) {
        let chars = Array(piece.text)
        var places: [Range<Int>] = []
        for locator in locators {
            places += ranges(of: locator, in: chars).filter { range in
                // `p. 236 days` is no place.
                guard let next = items.first(where: { $0.at >= range.upperBound }) else { return true }
                if let word = next.word { return joining.contains(own[word].key) }
                return [",", ")", "&"].contains(next.text)
            }
        }
        func inPlace(_ at: Int) -> Bool { places.contains { $0.contains(at) } }
        let years = own.indices.filter { index in
            isYear(own[index], of: work.year ?? "") && !inPlace(own[index].range.lowerBound) && (index == 0 || placeWord(own[index - 1]) == nil)
        }
        let year = years.count == 1 && follows(work, years[0], of: piece, own) ? years[0] : nil
        let authors = Set((work.authors + [work.author].compactMap { $0 }).flatMap { keys($0) })
        // An initial tells two authors of one name apart, and nobody compared it.
        let first = keys(work.author ?? "")
        let alone = works.allSatisfy { $0 == work || $0.isSameEntry(as: work) || keys($0.author ?? "") != first }
        func isInitial(_ index: Int) -> Bool {
            guard alone, own[index].text.count == 1, own[index].text.first?.isUppercase == true, index + 1 < own.count else { return false }
            let end = own[index].range.upperBound
            return end < chars.count && chars[end] == "." && (authors.contains(own[index + 1].key) || isInitial(index + 1))
        }
        let words = own.indices.map { index in
            inPlace(own[index].range.lowerBound) || index == year || authors.contains(own[index].key) || joining.contains(own[index].key) || isInitial(index)
        }
        let allowed = items.indices.map { index -> Bool in
            let item = items[index]
            if inPlace(item.at) { return true }
            if let word = item.word { return words[word] }
            let last = index > 0 ? items[index - 1].word : nil, next = index + 1 < items.count ? items[index + 1].word : nil
            switch item.text {
            case ",", "&": return true
            // After a short form only: `.45` is another number than `45`.
            case ".": return last.map { words[$0] && !own[$0].isNumber && own[$0].range.upperBound == item.at } == true
            case "(": return next.map { words[$0] } == true
            case ")": return last.map { words[$0] } == true || (index > 0 && items[index - 1].text == ".") || (index > 0 && inPlace(items[index - 1].at))
            // Inside a name.
            case "-", "'", "\u{2019}", "\u{2010}", "\u{2011}":
                guard let last, let next else { return false }
                return own[last].range.upperBound == item.at && own[next].range.lowerBound == item.at + 1 && authors.contains(own[last].key) && authors.contains(own[next].key)
            default: return false
            }
        }
        return (allowed, !years.isEmpty || !places.isEmpty)
    }

    /// What of `items` is neither in `base`, whose items stand in it in their order, nor allowed; nil when
    /// `base` does not stand in it.
    private static func unexplained(_ items: [Item], _ allowed: [Bool], over base: [Item]) -> [String]? {
        let none = Int.max / 2
        var cost = [[Int]](repeating: [Int](repeating: none, count: base.count + 1), count: items.count + 1)
        cost[items.count][base.count] = 0
        for i in items.indices.reversed() {
            for j in 0...base.count {
                var least = cost[i + 1][j] + (allowed[i] ? 0 : 1)
                if j < base.count, items[i].text == base[j].text { least = min(least, cost[i + 1][j + 1]) }
                cost[i][j] = least
            }
        }
        guard cost[0][0] <= items.count else { return nil }
        var found: [String] = []
        var j = 0
        for i in items.indices {
            if j < base.count, items[i].text == base[j].text, cost[i][j] == cost[i + 1][j + 1] { j += 1 } else if !allowed[i] { found.append(items[i].text) }
        }
        return found
    }

    /// What the new content says in its parentheses that neither the old content says there nor a quotation
    /// stands for. Each part that is not a part of the old content has to belong to one of the works whose
    /// quotations were found and to hold its year or a place that was checked, and may add the names of its
    /// authors, one year and the places that were checked for it, with a few joining words and their marks.
    /// Everything else is named, also a sign: any other part stays as it was.
    static func unchecked(old: String, new: String, citations: [(work: Work, locator: String?)], works: [Work]) -> [String] {
        var left = pieces(old).map(\.text)
        var changed: [Piece] = []
        for piece in pieces(new) {
            if let index = left.firstIndex(of: piece.text) { left.remove(at: index) } else { changed.append(piece) }
        }
        var problems: [String] = []
        for piece in changed {
            let chars = Array(piece.text), own = tokens(chars), parts = items(chars, own)
            let mine = citations.filter { names($0.work, piece, works: works) }
            guard !mine.isEmpty else {
                problems.append("(\(piece.text)) belongs to no work with a quotation that was found")
                continue
            }
            // Of the old parts it can be made from, the one that leaves least open, and of those the longest.
            var best: (open: [String], base: Int?, length: Int)?
            var cites = false
            for (work, _) in mine {
                let locators = citations.filter { $0.work == work }.compactMap { $0.locator }
                let may = citable(work, piece, parts, own, locators: locators, works: works)
                guard may.cites else { continue }
                cites = true
                let bases: [Int?] = [nil] + left.indices.map { Optional($0) }
                for base in bases {
                    let characters = Array(base.map { left[$0] } ?? "")
                    let from = items(characters, tokens(characters))
                    guard let rest = unexplained(parts, may.allowed, over: from) else { continue }
                    if let best, (best.open.count, -best.length) <= (rest.count, -from.count) { continue }
                    best = (rest, base, from.count)
                }
            }
            if let index = best?.base { left.remove(at: index) }
            if !cites {
                problems.append("(\(piece.text)) was changed, and holds no year and no place that was checked")
            } else if let best, !best.open.isEmpty {
                problems.append("no quotation stands for \(best.open.joined(separator: " ")) in (\(piece.text))")
            }
        }
        return problems
    }
}
