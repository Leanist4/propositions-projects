import ArgumentParser
import Foundation

/// `propositions obligations`: the outcome of every entry of the obligations table (issue 71).
struct ObligationsOptions: ResultCommand {
    static let configuration = CommandConfiguration(
        commandName: "obligations",
        abstract: "Say for each entry of the obligations table whether the article keeps it, and whether the article is sound.",
        discussion: """
            Runs no check. It reads the table (catalog/obligations.yaml of the plugin), the reports that \
            the checks write with --report, and the verification records, and gives each entry one outcome \
            for each proposition or for the article: passed, failed, unverified or not_applicable. An \
            article is sound when every outcome is passed or not_applicable. docs/OBLIGATIONS.md says what \
            each outcome means and, under "Computing the outcomes", which runs are needed.
            A report counts only when this version of the tool wrote it, when every file it judged is as it \
            was, when it judged the files of this article and not a copy of them, and when its run asked for \
            no less than the rule does; the others are listed with the reason. The paths in a report are taken from the working directory, so run this command where \
            the checks were run. Nothing is written.
            Printed are the reports that do not count, each entry that is failed or unverified with its \
            units and the reasons, and the count of each outcome. --json prints every outcome of every unit.
            Exit codes: 0 the article is sound; 1 it is not; 2 the outcomes cannot be computed, because a \
            file cannot be read, the table or a report is not in its form, or an argument is wrong.
            """)

    @Option(help: "The ledger. _meta.json is read from its directory.")
    var jsonl = CiteOrderRun.defaultLedger

    @Option(help: "The manuscript's main file.")
    var tex = CiteOrderRun.defaultMainFile

    @Option(help: "The structure file (default: structure.json beside the ledger, when it is there).")
    var structure: String?

    @Option(help: "The discourse file (default: discourse.jsonl beside the ledger, when it is there).")
    var discourse: String?

    @Option(help: "The verification records (default: verification.jsonl beside the ledger, when it is there).")
    var records: String?

    @Option(name: .customLong("report"), parsing: .upToNextOption, help: "The reports that the checks wrote with --report, one or more after each other.")
    var reports: [String] = []

    @Option(help: "The obligations table (obligations.yaml in the plugin's catalog directory).")
    var table: String

    @Option(help: "The directory of the analysis code, as `audit code` was given it. Without it a report of that command does not count.")
    var codeRoot: String?

    @Option(help: "The manuscript directory, as `audit code` was given it (default: that of the main file).")
    var manuscriptRoot: String?

    @Flag(help: "Print one JSON object with every outcome instead of lines.")
    var json = false

    func result(workingDirectory: URL) -> CommandResult {
        let files = FilesRead()
        func stop(_ message: String) -> CommandResult { CommandResult(stderr: ["error: \(message)"], exitCode: 2) }
        func bytes(_ path: String) -> Data? {
            let url = PythonFiles.url(path, workingDirectory)
            return PythonFiles.kind(url.path) == .file ? files.data(url) : nil
        }
        do {
            guard let data = bytes(table), let text = FilesRead.text(data) else { return stop("cannot read the table \(CiteOrder.visible(table))") }
            let entries = try ObligationTable(text, name: PythonText.parts(table).last ?? table)
            let article = try ObligationArticle(.init(jsonl: jsonl, tex: tex, structure: structure, discourse: discourse, records: records),
                                                files: files, workingDirectory: workingDirectory)
            let given = try reports.map { path -> (path: String, report: CheckReport) in
                guard let data = bytes(path) else { throw ObligationArticle.Stop(message: "cannot read the report \(CiteOrder.visible(path))") }
                do {
                    return (path, try CheckReport(reading: data))
                } catch let error as CheckReport.Unreadable {
                    throw ObligationArticle.Stop(message: "\(CiteOrder.visible(path)) cannot be used as a report: \(CiteOrder.visible(error.reason))")
                }
            }
            let directory = FilesRead.beside(tex, "")
            let outcomes = ObligationOutcomes(table: entries, article: article, reports: ObligationReports(
                given, article: article, vocabulary: bytes(FilesRead.beside(table, "vocabulary.yaml")), codeRoot: codeRoot, manuscriptRoot: manuscriptRoot ?? (directory.isEmpty ? "." : directory),
                files: files, workingDirectory: workingDirectory))
            let inputs = [CheckReport.Input(path: table, bytes: data)] + article.files.map { CheckReport.Input(path: $0.shown, sha256: $0.sha256) }
            return CommandResult(stdout: json ? outcomes.object(inputs) : outcomes.lines, exitCode: outcomes.isSound ? 0 : 1)
        } catch let failure as CatalogFile.Failure {
            return stop(CiteOrder.visible(failure.message))
        } catch let failure as ObligationArticle.Stop {
            return stop(failure.message)
        } catch {
            return stop("\(error)")
        }
    }
}

