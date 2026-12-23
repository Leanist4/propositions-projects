import Foundation

/// How many sentences a paragraph's marks hold, by its punctuation: an estimate (issue 219).
enum SentenceCount {
    typealias Kind = BodyParagraph.Kind
    typealias Mark = BodyParagraph.Mark

    /// Abbreviations after which no sentence ends.
    private static let abbreviations: Set<String> = [
        "i.e", "e.g", "cf", "vs", "viz", "ie", "eg", "fig", "figs", "eq", "eqs", "eqn", "eqns", "thm", "thms", "lem", "prop",
        "props", "cor", "sec", "secs", "sect", "chap", "vol", "vols", "pp", "dr", "mr", "mrs", "ms", "prof", "st", "w.r.t",
        "s.t", "w.l.o.g", "resp", "approx", "alg", "algs", "ineq", "ineqs", "assump", "conj", "defn", "defns", "obs", "cors", "hyp", "suppl", "prob",
    ]
    /// Abbreviations after which a sentence ends when a capital letter follows. Some are words too:
    /// `The answer is no. Boats wait.` `The errors are i.i.d. We assume it.`
    private static let doubtful: Set<String> = [
        "al", "etc", "jr", "sr", "inc", "ltd", "a.m", "p.m", "ph.d", "no", "nos", "p", "ch", "ed", "eds", "def", "defs",
        "ex", "app", "ref", "refs", "rem", "tab", "ca",
        "i.i.d", "a.e", "a.s", "c.d.f", "p.d.f", "p.m.f", "r.v", "u.s", "u.k",
    ]
    /// Units that look like an abbreviation: `Sec. 3`, but `for 5 sec. Boats wait.`
    private static let units: Set<String> = ["ms", "sec", "secs"]
    /// Words before a single capital letter that name a thing by it: `Appendix A.` ends a sentence.
    private static let lettered: Set<String> = [
        "appendix", "section", "part", "case", "step", "type", "class", "group", "panel", "figure", "table", "phase",
        "condition", "model", "theorem", "lemma", "chapter", "equation", "property", "assumption", "level", "set", "vitamin",
    ]
    private static let closers: Set<Character> = [")", "]", "'", "\"", "\u{2019}", "\u{201D}", "\u{00BB}", "」", "』", "）", "｣"]
    private static let wideStops: Set<Character> = ["。", "！", "？", "．", "｡"]

    static func letter(_ kind: Kind) -> Character? {
        switch kind {
        case .letter(let ch), .foreign(let ch): return ch
        default: return nil
        }
    }

    private static func isBlank(_ kind: Kind) -> Bool { kind == .space || kind == .tie || kind == .pin }

    /// Whether a mark is a word or a formula of the running text.
    static func isText(_ mark: Mark) -> Bool {
        if case .math = mark.kind { return true }
        return letter(mark.kind).map { $0.isLetter || $0.isNumber } ?? false
    }

    static func isDisplay(_ mark: Mark) -> Bool {
        if case .display = mark.kind { return true }
        return false
    }

    /// Whether the text at and after `index` starts with a small letter, so that it goes on with the
    /// sentence before it.
    static func goesOn(_ marks: ArraySlice<Mark>, from index: Int) -> Bool {
        guard let next = marks[min(index, marks.endIndex)...].first(where: { !isBlank($0.kind) }) else { return false }
        return letter(next.kind)?.isLowercase ?? false
    }

    /// The last mark that says something: closing quotation marks and brackets, references and white
    /// space after it are passed over.
    static func lastWord(_ marks: ArraySlice<Mark>) -> Int? {
        marks.indices.last { index in
            let kind = marks[index].kind
            return !isBlank(kind) && kind != .reference && !(letter(kind).map(closers.contains) ?? false)
        }
    }

    /// Whether the marks end as a sentence ends.
    static func isStopped(_ marks: ArraySlice<Mark>) -> Bool {
        guard let last = lastWord(marks) else { return false }
        switch marks[last].kind {
        case .letter(let ch), .foreign(let ch): return ".?!".contains(ch) || wideStops.contains(ch)
        case .math(let ends), .display(let ends): return ends
        default: return false
        }
    }

    /// Whether a sentence ends at the mark `index`, with more of the paragraph after it.
    static func ends(at index: Int, in marks: ArraySlice<Mark>) -> Bool {
        switch marks[index].kind {
        case .math(ends: true), .display(ends: true): return !goesOn(marks, from: index + 1)
        case .letter(let ch), .foreign(let ch):
            if wideStops.contains(ch) { return ends(withWide: ch, at: index, in: marks) }
            guard ".?!".contains(ch) else { return false }
            return ends(with: ch, at: index, in: marks)
        default: return false
        }
    }

