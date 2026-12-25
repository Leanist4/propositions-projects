import Foundation

/// `propositions flow cite-split`, `cite-works`, `cite-quotes`, `cite-apply` and `cite-report`.
///
/// Exit codes of all five: 0 done, with nothing to report; 1 done, and something is reported that a
/// person has to look at; 2 a file cannot be read or is not in its form, an argument is wrong, or a
/// step is refused, and nothing was written.
extension FlowRun {
    private static func directoryURL(_ url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) && isDirectory.boolValue
    }

    /// Writes a new file and never over one that is there.
    private static func create(_ text: String, at url: URL) -> Bool {
        (try? Data(text.utf8).write(to: url, options: .withoutOverwriting)) != nil
    }

    // MARK: cite-split

    public static func citeSplit(directory: String, out: String, workingDirectory: URL) -> CommandResult {
        let read: FlowDirectory
        switch files(of: directory, workingDirectory) {
        case let .failure(failure): return refuse("cite-split", failure.messages)
        case let .success(found): read = found
        }
        guard !out.isEmpty else { return refuse("cite-split", ["the --out argument is empty"]) }
        let target = resolve(out, workingDirectory)
        let shown = CiteOrder.visible(out)
        if FileManager.default.fileExists(atPath: target.path) {
            guard directoryURL(target), (try? FileManager.default.contentsOfDirectory(atPath: target.path))?.isEmpty == true else {
                return refuse("cite-split", ["\(shown) is there already and is not an empty directory"])
            }
        } else {
            do { try FileManager.default.createDirectory(at: target, withIntermediateDirectories: false) } catch {
                return refuse("cite-split", ["cannot make the directory \(shown)"])
            }
        }
        let head = ["version: \(read.version)", "\(FlowDirectory.flowFile): \(FlowApprovals.sha256(read.flow.data))",
                    "\(FlowDirectory.sourcesFile): \(FlowApprovals.sha256(read.sources.data))"]
        var report: [String] = []
        for section in FlowCite.sections(read) {
            var lines = head + ["", section.line]
            for idea in section.ideas where !idea.positions.isEmpty {
                lines += ["", idea.line, idea.point]
                for position in idea.positions {
                    lines.append("- \(position.id) | \(position.role) | \(position.content[0])")
                    lines += position.content.dropFirst().map { "  \($0)" }
                    lines.append("  = sources: \(position.sources)")
                }
            }
            guard create(lines.map { $0 + "\n" }.joined(), at: target.appendingPathComponent("\(section.name).md")) else {
                return refuse("cite-split", ["cannot write \(section.name).md in \(shown)"], stdout: report)
            }
            report.append("\(section.name).md: \(section.positions.count) positions; the answer goes to \(section.name).json")
        }
        return CommandResult(stdout: report + ["flow cite-split: version \(read.version), \(read.positions.count) positions in \(report.count) files"], exitCode: 0)
    }

    // MARK: cite-works

    public static func citeWorks(library: String, bib: [String], fulltext: String, out: String?, workingDirectory: URL) -> CommandResult {
        guard let text = Audit.text(of: resolve(library, workingDirectory)) else { return refuse("cite-works", ["cannot read \(CiteOrder.visible(library))"]) }
        guard let entries = FlowCite.library(text) else {
            return refuse("cite-works", ["\(CiteOrder.visible(library)) holds no entries: a list, one object, or one object on each line, each with a citekey"])
        }
        var records: [BibFile.Record] = []
        for name in bib {
            guard let text = Audit.text(of: resolve(name, workingDirectory)) else { return refuse("cite-works", ["cannot read \(CiteOrder.visible(name))"]) }
            records += BibFile.records(Array(LatexLine.splitLines(text).joined(separator: "\n")))
        }
        let folder = resolve(fulltext, workingDirectory)
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path).sorted() else {
            return refuse("cite-works", ["cannot list the directory \(CiteOrder.visible(fulltext))"])
        }
        var pdfs: [(name: String, sha256: String)] = []
        for name in names where name.lowercased().hasSuffix(".pdf") && !name.hasPrefix(".") {
            guard let data = FileManager.default.contents(atPath: folder.appendingPathComponent(name).path) else {
                return refuse("cite-works", ["cannot read \(CiteOrder.visible(name)) in \(CiteOrder.visible(fulltext))"])
            }
            pdfs.append((name, FlowApprovals.sha256(data)))
        }
        let table = FlowCite.works(files: pdfs, library: entries, bib: records)
        var report = ["file\tcitekey\tbib key\tauthor\tyear\ttitle"]
        report += table.works.map { work in
            [work.file, work.citekey, work.bibkey, work.author, work.year, work.title].map { CiteOrder.visible($0 ?? "-") }.joined(separator: "\t")
        }
        report += table.problems.map { "not matched | \(CiteOrder.visible($0))" }
        if let out {
            let value = FlowCite.object([("works", .array(table.works.map(\.json)))])
            guard create(FlowCite.written(value) + "\n", at: resolve(out, workingDirectory)) else {
                return refuse("cite-works", ["not written: \(CiteOrder.visible(out)) is there already, or cannot be made"], stdout: report)
            }
        }
        let without = table.works.filter { $0.file == nil }.count
        report.append("flow cite-works: \(pdfs.count) full texts, \(records.count) entries in the bibliography, \(without) of them without a full text, \(table.problems.count) not matched")
        return CommandResult(stdout: report, exitCode: table.problems.isEmpty ? 0 : 1)
    }

    static func works(at path: String, _ workingDirectory: URL) -> Result<[FlowCite.Work], FlowDirectory.Failure> {
        FlowCite.json(resolve(path, workingDirectory), shown: path).flatMap { value in
            guard let items = value["works"]?.array else { return .failure(FlowDirectory.Failure(messages: ["\(CiteOrder.visible(path)) holds no list works"])) }
            return .success(items.map { FlowCite.Work($0) })
        }
    }

    // MARK: cite-quotes

    /// One line of `positions` in a reader's answer that is not in its form.
    private static func shapeProblems(_ answer: JSONValue, section: FlowCite.Section, flow: String) -> [String] {
        guard answer["flow"]?.string == flow else { return ["flow is not the SHA-256 of FLOW.md as it is now: the answer is about another text"] }
        guard let items = answer["positions"]?.array else { return ["positions is not a list"] }
        var problems: [String] = []
        var seen: [String: Int] = [:]
        for (index, item) in items.enumerated() {
            let id = item["id"]?.string ?? ""
            let shown = id.isEmpty ? "item \(index + 1)" : CiteOrder.visible(id)
            guard section.positions.contains(where: { $0.id == id }) else { problems.append("\(shown): no position of \(section.name)"); continue }
            seen[id, default: 0] += 1
            if seen[id] == 2 { problems.append("\(shown): given twice") }
            let verdict = item["verdict"]?.string ?? ""
            if !FlowCite.verdicts.contains(where: { $0.name == verdict }) { problems.append("\(shown): \(JSONValue.quoted(verdict)) is not one of the nine verdicts") }
            if let content = item["content"], content.nonEmptyString == nil { problems.append("\(shown): content is empty or no text") }
            if item.has("content"), !FlowCite.changing.contains(verdict) { problems.append("\(shown): a content goes only with \(FlowCite.changing.sorted().map(JSONValue.quoted).joined(separator: " or "))") }
            if FlowCite.changing.contains(verdict), !item.has("content") { problems.append("\(shown): \(JSONValue.quoted(verdict)) needs the content with the citation") }
            for (number, citation) in (item["citations"]?.array ?? []).enumerated() {
                let place = "\(shown), citation \(number + 1)"
                if citation["work"]?.nonEmptyString == nil { problems.append("\(place): work is missing") }
                if citation["quote"]?.nonEmptyString == nil { problems.append("\(place): quote is missing") }
                if (FlowCite.integer(citation["page"]) ?? 0) < 1 { problems.append("\(place): page is not a page of the file, counted from 1") }
                for key in ["printed", "locator"] where citation.has(key) && citation[key]?.nonEmptyString == nil { problems.append("\(place): \(key) is empty or no text") }
            }
            if item.has("citations"), item["citations"]?.array == nil { problems.append("\(shown): citations is not a list") }
            if let missing = item["missing"], missing.array?.allSatisfy({ $0.nonEmptyString != nil }) != true { problems.append("\(shown): missing is not a list of works") }
        }
        problems += section.positions.filter { seen[$0.id] == nil }.map { "\($0.id): no answer" }
        return problems
    }

    /// The numbers of the pages a locator names, `p. 236` or `pp. 236-238`.
    static func printedPages(in locator: String) -> [String] {
        locator.matches(of: /\bpp?\.\s*([0-9A-Za-z]+)(?:\s*[-\u{2013}\u{2014}]\s*([0-9A-Za-z]+))?/).flatMap { [String($0.1), $0.2.map { String($0) }].compactMap { $0 } }
    }

    /// What a locator names besides pages: the word and the number of an equation, a table and the like.
    static func numbered(in locator: String) -> [(word: String, number: String)] {
        locator.matches(of: /\b(Equations?|Eqs?|Tables?|Figures?|Figs?|Theorems?|Lemmas?|Propositions?|Corollary|Definitions?|Algorithms?)\.?\s+\(?([0-9A-Z]+(?:\.[0-9]+)*[a-z]?)\)?/)
            .map { (String($0.1), String($0.2)) }
    }

    private static func names(_ item: (word: String, number: String), on texts: [String]) -> Bool {
        let equation = item.word.hasPrefix("Eq")
        return texts.contains { text in
            if equation { return text.contains("(\(item.number))") }
            let stem = String(item.word.lowercased().prefix(3)), words = text.lowercased().split { !($0.isLetter || $0.isNumber || $0 == ".") }.map { String($0) }
            return zip(words, words.dropFirst()).contains { $0.hasPrefix(stem) && $1.trimmingCharacters(in: CharacterSet(charactersIn: ".")) == item.number.lowercased() }
        }
    }

    public static func citeQuotes(directory: String, works path: String, fulltext: String, answers: String, sections only: [String], out: String,
                                  workingDirectory: URL) -> CommandResult {
        citeQuotes(directory: directory, works: path, fulltext: fulltext, answers: answers, sections: only, out: out, workingDirectory: workingDirectory, reader: FlowCite.pdftotext)
    }

    static func citeQuotes(directory: String, works path: String, fulltext: String, answers: String, sections only: [String], out: String,
                           workingDirectory: URL, reader: FlowCite.Reader) -> CommandResult {
        let command = "cite-quotes"
        let read: FlowDirectory
        switch files(of: directory, workingDirectory) {
        case let .failure(failure): return refuse(command, failure.messages)
        case let .success(found): read = found
        }
        let works: [FlowCite.Work]
        switch self.works(at: path, workingDirectory) {
        case let .failure(failure): return refuse(command, failure.messages)
        case let .success(found): works = found
        }
        let all = FlowCite.sections(read)
        for name in only where !all.contains(where: { $0.name == name }) {
            return refuse(command, ["no section \(CiteOrder.visible(name)); there are \(all.map(\.name).joined(separator: ", "))"])
        }
        let sections = only.isEmpty ? all : all.filter { only.contains($0.name) }
        // Only a finished answer is taken: a file under its final name, with no unfinished one beside it.
        let folder = resolve(answers, workingDirectory)
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path) else { return refuse(command, ["cannot list the directory \(CiteOrder.visible(answers))"]) }
        let waiting = sections.flatMap { section -> [String] in
            if names.contains("\(section.name).json.partial") { return ["\(section.name): the reader has not finished: \(section.name).json.partial is there"] }
            return names.contains("\(section.name).json") ? [] : ["\(section.name): no answer \(section.name).json"]
        }
        guard waiting.isEmpty else { return refuse(command, waiting) }
        let flowHash = FlowApprovals.sha256(read.flow.data)
        var given: [(section: FlowCite.Section, answer: JSONValue, sha256: String)] = []
        var wrong: [String] = []
        for section in sections {
            let file = folder.appendingPathComponent("\(section.name).json")
            guard let data = FileManager.default.contents(atPath: file.path), let text = FlowBytes.exact(data) else { wrong.append("cannot read \(section.name).json"); continue }
            guard let answer = try? JSONValue.parse(text) else { wrong.append("\(section.name).json is not JSON"); continue }
            wrong += shapeProblems(answer, section: section, flow: flowHash).map { "\(section.name).json: \($0)" }
            given.append((section, answer, FlowApprovals.sha256(data)))
        }
        guard wrong.isEmpty else { return refuse(command, wrong) }

        // The pages of each work an answer names, read once.
        var texts: [String: Result<FlowCite.Pages, FlowCite.ReadFailure>] = [:]
        let library = resolve(fulltext, workingDirectory)
        var report: [String] = []
        var counts: [String: Int] = [:]
        var differences: [String: [String: [String]]] = [:]
        var positions: [JSONValue] = []
        var flagged = 0
        for (section, answer, _) in given {
            let items = Dictionary((answer["positions"]?.array ?? []).map { ($0["id"]?.string ?? "", $0) }, uniquingKeysWith: { first, _ in first })
            for position in section.positions {
                guard let item = items[position.id] else { continue }
                var results: [JSONValue] = []
                for citation in item["citations"]?.array ?? [] {
                    let name = citation["work"]!.string!, page = FlowCite.integer(citation["page"])!, quote = citation["quote"]!.string!
                    let letters = FlowCite.letters(quote)
                    var result = "", problems: [String] = []
                    let found = works.filter { $0.names.contains(name) }
                    var pages: FlowCite.Pages?
                    if found.count != 1 {
                        result = found.isEmpty ? "unknown work" : "more than one work of that name"
                    } else if let file = found[0].file {
                        if texts[file] == nil {
                            let url = library.appendingPathComponent(file)
                            guard let data = FileManager.default.contents(atPath: url.path) else { return refuse(command, ["cannot read \(CiteOrder.visible(file)) in \(CiteOrder.visible(fulltext))"]) }
                            guard FlowApprovals.sha256(data) == found[0].sha256 else { return refuse(command, ["\(CiteOrder.visible(file)) is not the file the table of the works was made from"]) }
                            texts[file] = reader(url)
                        }
                        switch texts[file]! {
                        case .failure(.noProgram): return refuse(command, ["pdftotext is not installed; it comes with Poppler"])
                        case .failure(.unreadable): result = "the file cannot be read as a PDF"
                        case let .success(read):
                            pages = read
                            if page > read.count { result = "the file has \(read.count) pages" }
                            else if letters.count < FlowCite.minimumQuote { result = "the quotation is too short to look for" }
                            else if read.holds(letters, on: page) { result = "on the page" }
                            else if let near = [page - 1, page + 1].first(where: { read.holds(letters, on: $0) }) { result = "on page \(near)" }
                            else if read.texts(page).allSatisfy({ !$0.contains(where: \.isLetter) }) { result = "the page holds no text" }
                            else { result = "not found" }
                        }
                    } else { result = "no full text" }
                    // The place that is printed in the text, against the page the quotation is on.
                    if let printed = citation["printed"]?.string {
                        if let number = Int(printed), result == "on the page" {
                            differences[name, default: [:]][String(number - page), default: []].append(position.id)
                        }
                    }
                    if let locator = citation["locator"]?.string {
                        let content = item["content"]?.string ?? position.content.joined(separator: "\n")
                        if !content.contains(locator) { problems.append("the place \(JSONValue.quoted(locator)) is not in the content") }
                        for number in printedPages(in: locator) where number != citation["printed"]?.string {
                            // A range is covered when each end is the page of a quotation of this work.
                            let others = (item["citations"]?.array ?? []).filter { $0["work"]?.string == name }.compactMap { $0["printed"]?.string }
                            if !others.contains(number) { problems.append("no quotation is given from page \(number)") }
                        }
                        if let pages {
                            for part in numbered(in: locator) where !self.names(part, on: pages.texts(page)) { problems.append("\(part.word) \(part.number) is not on the page") }
                        }
                    }
                    let clean = result == "on the page" && problems.isEmpty
                    counts[result.hasPrefix("on page ") ? "on the page beside" : result, default: 0] += 1
                    if !clean {
                        flagged += 1
                        report.append("citation | \(position.id) | \(CiteOrder.visible(name)), page \(page) | \(([result] + problems).joined(separator: "; "))")
                    }
                    results.append(FlowCite.object([
                        ("work", .string(name)), ("quote", .string(quote)), ("page", FlowCite.number(page)), ("printed", citation["printed"]),
                        ("locator", citation["locator"]), ("result", .string(result)), ("problems", problems.isEmpty ? nil : .array(problems.map { .string($0) })),
                    ]))
                }
                positions.append(FlowCite.object([
                    ("id", .string(position.id)), ("section", .string(section.name)), ("verdict", item["verdict"]), ("note", item["note"]),
                    ("content", item["content"]), ("missing", item["missing"]), ("citations", results.isEmpty ? nil : .array(results)),
                ]))
            }
        }
        // The printed number of a page and its place in the file differ by the same number throughout.
        for (name, values) in differences.sorted(by: { $0.key < $1.key }) where values.count > 1 {
            flagged += 1
            let parts = values.sorted { ($0.value.count, $1.key) > ($1.value.count, $0.key) }.map { "\($0.key) at \($0.value.joined(separator: ", "))" }
            report.append("pages | \(CiteOrder.visible(name)) | the printed page less the page of the file is not one number: \(parts.joined(separator: "; "))")
        }
        let value = FlowCite.object([
            ("version", FlowCite.number(read.version)), ("flow", .string(flowHash)), ("sources", .string(FlowApprovals.sha256(read.sources.data))),
            ("answers", FlowCite.object(given.map { ($0.section.name, .string($0.sha256)) })), ("works", .array(works.map(\.json))), ("positions", .array(positions)),
        ])
        // An answer that was taken before is compared with what it says now.
        let target = resolve(out, workingDirectory)
        if FileManager.default.fileExists(atPath: target.path) {
            switch FlowCite.json(target, shown: out) {
            case let .failure(failure): return refuse(command, failure.messages + ["\(CiteOrder.visible(out)) is there already and is no result of this command"])
            case let .success(earlier):
                guard earlier["answers"]?.isObject == true, let old = earlier["positions"]?.array else { return refuse(command, ["\(CiteOrder.visible(out)) is there already and is no result of this command"]) }
                for (section, _, hash) in given {
                    if let was = earlier["answers"]?[section.name]?.string, was != hash { report.append("changed | \(section.name).json is not the answer that was taken before") }
                }
                let before = Dictionary(old.map { ($0["id"]?.string ?? "", $0) }, uniquingKeysWith: { first, _ in first })
                for position in positions {
                    guard let was = before[position["id"]!.string!]?["verdict"]?.string, let now = position["verdict"]?.string, was != now else { continue }
                    report.append("changed | \(position["id"]!.string!) | \(was) -> \(now)")
                }
            }
        }
        guard (try? Data((FlowCite.written(value) + "\n").utf8).write(to: target, options: .atomic)) != nil else { return refuse(command, ["cannot write \(CiteOrder.visible(out))"], stdout: report) }
        let total = counts.values.reduce(0, +)
        let others = counts.filter { $0.key != "on the page" }.sorted { $0.key < $1.key }.map { ", \($0.value) \($0.key)" }.joined()
        report.append("flow cite-quotes: version \(read.version), \(positions.count) positions, \(total) quotations: \(counts["on the page"] ?? 0) on the page" + others)
        return CommandResult(stdout: report, exitCode: flagged == 0 ? 0 : 1)
    }

    // MARK: cite-apply

    /// The source line with the parts and the tag added: sources, a mark of support by analogy, tags.
    static func sourceLine(_ sources: String, adding parts: [String], tag: (version: Int, entry: String)?) -> String {
        var all = sources.components(separatedBy: "; ")
        let at = all.firstIndex { $0.hasPrefix("analogy: ") || $0.firstMatch(of: #/^v[0-9]+: /#) != nil } ?? all.count
        all.insert(contentsOf: parts.filter { !all.contains($0) }, at: at)
        if let tag {
            let mark = "v\(tag.version): ", change = "citation added (\(tag.entry))"
            if let index = all.firstIndex(where: { $0.hasPrefix(mark) }) { all[index] += " and \(change)" } else { all.append(mark + change) }
        }
        return all.joined(separator: "; ")
    }

    public static func citeApply(directory: String, results path: String, decisions: String, entry: String?, write: Bool, workingDirectory: URL) -> CommandResult {
        let command = "cite-apply"
        let read: FlowDirectory
        switch files(of: directory, workingDirectory) {
        case let .failure(failure): return refuse(command, failure.messages)
        case let .success(found): read = found
        }
        let results: JSONValue, decided: JSONValue
        switch FlowCite.json(resolve(path, workingDirectory), shown: path) {
        case let .failure(failure): return refuse(command, failure.messages)
        case let .success(value): results = value
        }
        switch FlowCite.json(resolve(decisions, workingDirectory), shown: decisions) {
        case let .failure(failure): return refuse(command, failure.messages)
        case let .success(value): decided = value
        }
        guard results["flow"]?.string == FlowApprovals.sha256(read.flow.data), results["sources"]?.string == FlowApprovals.sha256(read.sources.data) else {
            return refuse(command, ["the results are about another FLOW.md or SOURCES.md: run cite-quotes again"])
        }
        let items = results["positions"]?.array ?? []
        let changed = Dictionary(items.filter { $0.has("content") }.map { ($0["id"]?.string ?? "", $0) }, uniquingKeysWith: { first, _ in first })
        guard let apply = decided["apply"]?.array?.map({ $0.string ?? "" }), let leave = decided.has("leave") ? decided["leave"]?.array : [] else {
            return refuse(command, ["\(CiteOrder.visible(decisions)) holds no list apply, or leave is no list"])
        }
        var problems: [String] = []
        let left = leave.map { ($0["id"]?.string ?? "", $0["why"]?.nonEmptyString) }
        problems += left.filter { $0.1 == nil }.map { "\(CiteOrder.visible($0.0)): left without a reason in why" }
        let named = apply + left.map(\.0)
        problems += Set(named.filter { id in named.filter { $0 == id }.count > 1 }).sorted().map { "\(CiteOrder.visible($0)): decided twice" }
        problems += named.filter { changed[$0] == nil }.map { "\(CiteOrder.visible($0)): the results hold no changed content for it" }
        problems += changed.keys.filter { !named.contains($0) }.sorted().map { "\($0): not decided" }

        let works = (results["works"]?.array ?? []).map { FlowCite.Work($0) }
        let sections = FlowCite.sections(read).flatMap(\.positions)
        var flow = read.flow, sources = read.sources
        var report: [String] = []
        for position in sections where apply.contains(position.id) {
            guard let item = changed[position.id], let text = item["content"]?.string else { continue }
            let new = text.components(separatedBy: "\n"), citations = item["citations"]?.array ?? []
            let open = citations.filter { $0["result"]?.string != "on the page" || $0.has("problems") }
            if citations.isEmpty { problems.append("\(position.id): no citation was given with a quotation"); continue }
            if !open.isEmpty { problems.append("\(position.id): \(open.count) of its \(citations.count) quotations are not on their page, or their place does not agree"); continue }
            guard new.count == position.content.count, zip(position.content, new).allSatisfy({ FlowCite.addsOnly($0, $1) }) else {
                problems.append("\(position.id): the content does more than add inside parentheses")
                continue
            }
            // A work is recorded as a source of the position only when its content names it.
            let folded = BibFile.folded(text)
            var parts: [String] = []
            for citation in citations {
                guard let name = citation["work"]?.string, let work = works.first(where: { $0.names.contains(name) }) else { continue }
                guard let author = work.author, let year = work.year, !author.isEmpty, folded.contains(BibFile.folded(author)), text.contains(year) else {
                    report.append("not recorded | \(position.id) | \(CiteOrder.visible(name)): its first author and year are not in the content")
                    continue
                }
                let part = "cited work: \(work.bibkey ?? name)" + (citation["locator"]?.string ?? citation["printed"]?.string.map { "p. \($0)" }).map { ", \($0)" }.orEmpty
                if part.contains(";") { problems.append("\(position.id): a place holds a semicolon, which separates the parts of a source line") } else if !parts.contains(part) { parts.append(part) }
            }
            parts += (item["missing"]?.array ?? []).compactMap(\.nonEmptyString).map { "cited work: \($0), not read in full" }
            if parts.contains(where: { $0.contains(";") }) { problems.append("\(position.id): a work in missing holds a semicolon") }
            for (index, line) in position.lines.enumerated() where position.content[index] != new[index] {
                let bytes = read.flow.lines[line], old = FlowBytes.text(bytes) ?? ""
                let head = String(old.dropLast(position.content[index].count))
                guard Array((head + position.content[index]).utf8) == Array(old.utf8) else {
                    problems.append("\(position.id): its line cannot be cut before the content")
                    continue
                }
                flow.lines[line] = Data((head + new[index]).utf8) + (bytes.last == 0x0D ? Data([0x0D]) : Data())
                report.append("content | \(position.id) | \(CiteOrder.visible(new[index]))")
            }
            let at = read.positions.first { $0.id == position.id }!.sourceLine
            let line = sourceLine(position.sources, adding: parts, tag: entry.map { (read.version, $0) })
            if line != position.sources {
                sources.lines[at] = Data("- \(position.id) | \(line)".utf8) + (read.sources.lines[at].last == 0x0D ? Data([0x0D]) : Data())
                report.append("sources | \(position.id) | \(CiteOrder.visible(line))")
            }
        }
        report += left.map { "left | \(CiteOrder.visible($0.0)) | \(CiteOrder.visible($0.1 ?? ""))" }
        guard problems.isEmpty else { return refuse(command, problems, stdout: []) }
        let count = "\(apply.count) positions changed, \(left.count) left as they are"
        guard write else { return CommandResult(stdout: report + ["flow cite-apply: \(count); dry run: nothing was written"], exitCode: 0) }
        guard let entry else { return refuse(command, ["--write needs --entry, the heading of the entry of DECISIONS.md that records the change"]) }
        guard entry.firstMatch(of: /, version ([0-9]+)(?: \([0-9]+\))?$/).map({ String($0.1) }) == String(read.version) else {
            return refuse(command, ["the heading \(CiteOrder.visible(entry)) is not one of version \(read.version)"])
        }
        guard case let .data(decisionsFile) = FlowDirectory.file(at: read.url.appendingPathComponent("DECISIONS.md")),
              FlowBytes(decisionsFile).lines.contains(where: { FlowBytes.text($0) == "## \(entry)" }) else {
            return refuse(command, ["DECISIONS.md holds no entry headed \(CiteOrder.visible(entry))"])
        }
        let flowURL = read.url.appendingPathComponent(FlowDirectory.flowFile), sourcesURL = read.url.appendingPathComponent(FlowDirectory.sourcesFile)
        guard case let .data(flowNow) = FlowDirectory.file(at: flowURL), case let .data(sourcesNow) = FlowDirectory.file(at: sourcesURL),
              flowNow == read.flow.data, sourcesNow == read.sources.data else { return refuse(command, ["the flow changed while this was running: nothing was written"]) }
        guard (try? sources.data.write(to: sourcesURL, options: .atomic)) != nil else { return refuse(command, ["cannot write \(FlowDirectory.sourcesFile)"]) }
        guard (try? flow.data.write(to: flowURL, options: .atomic)) != nil else {
            let back = (try? read.sources.data.write(to: sourcesURL, options: .atomic)) != nil
            return refuse(command, ["cannot write \(FlowDirectory.flowFile); \(FlowDirectory.sourcesFile) \(back ? "is as it was" : "is changed and could not be put back")"])
        }
        report.append("flow cite-apply: \(count); written: \(FlowDirectory.flowFile), \(FlowDirectory.sourcesFile). The flow does not stand as approved. "
                      + "The entry still needs Applied: and, after the sequential reading of this version, its lines Read again in:")
        return CommandResult(stdout: report, exitCode: 0)
    }

    // MARK: cite-report

    /// The two tables and the three lists for the author, in Markdown.
    public static func citeReport(results path: String, workingDirectory: URL) -> CommandResult {
        let results: JSONValue
        switch FlowCite.json(resolve(path, workingDirectory), shown: path) {
        case let .failure(failure): return refuse("cite-report", failure.messages)
        case let .success(value): results = value
        }
        guard let positions = results["positions"]?.array, let version = FlowCite.integer(results["version"]) else {
            return refuse("cite-report", ["\(CiteOrder.visible(path)) is no result of cite-quotes"])
        }
        func cell(_ text: String?) -> String { CiteOrder.visible(text ?? "").replacingOccurrences(of: "|", with: "\\|") }
        func row(_ cells: [String?]) -> String { "| " + cells.map(cell).joined(separator: " | ") + " |" }
        func table(_ head: [String], _ rows: [String]) -> [String] { rows.isEmpty ? ["none"] : [row(head), "|" + String(repeating: " --- |", count: head.count)] + rows }
        func id(_ item: JSONValue) -> String { item["id"]?.string ?? "" }
        var out = ["# Citations of version \(version)", "", "The verdicts are the readers'. The quotations were looked for on their pages by a command.", ""]
        for verdict in FlowCite.verdicts {
            let count = positions.filter { $0["verdict"]?.string == verdict.name }.count
            if count > 0 { out.append("- \(verdict.name): \(count)") }
        }
        out += ["", "## Positions that say more than their source", ""]
        out += table(["Position", "What the reader wrote"], positions.filter { $0["verdict"]?.string == "weaker source" }.map { row([id($0), $0["note"]?.string]) })
        out += ["", "## Not checked against a full text", ""]
        var unread: [String] = []
        for item in positions {
            for work in item["missing"]?.array ?? [] { unread.append(row([id(item), work.string])) }
            for citation in item["citations"]?.array ?? [] where citation["result"]?.string == "no full text" { unread.append(row([id(item), citation["work"]?.string])) }
            if item["verdict"]?.string == "no source" { unread.append(row([id(item), "no source: " + (item["note"]?.string ?? "")])) }
        }
        out += table(["Position", "Work"], unread)
        out += ["", "## Each position", ""]
        var each: [String] = [], quotations: [String] = []
        var cited: Set<String> = []
        for item in positions {
            var named: [String] = []
            for citation in item["citations"]?.array ?? [] {
                let work = citation["work"]?.string ?? ""
                if !named.contains(work) { named.append(work) }
                let found = [citation["result"]?.string ?? ""] + (citation["problems"]?.array ?? []).compactMap(\.string)
                quotations.append(row([id(item), work, FlowCite.integer(citation["page"]).map { String($0) }, citation["printed"]?.string,
                                       citation["locator"]?.string, found.joined(separator: "; ")]))
            }
            cited.formUnion(named)
            each.append(row([id(item), item["verdict"]?.string, named.joined(separator: ", "), item["content"]?.string]))
        }
        out += table(["Position", "Verdict", "Works", "Content with the citation"], each)
        out += ["", "## Each citation", ""]
        out += table(["Position", "Work", "Page of the file", "Printed page", "Place in the text", "Quotation"], quotations)
        out += ["", "## Works", ""]
        let works = (results["works"]?.array ?? []).map { FlowCite.Work($0) }.filter { !cited.isDisjoint(with: $0.names) }
        out += table(["Work", "Author", "Year", "Title"], works.map { row([$0.bibkey ?? $0.citekey, $0.author, $0.year, $0.title]) })
        return CommandResult(stdout: out, exitCode: 0)
    }
}

private extension Optional where Wrapped == String {
    var orEmpty: String { self ?? "" }
}
