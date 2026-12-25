import ArgumentParser
import Foundation

/// The checks of a verification-record sidecar: the port of `validate-verification.py` (issue 62), with
/// the fields and the rule on verdicts that exist here only. The specification `verification-records`
/// lists what the two print differently.
enum VerificationCheck {
    struct Finding: Equatable {
        let code: String
        let line: Int
        let message: String
        var rendered: String { "[\(code)] L\(line): \(message)" }
    }

    /// A proposition that a verdict stands against.
    struct Refuted {
        let row: VerificationLedger.Row
        let verdicts: [VerificationVerdicts.Verdict]
    }

    struct Outcome {
        /// How many lines hold something.
        var lineCount = 0
        var errors: [Finding] = []
        var warnings: [Finding] = []
        /// Notes on the inputs of a record, which are neither errors nor warnings of the format.
        var stale: [Finding] = []
        var sameModel: [Finding] = []
        var refuted: [Refuted] = []
        /// Every verdict that the valid records give, judgements on warnings included, for the outcome rules (issue 71).
        var verdicts: [VerificationVerdicts.Verdict] = []
        /// The files the records name, as they are now.
        var files: [CheckReport.Input] = []
        /// What each rule looked at.
        var rules: [CheckReport.Rule] = []
    }

    // MARK: - The checks of one record, as the Python validator has them

    static func isMethod(_ text: String) -> Bool {
        VerificationRecord.methods.contains { JSONKey($0) == JSONKey(text) } || (text.utf8.starts(with: "x-".utf8) && text.utf8.count > 2)
    }

    /// The findings of one record. `stopped` says that a required key is missing or no string, after which
    /// no other rule looks at the record.
    static func check(_ line: Int, _ record: JSONValue, ledger: VerificationLedger) -> (findings: [Finding], stopped: Bool) {
        let missing = VerificationRecord.required.filter { !record.has($0) }
        if !missing.isEmpty { return ([Finding(code: "V1", line: line, message: "missing required key(s): \(missing.joined(separator: ", "))")], true) }
        let notText = (VerificationRecord.required + ["evidence_ref"]).filter { record.has($0) && record[$0]?.string == nil }
        if !notText.isEmpty { return ([Finding(code: "V1", line: line, message: "field(s) must be strings: \(notText.joined(separator: ", "))")], true) }
        var findings: [Finding] = []
        func add(_ code: String, _ message: String) { findings.append(Finding(code: code, line: line, message: message)) }
        let method = record["method"]!.string!, status = record["status"]!.string!
        if ledger[record["prop_id"]!.string!] == nil { add("V2", "prop_id \(PythonText.repr(record["prop_id"])) is not an id in the ledger") }
        if !isMethod(method) {
            add("V3", "method \(PythonText.repr(record["method"])) not in \(VerificationRecord.methods.joined(separator: "/")) and not an `x-` custom value")
        }
        if !VerificationRecord.statuses.contains(where: { JSONKey($0) == JSONKey(status) }) {
            add("V3", "status \(PythonText.repr(record["status"])) not in \(VerificationRecord.statuses.joined(separator: "/"))")
        }
        if !VerificationRecord.isDate(record["checked_at"]!.string!) {
            add("V4", "checked_at \(PythonText.repr(record["checked_at"])) is not a YYYY-MM-DD date")
        }
        if status != "not_attempted", PythonText.stripped(record["evidence_ref"]?.string ?? "").isEmpty {
            add("V5", "status \(PythonText.repr(record["status"])) needs a non-empty evidence_ref (only not_attempted may omit it)")
        }
        return (findings, false)
    }

    /// The findings on the fields of issue 62.
    private static func checkFields(_ record: VerificationRecord, _ value: JSONValue, ledger: VerificationLedger,
                                    byDigest: [String: VerificationRecord]) -> [Finding] {
        var findings: [Finding] = []
        func add(_ code: String, _ message: String) { findings.append(Finding(code: code, line: record.line, message: message)) }
        let shape = VerificationRecord.shapeProblems(value)
        shape.forEach { add("V1", $0) }
        for id in record.concerns where ledger[id] == nil {
            add("V2", "concerns names \(PythonText.repr(.string(id))), which is not an id in the ledger")
        }
        if let date = record.readAt {
            if !VerificationRecord.isDate(date) {
                add("V4", "read_at \(PythonText.repr(.string(date))) is not a YYYY-MM-DD date")
            } else if VerificationRecord.isDate(record.checkedAt), date > record.checkedAt {
                add("V4", "read_at \(date) is after checked_at \(record.checkedAt)")
            }
        }
        guard shape.isEmpty, !record.supersedes.isEmpty else { return findings }
        if !record.hasVerdict { add("V1", "status '\(record.status)' is no verdict, so the record can supersede none") }
        for digest in record.supersedes {
            guard let named = byDigest[digest] else {
                add("V1", "supersedes names \(digest), which is the digest of no record in this file")
                continue
            }
            if JSONKey(named.propID) != JSONKey(record.propID) || JSONKey(named.method) != JSONKey(record.method) {
                add("V1", "supersedes names the record on line \(named.line), which has another prop_id or method")
            } else if named.judges != record.judges || !Set(named.covers).isSubset(of: record.covers) {
                add("V1", "supersedes names the record on line \(named.line), which covers a check or judges a finding that this one does not")
            }
        }
        return findings
    }

