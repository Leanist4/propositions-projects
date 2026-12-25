import Foundation

/// The outcome of each entry of the obligations table for each unit (issue 71, specification
/// `obligation-outcomes`): what the reports of the checks and the verification records say about the article
/// as it is now.
///
/// `unverified` is what remains: every path that does not show one of the other three ends there.
struct ObligationOutcomes {
    enum Outcome: String, CaseIterable { case notApplicable = "not_applicable", passed, failed, unverified }

    /// A finding under the entry it counts for.
    struct Noted {
        enum State: String {
            case against, notJudged = "not_judged", judgedAgainst = "judged_against", judgedAllowed = "judged_allowed", information, allowed
        }
        let finding: CheckReport.Finding
        let state: State
        /// The lines of the records that judge it. While it is not judged, those of the ones that found it right in
        /// an earlier version, which nothing on the present one answers.
        let judgedBy: [Int]
    }

    struct Decision {
        /// The name of the proposition, or `article`.
        let unit: String
        let outcome: Outcome
        /// Why it is failed or unverified; empty otherwise.
        let reasons: [String]
        let findings: [Noted]
    }

    struct Decided {
        let entry: ObligationTable.Entry
        let decisions: [Decision]
        func units(_ outcome: Outcome) -> [Decision] { decisions.filter { $0.outcome == outcome } }
    }

    let article: ObligationArticle
    let reports: ObligationReports
    let entries: [Decided]

    init(table: ObligationTable, article: ObligationArticle, reports: ObligationReports) {
        let rules = Rules(article: article, reports: reports)
        self.article = article
        self.reports = reports
        entries = table.entries.map { Decided(entry: $0, decisions: rules.decide($0)) }
    }

    func count(_ outcome: Outcome) -> Int { entries.reduce(0) { $0 + $1.units(outcome).count } }

    /// Every entry is passed or does not apply, for every unit.
    var isSound: Bool { count(.failed) == 0 && count(.unverified) == 0 }

    /// While a precondition is failed or unverified, the outcomes of the obligations are not to be trusted.
    var preconditionsHold: Bool {
        entries.allSatisfy { !$0.entry.isPrecondition || $0.units(.failed).isEmpty && $0.units(.unverified).isEmpty }
    }
}

extension ObligationOutcomes {
    private struct Rules {
        let article: ObligationArticle
        let reports: ObligationReports
        private let rowsByName: [JSONKey: ObligationArticle.Row]
        /// The findings of the code pass that are about a name that the code defines, as `audit:R3` words them.
        private let ofDefinitions: Set<JSONKey>
        /// The lines of the `cross_model` records that name the model of a first reading.
        private let sameModel: Set<Int>

        init(article: ObligationArticle, reports: ObligationReports) {
            self.article = article
            self.reports = reports
            rowsByName = Dictionary(uniqueKeysWithValues: article.rows.map { (JSONKey($0.name), $0) })
            ofDefinitions = Set(reports.counting("audit code").flatMap(\.report.rules).filter { $0.id == "R3/definitions" }
                .flatMap(\.findings).map { JSONKey("\($0.unit): \($0.message)") })
            sameModel = Set(article.verdicts?.sameModel.map(\.line) ?? [])
        }

        func decide(_ entry: ObligationTable.Entry) -> [Decision] {
            entry.unit == .article ? [decideArticle(entry)] : decidePropositions(entry)
        }

        // MARK: What the table decides by itself

        /// The outcome that needs no check: the first rule that fits.
        private func byTable(_ entry: ObligationTable.Entry, _ row: ObligationArticle.Row?) -> (Outcome, String)? {
            switch article.application(of: entry, to: row) {
            case .doesNot: return (.notApplicable, "")
            case let .unknown(why): return (.unverified, "whether the entry applies cannot be read: \(why)")
            case .applies: return entry.check == nil ? (.unverified, "no check yet (#\(entry.owner ?? 0))") : nil
            }
        }

        // MARK: Findings

