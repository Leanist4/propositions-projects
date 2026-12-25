import Foundation

/// The commands and environments whose text TeX does not carry out: the one list for every reader of
/// this package (issue 158). `LatexLine` reads the input tree with it, `LatexText` the source for the
/// audits, and `LocationScan` the delimiters for `propositions locations`.
///
/// How the argument is found is each reader's own: `LatexLine` reads one line at a time, and only
/// `LocationScan` takes a delimiter other than a brace after `\url` and `\path`, because the `\path` of
/// TikZ (`\path (0,0) -- (1,1); % note`) is no address.
enum LatexLiteral {
    /// Verbatim-like environments, each with or without a star, and whether they print their body.
    static let environments: [String: Bool] = [
        "verbatim": true, "Verbatim": true, "BVerbatim": true, "lstlisting": true, "minted": true,
        "comment": false, "filecontents": false,
    ]

    enum Argument: Equatable, Sendable {
        /// Quoted between two copies of a character, or, except after `\verb`, in braces. Before it may
        /// stand a star (`\verb`, `\Verb`), options (all but `\verb`) and the language (`\mintinline`).
        case quote
        /// An address in braces; `\href` takes options before it.
        case address
        /// This many tokens, each a command or a character: they are typeset, or given a meaning.
        case tokens(Int)
    }

    static let commands: [String: Argument] = [
        "verb": .quote, "Verb": .quote, "lstinline": .quote, "mintinline": .quote,
        "url": .address, "path": .address, "nolinkurl": .address, "href": .address,
        "string": .tokens(1), "let": .tokens(2),
    ]

    /// The tokens after `\string` or `\let`, whose name ends before `start`: the index of each, and the
    /// index after the last. Between the two of `\let` an `=` may stand. White space with one line end is
    /// passed over; an empty line, a comment or the end of the text ends the search.
    static func tokens(_ count: Int, in text: [Character], from start: Int) -> (starts: [Int], end: Int) {
        func skipSpace(_ from: Int) -> Int? {
            var at = from, lineEnds = 0
            while at < text.count, text[at] == " " || text[at] == "\t" || text[at] == "\n" {
                if text[at] == "\n" { lineEnds += 1 }
                at += 1
            }
            return at < text.count && lineEnds < 2 && text[at] != "%" ? at : nil
        }
        var starts: [Int] = [], end = start
        while starts.count < count, var at = skipSpace(end) {
            if starts.count == 1, text[at] == "=" {
                guard let meaning = skipSpace(at + 1) else { break }
                at = meaning
            }
            var stop = at + 1
            if text[at] == "\\" {
                guard stop < text.count, text[stop] != "\n" else { break }
                stop += 1
                if text[at + 1].isLetter { while stop < text.count, text[stop].isLetter { stop += 1 } }
            }
            starts.append(at)
            end = stop
        }
        return (starts, end)
    }
}
