import Foundation

/// Two obligations that hold in one kind of section: a discussion opens no new hypothesis, and
/// a method section does not interpret results (specification `section-placement`).
///
/// What can be read, and when, is what `docs/OBLIGATIONS.md` states for the keys
/// `section_role`, `opens`, `claim_type` and `profile`. A value that cannot be read is reported
/// as not checked, never taken as fulfilled.
public enum SectionPlacement {
    struct Failure: Error { let message: String }

    // These three are the vocabularies of the two Python validators; a test compares them.
    static let empiricalClaimTypes: Set<String> = [
        "axiom", "definition", "hypothesis", "claim", "case_split", "display_equation", "restatement", "commentary",
        "example", "connective", "reference", "scope_qualifier", "result", "interpretation",
    ]
    static let commitmentKinds: Set<String> = [
        "question", "aim", "hypothesis", "plan", "announcement", "setup", "future_work",
    ]
    static let sectionRoles: Set<String> = [
        "abstract", "introduction", "background", "formal_setup", "method", "results", "proofs", "discussion",
        "conclusion", "appendix",
    ]

    /// One line of the ledger that holds a proposition.
    struct Proposition {
        let id: String
        let value: JSONValue
        /// The line of the ledger, from 1.
        let line: Int

        /// Live as the structure validator has it: no `retired` key, whatever the key holds.
        var isLive: Bool { !value.has("retired") }

        /// Whether the `retired` block retires the proposition for the ledger validator too.
        var retiredIsWellFormed: Bool { Ledger.retires(value["retired"]) }

        /// The proposition as a message names it.
        var name: String {
            "\(CiteOrder.visible(id)) (\(value["location"]?.string.map(CiteOrder.visible) ?? "no location"))"
        }
    }

    struct Section {
        let id: String
        let role: String
        /// The place of its first proposition among the live ones, from 0.
        let start: Int
    }

    /// What a discourse sidecar says, or why nothing in it can be read.
    enum Discourse {
        case records([JSONKey: [JSONValue]])
        case unreadable(String)
    }

    /// Whether the ledger's `claim_type` can say that a proposition interprets a result.
    enum Profile {
        case empirical
        case byDefault
        case unreadable(String)
    }

    // MARK: - Reading

    /// Every proposition of the ledger, or a failure when its ids are not usable.
    static func propositions(ledger text: String) throws -> [Proposition] {
        var found: [Proposition] = []
        var live: [JSONKey: Int] = [:]
        for (number, value) in try objects(text, file: "the ledger", comments: true) {
            guard let id = value["id"]?.nonEmptyString else {
                throw Failure(message: "the ledger, line \(number): no id that is a non-empty string")
            }
            let proposition = Proposition(id: id, value: value, line: number)
            if proposition.isLive, let earlier = live.updateValue(number, forKey: JSONKey(id)) {
                throw Failure(message: "the ledger, line \(number): the id \(CiteOrder.visible(id)) is also that of line \(earlier)")
            }
            found.append(proposition)
        }
        return found
    }

    /// The objects of a file with one JSON object per line, with their line numbers.
    static func objects(_ text: String, file: String, comments: Bool) throws -> [(Int, JSONValue)] {
        let lines = text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        return try lines.enumerated().compactMap { index, line in
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty || (comments && trimmed.hasPrefix("//")) { return nil }
            guard let value = try? JSONValue.parse(trimmed), value.isObject else {
                throw Failure(message: "\(file), line \(index + 1): not a JSON object")
            }
            return (index + 1, value)
        }
    }

    /// The section list, or a failure in each of the eleven cases of `docs/OBLIGATIONS.md`.
    static func sections(structure text: String, live: [Proposition]) throws -> [Section] {
        guard let structure = try? JSONValue.parse(text), structure.isObject else {
            throw Failure(message: "the structure file is not a JSON object")
        }
        guard structure["structure_version"]?.string == "2.0" else {
            throw Failure(message: "the structure file does not have the structure version 2.0")
        }
        guard let items = structure["sections"]?.array, !items.isEmpty else {
            throw Failure(message: "the structure file has no list of sections")
        }
        guard !live.isEmpty else { throw Failure(message: "the ledger has no live proposition") }
        let places = Dictionary(uniqueKeysWithValues: live.enumerated().map { (JSONKey($1.id), $0) })
        var plan: [Section] = []
        var ids: Set<JSONKey> = []
        for (index, item) in items.enumerated() {
            func fail(_ what: String) -> Failure { Failure(message: "section \(index + 1) of the structure file \(what)") }
            guard item.isObject else { throw fail("is not an object") }
            guard let id = item["id"]?.nonEmptyString else { throw fail("has no id that is a non-empty string") }
            guard ids.insert(JSONKey(id)).inserted else { throw fail("has the id of an earlier one") }
            guard let heading = item["heading"]?.string,
                  !heading.unicodeScalars.allSatisfy(\.properties.isWhitespace) else { throw fail("has no heading") }
            guard let role = item["role"]?.string, sectionRoles.contains(role) else {
                throw fail("has a role that is not one of the vocabulary")
            }
            guard let first = item["first_prop"]?.string, let start = places[JSONKey(first)] else {
                throw fail("has a first_prop that is not the id of a live proposition")
            }
            if role == "abstract", index > 0 { throw fail("is an abstract and not the first section") }
            if let last = plan.last, start <= last.start { throw fail("does not start after the section before it") }
            if index == 0, start != 0 { throw fail("does not start at the first live proposition") }
            plan.append(Section(id: id, role: role, start: start))
        }
        return plan
    }