        /// A finding of a check and what it is on: a proposition of the ledger, or something else.
        private struct Placed {
            let located: ObligationChecks.Located
            let row: ObligationArticle.Row?
        }

        private func placed(_ result: ObligationReports.Result) -> [Placed] {
            result.findings.map { finding in
                let row = result.unit == .proposition ? rowsByName[JSONKey(finding.unit)] : nil
                return Placed(located: .init(rule: result.rule, unit: result.unit, finding: finding, retirement: row?.retirement,
                                             isOfDefinition: result.rule == "R3" && ofDefinitions.contains(JSONKey(finding.message))), row: row)
            }
        }

        /// The findings that count for the entry: those it takes, and those that no entry of the check takes.
        private func counts(_ placed: Placed, for entry: ObligationTable.Entry) -> Bool {
            guard let route = ObligationChecks.route(entry), !placed.located.isUnread else { return true }
            func takes(_ route: ObligationChecks.Route) -> Bool {
                (route.rules?.contains(placed.located.rule) ?? true) && (route.units?.contains(placed.located.unit) ?? true) && route.takes(placed.located)
            }
            return takes(route) || !ObligationChecks.routes.contains { $0.check == route.check && takes($0) }
        }

        private func weigh(_ placed: Placed, under entry: ObligationTable.Entry) -> Noted {
            let check = entry.check!, finding = placed.located.finding
            func noted(_ state: Noted.State, _ lines: [Int] = []) -> Noted { Noted(finding: finding, state: state, judgedBy: lines) }
            if ObligationChecks.isReviewed(placed.located, under: entry) { return noted(.information) }
            switch ObligationChecks.weight(check, finding.severity) {
            case .none: return noted(.allowed)
            case .against: return noted(.against)
            case .toJudge:
                // A finding on a proposition is judged by a record on that proposition. The other units have no
                // records, so there the record says what it judges by the words of the finding alone.
                let isOfProposition = placed.located.unit == .proposition
                guard !isOfProposition || placed.row?.hasOwnID == true else { return noted(.notJudged) }
                return judged(finding, check: check, on: isOfProposition ? finding.unit : nil, files: article.named(in: finding.message), noted)
            }
        }

        /// The judgement of a warning. An unfavourable one that counts decides; a favourable one has to show
        /// that it was made on the present version, and a model's has to be shared by another model.
        /// `files` are those of the article that the finding names: a judgement that is not about a proposition has to
        /// have read them, so that a change of one takes it away.
        private func judged(_ finding: CheckReport.Finding, check: String, on id: String?, files: [ObligationArticle.File],
                            _ noted: (Noted.State, [Int]) -> Noted) -> Noted {
            guard let outcome = article.verdicts else { return noted(.notJudged, []) }
            let about = outcome.verdicts.filter { verdict in
                guard let judges = verdict.judges, JSONKey(judges.check) == JSONKey(check), JSONKey(judges.finding) == JSONKey(finding.message) else { return false }
                return id.map { JSONKey($0) == JSONKey(verdict.propID) } ?? true
            }
            let against = about.filter(\.isAgainst).flatMap(\.records).map(\.line)
            if !against.isEmpty { return noted(.judgedAgainst, against.sorted()) }
            // Nor is it allowed while one against it is out of date and no judgement that read the same things stands instead.
            let unanswered = about.flatMap(\.outdated).map(\.line)
            if !unanswered.isEmpty { return noted(.notJudged, unanswered.sorted()) }
            // A line that cannot be read may hold a judgement against it.
            guard outcome.broken[nil] == nil, id.map({ outcome.broken[JSONKey($0)] == nil }) ?? outcome.broken.isEmpty else { return noted(.notJudged, []) }
            func favourable(_ method: String) -> [VerificationRecord] {
                about.filter { $0.method == method && $0.status == "supported" }.flatMap(\.records).filter { record in
                    guard outcome.currency[record.line] == .current else { return false }
                    if id != nil { return true }
                    let read = Set(record.inputs.filter(\.isFile).map { article.place(ofInput: $0.ref) })
                    return !read.isEmpty && files.allSatisfy { read.contains($0.place) }
                }
            }
            let human = favourable("human")
            if !human.isEmpty { return noted(.judgedAllowed, human.map(\.line).sorted()) }
            if let (first, second) = pair(favourable("proofread"), favourable("cross_model")) { return noted(.judgedAllowed, [first, second].sorted()) }
            return noted(.notJudged, [])
        }

