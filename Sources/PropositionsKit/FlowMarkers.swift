import Foundation

/// The markers of a manuscript written from a flow (issue 191; specification `flow-markers`), as the
/// section "The manuscript written from a flow" of `plugins/flow/docs/FLOW.md` defines them.
///
/// This reads what a reader is not needed for: the form of the markers, the ids they name, their
/// order, and the lines that lie in the text of no marker. Whether a text says what its position
/// says is judged by an agent.
enum FlowMarkers {
    /// What a line of a manuscript is.
    enum Line: Equatable {
        /// A marker that names positions, `% flow: <id>, <id>`.
        case marker([String])
        /// `% flow: end`.
        case end
        /// A comment that begins with the word `flow` as a marker does and is of neither form.
        case malformed
        /// A line that begins with a sectioning command: it ends the text before it and is itself text.
        case section
        case text
        /// A blank line, a comment line, a line of an environment that prints nothing, or a line that
        /// TeX passes over.
        case nothing
    }

    /// The commands whose line ends the text of a marker.
    static let sectioning = ["part", "chapter", "section", "subsection", "subsubsection", "paragraph", "appendix"]
    /// The environments of `LatexLine` whose lines TeX does not print.
    private static let unprinted: Set<String> = ["comment", "comment*", "filecontents", "filecontents*"]

    /// The kind of a line that TeX reads as source.
    static func kind(_ line: String) -> Line {
        let content = line.trimmingCharacters(in: .whitespaces)
        if content.isEmpty { return .nothing }
        if content.hasPrefix("%") { return comment(content) }
        if content.hasPrefix("\\") {
            let name = content.dropFirst().prefix { $0.isASCII && $0.isLetter }
            if sectioning.contains(String(name)) { return .section }
        }
        return .text
    }

    private static func comment(_ content: String) -> Line {
        let mark = "% flow: "
        guard content.hasPrefix(mark) else { return isMeantAsMarker(content) ? .malformed : .nothing }
        let rest = String(content.dropFirst(mark.count))
        if rest == "end" { return .end }
        let ids = rest.components(separatedBy: ", ")
        return ids.allSatisfy(FlowID.isPosition) ? .marker(ids) : .malformed
    }

    /// Whether a comment that is no marker is a marker problem and not a comment of another kind:
    /// after its `%` signs and any white space it begins with the word `flow`, in any letter case,
    /// and then has a colon, the full-width one included, with or without white space before it, or,
    /// after white space, a position id.
    private static func isMeantAsMarker(_ content: String) -> Bool {
        let after = content.drop { $0 == "%" || $0.isWhitespace }
        guard after.prefix(4).lowercased() == "flow" else { return false }
        let tail = after.dropFirst(4)
        let rest = tail.drop(while: \.isWhitespace)
        if let next = rest.first, next == ":" || next == "：" { return true }
        guard tail.first?.isWhitespace == true else { return false }
        var word = rest.prefix { !$0.isWhitespace && $0 != "," }
        while word.last == "." { word.removeLast() }
        return FlowID.isPosition(String(word))
    }

    /// The kinds of the lines of one file, and the verbatim-like environment that has no end in it, with
    /// the line on which it begins. A line that stands inside such an environment is not source: a `%`
    /// there is printed, and no marker or heading stands there. The lines whose numbers are in `passed`
    /// are those that TeX passes over.
    static func kinds(_ lines: [String], passed: IndexSet = []) -> (kinds: [Line], unclosed: (name: String, line: Int)?) {
        var environment: String?
        var begun = 0
        let kinds = lines.enumerated().map { index, line -> Line in
            let inside = environment
            _ = LatexLine.scan(LatexLine.maskingLiteralText(line), environment: &environment)
            if environment != inside { begun = index + 1 }
            if passed.contains(index + 1) { return .nothing }
            guard let inside else {
                // The line that opens an environment whose lines are not printed is no text either.
                if let environment, unprinted.contains(environment),
                   line.trimmingCharacters(in: .whitespaces).hasPrefix("\\begin{\(environment)}") { return .nothing }
                return kind(line)
            }
            if line.allSatisfy(\.isWhitespace) || unprinted.contains(inside) { return .nothing }
            return .text
        }
        return (kinds, environment.map { (name: $0, line: begun) })
    }

