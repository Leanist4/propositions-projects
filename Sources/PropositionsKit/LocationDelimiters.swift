import Foundation

/// What stands beside the text of a proposition: a command that the normalization drops, or something
/// printed (issues 110, 156, 248). The locator compares normalized text, in which a lone `\]`, `$$` or
/// `\begin{equation}` is nothing, so its span ends at the printed text; the delimiters around it are
/// compared here. The port of `cover_delimiters` in refresh-prop-locations.py.
struct LocationDelimiter {
    typealias Scalars = [Unicode.Scalar]

    enum Kind: Equatable {
        /// All displays are alike, and so are all other environments, as they are to the normalization.
        case display, environment
        case written(Scalars)
    }

    let kind: Kind
    let opens: Bool
    /// Where it starts in the text of the scan.
    let start: Int
    /// Whether an empty line stands between it and the text.
    var isApart = false

    /// Whether it delimits nothing and prints nothing, as `\item` or `\qquad`.
    var isSoft: Bool {
        guard case .written(let text) = kind else { return false }
        return Silent.match(text, 0)?.end == text.count
    }

    func isSame(_ other: LocationDelimiter) -> Bool { kind == other.kind && opens == other.opens }

    /// What the normalization drops (`_lib/normalize.py`), and braces.
    private struct Silent {
        enum What { case nothing, soft, dollars, bracket(opens: Bool), environment(isDisplay: Bool, opens: Bool) }
        let end: Int
        let what: What

        static let displays = Set(["equation", "align", "gather"].map { Array($0.unicodeScalars) })
        static let others = Set(["itemize", "enumerate", "center", "tabular", "lemma", "theorem", "proof", "abstract",
                                 "document", "cases"].map { Array($0.unicodeScalars) })

        static func match(_ s: Scalars, _ i: Int) -> Silent? {
            func holds(_ scalar: Unicode.Scalar, _ at: Int) -> Bool { at < s.count && s[at] == scalar }
            if PythonText.isSpace(s[i]) { return Silent(end: MappedText.afterSpace(s, i), what: .nothing) }
            switch s[i] {
            case "{", "}": return Silent(end: i + 1, what: .nothing)
            case "." where holds("}", i + 1): return Silent(end: i + 1, what: .nothing)
            case "$" where holds("$", i + 1): return Silent(end: i + 2, what: .dollars)
            case "$", "&": return Silent(end: i + 1, what: .soft)
            case "\\": break
            default: return nil
            }
            guard i + 1 < s.count else { return nil }
            switch s[i + 1] {
            case "\\", ",", ";", ":", "!": return Silent(end: i + 2, what: .soft)
            case "[", "]": return Silent(end: i + 2, what: .bracket(opens: s[i + 1] == "["))
            default: break
            }
            let end = LocationScan.endOfLetters(s, i + 1)
            let name = s[(i + 1)..<end].asText
            switch name {
            case "item", "noindent", "quad", "qquad":
                return end < s.count && MappedText.isWord(s[end]) ? nil : Silent(end: end, what: .soft)
            case "text", "textbf", "textit", "emph", "paragraph", "subsection", "section":
                let after = name == "section" && holds("*", end) ? end + 1 : end
                return holds("{", after) ? Silent(end: after, what: .nothing) : nil
            case "begin", "end":
                var at = end
                while holds(" ", at) || holds("\t", at) { at += 1 }
                guard let environment = LocationScan.environment(s, at) else { return nil }
                let bare = environment.name.last == "*" ? Array(environment.name.dropLast()) : environment.name
                guard displays.contains(bare) || others.contains(bare) else { return nil }
                at = environment.end
                if holds("[", at), let close = LocationScan.next("]", in: s, from: at) { at = close + 1 }
                return Silent(end: at, what: .environment(isDisplay: displays.contains(bare), opens: name == "begin"))
            default: return nil
            }
        }
    }

    private static let label = Array("\\label".unicodeScalars)

