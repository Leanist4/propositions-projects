import Foundation

/// The article as its files are now: the units of the obligations table, and the values by which an entry
/// applies to one, read from the ledger and the sidecars and from no run of a check (`docs/OBLIGATIONS.md`,
/// "Applicability").
struct ObligationArticle {
    struct File {
        /// The path as a message names it.
        let shown: String
        let place: String
        let sha256: String
    }

    /// One proposition of the ledger.
    struct Row {
        let line: Int
        let value: JSONValue
        /// The name of its unit, as every report has it: its id, or its line when the id does not single it out.
        let name: String
        let retirement: LedgerValidator.Retirement
        var isUnit: Bool { if case .wellFormed = retirement { false } else { true } }
        /// Whether its id names it and nothing else.
        var hasOwnID: Bool { value["id"]?.string == name }
    }

    enum Value: Equatable {
        case read([String])
        case unreadable(String)
    }

    enum Application: Equatable {
        case applies, doesNot
        /// Whether it applies is not known, because of these values.
        case unknown(String)
    }

    let rows: [Row]
    /// The lines of the ledger that hold something and no proposition.
    let unreadLines: [Int]
    let ledger: File
    let meta: File?
    let structure: File?
    let discourse: File?
    let records: File?
    /// The files of the input tree, the main file first, with the lines of each.
    let tree: [(file: File, lines: [String])]
    /// What the commands name that bring in a file outside the tree (`\import`, `\subfile`), each with its place:
    /// text of the article that no check has read.
    let unfollowed: [String]
    /// The records and what they say now; nil when there is no file of records or the ledger cannot carry one.
    let verdicts: VerificationCheck.Outcome?
    /// Why `verdicts` is nil.
    let noVerdicts: String

    /// The directory of the ledger.
    private let directory: URL
    private let profile: SectionPlacement.Profile
    /// By the line of each live proposition: the role of its section. Or why no role can be read.
    private let roles: Result<[Int: String], SectionPlacement.Failure>
    /// Why a sidecar cannot name a proposition, or nil when the ids are usable.
    private let badIDs: String?
    private let sidecar: SectionPlacement.Discourse
    /// By the id of each proposition that is asked: what a reading for contradictions has to compare it with.
    /// Nil when the ids of the ledger are not usable.
    private let comparisons: [JSONKey: Comparison]?

    /// What a proposition has to be compared with before a reading can say that it contradicts none.
    enum Comparison: Equatable {
        /// These propositions, by their ids.
        case with([String])
        /// It asserts nothing that another one could deny.
        case nothing
        /// What it has to be compared with is not known.
        case unknown(String)
    }

    struct Paths {
        let jsonl: String
        let tex: String
        let structure: String?
        let discourse: String?
        let records: String?
    }

    struct Stop: Error { let message: String }

