import Foundation

/// R1.5 of the ledger validator: every top-level section is covered by a proposition.
extension LedgerValidator {
    /// A `\section` command: its file, its line, and whether R1.5 reads it. Several on one line are numbered.
    private struct Head {
        let file: Int
        let line: Int
        let number: Int
        let isRead: Bool
    }

    /// One line in the order of the compiled paper, or, with no file, a place where one section ends without
    /// another one beginning.
    private struct Position {
        let file: Int?
        let line: Int
        let isHead: Bool
    }

    /// Whether the text begins with a `\section` command and the brace of its title.
    private static func opensSection(_ text: MatchText.Bytes) -> Bool {
        guard var at = MatchText.holds(text, "\\section", at: 0) else { return false }
        if at < text.count, text[at] == UInt8(ascii: "*") { at += 1 }
        if at < text.count, text[at] == UInt8(ascii: "["), let end = text[at...].firstIndex(of: UInt8(ascii: "]")) { at = end + 1 }
        return at < text.count && text[at] == UInt8(ascii: "{")
    }

    /// The `\section` commands of the line: for each, whether the line begins with it.
    private static func sectionCommands(_ line: String) -> [Bool] {
        var found: [Bool] = []
        var rest = line[...]
        while let range = LatexLine.command("\\section", in: rest) {
            let next = rest[range.upperBound...].first
            if next == nil || next == "*" || next == "[" || next == "{" || next!.isWhitespace {
                found.append(range.lowerBound == line.startIndex)
            }
            rest = rest[range.upperBound...]
        }
        return found
    }

    /// The text of a line outside comments, quoted text and verbatim-like environments.
    private static func visible(_ line: String, _ environment: inout String?) -> String {
        // Only the commands of a line are read, and a line without a backslash has none.
        guard environment != nil || line.utf8.contains(UInt8(ascii: "\\")) else { return "" }
        return LatexLine.visible(LatexLine.maskingLiteralText(line), environment: &environment)
            .filter { !$0.isEmpty }.joined(separator: " ")
    }

    /// A path as `posixpath.normpath` writes it.
    private static func normal(_ path: String) -> String { PythonText.isAbsolute(path) ? path : ReadingOrder.normalise(path) }

    mutating func checkSectionCoverage() throws {
        var rule = CheckReport.Rule("R1.5", unit: .section)
        let filesByKey = Dictionary(uniqueKeysWithValues: input.files.indices.dropFirst().map { (JSONKey(input.files[$0].key!), $0) })

        // The lines that the propositions' locations name, by file.
        var spans = [[(start: Int, end: Int)]](repeating: [], count: input.files.count)
        var unused: [LedgerRow] = []
        for row in rows {
            guard let location = try row.text("location").flatMap(Location.parse) else { unused.append(row); continue }
            // `main.tex` is the main file, unless an included file has that name; the main file's own name is too.
            var file: Int? = 0
            if let name = location.file {
                let path = JSONKey(LedgerValidator.normal(name))
                file = filesByKey[path] ?? (path == JSONKey(mainName) || name == "main.tex" ? 0 : nil)
            }
            guard let file, case let count = input.files[file].lines.count, location.start <= count else {
                unused.append(row)
                continue
            }
            spans[file].append((location.start, min(location.end, count)))
        }
        let covered = input.files.indices.map { file -> [Bool] in
            var change = [Int](repeating: 0, count: input.files[file].lines.count + 2)
            for span in spans[file] { change[span.start] += 1; change[span.end + 1] -= 1 }
            var open = 0
            return change.map { open += $0; return open > 0 }
        }

        // The lines in the order of the compiled paper: an included file stands where it is included.
        var order: [Position] = []
        var heads: [Head] = []
        var walked = Set<Int>()
        func walk(_ file: Int) {
            walked.insert(file)
            var environment: String?
            for (index, raw) in input.files[file].lines.enumerated() {
                let text = LedgerValidator.visible(String(decoding: raw, as: UTF8.self), &environment)
                let opens = LedgerValidator.opensSection(MatchText.Bytes(text.utf8))
                order.append(Position(file: file, line: index + 1, isHead: opens))
                guard text.utf8.contains(UInt8(ascii: "\\")) else { continue }
                for (number, begins) in LedgerValidator.sectionCommands(text).enumerated() {
                    heads.append(Head(file: file, line: index + 1, number: number + 1, isRead: begins && opens))
                }
                for target in LatexLine.inputTargets(text) where !target.isEmpty {
                    let path = LedgerValidator.normal(target.hasSuffix(".tex") ? target : target + ".tex")
                    if let child = filesByKey[JSONKey(path)], !walked.contains(child) { walk(child) }
                }
            }
        }
        walk(0)
        // A file that was not met on the way (included under another name) is read by itself.
        for file in input.files.indices.dropFirst().sorted(by: { input.files[$0].key!.utf8.lexicographicallyPrecedes(input.files[$1].key!.utf8) })
        where !walked.contains(file) {
            order.append(Position(file: nil, line: 0, isHead: true))
            walk(file)
        }

        func place(_ file: Int, _ line: Int) -> String { (input.files[file].key.map { $0 + ":" } ?? "") + "L\(line)" }
        var found: [Finding] = []
        let starts = order.indices.filter { order[$0].isHead }
        for (number, start) in starts.enumerated() {
            guard let file = order[start].file else { continue }
            let whereItIs = place(file, order[start].line)
            let unit = "section:\(whereItIs)"
            rule.examined.append(unit)
            let stop = number + 1 < starts.count ? starts[number + 1] : order.count
            if order[start..<stop].contains(where: { covered[$0.file!][$0.line] }) { continue }
            let title = PythonText.stripped(String(decoding: input.files[file].lines[order[start].line - 1], as: UTF8.self)).unicodeScalars.prefix(80)
            let finding = Finding(unit, "no prop covers section at \(whereItIs): \(String(String.UnicodeScalarView(title)))")
            found.append(finding)
            warn(&rule, unit, finding)
        }
        for head in heads where !head.isRead {
            let unit = "section:\(place(head.file, head.line))" + (head.number > 1 ? " (command \(head.number))" : "")
            rule.skipped.append(.init(unit, "R1.5 reads a \\section command only where it begins its line and its title opens on that line"))
        }
        rule.scope = [filesScope, "a section is covered when the location of one proposition, retired or not, names one of its lines"]
        if rule.examined.isEmpty { rule.scope.append("no \\section command that R1.5 reads") }
        if !unused.isEmpty {
            rule.scope.append("\(unused.count) proposition(s) cover nothing, because their location is missing, cannot be read, or names no line of the manuscript: \(named(unused))")
        }
        lines.append(found.isEmpty ? "[PASS] R1.5 surjective coverage — every top-level section has ≥1 prop"
            : "[WARN] R1.5 surjective coverage — \(found.count) section(s) without prop coverage")
        rules.append(rule)
    }
}