    /// What stands in `scan.text[range]`, in order: white space, comments, labels and braces left out. In a
    /// manuscript the scan says whether a `$$` opens a display; for the text of a proposition, which may
    /// hold one side only, `opens` does.
    private static func beside(_ scan: LocationScan, _ range: Range<Int>, opens: Bool?) -> [LocationDelimiter] {
        let s = scan.text
        var found: [LocationDelimiter] = []
        var at = range.lowerBound
        while at < range.upperBound {
            if let end = scan.comments[at] { at = end; continue }
            let isLive = s[at] == "\\" ? scan.startsControl[at] : scan.live[at] || PythonText.isSpace(s[at])
            if isLive, let end = MappedText.holds(s, label, at: at), case let brace = MappedText.afterSpace(s, end),
               brace < s.count, s[brace] == "{" {
                at = LocationScan.skipGroup(s, brace)
                continue
            }
            func add(_ kind: Kind, _ opens: Bool) { found.append(LocationDelimiter(kind: kind, opens: opens, start: at)) }
            guard isLive, let silent = Silent.match(s, at) else {
                let end = endOfPrinted(s, at)
                add(.written(Array(s[at..<end])), true)
                at = end
                continue
            }
            switch silent.what {
            case .nothing: break
            case .soft: add(.written(Array(s[at..<silent.end])), true)
            case .bracket(let opens): add(.display, opens)
            case .environment(let isDisplay, let opens): add(isDisplay ? .display : .environment, opens)
            case .dollars: if let role = opens ?? scan.displays[at] { add(.display, role) }
            }
            at = silent.end
        }
        return found
    }

    /// The end of what is printed at an index: a control sequence, a run of other characters, or one.
    private static func endOfPrinted(_ s: Scalars, _ i: Int) -> Int {
        if s[i] == "\\" {
            let end = LocationScan.endOfLetters(s, i + 1)
            return end > i + 1 ? end : min(i + 2, s.count)
        }
        var end = i
        while end < s.count, !PythonText.isSpace(s[end]), !"\\{}$&%".unicodeScalars.contains(s[end]) { end += 1 }
        return max(end, i + 1)
    }

    /// What stands in a range that lies right before the text of a proposition or right after it, from the
    /// text outwards. `isOwn` says that the text scanned is the proposition's.
    static func outwards(_ scan: LocationScan, _ range: Range<Int>, before: Bool, isOwn: Bool = false) -> [LocationDelimiter] {
        var found = beside(scan, range, opens: isOwn ? before : nil)
        // The empty line nearest the text.
        var gap: Int?
        var at = range.lowerBound
        while at < range.upperBound {
            var next = at + 1
            if scan.text[at] == "\n" {
                while next < range.upperBound, scan.text[next] == " " || scan.text[next] == "\t" { next += 1 }
                if next < range.upperBound, scan.text[next] == "\n" {
                    gap = at
                    if !before { break }
                    next += 1
                }
            }
            at = next
        }
        if let gap { for i in found.indices { found[i].isApart = before ? found[i].start < gap : found[i].start > gap } }
        return before ? found.reversed() : found
    }

    /// Those of `found` in the manuscript that are the delimiters `own` of the proposition, both from the
    /// text outwards; nil when one of them is not there.
    ///
    /// A display between the text and an environment, opened before the text or closed after it, may be on
    /// one side only. No empty line can stand in a display, so none is crossed to reach one unless the
    /// proposition has it too.
    static func match(_ own: [LocationDelimiter], _ found: [LocationDelimiter], before: Bool) -> [LocationDelimiter]? {
        func isInnerDisplay(_ item: LocationDelimiter) -> Bool { item.kind == .display && item.opens == before }
        func isSame(_ want: LocationDelimiter, _ item: LocationDelimiter) -> Bool {
            let isMath = item.kind == .display || item.kind == .written(["$"])
            return want.isSame(item) && (want.isApart || !item.isApart || !isMath)
        }
        var matched: [LocationDelimiter] = [], i = 0
        for (n, want) in own.enumerated() {
            let delimits = want.kind == .display || want.kind == .environment
            while delimits, i < found.count, found[i].isSoft || (want.kind == .environment && isInnerDisplay(found[i])) { i += 1 }
            if i < found.count, isSame(want, found[i]) {
                matched.append(found[i])
                i += 1
            } else if delimits, !(isInnerDisplay(want) && i < found.count && found[i].kind == .environment
                                  && own[(n + 1)...].contains { $0.kind == .environment }) {
                return nil
            }
        }
        return matched
    }
}