        /// The lines of a reading and of a second one by a model that made none of the first.
        private func pair(_ first: [VerificationRecord], _ second: [VerificationRecord]) -> (Int, Int)? {
            let models = Set(first.compactMap(\.model).map(ObligationOutcomes.modelKey))
            guard let one = first.first(where: { $0.model != nil }),
                  let other = second.first(where: { record in record.model.map { !models.contains(ObligationOutcomes.modelKey($0)) } ?? false }) else { return nil }
            return (one.line, other.line)
        }

        // MARK: Mechanical entries

        /// The outcome from the findings and, when none stands in the way, from whether the check looked.
        /// `unseen` says what it did not look at.
        private func decision(_ unit: String, _ noted: [Noted], unseen: [String]) -> Decision {
            func reasons(_ states: Set<Noted.State>, _ words: (Noted) -> String) -> [String] { noted.filter { states.contains($0.state) }.map(words) }
            let against = reasons([.against, .judgedAgainst]) { item in
                item.finding.message + (item.judgedBy.isEmpty ? "" : " (judged against it: records line \(ObligationOutcomes.list(item.judgedBy)))")
            }
            if !against.isEmpty { return Decision(unit: unit, outcome: .failed, reasons: against, findings: noted) }
            let open = reasons([.notJudged]) { item in
                "to be judged: \(item.finding.message)"
                    + (item.judgedBy.isEmpty ? "" : " (judged against it in an earlier version, and not answered: records line \(ObligationOutcomes.list(item.judgedBy)))")
            } + unseen
            return Decision(unit: unit, outcome: open.isEmpty ? .passed : .unverified, reasons: open, findings: noted)
        }

        /// The results that the entry goes by.
        private func results(_ entry: ObligationTable.Entry, _ check: ObligationChecks.Check) -> [ObligationReports.Result] {
            let route = ObligationChecks.route(entry)
            return reports.results(check).filter { (route?.rules?.contains($0.rule) ?? true) && (route?.units?.contains($0.unit) ?? true) }
        }

        private func decidePropositions(_ entry: ObligationTable.Entry) -> [Decision] {
            guard let id = entry.check, entry.methods == nil, let check = ObligationChecks.check(id) else {
                return article.rows.filter(\.isUnit).map { row in
                    if let (outcome, why) = byTable(entry, row) { return Decision(unit: row.name, outcome: outcome, reasons: why.isEmpty ? [] : [why], findings: []) }
                    return read(entry, row)
                }
            }
            let results = self.results(entry, check), own = results.filter { $0.unit == .proposition }
            let absence = own.isEmpty ? reports.absence(of: check.command) : own.compactMap(\.notRun).first.map { "the rule did not run: \($0)" }
            var findings: [JSONKey: [Noted]] = [:], elsewhere: [Noted] = []
            /// The messages on a proposition: a problem of a paragraph is reported on it and on its propositions.
            var said: Set<JSONKey> = []
            for item in own.flatMap(placed) where counts(item, for: entry) {
                if let row = item.row, row.isUnit, article.application(of: entry, to: row) != .doesNot {
                    findings[JSONKey(row.name), default: []].append(weigh(item, under: entry))
                    said.insert(JSONKey(item.located.finding.message))
                } else {
                    elsewhere.append(weigh(item, under: entry))
                }
            }
            let skipped = Dictionary(own.flatMap(\.skipped).map { (JSONKey($0.unit), $0.reason) }, uniquingKeysWith: { first, _ in first })
            var decisions = article.rows.filter(\.isUnit).map { row -> Decision in
                let key = JSONKey(row.name), noted = findings[key] ?? []
                if let (outcome, why) = byTable(entry, row) { return Decision(unit: row.name, outcome: outcome, reasons: why.isEmpty ? [] : [why], findings: noted) }
                if let absence { return Decision(unit: row.name, outcome: .unverified, reasons: [absence], findings: []) }
                let isLooked = own.allSatisfy { $0.looked.contains(key) }
                return decision(row.name, noted, unseen: isLooked ? [] : ["not checked: \(skipped[key] ?? "the report does not name it")"])
            }
            // What is on no proposition to which the entry applies counts for the article, as one unit more.
            var unseen = own.flatMap(\.skipped).filter { rowsByName[JSONKey($0.unit)] == nil }.map { "not checked: \($0.unit): \($0.reason)" }
            for result in results where result.unit != .proposition {
                if let why = result.notRun, absence == nil { unseen.append("not checked, by \(result.unit.rawValue): \(why)") }
                unseen += result.skipped.map { "not checked: \($0.unit): \($0.reason)" }
                elsewhere += placed(result).filter { item in
                    counts(item, for: entry) && !(result.unit == .paragraph && said.contains(JSONKey(item.located.finding.message)))
                }.map { weigh($0, under: entry) }
            }
            if !elsewhere.isEmpty || !unseen.isEmpty { decisions.append(decision(CheckReport.article, elsewhere, unseen: unseen)) }
            return decisions
        }