extension ObligationOutcomes {
    /// What the command prints: what stands in the way, and the counts.
    var lines: [String] {
        let units = article.rows.filter(\.isUnit).count
        var out = ["obligations: \(entries.count) entries; \(units) proposition(s) and the article"]
        out += reports.given.compactMap { item in
            item.problem.map { "NOT COUNTED \(CiteOrder.visible(item.path)) (\(CiteOrder.visible(item.report.command))): \($0)" }
        }
        if !article.unreadLines.isEmpty { out.append("the ledger's line(s) \(ObligationOutcomes.list(article.unreadLines)) hold no JSON object, and so no proposition") }
        for (title, isPrecondition) in [("Preconditions", true), ("Obligations", false)] {
            let open = entries.filter { $0.entry.isPrecondition == isPrecondition }.flatMap { decided in
                [Outcome.failed, .unverified].flatMap { ObligationOutcomes.lines(decided, $0, of: units) }
            }
            if open.isEmpty { continue }
            out += ["", "\(title):" + (isPrecondition || preconditionsHold ? "" : " not to be trusted while a precondition is failed or unverified")] + open
        }
        out += ["", "\(Outcome.allCases.map { "\(count($0)) \($0.rawValue)" }.joined(separator: ", ")) (one for each entry and unit)",
                "the article is \(isSound ? "sound" : "not sound")"]
        return out
    }

    /// The units of an entry with one outcome, those with the same reasons together.
    private static func lines(_ decided: Decided, _ outcome: Outcome, of units: Int) -> [String] {
        var groups: [(reasons: [String], units: [String])] = []
        for decision in decided.units(outcome) {
            if let index = groups.firstIndex(where: { $0.reasons == decision.reasons }) {
                groups[index].units.append(decision.unit)
            } else {
                groups.append((decision.reasons, [decision.unit]))
            }
        }
        if groups.isEmpty { return [] }
        let entry = decided.entry
        return ["\(outcome.rawValue.uppercased()) \(entry.id) (\(entry.check ?? "gap, #\(entry.owner ?? 0)")): \(entry.criterion)"] + groups.map { group in
            let names = group.units.count == units && units > 1 && !group.units.contains(CheckReport.article)
                ? "all \(units) propositions" : group.units.map(CiteOrder.visible).joined(separator: ", ")
            return "    \(names): \(group.reasons.map(CiteOrder.visible).joined(separator: "; "))"
        }
    }

    /// Everything as one JSON object.
    func object(_ inputs: [CheckReport.Input]) -> [String] {
        func strings(_ items: [String]) -> JSONValue { .array(items.map { .string($0) }) }
        func members(_ pairs: [(String, JSONValue?)]) -> JSONValue { .object(pairs.compactMap { key, value in value.map { JSONMember(key: key, value: $0) } }) }
        let number = PythonFiles.number
        return PythonFiles.dumps(members([
            ("tool", .string("propositions")), ("version", .string(PropositionsVersion.current)),
            ("sound", .bool(isSound)), ("preconditions_hold", .bool(preconditionsHold)),
            ("counts", .object(Outcome.allCases.map { JSONMember(key: $0.rawValue, value: number(count($0))) })),
            ("inputs", .array(inputs.map { members([("path", .string($0.path)), ("sha256", .string($0.sha256))]) })),
            ("unread_ledger_lines", .array(article.unreadLines.map(number))),
            ("reports", .array(reports.given.map { item in
                members([("path", .string(item.path)), ("command", .string(item.report.command)), ("counts", .bool(item.problem == nil)),
                         ("reason", item.problem.map { .string($0) })])
            })),
            ("entries", .array(entries.map { decided in
                members([
                    ("id", .string(decided.entry.id)), ("class", .string(decided.entry.isPrecondition ? "precondition" : "obligation")),
                    ("group", decided.entry.group.map { .string($0) }), ("check", .string(decided.entry.check ?? "gap")),
                    ("owner", decided.entry.owner.map(number)),
                    ("outcomes", .array(decided.decisions.map { decision in
                        members([
                            ("unit", .string(decision.unit)), ("outcome", .string(decision.outcome.rawValue)),
                            ("reasons", decision.reasons.isEmpty ? nil : strings(decision.reasons)),
                            ("findings", decision.findings.isEmpty ? nil : .array(decision.findings.map { noted in
                                members([("unit", .string(noted.finding.unit)), ("severity", .string(noted.finding.severity)),
                                         ("message", .string(noted.finding.message)), ("state", .string(noted.state.rawValue)),
                                         ("judged_by", noted.judgedBy.isEmpty ? nil : .array(noted.judgedBy.map(number)))])
                            })),
                        ])
                    })),
                ])
            })),
        ]), indent: 1)
    }
}
