import Foundation

/// Every place at which a manuscript cites a work, and the entries of its bibliography: what
/// `cite-check` works from (issue 220; specification `cite-check`).
struct CitationPlaces {
    /// One key at one citation command.
    struct Place: Equatable {
        let key: String
        let file: String
        let line: Int
        let command: String
        /// The optional arguments as they are written, `[see][Lemma~3]`; empty when there are none.
        let note: String

        var at: String { "\(file):L\(line)" }
    }

    /// The places in the reading order of the manuscript.
    let places: [Place]
    /// The entries, one for each key; the first when a key is written twice.
    let entries: [AuditCitations.Entry]
    /// Keys cited somewhere, by `\nocite` too.
    private let cited: Set<JSONKey>
    private let listed: Set<JSONKey>
    /// `\nocite{*}` lists every entry.
    private let everything: Bool
    /// What the manuscript names and this command does not read: its warnings.
    let notRead: [String]

    /// The entries no citation names.
    var uncited: [AuditCitations.Entry] { everything ? [] : entries.filter { !cited.contains(JSONKey($0.key)) } }

    /// The first place of each cited key that has no entry.
    var unlisted: [Place] {
        var seen = Set<JSONKey>()
        return places.filter { !listed.contains(JSONKey($0.key)) && seen.insert(JSONKey($0.key)).inserted }
    }

    func isListed(_ key: String) -> Bool { listed.contains(JSONKey(key)) }

    init(main: URL) throws {
        let manuscript = try Audit.read(root: main.deletingLastPathComponent(), rootShown: ".", main: main)
        let declared = AuditCitations.declared(manuscript)
        let bibliography = try AuditCitations.bibliography(manuscript, declared: declared)
        var found: [(place: Place, position: (position: [Int], offset: Int))] = []
        var cited = Set<JSONKey>(), everything = false
        for (index, source) in manuscript.sources.enumerated() {
            let chars = source.code.chars
            for command in LatexText.commands(chars) where AuditCitations.isCitation(command.name) {
                guard let syntax = AuditCitations.syntax(chars, start: command.start, name: command.name, end: command.end) else { continue }
                let keys = AuditCitations.keys(chars, syntax)
                cited.formUnion(keys.map { JSONKey($0) })
                if command.name == "nocite" {  // It lists a work and says nothing about it.
                    if keys.contains("*") { everything = true }
                    continue
                }
                let offset = source.code.offsets[command.start]
                // The delimiters of an optional argument stand right outside its range.
                let note = syntax.optionals.map { AuditCitations.collapsed(chars[($0.lowerBound - 1)...$0.upperBound]) }.joined()
                for key in keys {
                    found.append((Place(key: key, file: source.shown, line: source.line(of: offset), command: command.name, note: note),
                                  (manuscript.position(source: index, offset: offset), offset)))
                }
            }
        }
        // Equal places are the keys of one command: they keep the order in which they are written.
        places = found.enumerated().sorted { a, b in
            Audit.Manuscript.precedes(a.element.position, b.element.position)
                || (!Audit.Manuscript.precedes(b.element.position, a.element.position) && a.offset < b.offset)
        }.map(\.element.place)
        var listed = Set<JSONKey>()
        entries = bibliography.entries.filter { listed.insert(JSONKey($0.key)).inserted }
        self.listed = listed
        self.cited = cited
        self.everything = everything
        notRead = manuscript.notes + declared.notes
    }
}