        private func decideArticle(_ entry: ObligationTable.Entry) -> Decision {
            func unverified(_ why: String) -> Decision { Decision(unit: CheckReport.article, outcome: .unverified, reasons: [why], findings: []) }
            if let (outcome, why) = byTable(entry, nil) { return Decision(unit: CheckReport.article, outcome: outcome, reasons: why.isEmpty ? [] : [why], findings: []) }
            guard entry.methods == nil, let id = entry.check, let check = ObligationChecks.check(id) else {
                return unverified("no verification record can be about the whole article")
            }
            let results = self.results(entry, check)
            if results.isEmpty { return unverified(reports.absence(of: check.command)) }
            // These two ask about the whole text, and a file that the tree does not hold is text that they did not see.
            let unfollowed = ["coverage:text", "ledger:R1.5"].contains(id) ? article.unfollowed.map { "not checked: \($0)" } : []
            if id == "coverage:text" { return coverage(entry, unfollowed: unfollowed) }
            var items: [Placed] = [], unseen = unfollowed, said: Set<[JSONKey]> = []
            for result in results {
                if let why = result.notRun { unseen.append("the rule did not run\(results.count > 1 ? ", by \(result.unit.rawValue)" : ""): \(why)") }
                items += placed(result).filter { item in
                    // A problem of a plan is reported on the article and on the entry of the plan.
                    counts(item, for: entry) && said.insert([item.located.finding.severity, item.located.finding.message].map { JSONKey($0) }
                        + (result.unit == .proposition || result.unit == .record ? [JSONKey(item.located.finding.unit)] : [])).inserted
                }
                // Of the propositions, an entry for the article asks about the retired ones alone (R1).
                unseen += result.skipped.filter { item in
                    result.unit != .proposition || rowsByName[JSONKey(item.unit)].map { $0.retirement != .none } ?? true
                }.map { "not checked: \($0.unit == CheckReport.article ? "" : $0.unit + ": ")\($0.reason)" }
                if result.unit == .article, result.notRun == nil, result.skipped.isEmpty, !result.looked.contains(JSONKey(CheckReport.article)) {
                    unseen.append("not checked: the report does not name the article")
                }
            }
            return decision(CheckReport.article, items.map { weigh($0, under: entry) }, unseen: unseen)
        }