    // MARK: - The inputs

    /// What the inputs of the records are now: the propositions of the ledger, and the files, each read once.
    private final class Present {
        let ledger: VerificationLedger
        let directory: String
        private(set) var files: [CheckReport.Input] = []
        private var read: [JSONKey: String?] = [:]
        private var known: [Int: (currency: VerificationVerdicts.Currency, notes: [String])] = [:]
        private let given: String

        init(ledger: VerificationLedger, directory: String, given: String) {
            self.ledger = ledger
            self.directory = directory
            self.given = given
        }

        private func digest(ofFile ref: String) -> String? {
            if let known = read[JSONKey(ref)] { return known }
            let bytes = VerificationCheck.contents(ofFile: directory + "/" + ref)
            let input = bytes.map { CheckReport.Input(path: given + ref, bytes: $0) }
            if let input { files.append(input) }
            read[JSONKey(ref)] = .some(input?.sha256)
            return input?.sha256
        }

        /// Whether the record was made on the present inputs, and what it says against that.
        func state(of record: VerificationRecord) -> (currency: VerificationVerdicts.Currency, notes: [String]) {
            if let state = known[record.line] { return state }
            var changed: [String] = [], unread: [String] = []
            for input in record.inputs {
                let name = "\(input.kind) \(PythonText.repr(.string(input.ref)))"
                if input.isFile {
                    guard let now = digest(ofFile: input.ref) else { unread.append("\(name) cannot be read, so whether it changed is not known"); continue }
                    if now != input.sha256 { changed.append("\(name) has changed since it was read") }
                } else if let row = ledger[input.ref] {
                    if CanonicalJSON.digest(ofRow: row.value) != input.sha256 { changed.append("\(name) has changed since it was read") }
                } else {
                    changed.append("\(name) is no longer in the ledger")
                }
            }
            let readsItself = record.inputs.contains { $0.kind == "proposition" && JSONKey($0.ref) == JSONKey(record.propID) }
            let currency: VerificationVerdicts.Currency = !changed.isEmpty ? .outdated : unread.isEmpty && readsItself ? .current : .unknown
            known[record.line] = (currency, changed + unread)
            return (currency, changed + unread)
        }
    }