    /// A sidecar that is not named is the file beside the ledger, when it is there.
    init(_ paths: Paths, files: FilesRead, workingDirectory: URL) throws {
        func url(_ path: String) -> URL { PythonFiles.url(path, workingDirectory) }
        func file(_ path: String, _ data: Data) -> File {
            File(shown: path, place: ObligationArticle.place(url(path)), sha256: CheckReport.digest(data))
        }
        func required(_ path: String, _ what: String) throws -> (File, String) {
            guard PythonFiles.kind(url(path).path) == .file, let data = files.data(url(path)) else { throw Stop(message: "cannot read \(what) \(CiteOrder.visible(path))") }
            guard let text = LedgerInput.text(data) else { throw Stop(message: "\(what) \(CiteOrder.visible(path)) is not UTF-8") }
            return (file(path, data), text)
        }
        func beside(_ given: String?, _ name: String, _ what: String) throws -> (File, String)? {
            if let given { return try required(given, what) }
            let path = FilesRead.beside(paths.jsonl, name)
            // A link that leads nowhere is a file that cannot be read, not one that is missing.
            let isLink = (try? FileManager.default.destinationOfSymbolicLink(atPath: url(path).path)) != nil
            return !isLink && PythonFiles.kind(url(path).path) == nil ? nil : try required(path, what)
        }

        directory = url(paths.jsonl).deletingLastPathComponent()
        let ledgerText: String
        (ledger, ledgerText) = try required(paths.jsonl, "the ledger")
        let meta = try beside(nil, "_meta.json", "the metadata"), structure = try beside(paths.structure, "structure.json", "the structure file")
        let discourse = try beside(paths.discourse, "discourse.jsonl", "the discourse file")
        let records = try beside(paths.records, "verification.jsonl", "the records")
        (self.meta, self.structure, self.discourse, self.records) = (meta?.0, structure?.0, discourse?.0, records?.0)

        // The propositions.
        var objects: [(line: Int, value: JSONValue)] = [], unread: [Int] = []
        for (index, raw) in ledgerText.components(separatedBy: "\n").enumerated() {
            let line = PythonText.stripped(raw)
            if line.isEmpty || line.unicodeScalars.starts(with: "//".unicodeScalars) { continue }
            if let value = try? JSONValue.parse(line), value.isObject { objects.append((index + 1, value)) } else { unread.append(index + 1) }
        }
        unreadLines = unread
        let names = CheckReport.names(of: objects.map { ($0.line, $0.value["id"]?.string, Ledger.retires($0.value["retired"])) })
        rows = zip(objects, names).map { Row(line: $0.line, value: $0.value, name: $1, retirement: LedgerValidator.retirement($0.value["retired"])) }

        // What the sidecars say of them.
        profile = SectionPlacement.profile(meta: meta?.1)
        sidecar = SectionPlacement.discourse(discourse?.1)
        var propositions: [SectionPlacement.Proposition] = []
        do {
            let all = try SectionPlacement.propositions(ledger: ledgerText)
            propositions = all.filter(\.isLive)
            badIDs = nil
            comparisons = ObligationArticle.comparisons(all)
        } catch {
            badIDs = "the ids of the ledger are not usable: \((error as? SectionPlacement.Failure)?.message ?? "\(error)")"
            comparisons = nil
        }
        roles = Result {
            guard let structure else { throw SectionPlacement.Failure(message: "there is no structure file") }
            let plan = try SectionPlacement.sections(structure: structure.1, live: propositions)
            var roles: [Int: String] = [:]
            for (index, section) in plan.enumerated() {
                for item in propositions[section.start..<(index + 1 < plan.count ? plan[index + 1].start : propositions.count)] { roles[item.line] = section.role }
            }
            return roles
        }.mapError { $0 as? SectionPlacement.Failure ?? SectionPlacement.Failure(message: "\($0)") }

        // The manuscript.
        _ = try required(paths.tex, "the main file")
        let order: ReadingOrder
        do {
            order = try ReadingOrder(mainFile: url(paths.tex), source: files.source)
        } catch { throw Stop(message: CiteOrder.visible("\(error)")) }
        tree = try FilesRead.tree(order, main: url(paths.tex), given: paths.tex).map { shown, url in
            guard let data = files.data(url), let text = LedgerInput.text(data) else { throw Stop(message: "cannot read \(CiteOrder.visible(shown))") }
            return (File(shown: shown, place: ObligationArticle.place(url), sha256: CheckReport.digest(data)), text.components(separatedBy: "\n"))
        }
        unfollowed = ObligationArticle.unfollowed(order, main: url(paths.tex), files)

        // The records.
        guard let records else {
            (verdicts, noVerdicts) = (nil, "there is no file of verification records")
            return
        }
        do {
            let rows = try VerificationLedger(files.data(url(paths.jsonl)) ?? Data())
            verdicts = VerificationCheck.run(records: records.1, ledger: rows, directory: PythonText.parent(url(paths.jsonl).path),
                                             given: FilesRead.beside(paths.jsonl, ""), files)
            noVerdicts = ""
        } catch {
            (verdicts, noVerdicts) = (nil, "no record can be held against the ledger: \((error as? VerificationLedger.Failure)?.message ?? "\(error)")")
        }
    }

    /// What brings in a file that the input tree does not hold, as the command `placeholders` finds it.
    private static func unfollowed(_ order: ReadingOrder, main: URL, _ files: FilesRead) -> [String] {
        let main = main.resolvingSymlinksInPath().standardizedFileURL
        guard let manuscript = try? Audit.read(root: main.deletingLastPathComponent(), rootShown: ".", main: main, files: files) else {
            return order.skippedImports.map { "what \\subimport, \\subfile or \\import names at \($0)" }
        }
        let readings = manuscript.sources.map { Placeholders.Reading($0.lines) }
        let found = zip(manuscript.order.files, Placeholders.unread(manuscript, readings))
        return found.flatMap { item in item.1.map { "what \($0.command) names at \(item.0):L\($0.line)" } }
    }