    /// The numbers of the lines of a file that TeX passes over: those that stand whole between
    /// `\iffalse` (or `\if0`) and its `\fi` or `\else`, and those after the line of `\endinput` or of
    /// `\end{document}`. A command inside a definition is not carried out there, and an `\iffalse`
    /// that nothing closes hides nothing, so that no marker is lost in silence.
    static func passedOver(_ source: Audit.Source) -> IndexSet {
        let code = source.code.chars, offsets = source.code.offsets
        var passed = IndexSet()
        var from = 0
        for command in LatexText.commands(code) where command.start >= from {
            let end = command.end
            var close = end
            switch command.name {
            case "def", "gdef", "edef", "xdef":
                from = LatexReading.endOfDefinition(code, from: end)
                continue
            case "newcommand", "renewcommand", "providecommand", "newenvironment", "renewenvironment", "let":
                from = LatexReading.endOfArguments(code, from: end, count: CommandTable.withoutText[command.name] ?? 2)
                continue
            case "endinput":
                break
            case "end":
                guard let (name, _) = LatexText.environmentName(code, from: end), name == "document" else { continue }
            case "iffalse":
                close = LatexReading.endOfConditional(code, from: end)
            case "if" where LatexReading.isNeverTrue(code, at: end):
                close = LatexReading.endOfConditional(code, from: end)
            default:
                continue
            }
            let line = source.line(of: offsets[command.start])
            if command.name == "endinput" || command.name == "end" {
                if line < source.lines.count { passed.insert(integersIn: (line + 1)...source.lines.count) }
                break
            }
            guard close > end else { continue }
            from = close
            let start = offsets[command.start], stop = offsets[close - 1] + 1
            for number in line...source.line(of: stop - 1) {
                let first = source.lineStarts[number - 1]
                let last = number < source.lineStarts.count ? source.lineStarts[number] - 1 : source.text.count
                if (first..<last).allSatisfy({ (start..<stop).contains($0) || source.text[$0].isWhitespace }) { passed.insert(number) }
            }
        }
        return passed
    }

    /// `passedOver` of each file of a manuscript. A file whose `\input` or `\include` stands on a line
    /// that TeX passes over is passed over whole.
    static func passedOver(_ manuscript: Audit.Manuscript) -> [IndexSet] {
        var found: [IndexSet] = []
        var files: [[Int]: Int] = [:]   // the prefix of the positions in a file, and its index
        for (index, source) in manuscript.sources.enumerated() {
            let prefix = Array(manuscript.order.position(ofFileAt: index, line: 1).dropLast())
            files[prefix] = index
            // The prefix is that of the including file, then the line and the number of the command there.
            let isPassed = prefix.count >= 2 && files[Array(prefix.dropLast(2))].map { found[$0].contains(prefix[prefix.count - 2]) } == true
            found.append(isPassed ? IndexSet(integersIn: 0...source.lines.count) : passedOver(source))
        }
        return found
    }

    /// A marker that names positions, where it stands.
    struct Marker {
        let ids: [String]
        let file: Int
        let line: Int
    }

    /// A run of lines of text that lies in the text of no marker: only blank and comment lines stand
    /// between two of its lines.
    struct Outside: Equatable {
        let first: Int
        let last: Int
        let words: String
    }

    /// What one file holds.
    struct FileReading {
        var markers: [(ids: [String], line: Int)] = []
        var malformed: [Int] = []
        var outside: [Outside] = []
        /// The verbatim-like environment that has no end in the file, and the line on which it begins.
        var unclosed: (name: String, line: Int)?