    /// The bytes of a regular file, links followed, or nil.
    static func contents(ofFile path: String) -> Data? {
        var info = stat()
        guard !path.utf8.contains(0), stat(path, &info) == 0, info.st_mode & S_IFMT == S_IFREG else { return nil }
        return try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe)
    }

    // MARK: - The run

    /// `directory` holds the ledger: the files that records name are found from there. `given` is that
    /// directory as the command was given it, with a slash at its end, or empty.
    static func run(records text: String, ledger: VerificationLedger, directory: String, given: String) -> Outcome {
        var outcome = Outcome()
        let lines: [(line: Int, value: JSONValue?, problem: String?)] = PythonText.lines(text).enumerated().compactMap { index, raw in
            guard !PythonText.stripped(raw).isEmpty else { return nil }
            guard let value = try? JSONValue.parse(raw) else { return (index + 1, nil, "malformed JSON") }
            return value.isObject ? (index + 1, value, nil) : (index + 1, nil, "record must be a JSON object")
        }
        outcome.lineCount = lines.count
        let objects = lines.compactMap { line, value, _ in value.map { VerificationRecord(line: line, value: $0) } }
        let byDigest = Dictionary(objects.map { ($0.digest, $0) }, uniquingKeysWith: { first, _ in first })

        var rules = Rules()
        var valid: [VerificationRecord] = []
        /// The lines with an error, each under the proposition it names; under nil when it names none of the ledger.
        var broken: [JSONKey?: [Int]] = [:]
        var seen: [[JSONKey]: Int] = [:]
        for (line, value, problem) in lines {
            guard let value else {
                let finding = Finding(code: "V1", line: line, message: problem!)
                outcome.errors.append(finding)
                rules.note([finding], line: line, stopped: true, attempted: true)
                broken[nil, default: []].append(line)
                continue
            }
            let record = VerificationRecord(line: line, value: value)
            var (findings, stopped) = check(line, value, ledger: ledger)
            if !stopped { findings += checkFields(record, value, ledger: ledger, byDigest: byDigest) }
            rules.note(findings, line: line, stopped: stopped, attempted: record.status != "not_attempted")
            outcome.errors += findings
            guard findings.isEmpty else {
                broken[ledger[record.propID] == nil ? nil : JSONKey(record.propID), default: []].append(line)
                continue
            }
            // Two records of the new format on one line of a checklist are two readings when anything of the new fields differs.
            let key = [record.propID, record.method, record.evidenceRef.map { "=" + $0 } ?? "", record.isPlain ? "" : record.digest].map { JSONKey($0) }
            if let earlier = seen[key] {
                let finding = Finding(code: "V6", line: line, message: "duplicate of line \(earlier) (same prop_id, method, evidence_ref)")
                outcome.warnings.append(finding)
                rules.duplicate(finding)
            } else {
                seen[key] = line
            }
            valid.append(record)
        }

        let present = Present(ledger: ledger, directory: directory, given: given)
        for record in valid where !record.inputs.isEmpty {
            outcome.stale += present.state(of: record).notes.map { Finding(code: "stale", line: record.line, message: $0) }
        }
        let currency = { (record: VerificationRecord) in present.state(of: record).currency }
        outcome.sameModel = VerificationVerdicts.sameModel(valid, currency: currency).map { second, first in
            Finding(code: "same-model", line: second.line, message: "names the model of the proofread record on line \(first.line), "
                + "\(PythonText.repr(.string(first.model!))): this is no second reading")
        }
        outcome.verdicts = VerificationVerdicts.verdicts(valid, currency: currency)
        let verdicts = Dictionary(grouping: outcome.verdicts.filter { $0.judges == nil }) { JSONKey($0.propID) }

        rules.finishRecords(broken: Set(outcome.errors.map(\.line)), lines: lines.map(\.line))
        outcome.rules = rules.all
        outcome.rules.append(staleRule(lines: lines.map(\.line), valid: valid, state: present.state))
        outcome.rules.append(sameModelRule(lines: lines.map(\.line), valid: valid, currency: currency, findings: outcome.sameModel))
        let (rule, refuted) = notRefuted(ledger: ledger, verdicts: verdicts, broken: broken)
        outcome.rules.append(rule)
        outcome.refuted = refuted
        outcome.files = present.files
        return outcome
    }

    // MARK: - What each rule looked at

    static func unit(_ line: Int) -> String { "line \(line)" }

    /// V1 to V6, each of which judges records.
    private struct Rules {
        var v1 = CheckReport.Rule("V1", unit: .record), v2 = CheckReport.Rule("V2", unit: .record)
        var v3 = CheckReport.Rule("V3", unit: .record), v4 = CheckReport.Rule("V4", unit: .record)
        var v5 = CheckReport.Rule("V5", unit: .record), v6 = CheckReport.Rule("V6", unit: .record)
        var all: [CheckReport.Rule] { [v1, v2, v3, v4, v5, v6] }

        mutating func note(_ findings: [Finding], line: Int, stopped: Bool, attempted: Bool) {
            let name = VerificationCheck.unit(line)
            func of(_ code: String) -> [CheckReport.Finding] {
                findings.filter { $0.code == code }.map { .init(name, "error", $0.message) }
            }
            v1.examined.append(name)
            v1.findings += of("V1")
            for rule in [\Rules.v2, \.v3, \.v4, \.v5] {
                if stopped {
                    self[keyPath: rule].skipped.append(.init(name, "V1: the line is no record with the required keys"))
                } else if rule == \.v5, !attempted {
                    self[keyPath: rule].nothingToCompare.append(name)
                } else {
                    self[keyPath: rule].examined.append(name)
                    self[keyPath: rule].findings += of(self[keyPath: rule].id)
                }
            }
        }

        mutating func duplicate(_ finding: Finding) { v6.findings.append(.init(VerificationCheck.unit(finding.line), "warning", finding.message)) }

        mutating func finishRecords(broken: Set<Int>, lines: [Int]) {
            v6.examined = lines.filter { !broken.contains($0) }.map(VerificationCheck.unit)
            v6.skipped = lines.filter(broken.contains).map { .init(VerificationCheck.unit($0), "the record has an error") }
        }
    }

    private static func staleRule(lines: [Int], valid: [VerificationRecord],
                                  state: (VerificationRecord) -> (currency: VerificationVerdicts.Currency, notes: [String])) -> CheckReport.Rule {
        var rule = CheckReport.Rule("stale", unit: .record)
        let records = Dictionary(uniqueKeysWithValues: valid.map { ($0.line, $0) })
        for line in lines {
            guard let record = records[line] else { rule.skipped.append(.init(unit(line), "the record has an error")); continue }
            if record.inputs.isEmpty { rule.skipped.append(.init(unit(line), "it records no inputs")); continue }
            let (currency, notes) = state(record)
            if currency == .unknown, !notes.isEmpty { rule.skipped.append(.init(unit(line), notes.joined(separator: "; "))); continue }
            rule.examined.append(unit(line))
            rule.findings += notes.map { .init(unit(line), "info", $0) }
        }
        return rule
    }

    private static func sameModelRule(lines: [Int], valid: [VerificationRecord],
                                      currency: (VerificationRecord) -> VerificationVerdicts.Currency, findings: [Finding]) -> CheckReport.Rule {
        var rule = CheckReport.Rule("same-model", unit: .record)
        let records = Dictionary(uniqueKeysWithValues: valid.map { ($0.line, $0) })
        let first = Dictionary(uniqueKeysWithValues: VerificationVerdicts.secondReadings(valid, currency: currency).map { ($0.second.line, $0.first) })
        for line in lines {
            let name = unit(line)
            guard let record = records[line] else { rule.skipped.append(.init(name, "the record has an error")); continue }
            if record.method != "cross_model" || record.judges != nil {
                rule.nothingToCompare.append(name)
            } else if record.model == nil {
                rule.skipped.append(.init(name, "it does not name its model"))
            } else if first[line]!.isEmpty {
                rule.skipped.append(.init(name, "no proofread record on the same checks names its model"))
            } else {
                rule.examined.append(name)
            }
        }
        rule.findings = findings.map { .init(unit($0.line), "warning", $0.message) }
        return rule
    }

    /// `records:not-refuted`: decided for each proposition that is not retired.
    private static func notRefuted(ledger: VerificationLedger, verdicts: [JSONKey: [VerificationVerdicts.Verdict]],
                                   broken: [JSONKey?: [Int]]) -> (CheckReport.Rule, [Refuted]) {
        var rule = CheckReport.Rule("not-refuted", unit: .proposition)
        var refuted: [Refuted] = []
        let units = ledger.rows.filter { !$0.isRetired }
        var count: [JSONKey: Int] = [:]
        for row in units { if let id = row.id.string { count[JSONKey(id), default: 0] += 1 } }
        func lines(_ numbers: [Int]) -> String { numbers.map(String.init).joined(separator: ", ") }
        for row in units {
            guard let id = row.id.string, !id.isEmpty else { rule.skipped.append(.init(unit(row.line), "its id is no string that is not empty")); continue }
            guard count[JSONKey(id)] == 1 else { rule.skipped.append(.init(unit(row.line), "another proposition has the same id")); continue }
            let own = verdicts[JSONKey(id)] ?? []
            let outdated = own.flatMap(\.outdated)
            if own.contains(where: \.isAgainst) {
                let found = Refuted(row: row, verdicts: own)
                refuted.append(found)
                rule.examined.append(id)
                rule.findings.append(.init(id, "warning", found.message))
            } else if let errors = broken[JSONKey(id)] ?? broken[nil] {
                rule.skipped.append(.init(id, "line(s) \(lines(errors)) of the records have an error and may hold a verdict on it"))
            } else if !outdated.isEmpty {
                rule.skipped.append(.init(id, "the verdict against it on line(s) \(lines(outdated.map(\.line))) is about an earlier version, and none on the present one stands instead"))
            } else if own.contains(where: { $0.status != nil }) {
                rule.examined.append(id)
            } else {
                rule.nothingToCompare.append(id)
            }
        }
        return (rule, refuted)
    }
}