    /// Whether a sentence ends at a stop of Chinese or Japanese text, which no white space has to
    /// follow. It does not at a decimal point (`３．５`), after the number of a paragraph, or at the
    /// end of a quotation the sentence goes on after (`「碼頭很舊。」他說。`).
    private static func ends(withWide stop: Character, at index: Int, in marks: ArraySlice<Mark>) -> Bool {
        if stop == "．", index > marks.startIndex, letter(marks[index - 1].kind)?.isNumber ?? false {
            let isNumbered = !marks[..<index].contains { isText($0) && !(letter($0.kind)?.isNumber ?? false) }
            if isNumbered || (index + 1 < marks.endIndex && letter(marks[index + 1].kind)?.isNumber ?? false) { return false }
        }
        var next = index + 1
        while next < marks.endIndex, letter(marks[next].kind).map(closers.contains) ?? false { next += 1 }
        return next == index + 1 || next == marks.endIndex || !isText(marks[next])
    }

    private static func ends(with stop: Character, at index: Int, in marks: ArraySlice<Mark>) -> Bool {
        var next = index + 1
        while next < marks.endIndex {
            let kind = marks[next].kind
            if kind == .pin { return false }   // `etc.\@`
            guard kind == .reference || (letter(kind).map(closers.contains) ?? false) else { break }
            next += 1
        }
        guard next < marks.endIndex else { return true }
        switch marks[next].kind {
        case .space, .display, .list: break
        default: return false   // 3.1, `e.g.\ `, `et al.~`
        }
        guard let after = marks[next...].firstIndex(where: { $0.kind != .space }) else { return true }
        if marks[after].kind == .tie || goesOn(marks, from: after) { return false }
        guard stop == ".", index > marks.startIndex, marks[index - 1].kind != .pin else { return true }
        return !isAbbreviation(before: index, followedByCapital: letter(marks[after].kind)?.isUppercase ?? false, in: marks)
    }

    /// Whether the period at `index` belongs to the word before it.
    private static func isAbbreviation(before index: Int, followedByCapital: Bool, in marks: ArraySlice<Mark>) -> Bool {
        let (word, start) = word(before: index, in: marks)
        guard !word.isEmpty else { return false }
        let lower = word.lowercased()
        if units.contains(word), isAfterNumber(start, in: marks) { return false }
        if abbreviations.contains(lower) || word == "App" { return true }   // `App. A`, but `It is an app. Boats wait.`
        if doubtful.contains(lower) { return !followedByCapital }
        if word.allSatisfy(\.isNumber) { return !marks[..<start].contains(where: isText) }   // the "1." of a numbered paragraph
        // The initials of a name: J., C.-D.
        let parts = word.split(omittingEmptySubsequences: true) { $0 == "." || $0 == "-" }
        guard parts.allSatisfy({ $0.count == 1 && $0.first!.isUppercase }) else { return false }
        var before = start
        while before > marks.startIndex, isBlank(marks[before - 1].kind) { before -= 1 }
        return !lettered.contains(self.word(before: before, in: marks).text.lowercased())
    }

    /// Whether a number or a formula stands before `index`.
    private static func isAfterNumber(_ index: Int, in marks: ArraySlice<Mark>) -> Bool {
        guard let before = marks[..<index].last(where: { !isBlank($0.kind) }) else { return false }
        if case .math = before.kind { return true }
        return letter(before.kind)?.isNumber ?? false
    }

    /// The word whose last character is before `index`, with the periods and hyphens inside it.
    private static func word(before index: Int, in marks: ArraySlice<Mark>) -> (text: String, start: Int) {
        var start = index
        while start > marks.startIndex, let ch = letter(marks[start - 1].kind), ch.isLetter || ch.isNumber || ch == "." || ch == "-" { start -= 1 }
        while start < index, let ch = letter(marks[start].kind), ch == "." || ch == "-" { start += 1 }
        return (String(marks[start..<index].compactMap { letter($0.kind) }), start)
    }

    /// The number of sentences when one ends after each mark of `stops`. A stretch without a word is
    /// no sentence, but a display that ends with a period before the first word is one.
    static func sentences(_ marks: ArraySlice<Mark>, stops: [Int]) -> Int {
        var count = 0
        var start = marks.startIndex
        for end in stops.map({ $0 + 1 }) + [marks.endIndex] where end > start {
            let stretch = marks[start..<end]
            if stretch.contains(where: isText) || (count == 0 && end < marks.endIndex && stretch.contains(where: isDisplay)) { count += 1 }
            start = end
        }
        return count
    }
}