        init(_ given: [String], passed: IndexSet = []) {
            var lines = given
            // A byte-order mark is no part of the first line.
            if let first = lines.first, first.unicodeScalars.first == "\u{FEFF}" {
                lines[0] = String(String.UnicodeScalarView(first.unicodeScalars.dropFirst()))
            }
            // Whether the line lies in the text of a marker that names positions.
            var carried = false
            var run: (first: Int, last: Int)?
            func words(_ line: Int) -> String {
                let all = lines[line - 1].split(whereSeparator: \.isWhitespace)
                let text = all.prefix(6).joined(separator: " ")
                return text.count > 60 ? String(text.prefix(60)) : text
            }
            func close() {
                if let open = run { outside.append(Outside(first: open.first, last: open.last, words: words(open.first))) }
                run = nil
            }
            let read = FlowMarkers.kinds(lines, passed: passed)
            if let last = read.unclosed, !passed.contains(last.line) { unclosed = last }
            for (index, kind) in read.kinds.enumerated() {
                let number = index + 1
                switch kind {
                case let .marker(ids):
                    close()
                    markers.append((ids, number))
                    carried = true
                case .end:
                    close()
                    carried = false
                case .malformed:
                    // It may have been meant as the next marker, so the text after it belongs to none.
                    close()
                    malformed.append(number)
                    carried = false
                case .nothing: break
                case .section, .text:
                    if kind == .section { carried = false }
                    if !carried { run = (run?.first ?? number, number) }
                }
            }
            close()
        }
    }

    // MARK: order

    /// The groups to set aside so that the others stand in order, and whether another choice sets
    /// aside as few.
    ///
    /// A group is a marker: the ranks, in the order of `FLOW.md`, of the positions it names. It is
    /// kept or set aside as a whole, and the number of positions set aside is the smallest there is.
    /// Of choices that set aside as many, the one is taken whose kept positions, compared from the
    /// first on, come earlier in `FLOW.md`.
    static func outOfOrder(_ groups: [[Int]]) -> (aside: [Int], ambiguous: Bool) {
        /// For each group, the best chain that begins with it: the positions it keeps, the group that
        /// follows, and the number of best chains, counted up to two.
        var weight = [Int](repeating: 0, count: groups.count)
        var next = [Int?](repeating: nil, count: groups.count)
        var choices = [Int](repeating: 0, count: groups.count)

        /// Whether the chain that begins at `a` keeps positions that come earlier than that at `b`.
        func earlier(_ a: Int, _ b: Int) -> Bool {
            var one: Int? = a, two: Int? = b
            var left: ArraySlice<Int> = [], right: ArraySlice<Int> = []
            while true {
                if one == two, left.isEmpty, right.isEmpty { return false }
                if left.isEmpty, let group = one { left = groups[group][...]; one = next[group] }
                if right.isEmpty, let group = two { right = groups[group][...]; two = next[group] }
                guard let x = left.popFirst(), let y = right.popFirst() else { return false }
                if x != y { return x < y }
            }
        }
        /// The best of the groups `candidates`, with the number of best chains among them.
        func best(_ candidates: some Sequence<Int>) -> (group: Int, choices: Int)? {
            var found: (group: Int, choices: Int)?
            for candidate in candidates where weight[candidate] > 0 {
                guard let current = found, weight[candidate] <= weight[current.group] else {
                    found = (candidate, choices[candidate])
                    continue
                }
                guard weight[candidate] == weight[current.group] else { continue }
                found = (earlier(candidate, current.group) ? candidate : current.group, min(2, current.choices + choices[candidate]))
            }
            return found
        }

        for index in groups.indices.reversed() {
            let group = groups[index]
            // A marker that names its positions out of order cannot be kept.
            guard let last = group.last, zip(group, group.dropFirst()).allSatisfy({ $0 < $1 }) else { continue }
            let after = best(groups.indices[(index + 1)...].lazy.filter { groups[$0].first.map { last < $0 } ?? false })
            weight[index] = group.count + (after.map { weight[$0.group] } ?? 0)
            next[index] = after?.group
            choices[index] = after?.choices ?? 1
        }
        let start = best(groups.indices)
        var kept: Set<Int> = []
        var at = start?.group
        while let group = at {
            kept.insert(group)
            at = next[group]
        }
        return (groups.indices.filter { !kept.contains($0) }, (start?.choices ?? 1) > 1)
    }
}

