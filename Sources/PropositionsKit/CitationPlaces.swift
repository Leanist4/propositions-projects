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
    /// What the manuscript holds and this command does not read, or cannot tell that it has read all
    /// of: a file, a citation or an entry. A check is not clear while there is any.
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
            for piece in [source.code] + source.options {
                for command in AuditCitations.commands(citingIn: piece.chars) {
                    guard let syntax = command.syntax else { continue }
                    let keys = AuditCitations.keys(piece.chars, syntax)
                    cited.formUnion(keys.map { JSONKey($0) })
                    if command.name == "nocite" {  // It lists a work and says nothing about it.
                        if keys.contains("*") { everything = true }
                        continue
                    }
                    let offset = piece.offsets[command.start]
                    // The delimiters of an optional argument stand right outside its range.
                    let note = syntax.optionals.map { AuditCitations.written(source, piece, ($0.lowerBound - 1)..<($0.upperBound + 1)) }.joined()
                    for key in keys {
                        found.append((Place(key: key, file: source.shown, line: source.line(of: offset), command: command.name, note: note),
                                      (manuscript.position(source: index, offset: offset), offset)))
                    }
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
        var unread = Self.unreadFiles(manuscript) + declared.notes.map(Self.bare) + manuscript.sources.flatMap(Self.unreadCommands)
        // LaTeX prints each `\bibitem`, and the entries the manuscript writes itself come first.
        var first: [JSONKey: AuditCitations.Entry] = [:]
        for entry in bibliography.entries {
            guard let earlier = first[JSONKey(entry.key)] else { first[JSONKey(entry.key)] = entry; continue }
            if earlier.isItem {
                unread.append("a second entry \(CiteOrder.visible("\(entry.key) at \(entry.file):\(entry.line); the first is at \(earlier.file):\(earlier.line)"))")
            }
        }
        if unread.isEmpty, entries.isEmpty, places.isEmpty { unread = ["the manuscript, in which no entry and no citation was found"] }
        notRead = unread
    }

    // MARK: - What is not read

    /// The files the manuscript names and the input tree does not hold.
    private static func unreadFiles(_ manuscript: Audit.Manuscript) -> [String] {
        var notes: [String] = [], places = Set<String>()
        let named = Placeholders.unread(manuscript, manuscript.sources.map { Placeholders.Reading($0.lines) })
        for (index, name) in manuscript.order.files.enumerated() {
            let source = manuscript.sources[index]
            for item in named[index] {
                let command = AuditCitations.collapsed(item.command.filter { $0 != LatexText.opaque })
                notes.append(CiteOrder.visible("\(command) at \(source.shown):\(item.line)"))
                places.insert("\(name):\(item.line)")
            }
        }
        // The input tree reads line by line, and may have skipped a command that this reading takes for text.
        return zip(manuscript.order.skippedImports, manuscript.notes).filter { !places.contains($0.0) }.map { bare($0.1) } + notes
    }

    /// A warning of the audit without the mark it begins with.
    private static func bare(_ warning: String) -> String { warning.hasPrefix("[warn] ") ? String(warning.dropFirst(7)) : warning }

    /// The commands that cite or that give an entry, and that the reading of the file cannot follow.
    private static func unreadCommands(_ source: Audit.Source) -> [String] {
        var notes: [String] = [], seen = Set<Int>()
        for piece in [source.code] + source.options {
            let chars = piece.chars, macros = definitions(chars), commands = LatexText.commands(chars)
            seen.formUnion(commands.map { piece.offsets[$0.start] })
            func report(_ name: String, _ start: Int, _ what: String) {
                notes.append(CiteOrder.visible("\\\(name) at \(source.shown):\(source.line(of: piece.offsets[start]))\(what)"))
            }
            for command in AuditCitations.commands(citingIn: chars) {
                let macro = macros.filter { $0.body.contains(command.start) }.max { $0.body.lowerBound < $1.body.lowerBound }
                let alias = command.syntax == nil ? LatexReading.alias(chars, of: command.start) : nil
                let keys = command.syntax.map { AuditCitations.writtenKeys(chars, $0) } ?? []
                if let name = alias ?? macro?.name {
                    // Its uses are read when it cites by its own name and its keys are what stands in the first `{…}` of a use.
                    let follows = command.syntax == nil || macro?.keys.map { keys == ["#\($0)"] } == true
                    if !AuditCitations.isCitation(name) || !follows {
                        report(command.name, command.start, ", in the definition of \\\(name), whose uses are not listed")
                    }
                } else if keys.isEmpty || keys.contains(where: { $0.contains("#") }) {
                    report(command.name, command.start, ", which has no key that can be read")
                }
            }
            for command in commands where !LatexReading.isDefined(chars, at: command.start) && LatexReading.alias(chars, of: command.start) == nil {
                if command.name == "bibitem", AuditCitations.itemKey(AuditCitations.itemArgument(chars, from: command.end)) == nil {
                    report(command.name, command.start, ", which has no key that can be read")
                } else if declaring.contains(command.name), !namesFile(chars, from: command.end) {
                    report(command.name, command.start, ", which names no file that can be read")
                } else if isOtherBibliography(command.name), namesFile(chars, from: command.end) {
                    report(command.name, command.start, "")
                }
            }
        }
        // The other reading of a file leaves out only what is surely a comment or printed as it is written.
        let reading = Placeholders.Reading(source.lines)
        for command in LatexText.commands(reading.masked) where !seen.contains(command.start) {
            guard AuditCitations.citing(reading.masked, command) != nil || command.name == "bibitem" || declaring.contains(command.name),
                  !LatexReading.isDefined(reading.masked, at: command.start) else { continue }
            notes.append(CiteOrder.visible("\\\(command.name) at \(source.shown):\(reading.line(of: command.start))")
                + ", which may stand in a comment or in text that is printed as it is written")
        }
        return notes
    }

    private static let declaring: Set<String> = ["bibliography", "addbibresource", "bibresource", "addglobalbib", "addsectionbib"]

    /// `\nobibliography` of bibentry, `\defaultbibliography` of bibunits, and `\bibliography<name>` of multibib.
    private static func isOtherBibliography(_ name: String) -> Bool {
        name == "nobibliography" || name == "defaultbibliography"
            || (name.hasPrefix("bibliography") && name != "bibliography" && !name.hasPrefix("bibliographystyle"))
    }

    private static func namesFile(_ chars: [Character], from end: Int) -> Bool {
        var at = LatexText.skipSpace(chars, from: end)
        if at < chars.count, chars[at] == "[", let options = LatexText.group(chars, at: at) { at = LatexText.skipSpace(chars, from: options.end) }
        guard at < chars.count, chars[at] == "{", let group = LatexText.group(chars, at: at) else { return false }
        return chars[group.range].contains { !$0.isWhitespace }
    }

    /// A macro that the manuscript defines.
    private struct Definition {
        let name: String
        let body: Range<Int>
        /// The number of the parameter that stands in the first `{…}` of a use, where the keys of a
        /// citation command are; `nil` when the definition does not show it.
        let keys: Int?
    }

    private static func definitions(_ chars: [Character]) -> [Definition] {
        func group(_ open: Character, _ at: inout Int) -> Range<Int>? {
            let start = LatexText.skipSpace(chars, from: at)
            guard start < chars.count, chars[start] == open, let group = LatexText.group(chars, at: start) else { return nil }
            at = group.end
            return group.range
        }
        return LatexText.commands(chars).compactMap { command in
            guard command.name != "let", LatexReading.definers.contains(command.name) else { return nil }
            var at = LatexText.skipSpace(chars, from: command.end)
            while at < chars.count, chars[at] == "*" || chars[at] == "{" || chars[at].isWhitespace { at += 1 }
            guard at < chars.count, chars[at] == "\\" else { return nil }
            let start = at + 1
            at = start
            while at < chars.count, chars[at].isLetter { at += 1 }
            let name = String(chars[start..<at])
            at = LatexText.skipSpace(chars, from: at)
            if at < chars.count, chars[at] == "}" { at += 1 }
            var keys: Int?
            if command.name.hasSuffix("def") {
                guard let open = chars[at...].firstIndex(of: "{") else { return nil }
                if String(chars[at..<open]).trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("#1") { keys = 1 }
                at = open
            } else if command.name.hasSuffix("DocumentCommand") {
                guard let arguments = group("{", &at) else { return nil }
                // The first `m` among arguments of the common types.
                let types = String(chars[arguments]).replacing(#/\{[^{}]*\}/#, with: "").filter { !$0.isWhitespace && $0 != "+" && $0 != "!" }
                if types.allSatisfy({ "smoO".contains($0) }) { keys = types.firstIndex(of: "m").map { types.distance(from: types.startIndex, to: $0) + 1 } }
            } else {
                _ = group("[", &at)
                keys = group("[", &at) == nil ? 1 : 2
            }
            guard let body = group("{", &at) else { return nil }
            return Definition(name: name, body: body, keys: keys)
        }
    }
}
