import Foundation

extension CheckReport {
    struct Unreadable: Error { let reason: String }

    /// Reads a report that `json` wrote. What is not in the form it has is refused.
    init(reading data: Data) throws {
        guard let text = FilesRead.text(data), let value = try? JSONValue.parse(text), value.isObject else { throw Unreadable(reason: "it is not a JSON object") }
        guard let version = value["report"], version == PythonFiles.number(1), value["tool"]?.string == "propositions",
              let command = value["command"]?.string, let mode = value["mode"]?.members,
              let inputs = value["inputs"]?.array, let rules = value["rules"]?.array else {
            throw Unreadable(reason: "it is no report, version 1, of `propositions`")
        }
        func word(_ value: JSONValue?, _ what: String) throws -> String {
            guard let text = value?.string else { throw Unreadable(reason: "\(what) is not a string") }
            return text
        }
        func list(_ rule: JSONValue, _ key: String) throws -> [JSONValue] {
            guard let items = rule[key]?.array else { throw Unreadable(reason: "a rule has no list `\(key)`") }
            return items
        }
        self.init(command: command,
                  mode: Dictionary(try mode.map { ($0.key, try word($0.value, "a value of `mode`")) }, uniquingKeysWith: { $1 }),
                  inputs: try inputs.map { Input(path: try word($0["path"], "the path of an input"), sha256: try word($0["sha256"], "the digest of an input")) },
                  rules: try rules.map { item in
                      guard let unit = Unit(rawValue: try word(item["unit"], "the unit of a rule")) else { throw Unreadable(reason: "a rule has a unit that is not known") }
                      var rule = Rule(try word(item["id"], "the id of a rule"), unit: unit)
                      rule.examined = try list(item, "examined").map { try word($0, "a unit") }
                      rule.nothingToCompare = try list(item, "nothing_to_compare").map { try word($0, "a unit") }
                      rule.skipped = try list(item, "skipped").map { Skipped(try word($0["unit"], "a unit"), try word($0["reason"], "a reason")) }
                      rule.findings = try list(item, "findings").map {
                          let severity = try word($0["severity"], "a severity")
                          guard ["error", "warning", "info"].contains(severity) else { throw Unreadable(reason: "a finding has the severity \(severity)") }
                          return Finding(try word($0["unit"], "a unit"), severity, try word($0["message"], "a message"))
                      }
                      rule.scope = try item["scope"]?.array?.map { try word($0, "a phrase of a scope") } ?? []
                      rule.notRun = try item["not_run"].map { try word($0, "not_run") }
                      return rule
                  })
        self.version = try word(value["version"], "the version of the tool")
        if let problem = problems.first { throw Unreadable(reason: problem) }
    }
}

/// The reports that the command was given, and which of them are about the article as it is now.
struct ObligationReports {
    struct Given {
        let path: String
        let report: CheckReport
        /// Why it does not count, or nil.
        let problem: String?
        /// The files that it judged, by the place each path leads to.
        let places: [String]
    }

    /// What the reports that count say of one rule on one kind of unit.
    struct Result {
        let rule: String
        let unit: CheckReport.Unit
        /// Why it did not run; nil when it did, in one of the reports.
        var notRun: String?
        /// The units that it looked at, those with nothing to compare among them unless the rule left something unread.
        var looked: Set<JSONKey> = []
        /// The units that no report looked at, with the reason, in order.
        var skipped: [CheckReport.Skipped] = []
        /// Each finding once.
        var findings: [CheckReport.Finding] = []
    }

    let given: [Given]

    /// `vocabulary` is the file of moves and paragraph types beside the table.
    init(_ reports: [(path: String, report: CheckReport)], article: ObligationArticle, vocabulary: Data?, codeRoot: String?, manuscriptRoot: String,
         files: FilesRead, workingDirectory: URL) {
        let vocabulary = vocabulary.map(CheckReport.digest)
        given = reports.map { path, report in
            let places = report.inputs.map { ObligationArticle.place(PythonFiles.url($0.path, workingDirectory)) }
            let problem = ObligationReports.problem(report, places, article, vocabulary: vocabulary, codeRoot: codeRoot, manuscriptRoot: manuscriptRoot, files: files,
                                                    workingDirectory: workingDirectory)
            return Given(path: path, report: report, problem: problem, places: places)
        }
    }