extension FlowRun {
    /// `propositions flow markers`. Exit codes: 0 no problem; 1 a marker problem, a marker out of
    /// order, a position of the range without a marker, or a place that is not read; 2 the flow or the
    /// manuscript cannot be read, or an argument is wrong.
    public static func markers(directory: String, tex: String, ideas range: String?, workingDirectory: URL) -> CommandResult {
        let read: FlowDirectory
        switch files(of: directory, workingDirectory) {
        case let .failure(failure): return refuse("markers", failure.messages)
        case let .success(found): read = found
        }
        // The positions asked about, by the ideas they stand under.
        var asked: (label: String, ideas: ClosedRange<Int>)?
        if let range {
            let ends = range.split(separator: "-", omittingEmptySubsequences: false).map { String($0) }
            guard (1...2).contains(ends.count), ends.allSatisfy(FlowID.isIdea) else {
                return refuse("markers", ["--ideas takes one idea id, or the first and the last with a hyphen between them, such as K1-K9"])
            }
            var places: [Int] = []
            for id in ends {
                guard let place = read.ideas.firstIndex(where: { $0.id == id }) else { return refuse("markers", ["\(FlowDirectory.flowFile) holds no idea \(id)"]) }
                places.append(place)
            }
            guard places[0] <= places[places.count - 1] else { return refuse("markers", ["\(ends[1]) comes before \(ends[0]) in \(FlowDirectory.flowFile)"]) }
            asked = (range, places[0]...places[places.count - 1])
        }
        guard !tex.isEmpty else { return refuse("markers", ["the --tex argument is empty"]) }
        guard tex.hasSuffix(".tex") else {
            return refuse("markers", ["\(CiteOrder.visible(tex)) is not a LaTeX file: only the LaTeX form of a marker is defined"])
        }
        let main = resolve(tex, workingDirectory).resolvingSymlinksInPath().standardizedFileURL
        let manuscript: Audit.Manuscript
        do {
            manuscript = try Audit.read(root: main.deletingLastPathComponent(), rootShown: ".", main: main)
        } catch {
            return refuse("markers", [(error as? Audit.Failure)?.message ?? CiteOrder.visible("\(error)")])
        }

        let names = manuscript.order.files.map { CiteOrder.visible($0) }
        let passed = FlowMarkers.passedOver(manuscript)
        let readings = zip(manuscript.sources, passed).map { FlowMarkers.FileReading($0.lines, passed: $1) }
        func place(_ file: Int, _ line: Int) -> String { "\(names[file]):\(line)" }
        let all = readings.enumerated().flatMap { file, reading in reading.markers.map { FlowMarkers.Marker(ids: $0.ids, file: file, line: $0.line) } }
            .sorted { ReadingOrder.precedes(manuscript.order.position(ofFileAt: $0.file, line: $0.line), manuscript.order.position(ofFileAt: $1.file, line: $1.line)) }
        // What is not read may hold markers: files that the input tree lacks, and the lines after the
        // start of an environment without an end.
        let filesNotRead = Placeholders.unread(manuscript, manuscript.sources.map { Placeholders.Reading($0.lines) })
        let notRead = manuscript.sources.indices.flatMap { file -> [String] in
            let unread = filesNotRead[file]
                .filter { !passed[file].contains($0.line) }
                .map { "not read | \(place(file, $0.line)) | \(CiteOrder.visible($0.command)) names a file that this command does not read" }
            let unclosed = readings[file].unclosed.map { "not read | \(place(file, $0.line)) | \($0.name) begins here and has no end, so no marker is looked for after it" }
            return unread + (unclosed.map { [$0] } ?? [])
        }
        guard !all.isEmpty || readings.contains(where: { !$0.malformed.isEmpty }) else {
            return CommandResult(stdout: notRead + ["flow markers: the manuscript holds no marker"], exitCode: 1)
        }

        // The ids. A marker takes part in the order with the ids it is the first to name.
        let rank = Dictionary(uniqueKeysWithValues: read.positions.enumerated().map { ($1.id, $0) })
        var named: [String: String] = [:]
        var problems: [(file: Int, line: Int, text: String)] = readings.enumerated().flatMap { file, reading in
            reading.malformed.map { (file, $0, "of neither form: % flow: <position id>, <position id> or % flow: end") }
        }
        var groups: [(marker: FlowMarkers.Marker, ids: [String])] = []
        for marker in all {
            var ids: [String] = []
            for id in marker.ids {
                if rank[id] == nil {
                    problems.append((marker.file, marker.line, "names \(id), which \(FlowDirectory.flowFile) lacks"))
                } else if let first = named[id] {
                    let own = first == place(marker.file, marker.line)
                    problems.append((marker.file, marker.line, own ? "names \(id) twice" : "names \(id), which the marker at \(first) names already"))
                } else {
                    named[id] = place(marker.file, marker.line)
                    ids.append(id)
                }
            }
            if !ids.isEmpty { groups.append((marker, ids)) }
        }
        let order = FlowMarkers.outOfOrder(groups.map { $0.ids.map { rank[$0]! } })

        var report = problems.enumerated()
            .sorted { a, b in
                let one = manuscript.order.position(ofFileAt: a.element.file, line: a.element.line)
                let two = manuscript.order.position(ofFileAt: b.element.file, line: b.element.line)
                return one == two ? a.offset < b.offset : ReadingOrder.precedes(one, two)
            }
            .map { "marker | \(place($0.element.file, $0.element.line)) | \($0.element.text)" }
        var aside = 0
        for index in order.aside {
            let (marker, ids) = groups[index]
            let ranks = ids.map { rank[$0]! }
            let inverted = !zip(ranks, ranks.dropFirst()).allSatisfy { $0 < $1 }
            for (number, id) in ids.enumerated() {
                let before = number > 0 ? ids[number - 1] : (index > 0 ? groups[index - 1].ids.last! : nil)
                report.append("order | \(id) | \(place(marker.file, marker.line)) | \(before.map { "follows \($0)" } ?? "follows none")"
                              + (inverted ? "; its marker names its positions out of order" : ""))
            }
            aside += ids.count
        }
        if order.ambiguous { report.append("order | another choice of markers would set aside as few positions") }
        var without = 0
        if let asked {
            for position in read.positions where asked.ideas.contains(position.idea) && named[position.id] == nil {
                report.append("no marker | \(position.id)")
                without += 1
            }
        }
        var outside = 0
        for (file, reading) in readings.enumerated() {
            for run in reading.outside {
                report.append("outside | \(names[file]):\(run.first)-\(run.last) | \(CiteOrder.visible(run.words))")
                outside += 1
            }
        }
        report += notRead
        var last = "flow markers: version \(read.version), \(all.count) marker(s) for \(named.count) of \(read.positions.count) positions; "
        last += "\(problems.count) marker problem(s), \(aside) position(s) out of order, "
        if let asked { last += "\(without) without a marker in \(asked.label), " }
        last += "\(outside) run(s) of text outside the flow"
        if !notRead.isEmpty { last += ", \(notRead.count) place(s) not read" }
        let clean = problems.isEmpty && aside == 0 && without == 0 && notRead.isEmpty
        return CommandResult(stdout: report + [last], exitCode: clean ? 0 : 1)
    }
}