extension VerificationCheck.Refuted {
    /// Every verdict on the proposition, so that a disagreement between two methods is seen, and then the
    /// records that stand against it, with the digest by which a later record names them.
    var message: String {
        let all = verdicts.filter { $0.status != nil }.map { verdict in
            verdict.method + (verdict.covers.isEmpty ? "" : " (\(Reading.name(of: verdict.covers)))") + "=" + verdict.status!
        }
        let against = verdicts.filter(\.isAgainst).flatMap(\.records).map { "L\($0.line) (\($0.digest))" }
        return all.joined(separator: ", ") + "; against it: " + against.joined(separator: ", ")
    }
}

// MARK: - The command

struct ValidateVerificationOptions: ResultCommand {
    static let configuration = CommandConfiguration(
        commandName: "verification",
        abstract: "Check a ledger's verification records, and list the propositions a verdict stands against.",
        discussion: """
            V1 a line that is no record, or a field of the wrong form; V2 an id that is not in the ledger; \
            V3 a method or a status outside the vocabulary; V4 a date that is none; V5 a verdict \
            without evidence; V6 a record given twice, which is a warning. stale: an input that a \
            record names has changed since it was read. same-model: a cross_model record that names \
            the model of the first reading. not-refuted: a proposition on which the verdict of a \
            method that counts now is refuted or partial. The last three do not fail the command.
            The files that records name are found from the ledger's directory.
            Exit codes: 0 no error; 1 at least one of V1 to V5; 2 a file cannot be read or written, \
            or an argument is wrong.
            """)