    /// Where a path leads, links followed, so that two ways of writing one path are one.
    static func place(_ url: URL) -> String { url.resolvingSymlinksInPath().standardizedFileURL.path }

    /// Where a file among the inputs of a record is: records name files from the directory of the ledger.
    func place(ofInput ref: String) -> String { ObligationArticle.place(directory.appendingPathComponent(ref)) }

    /// Whether an input of a record is the artifact that a proposition names. The ledger does not say from which
    /// directory it writes these paths, so an input is one when its path ends in the artifact's.
    func isInput(_ ref: String, artifact path: String) -> Bool {
        let ways = [directory.appendingPathComponent(ref).standardizedFileURL.path, place(ofInput: ref)]
        if path.hasPrefix("/") { return ways.contains(URL(fileURLWithPath: path).standardizedFileURL.path) || ways.contains(ObligationArticle.place(URL(fileURLWithPath: path))) }
        let parts = path.split(separator: "/").filter { $0 != "." }
        let tail = parts.lastIndex(of: "..").map { Array(parts[($0 + 1)...]) } ?? parts
        return !tail.isEmpty && ways.contains { $0.hasSuffix("/" + tail.joined(separator: "/")) }
    }

    /// The files of the article that a message names: by the path as the command was given it, or, when none is
    /// named so, by the name of the file.
    func named(in message: String) -> [File] {
        let whole = files.filter { message.contains($0.shown) }
        return whole.isEmpty ? files.filter { message.contains(PythonText.parts($0.shown).last ?? $0.shown) } : whole
    }

    /// Every file of the article that is there.
    var files: [File] { [ledger, meta, structure, discourse, records].compactMap { $0 } + tree.map(\.file) }

    /// The files of one kind that are there, and what each is.
    func files(_ need: ObligationChecks.Need) -> ([File], String) {
        switch need {
        case .ledger: ([ledger], "the ledger")
        case .meta: ([meta].compactMap { $0 }, "the ledger's metadata")
        case .structure: ([structure].compactMap { $0 }, "the structure file")
        case .discourse: ([discourse].compactMap { $0 }, "the discourse file")
        case .records: ([records].compactMap { $0 }, "the verification records")
        case .main: ([tree[0].file], "the main file")
        case .tree: (tree.map(\.file), "a file of the manuscript")
        }
    }

    // MARK: - What a contradiction is looked for with

    /// The groups of `propositions comparison-groups` without a limit on their size: a member of a large group
    /// has to have been compared with all of it, whatever limit the reading was prepared with.
    private static func comparisons(_ propositions: [SectionPlacement.Proposition]) -> [JSONKey: Comparison] {
        let found = ComparisonGroups.find(propositions, largest: .max)
        var partners: [Int: Set<Int>] = [:], unknown: [JSONKey: String] = [:]
        for group in found.listed { for member in group.members { partners[member, default: []].formUnion(group.members) } }
        for skipped in found.rule.skipped { unknown[JSONKey(skipped.unit)] = skipped.reason }
        // Without a field that cannot be read, a group that the proposition belongs to may be missing.
        for finding in found.rule.findings { unknown[JSONKey(finding.unit)] = finding.message }
        var comparisons: [JSONKey: Comparison] = [:]
        for (place, unit) in found.units.enumerated() {
            let key = JSONKey(unit)
            if let why = unknown[key] {
                comparisons[key] = .unknown(why)
            } else {
                comparisons[key] = partners[place].map { .with($0.subtracting([place]).sorted().map { propositions[$0].id }) } ?? .nothing
            }
        }
        return comparisons
    }

    func comparison(of row: Row) -> Comparison {
        guard let comparisons else { return .unknown(badIDs ?? "the ids of the ledger are not usable") }
        return comparisons[JSONKey(row.name)] ?? .unknown("it is no proposition of the ledger")
    }

    // MARK: - Applicability