        /// The coverage check judges the lines it was given of one file. The entry asks for every line of the body
        /// of every file, and for nothing outside the body.
        private func coverage(_ entry: ObligationTable.Entry, unfollowed: [String]) -> Decision {
            let runs = reports.counting("validate coverage"), files = article.tree.map(\.file)
            var looked = files.map { _ in Set<Int>() }, items: [Placed] = [], unseen = unfollowed
            let bodies = files.indices.map(article.body)
            for run in runs {
                guard let index = files.firstIndex(where: { run.places.contains($0.place) }) else { continue }
                for rule in run.report.rules where rule.id == "coverage:text" && rule.notRun == nil {
                    for unit in rule.examined + rule.nothingToCompare { looked[index].formUnion(ObligationOutcomes.lines(unit)) }
                    let inBody = rule.findings.filter { !bodies[index].isDisjoint(with: ObligationOutcomes.linesUncovered($0)) }
                    items += inBody.map { Placed(located: .init(rule: rule.id, unit: rule.unit, finding: $0, retirement: nil, isOfDefinition: false), row: nil) }
                }
            }
            for (index, file) in files.enumerated() {
                let missed = bodies[index].subtracting(looked[index]).sorted()
                guard let first = missed.first, let last = missed.last else { continue }
                unseen.append("not checked: \(CiteOrder.visible(file.shown)), \(missed.count) line(s) of its body from L\(first) to L\(last)")
            }
            var said: Set<JSONKey> = []
            return decision(CheckReport.article, items.filter { said.insert(JSONKey($0.located.finding.message)).inserted }.map { weigh($0, under: entry) }, unseen: unseen)
        }

        // MARK: Entries verified by methods

        /// The verdicts of the methods that the entry lists, by the readings that covered its check.
        private func read(_ entry: ObligationTable.Entry, _ row: ObligationArticle.Row) -> Decision {
            let check = entry.check!, methods = entry.methods!
            func decision(_ outcome: Outcome, _ reasons: [String] = []) -> Decision { Decision(unit: row.name, outcome: outcome, reasons: reasons, findings: []) }
            guard let outcome = article.verdicts else { return decision(.unverified, [article.noVerdicts]) }
            guard row.hasOwnID else { return decision(.unverified, ["its id does not single it out, so no record names it"]) }
            let own = outcome.verdicts.filter { verdict in
                verdict.judges == nil && JSONKey(verdict.propID) == JSONKey(row.name) && verdict.covers.contains(check) && methods.contains(verdict.method)
            }
            let against = own.filter(\.isAgainst)
            if !against.isEmpty {
                return decision(.failed, against.map { verdict in
                    "the \(verdict.method) reading of \(Reading.name(of: verdict.covers)) is \(verdict.status!): records line \(ObligationOutcomes.list(verdict.records.map(\.line)))"
                })
            }
            if let lines = outcome.broken[JSONKey(row.name)] ?? outcome.broken[nil] {
                return decision(.unverified, ["line \(ObligationOutcomes.list(lines)) of the records has an error and may hold a verdict on it"])
            }
            // One that is out of date does not fail the entry, and keeps it from passing until it is answered.
            var reasons = own.filter { !$0.outdated.isEmpty }.map { verdict in
                "the \(verdict.method) reading of \(Reading.name(of: verdict.covers)) was against an earlier version, and no verdict on the present one that read the same things stands instead: records line \(ObligationOutcomes.list(verdict.outdated.map(\.line)))"
            }
            var good: [String: [VerificationRecord]] = [:]
            for method in methods {
                let supported = own.filter { $0.method == method && $0.status == "supported" }.flatMap(\.records)
                if supported.isEmpty { reasons.append("no \(method) record that counts supports \(check)"); continue }
                var refused: [String] = []
                good[method] = supported.filter { record in
                    guard let why = problem(record, check, row, outcome, methods) else { return true }
                    refused.append("the \(method) record on line \(record.line) \(why)")
                    return false
                }
                if good[method]!.isEmpty { reasons += refused }
            }
            if reasons.isEmpty, methods.contains("proofread"), methods.contains("cross_model"), pair(good["proofread"]!, good["cross_model"]!) == nil {
                reasons.append("the cross_model record is not by another model than the proofread record")
            }
            return decision(reasons.isEmpty ? .passed : .unverified, reasons)
        }