    @Option(help: "The records, verification.jsonl.")
    var records: String

    @Option(help: "The ledger, main.jsonl.")
    var ledger: String

    @Option(help: "Also write to this file, as JSON, what each rule examined.")
    var report: String?

    func result(workingDirectory: URL) -> CommandResult {
        func resolve(_ path: String) -> String {
            PythonText.isAbsolute(path) ? PythonText.path(path) : workingDirectory.path + "/" + PythonText.path(path)
        }
        func failure(_ message: String) -> CommandResult { CommandResult(stderr: ["✗ cannot read input: \(message)"], exitCode: 2) }
        guard let recordBytes = FileManager.default.contents(atPath: resolve(records)), let text = PythonText.decoded(recordBytes) else {
            return failure(PythonText.path(records))
        }
        guard let ledgerBytes = FileManager.default.contents(atPath: resolve(ledger)) else { return failure(PythonText.path(ledger)) }
        let rows: VerificationLedger
        do {
            rows = try VerificationLedger(ledgerBytes)
        } catch {
            return failure((error as? VerificationLedger.Failure)?.message ?? "\(error)")
        }
        let outcome = VerificationCheck.run(records: text, ledger: rows, directory: PythonText.parent(resolve(ledger)),
                                            given: PythonText.isAbsolute(ledger) || PythonText.path(ledger).utf8.contains(UInt8(ascii: "/"))
                                                ? PythonText.parent(PythonText.path(ledger)) : "")
        var lines = ["Records: \(PythonText.path(records)) (\(outcome.lineCount) line(s))", "Ledger:  \(PythonText.path(ledger)) (\(rows.idCount) id(s))"]
        lines += (outcome.errors + outcome.warnings + outcome.stale + outcome.sameModel).map(\.rendered)
        lines += outcome.refuted.map { "[not-refuted] \($0.row.id.string!): \($0.message)" }
        lines.append(outcome.errors.isEmpty ? "✓ ALL VERIFICATION CHECKS PASSED" : "=== \(outcome.errors.count) ERROR(s) ===")
        if let report {
            let inputs = [CheckReport.Input(path: PythonText.path(records), bytes: recordBytes), .init(path: PythonText.path(ledger), bytes: ledgerBytes)]
            let written = CheckReport(command: "validate verification", inputs: inputs + outcome.files, rules: outcome.rules)
            let target = resolve(report)
            // It takes the place of an earlier report and of nothing else, so that no mistyped path costs a ledger.
            let old = FileManager.default.contents(atPath: target)
            let isFree = old.map { $0.isEmpty || $0.starts(with: Data("{\n  \"report\": ".utf8)) } ?? !FileManager.default.fileExists(atPath: target)
            guard isFree, (try? Data((written.json.joined(separator: "\n") + "\n").utf8).write(to: URL(fileURLWithPath: target), options: .atomic)) != nil else {
                return CommandResult(stdout: lines, stderr: ["✗ cannot write the report: \(PythonText.path(report))"], exitCode: 2)
            }
        }
        return CommandResult(stdout: lines, exitCode: outcome.errors.isEmpty ? 0 : 1)
    }
}