    /// The first reason for which a report does not count.
    private static func problem(_ report: CheckReport, _ places: [String], _ article: ObligationArticle, vocabulary: String?, codeRoot: String?, manuscriptRoot: String,
                                files: FilesRead, workingDirectory: URL) -> String? {
        guard let command = ObligationChecks.commands.first(where: { $0.name == report.command }) else {
            return "no entry of the table is decided by this command"
        }
        // A rule of an earlier version may have asked for less, or have read less.
        if report.version != PropositionsVersion.current {
            return "version \(CiteOrder.visible(report.version)) of the tool wrote it, and this is \(PropositionsVersion.current): run the check again"
        }
        if report.inputs.isEmpty { return "the run stopped before it judged anything: \(report.rules.lazy.compactMap(\.notRun).first ?? "it lists no file")" }
        if let key = report.mode.keys.sorted().first(where: { !command.modes.contains($0) }) {
            return "it ran with `\(key)`, which changes what a rule asks for"
        }
        for input in report.inputs {
            let shown = CiteOrder.visible(input.path)
            guard let data = files.data(PythonFiles.url(input.path, workingDirectory)) else {
                return "it judged \(shown), which cannot be read from this directory"
            }
            if CheckReport.digest(data) != input.sha256 { return "\(shown) has changed since" }
        }
        // The files are the article's own by their place. A copy with the same bytes has other files beside it:
        // another bibliography, other artifacts.
        let judged = Set(places), copies = Set(report.inputs.map(\.sha256))
        for need in command.needs {
            let needed: [ObligationArticle.File], what: String
            switch need {
            case .ledger: (needed, what) = ([article.ledger], "the ledger")
            // Without the metadata the rules that go by the schema version and the profile do not run as they should.
            case .meta: (needed, what) = (article.meta.map { [$0] } ?? [], "the ledger's metadata")
            case .structure: (needed, what) = (article.structure.map { [$0] } ?? [], "the structure file")
            case .discourse: (needed, what) = (article.discourse.map { [$0] } ?? [], "the discourse file")
            case .records: (needed, what) = (article.records.map { [$0] } ?? [], "the verification records")
            case .main: (needed, what) = ([article.tree[0].file], "the main file")
            case .tree: (needed, what) = (article.tree.map(\.file), "a file of the manuscript")
            }
            if needed.isEmpty, need != .meta { return "the article has no such file now: \(what)" }
            if let file = needed.first(where: { !judged.contains($0.place) }) {
                return copies.contains(file.sha256) ? "it judged a copy of \(CiteOrder.visible(file.shown)), \(what), and not the file itself"
                    : "it did not judge \(CiteOrder.visible(file.shown)), \(what)"
            }
        }
        let own = Set(article.files.map(\.place)), others = zip(report.inputs, places).filter { !own.contains($0.1) }.map { $0.0 }
        if !command.readsOthers, let other = others.first { return "it judged \(CiteOrder.visible(other.path)), which is no file of this article" }
        // S9 judges by the vocabulary, a file of the plugin like the table.
        if report.command == "validate structure", let other = others.first(where: { $0.sha256 != vocabulary }) {
            return "it judged \(CiteOrder.visible(other.path)), which is not the vocabulary beside the table"
        }
        // Without --main the coverage check takes the locations of the ledger from the directory of the file it reads.
        if report.command == "validate coverage" {
            let main = article.tree[0].file, texts = Set(article.tree.map(\.file.place))
            let from = report.mode["main"].map { ObligationArticle.place(PythonFiles.url($0, workingDirectory)) } ?? places.first { texts.contains($0) }
            if from != main.place { return "it did not take \(CiteOrder.visible(main.shown)) for the main file, which --main names" }
        }
        if report.command == "audit code" {
            // A script or a document that is new changes no file that the report lists.
            guard let codeRoot else { return "whether it read all the code can only be told with --code-root" }
            func isNamed(_ path: String) -> Bool { path.hasSuffix(".py") || path.hasSuffix(".md") }
            let found = Set(AuditCode.found(manuscript: PythonText.path(manuscriptRoot), code: PythonText.path(codeRoot),
                                            workingDirectory: workingDirectory, read: files).map { ObligationArticle.place(URL(fileURLWithPath: $0)) })
            let listed = report.rules.filter { $0.id == "R3/files" }.flatMap { $0.examined + $0.nothingToCompare + $0.skipped.map(\.unit) }
                .filter(isNamed).map { ObligationArticle.place(PythonFiles.url($0, workingDirectory)) }
            if let new = found.subtracting(listed).sorted().first { return "it did not read \(CiteOrder.visible(new)), which is there now" }
            if let other = Set(listed).subtracting(found).sorted().first { return "it read \(CiteOrder.visible(other)), which is not under the directories given" }
        }
        return nil
    }

    func counting(_ command: String) -> [Given] { given.filter { $0.report.command == command && $0.problem == nil } }

    /// Why nothing is known from a command, for the units of its checks.
    func absence(of command: String) -> String {
        if !counting(command).isEmpty { return "the report of `propositions \(command)` that counts does not have the rule" }
        let refused = given.filter { $0.report.command == command }.compactMap { item in item.problem.map { "\(CiteOrder.visible(item.path)): \($0)" } }
        return refused.isEmpty ? "no report of `propositions \(command)` was given" : "no report of `propositions \(command)` counts: \(refused.joined(separator: "; "))"
    }

    /// The rules of a check over all the reports that count. A unit that one of them looked at is looked at,
    /// and a finding of any of them counts.
    func results(_ check: ObligationChecks.Check) -> [Result] {
        var results: [Result] = []
        let blocks = counting(check.command).flatMap(\.report.rules).filter { check.rules.contains($0.id) }
        for block in blocks {
            guard !results.contains(where: { $0.rule == block.id && $0.unit == block.unit }) else { continue }
            let same = blocks.filter { $0.id == block.id && $0.unit == block.unit }, ran = same.filter { $0.notRun == nil }
            var result = Result(rule: block.id, unit: block.unit)
            if ran.isEmpty { result.notRun = same[0].notRun }
            /// Why nothing to compare does not settle a unit: what the rule did not read could hold something.
            func unread(_ rule: CheckReport.Rule) -> String? { rule.scope.first { $0.hasPrefix("not read") } }
            result.looked = Set(ran.flatMap { $0.examined + (unread($0) == nil ? $0.nothingToCompare : []) }.map { JSONKey($0) })
            var seen: Set<[JSONKey]> = []
            let open = ran.flatMap { rule in unread(rule).map { why in rule.nothingToCompare.map { CheckReport.Skipped($0, "nothing to compare in what was read; \(why)") } } ?? [] }
            result.skipped = (ran.flatMap(\.skipped) + open).filter { !result.looked.contains(JSONKey($0.unit)) && seen.insert([JSONKey($0.unit)]).inserted }
            result.findings = ran.flatMap(\.findings).filter { seen.insert([$0.unit, $0.severity, $0.message].map { JSONKey($0) }).inserted }
            results.append(result)
        }
        return results
    }
}