    /// The value of the key for a proposition, or for the article when `row` is nil.
    func value(_ key: String, _ row: Row?) -> Value {
        guard let row, key != "profile" else {
            return switch profile {
            case .empirical: .read(["empirical"])
            case .byDefault: .read(["default"])
            case let .unreadable(why): .unreadable("profile: \(why)")
            }
        }
        switch key {
        case "claim_type": return word(key, row, \.claimTypes)
        case "evidence_class": return word(key, row, \.evidenceClasses)
        case "cites":
            guard let cites = row.value["cites"] else { return .read(["absent"]) }
            guard let items = cites.array else { return .unreadable("cites: it is there and is not a list") }
            return .read([items.isEmpty ? "absent" : "present"])
        case "opens":
            if let why = whyNoSidecar(row) { return .unreadable("opens: \(why)") }
            guard case let .records(records) = sidecar else {
                guard case let .unreadable(why) = sidecar else { return .unreadable("opens") }
                return .unreadable("opens: \(why)")
            }
            let own = records[JSONKey(row.value["id"]?.string ?? "")] ?? []
            guard own.count == 1 else { return .unreadable("opens: it has \(own.isEmpty ? "no discourse record" : "\(own.count) discourse records")") }
            guard let kinds = SectionPlacement.kinds(opens: own[0]["opens"]) else {
                return .unreadable("opens: that of its discourse record is not a list of commitments")
            }
            return .read(kinds.map(\.kind))
        default:
            if let why = whyNoSidecar(row) { return .unreadable("section_role: \(why)") }
            switch roles {
            case let .failure(failure): return .unreadable("section_role: \(failure.message)")
            case let .success(roles): return roles[row.line].map { .read([$0]) } ?? .unreadable("section_role: it is in no section")
            }
        }
    }

    /// A field with a vocabulary. When the profile cannot be read, a value of either profile can.
    private func word(_ key: String, _ row: Row, _ values: (LedgerVocabulary.Profile) -> [String]) -> Value {
        guard let field = row.value[key] else { return .unreadable("\(key): the ledger does not give it") }
        var allowed = LedgerVocabulary.profiles
        switch profile {
        case .empirical: allowed.removeAll { $0.name != "empirical" }
        case .byDefault: allowed.removeAll { $0.name != "default" }
        case .unreadable: break
        }
        guard let word = field.string, allowed.contains(where: { values($0).contains(word) }) else {
            return .unreadable("\(key): \(PythonText.repr(field)) is not one of the profile's")
        }
        return .read([word])
    }

    private func whyNoSidecar(_ row: Row) -> String? {
        if let badIDs { return badIDs }
        return row.value.has("retired") ? "its ledger entry has a `retired` key that is no well-formed block, and the sidecars pass over it" : nil
    }

    /// A value that can be read and is not in the list decides before one that cannot be read.
    func application(of entry: ObligationTable.Entry, to row: Row?) -> Application {
        var unknown: [String] = []
        for (key, admitted) in entry.applies {
            switch value(key, row) {
            case let .read(values): if !values.contains(where: admitted.contains) { return .doesNot }
            case let .unreadable(why): unknown.append(why)
            }
        }
        return unknown.isEmpty ? .applies : .unknown(unknown.joined(separator: "; "))
    }

    // MARK: - The body of the manuscript

    /// The lines of a file of the tree that hold text of the body, from 1: between `\begin{document}` and
    /// `\end{document}` in the main file, and every line of another file.
    func body(_ index: Int) -> Set<Int> {
        let lines = tree[index].lines
        var first = 1, last = lines.count
        if index == 0 {
            var environment: String?
            let visible = lines.map { LatexLine.visible(LatexLine.maskingLiteralText($0), environment: &environment).joined(separator: " ") }
            /// The line of the command, or the one beyond it when the line holds nothing else.
            func bound(_ command: String, _ beyond: Int) -> Int? {
                visible.firstIndex { PythonText.contains($0, command) }.map { PythonText.stripped(lines[$0]) == command ? $0 + 1 + beyond : $0 + 1 }
            }
            first = bound("\\begin{document}", 1) ?? first
            last = bound("\\end{document}", -1) ?? last
        }
        return Set(lines.indices.map { $0 + 1 }.filter { $0 >= first && $0 <= last && !PythonText.stripped(lines[$0 - 1]).isEmpty })
    }
}