        /// Why a favourable record does not settle the check, or nil.
        private func problem(_ record: VerificationRecord, _ check: String, _ row: ObligationArticle.Row, _ outcome: VerificationCheck.Outcome,
                             _ methods: [String]) -> String? {
            guard outcome.currency[record.line] == .current else { return "does not show that it read the present version" }
            if let missing = missing(record, ObligationChecks.toName(check), row) { return missing }
            if methods.contains("proofread"), methods.contains("cross_model") {
                if record.model == nil { return "does not name its model" }
                if sameModel.contains(record.line) { return "is by the model of the first reading" }
            }
            return nil
        }

        /// What the record does not name among its inputs although the check asks for it, or nil.
        private func missing(_ record: VerificationRecord, _ asked: ObligationChecks.ToName, _ row: ObligationArticle.Row) -> String? {
            func first(_ ids: [String], notNamedAs kind: String) -> String? {
                let read = Set(record.inputs.filter { $0.kind == kind }.map { JSONKey($0.ref) })
                return ids.first { !read.contains(JSONKey($0)) }.map(CiteOrder.visible)
            }
            if asked.cited, let id = first((row.value["cites"]?.array ?? []).map(\.pythonText), notNamedAs: "cited_proposition") {
                return "does not name the cited \(id) among what it read"
            }
            if asked.artifact {
                let read = record.inputs.filter { $0.kind == "artifact" }.map(\.ref)
                if read.isEmpty { return "names no artifact among what it read" }
                for artifact in row.value["artifacts"]?.array ?? [] {
                    guard let path = artifact["path"]?.string, !path.isEmpty else { return "cannot name every artifact of the proposition: one of them has no path" }
                    if !read.contains(where: { article.isInput($0, artifact: path) }) { return "does not name the artifact \(CiteOrder.visible(path)) among what it read" }
                }
            }
            if asked.compared {
                switch article.comparison(of: row) {
                case .nothing: break
                case let .unknown(why): return "cannot show what the proposition was compared with: \(CiteOrder.visible(why))"
                case let .with(ids):
                    if let id = first(ids, notNamedAs: "proposition") {
                        return "does not name \(id) among what it read, which is in a comparison group with the proposition"
                    }
                }
            }
            for need in asked.files {
                let (files, what) = article.files(need), kind = need == .tree ? "manuscript" : "sidecar"
                if files.isEmpty, need != .meta { return "is about \(what), and there is none" }
                // The record is current, so a digest that is there is that of the file now.
                let read = Set(record.inputs.filter { $0.kind == kind }.map(\.sha256))
                if let file = files.first(where: { !read.contains($0.sha256) }) { return "does not name \(CiteOrder.visible(file.shown)), \(what), among what it read" }
            }
            return nil
        }
    }

    // MARK: - Words

    /// One name of a model for the ways of writing it that differ in letter case, spaces and marks alone.
    static func modelKey(_ name: String) -> JSONKey {
        let kept = name.lowercased().unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }
        return JSONKey(kept.isEmpty ? name : String(String.UnicodeScalarView(kept)))
    }

    static func list(_ lines: [Int]) -> String { lines.sorted().map(String.init).joined(separator: ", ") }

    /// The lines of an uncovered run, which its message names after the file; those of the paragraph when it does not.
    static func linesUncovered(_ finding: CheckReport.Finding) -> Set<Int> {
        let start = "no proposition covers " + (finding.unit.lastIndex(of: ":").map { String(finding.unit[...$0]) } ?? "")
        guard finding.message.hasPrefix(start) else { return lines(finding.unit) }
        let own = lines(":" + finding.message.dropFirst(start.count).prefix { $0 != ":" })
        return own.isEmpty ? lines(finding.unit) : own
    }

    /// The lines that the name of a paragraph in a coverage report gives: `main.tex:L5-L9`.
    static func lines(_ unit: String) -> Set<Int> {
        guard let colon = unit.lastIndex(of: ":") else { return [] }
        let ends = unit[unit.index(after: colon)...].split(separator: "-").map { Int($0.dropFirst()) }
        guard let first = ends.first ?? nil, let last = ends.last ?? nil, first <= last else { return [] }
        return Set(first...last)
    }
}