    /// The ids of the propositions of the abstract, none when the article has no such section, or a
    /// failure when the ledger's ids or the section list are not usable. `cite-order` reads them.
    static func abstract(structure text: String, ledger: String) throws -> Set<String> {
        let live = try propositions(ledger: ledger).filter(\.isLive)
        let plan = try sections(structure: text, live: live)
        // Only the first section can have this role.
        guard plan[0].role == "abstract" else { return [] }
        return Set(live[..<(plan.count > 1 ? plan[1].start : live.count)].map(\.id))
    }

    /// The profile that `_meta.json` declares; nil stands for a ledger without that file.
    static func profile(meta text: String?) -> Profile {
        guard let text else { return .byDefault }
        guard let meta = try? JSONValue.parse(text), meta.isObject else {
            return .unreadable("_meta.json is not a JSON object")
        }
        guard let declared = meta["profile"] else { return .byDefault }
        guard let name = declared.string, ["default", "empirical"].contains(name) else {
            return .unreadable("_meta.json declares a profile that is not one of the schema")
        }
        guard allowsProfile(meta["schema_version"]) else {
            return .unreadable("_meta.json declares a profile without a schema version of 1.7 or later")
        }
        return name == "empirical" ? .empirical : .byDefault
    }

    /// Whether a schema version is 1.7 or later, compared number by number, as `resolve_profile`
    /// of the ledger validator has it. A version written as a JSON number is the number it stands
    /// for: 1.10 is 1.1.
    private static func allowsProfile(_ version: JSONValue?) -> Bool {
        let text: String
        switch version {
        case let .string(written): text = written
        case let .number(number):
            let isWhole = number.literal.utf8.allSatisfy { (0x30...0x39).contains($0) }
            text = isWhole ? number.literal : Double(number.literal).map { "\($0)" } ?? ""
        default: return false
        }
        let numbers = text.split(separator: ".", omittingEmptySubsequences: false)
            .map { Int($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
        guard !numbers.contains(nil) else { return false }
        return !numbers.compactMap { $0 }.lexicographicallyPrecedes([1, 7])
    }

    static func discourse(_ text: String?) -> Discourse {
        guard let text else { return .unreadable("the discourse file is not there or cannot be read") }
        do {
            let records = try objects(text, file: "the discourse file", comments: false).map(\.1)
            return .records(Dictionary(grouping: records.filter { $0["prop_id"]?.string != nil }) {
                JSONKey($0["prop_id"]?.string ?? "")
            })
        } catch {
            return .unreadable((error as? Failure)?.message ?? "\(error)")
        }
    }

    /// The ids of the hypotheses that a list of commitments opens, or nil when an item is not one
    /// that the structure validator accepts.
    static func hypotheses(opens: JSONValue?) -> [String]? {
        guard let opens else { return [] }
        guard let items = opens.array else { return nil }
        var found: [String] = []
        for item in items {
            guard let id = item["id"]?.string, isCommitmentID(id),
                  let kind = item["kind"]?.string, commitmentKinds.contains(kind) else { return nil }
            if kind == "hypothesis" { found.append(id) }
        }
        return found
    }

    private static func isCommitmentID(_ text: String) -> Bool {
        let bytes = Array(text.utf8)
        let letterOrDigit = { (b: UInt8) in (0x61...0x7A).contains(b) || (0x30...0x39).contains(b) }
        guard let first = bytes.first, letterOrDigit(first), bytes.count <= 64 else { return false }
        return bytes.allSatisfy { letterOrDigit($0) || $0 == UInt8(ascii: "-") }
    }

    // MARK: - Checking

    struct Report {
        var warnings: [String] = []
        var unchecked: [String] = []
        var checkedDiscussion = 0
        var checkedMethod = 0
        var notChecked = 0
        /// Which propositions each rule examined and which it did not, for the report file (issue 68).
        var hypothesis = CheckReport.Rule("placement:hypothesis", unit: .proposition)
        var interpretation = CheckReport.Rule("placement:interpretation", unit: .proposition)

        mutating func skip(_ what: String, count: Int = 1) {
            unchecked.append("NOT CHECKED \(what)")
            notChecked += count
        }

        var lines: [String] {
            warnings + unchecked + [
                "placement: \(warnings.count) warning(s); \(checkedDiscussion) proposition(s) of discussion sections "
                    + "and \(checkedMethod) of method sections checked, \(notChecked) not checked",
            ]
        }
    }

    /// `profile` and `discourse` are read only when a section needs them.
    static func check(propositions: [Proposition], sections: [Section],
                      profile: () -> Profile, discourse: () -> Discourse) -> Report {
        let units = Dictionary(uniqueKeysWithValues: zip(propositions.map(\.line), CheckReport.names(of: propositions.map {
            ($0.line, $0.id, $0.retiredIsWellFormed)
        })))
        let live = propositions.filter(\.isLive)
        let needed = Set(sections.map(\.role))
        let declared = needed.contains("method") ? profile() : .byDefault
        let sidecar = needed.contains("discussion") ? discourse() : .records([:])
        var report = Report()
        var unreadDiscussion: [Proposition] = []
        var unreadMethod: [Proposition] = []
        for (index, section) in sections.enumerated() {
            let end = index + 1 < sections.count ? sections[index + 1].start : live.count
            for proposition in live[section.start..<end] {
                let unit = units[proposition.line]!
                if section.role != "discussion" { report.hypothesis.nothingToCompare.append(unit) }
                if section.role != "method" { report.interpretation.nothingToCompare.append(unit) }
                switch (section.role, sidecar, declared) {
                case ("discussion", .unreadable, _): unreadDiscussion.append(proposition)
                case let ("discussion", .records(records), _):
                    checkOpens(proposition, records: records[JSONKey(proposition.id)] ?? [], unit: unit, section: section, report: &report)
                case ("method", _, .empirical): checkClaimType(proposition, unit: unit, section: section, report: &report)
                case ("method", _, .unreadable) where proposition.value["claim_type"]?.string == "interpretation":
                    checkClaimType(proposition, unit: unit, section: section, report: &report)
                case ("method", _, _): unreadMethod.append(proposition)
                default: break
                }
            }
        }
        func names(_ list: [Proposition]) -> String { list.map(\.name).joined(separator: ", ") }
        if !unreadDiscussion.isEmpty, case let .unreadable(reason) = sidecar {
            report.skip("placement:hypothesis: \(unreadDiscussion.count) proposition(s) of discussion sections: \(reason): "
                + names(unreadDiscussion), count: unreadDiscussion.count)
            report.hypothesis.skipped += unreadDiscussion.map { .init(units[$0.line]!, reason) }
        }
        if !unreadMethod.isEmpty {
            var reason = "the ledger's profile is default, which has no claim type for an interpretation"
            if case let .unreadable(why) = declared { reason = "the ledger's profile cannot be read (\(why))" }
            report.skip("placement:interpretation: \(unreadMethod.count) proposition(s) of method sections: \(reason); "
                + "read them: \(names(unreadMethod))", count: unreadMethod.count)
            report.interpretation.skipped += unreadMethod.map { .init(units[$0.line]!, reason) }
        }
        for proposition in propositions where !proposition.isLive {
            var reason = "it is retired"
            if !proposition.retiredIsWellFormed {
                reason = "its retired block is not well formed, so its section cannot be read"
                report.skip("placement: \(proposition.name): \(reason)")
            }
            report.hypothesis.skipped.append(.init(units[proposition.line]!, reason))
            report.interpretation.skipped.append(.init(units[proposition.line]!, reason))
        }
        return report
    }

    private static func checkOpens(_ proposition: Proposition, records: [JSONValue], unit: String, section: Section, report: inout Report) {
        guard records.count == 1 else {
            let what = records.isEmpty ? "it has no discourse record" : "it has \(records.count) discourse records"
            report.hypothesis.skipped.append(.init(unit, what))
            return report.skip("placement:hypothesis: \(proposition.name): \(what)")
        }
        guard let opened = hypotheses(opens: records[0]["opens"]) else {
            let what = "the opens of its discourse record is not a list of commitments"
            report.hypothesis.skipped.append(.init(unit, what))
            return report.skip("placement:hypothesis: \(proposition.name): \(what)")
        }
        report.checkedDiscussion += 1
        report.hypothesis.examined.append(unit)
        guard !opened.isEmpty else { return }
        report.warnings.append("WARN placement:hypothesis: \(proposition.name) in the discussion section "
            + "\(CiteOrder.visible(section.id)) opens the hypothesis \(opened.joined(separator: ", "))")
        report.hypothesis.findings.append(.init(unit, "warning", "in the discussion section \(section.id) it opens the hypothesis "
            + opened.joined(separator: ", ")))
    }

    private static func checkClaimType(_ proposition: Proposition, unit: String, section: Section, report: inout Report) {
        guard let type = proposition.value["claim_type"]?.string, empiricalClaimTypes.contains(type) else {
            let what = "its claim_type is not a value of the empirical profile"
            report.interpretation.skipped.append(.init(unit, what))
            return report.skip("placement:interpretation: \(proposition.name): \(what)")
        }
        report.checkedMethod += 1
        report.interpretation.examined.append(unit)
        guard type == "interpretation" else { return }
        report.warnings.append("WARN placement:interpretation: \(proposition.name) in the method section "
            + "\(CiteOrder.visible(section.id)) has the claim type interpretation")
        report.interpretation.findings.append(.init(unit, "warning", "in the method section \(section.id) it has the claim type interpretation"))
    }
}

/// `propositions placement`.
public enum SectionPlacementRun {
    public static func run(jsonl: String, structure: String?, discourse: String?, report path: String? = nil,
                           workingDirectory: URL) -> CommandResult {
        let files = FilesRead()
        let (result, report) = judge(jsonl: jsonl, structure: structure, discourse: discourse, files: files,
                                     workingDirectory: workingDirectory)
        let rules = ["placement:hypothesis", "placement:interpretation"].map { ($0, CheckReport.Unit.proposition) }
        return result.reporting(report ?? .stopped("placement", rules: rules, reason: result.reason),
                                to: path, workingDirectory: workingDirectory, inputs: files.asked)
    }

    /// The result, and what was judged; no report when the run stopped before that.
    ///
    /// A byte-order mark is kept, so that the JSON reader refuses it as the validators do.
    private static func judge(jsonl: String, structure: String?, discourse: String?, files: FilesRead,
                              workingDirectory: URL) -> (CommandResult, CheckReport?) {
        func resolve(_ path: String) -> URL {
            path.hasPrefix("/") ? URL(fileURLWithPath: path) : workingDirectory.appendingPathComponent(path)
        }
        let ledger = resolve(jsonl)
        func beside(_ given: String?, _ name: String) -> URL {
            given.map(resolve) ?? ledger.deletingLastPathComponent().appendingPathComponent(name)
        }
        func refuse(_ message: String) -> (CommandResult, CheckReport?) {
            (CommandResult(stderr: ["error: \(message)"], exitCode: 2), nil)
        }
        let structureFile = beside(structure, "structure.json")
        let meta = beside(nil, "_meta.json")
        guard let ledgerText = files.text(ledger) else {
            return refuse("cannot read the ledger \(CiteOrder.visible(jsonl))")
        }
        guard let structureText = files.text(structureFile) else {
            return refuse("cannot read the structure file \(CiteOrder.visible(structure ?? structureFile.lastPathComponent))")
        }
        do {
            let propositions = try SectionPlacement.propositions(ledger: ledgerText)
            let sections = try SectionPlacement.sections(structure: structureText, live: propositions.filter(\.isLive))
            let report = SectionPlacement.check(
                propositions: propositions, sections: sections,
                profile: {
                    guard FileManager.default.fileExists(atPath: meta.path) else { return .byDefault }
                    guard let text = files.text(meta) else {
                        return .unreadable("_meta.json cannot be read")
                    }
                    return SectionPlacement.profile(meta: text)
                },
                discourse: {
                    SectionPlacement.discourse(files.text(beside(discourse, "discourse.jsonl")))
                })
            // The files that a section called for: the others were not read.
            let named = [(jsonl, ledger)] + [(structure, "structure.json"), (nil, "_meta.json"), (discourse, "discourse.jsonl")].map { given, name in
                (given ?? FilesRead.beside(jsonl, name), beside(given, name))
            }
            let inputs = files.inputs(named.filter { files.asked.contains($0.1) })
            return (CommandResult(stdout: report.lines, exitCode: report.notChecked == 0 ? 0 : 1),
                    CheckReport(command: "placement", inputs: inputs, rules: [report.hypothesis, report.interpretation]))
        } catch let failure as SectionPlacement.Failure {
            return refuse(failure.message)
        } catch {
            return refuse("\(error)")
        }
    }
}
