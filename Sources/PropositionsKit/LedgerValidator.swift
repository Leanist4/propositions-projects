import Foundation

/// The mechanical checks of a propositions ledger against its manuscript, rules R1 to R13 (issue 68).
///
/// The port of plugins/propositions/scripts/validate-propositions.py. Without `--report` a run prints what
/// that script prints, except for the differences the specification `ledger-validation` lists. Each rule is
/// one function in a file named after what it reads; it adds its lines and findings, and one rule of the
/// `CheckReport`, in which every unit stands in exactly one list. The rules only read.
struct LedgerValidator {
    /// A finding: the proposition, section or file it is about, and what is wrong.
    struct Finding {
        let on: String
        let key: PythonKey
        let message: String

        init(_ row: LedgerRow, _ message: String) { self.init(row.id, message) }

        init(_ id: JSONValue, _ message: String) {
            on = id.pythonText
            key = PythonKey(id) ?? .null
            self.message = message
        }

        init(_ name: String, _ message: String) { self.init(.string(name), message) }
    }

    let input: LedgerInput
    /// The name of the main file as the command was given it.
    let mainName: String
    /// The name of `_meta.json` when it was read.
    let metaName: String?

    var lines: [String] = []
    var errors: [(rule: String, finding: Finding)] = []
    var warnings: [(rule: String, finding: Finding)] = []
    var rules: [CheckReport.Rule] = []

    /// The text of each proposition as the rules compare it, and each file of the manuscript.
    private(set) var texts: [ByteNeedle] = []
    private(set) var normalFiles: [MatchText.Bytes] = []
    /// The entries whose retirement says that their text is gone, and whose text is.
    var expectedAbsent: Set<Int> = []
    /// The profile that R11 and R12 read, or nil when the declared one cannot be used.
    var profile: LedgerVocabulary.Profile? = LedgerVocabulary.profiles[0]

    var rows: [LedgerRow] { input.rows }

    init(input: LedgerInput, mainName: String, metaName: String?) {
        self.input = input
        self.mainName = mainName
        self.metaName = metaName
    }

    /// The rules with the unit of each, in the order in which they run.
    static let ruleNames: [(id: String, unit: CheckReport.Unit)] = [
        ("PROFILE", .file), ("R1", .proposition), ("R1.5", .section), ("R2", .proposition), ("R3", .proposition), ("R4", .article),
        ("R7", .proposition), ("R8", .proposition), ("R9", .proposition), ("R10", .proposition), ("R11", .proposition), ("R12", .proposition),
        ("R13", .proposition), ("source.parts", .file),
    ]

    /// Runs every rule, in the order in which the lines are printed.
    mutating func run() throws {
        texts = try rows.map { row in
            guard let value = row["text"] else { throw row.stop("it has no `text`") }
            guard let text = value.string else { throw row.stop("`text` is not a string") }
            return ByteNeedle(MatchText.normalized(text))
        }
        normalFiles = input.files.map { MatchText.normalized($0.text) }
        checkProfile()
        checkText()
        try checkSectionCoverage()
        try checkCitations()
        try checkCycles()
        try checkContradictions()
        try checkIDFormat()
        checkUniqueIDs()
        try checkEnvironments()
        try checkAsserts()
        checkEvidenceClass()
        checkClaimType()
        try checkAnchoring()
        checkPartsSnapshot()
    }

    // MARK: - What the rules share

    /// `schema_version`, or "" when it is missing; a rule that depends on it cannot read any other value.
    func schemaVersion() throws -> String {
        guard let value = input.meta["schema_version"], value.isTrue else { return "" }
        guard let text = value.string else {
            throw LedgerCheckStop(message: "`schema_version` is \(PythonText.repr(value)), not a string")
        }
        return text
    }

    /// The version as text whatever its type is, which the profile and the file prefixes are judged by.
    var writtenVersion: String { input.meta["schema_version"].map { $0.isTrue ? $0.pythonText : "" } ?? "" }

    func schema(isAtLeast threshold: [Int]) -> Bool { LedgerInput.version(writtenVersion, isAtLeast: threshold) }

    var schemaScope: String { "schema_version \(writtenVersion.utf8.isEmpty ? "(missing)" : writtenVersion)" }

    /// The files of the manuscript, as one phrase of a report's scope.
    var filesScope: String {
        "the text of \(input.files.count) file(s): " + input.files.map { $0.key ?? mainName }.joined(separator: ", ")
    }

    func named(_ rows: [LedgerRow]) -> String { rows.map(\.unit).joined(separator: ", ") }

    mutating func fail(_ rule: inout CheckReport.Rule, _ unit: String, _ finding: Finding) {
        errors.append((rule.id, finding))
        rule.findings.append(.init(unit, "error", finding.message))
    }

    mutating func warn(_ rule: inout CheckReport.Rule, _ unit: String, _ finding: Finding) {
        warnings.append((rule.id, finding))
        rule.findings.append(.init(unit, "warning", finding.message))
    }

    /// The propositions as a dictionary keyed by id holds them: each id at the place of its first
    /// proposition, with the values of its last one. The others are named as skipped.
    func byID(_ rule: inout CheckReport.Rule) -> (rows: [LedgerRow], position: [PythonKey: Int]) {
        var kept: [LedgerRow] = []
        var position: [PythonKey: Int] = [:]
        for row in rows {
            guard let at = position[row.key] else {
                position[row.key] = kept.count
                kept.append(row)
                continue
            }
            rule.skipped.append(.init(kept[at].unit, "\(row.unit) has the same id, and the rule reads the last one only"))
            var last = row
            last.id = kept[at].id  // of `1` and `true`, one key in Python, the first is the name
            kept[at] = last
        }
        return (kept, position)
    }
}

/// `propositions validate ledger` without its arguments.
enum LedgerValidation {
    /// The paths as `str(Path(path))` writes them, which is how the lines show them.
    struct Paths {
        var source: String
        var isJSONL: Bool
        var meta: String?
        var tex: String
    }

    static let defaultDirectory = "manuscript/propositions"

    /// The ledger that is read when none is given: `main.jsonl` with its `_meta.json`, or `main.json` when
    /// there is no `main.jsonl`. They are looked for in the working directory.
    static func paths(jsonl: String?, json: String?, meta: String?, tex: String, _ workingDirectory: URL) -> Paths {
        let tex = PythonText.path(tex)
        if let json { return Paths(source: PythonText.path(json), isJSONL: false, meta: nil, tex: tex) }
        if let jsonl {
            return Paths(source: PythonText.path(jsonl), isJSONL: true,
                         meta: meta.flatMap { $0.isEmpty ? nil : PythonText.path($0) }, tex: tex)
        }
        let ledger = defaultDirectory + "/main.jsonl", sidecar = defaultDirectory + "/_meta.json"
        guard LedgerInput.exists(ledger, workingDirectory) else {
            return Paths(source: defaultDirectory + "/main.json", isJSONL: false, meta: nil, tex: tex)
        }
        return Paths(source: ledger, isJSONL: true, meta: LedgerInput.exists(sidecar, workingDirectory) ? sidecar : nil, tex: tex)
    }

    /// Runs the check. When it could not be done, which exits with 2, no rule of the report ran.
    static func run(_ paths: Paths, strict: Bool, files: FilesRead = FilesRead(), workingDirectory: URL) -> (result: CommandResult, report: CheckReport) {
        let mode = strict ? ["strict": "true"] : [:]
        let (result, report) = judge(paths, mode: mode, strict: strict, files: files, workingDirectory: workingDirectory)
        return (result, report ?? .stopped("validate ledger", mode: mode, rules: LedgerValidator.ruleNames, reason: result.reason))
    }

    private static func judge(_ paths: Paths, mode: [String: String], strict: Bool, files: FilesRead, workingDirectory: URL) -> (result: CommandResult, report: CheckReport?) {
        func refuse(_ message: String, _ notes: [String] = []) -> (CommandResult, CheckReport?) {
            (CommandResult(stderr: notes + ["✗ \(message)"], exitCode: 2), nil)
        }
        guard LedgerInput.exists(paths.source, workingDirectory) else { return refuse("propositions source not found: \(paths.source)") }
        guard LedgerInput.exists(paths.tex, workingDirectory) else { return refuse(".tex not found: \(paths.tex)") }
        var input = LedgerInput(read: files)
        do {
            if paths.isJSONL {
                try input.readLedger(jsonl: paths.source, meta: paths.meta, workingDirectory)
            } else {
                try input.readLedger(json: paths.source, workingDirectory)
            }
            try input.readManuscript(tex: paths.tex, workingDirectory)
            let metaName = paths.meta.flatMap { path in input.inputs.contains { $0.path == path } ? PythonText.parts(path).last : nil }
            var check = LedgerValidator(input: input, mainName: PythonText.parts(paths.tex).last ?? paths.tex, metaName: metaName)
            check.lines = ["=== validate-propositions ===", "\(paths.isJSONL ? "JSONL" : "JSON"): \(paths.source)"]
            if let meta = paths.meta { check.lines.append("Meta: \(meta)") }
            check.lines += ["TeX:  \(paths.tex)", "Props: \(input.rows.count)", ""]
            try check.run()
            // From schema 1.2 on a finding shows the ordinal of its proposition beside the id.
            var ordinals: [PythonKey: String] = [:]
            if paths.isJSONL, try LedgerInput.version(check.schemaVersion(), isAtLeast: [1, 2]) {
                for (ordinal, row) in try self.ordinals(input.rows, path: paths.source) { ordinals[row.key] = ordinal }
            }
            let exitCode = finish(&check, ordinals: ordinals, strict: strict)
            let report = CheckReport(command: "validate ledger", mode: mode,
                                     inputs: input.inputs, rules: check.rules)
            return (CommandResult(stdout: check.lines, stderr: input.notes, exitCode: exitCode), report)
        } catch {
            return refuse((error as? LedgerCheckStop)?.message ?? "\(error)", input.notes)
        }
    }

    /// The lines with every finding, and the exit code.
    private static func finish(_ check: inout LedgerValidator, ordinals: [PythonKey: String], strict: Bool) -> Int32 {
        func rendered(_ rule: String, _ finding: LedgerValidator.Finding) -> String {
            let on = ordinals[finding.key].map { "\($0) (\(finding.on))" } ?? finding.on
            let message = ordinals.isEmpty ? finding.message
                : finding.message.replacingOccurrences(of: "cites undefined ", with: "cites missing UUID ")
            return "  [\(rule)] \(on): \(message)"
        }
        check.lines.append("")
        if !check.warnings.isEmpty {
            check.lines += ["=== \(check.warnings.count) WARNING(s) ==="] + check.warnings.map { rendered($0.rule, $0.finding) } + [""]
        }
        if !check.errors.isEmpty {
            check.lines += ["=== \(check.errors.count) ERROR(s) ==="] + check.errors.map { rendered($0.rule, $0.finding) } + [""]
            return 1
        }
        if strict, !check.warnings.isEmpty {
            check.lines.append("✗ --strict: warnings cause failure")
            return 1
        }
        check.lines.append("✓ ALL VALIDATION CHECKS PASSED")
        return 0
    }

    /// The display ordinals of a ledger (docs/SCHEMA.md, View-time ordinal derivation), in their order.
    static func ordinals(_ rows: [LedgerRow], path: String) throws -> [(ordinal: String, row: LedgerRow)] {
        let blocks = rows.map { $0["containing_block"] ?? .string("") }
        let order = try rows.indices.sorted { a, b in
            switch (blocks[a], blocks[b]) {
            case let (.string(x), .string(y)):
                if x.utf8.elementsEqual(y.utf8) { return a < b }
                return x.utf8.lexicographicallyPrecedes(y.utf8)
            case let (x, y) where x == y: return a < b
            default: throw rows[blocks[a].string == nil ? a : b].stop("`containing_block` is not a string")
            }
        }
        let prefix = PythonText.parts(path).contains { $0.utf8.elementsEqual("_stage2".utf8) } ? "C" : "P"
        return order.enumerated().map { place, index in
            let number = String(place + 1)
            return (prefix + String(repeating: "0", count: max(0, 3 - number.count)) + number, rows[index])
        }
    }

    /// `propositions validate ledger view-ordinal`.
    static func viewOrdinal(path given: String, uuid: String?, workingDirectory: URL) -> CommandResult {
        let path = PythonText.path(given)
        guard LedgerInput.exists(path, workingDirectory) else {
            return CommandResult(stderr: ["✗ JSONL not found: \(path)"], exitCode: 2)
        }
        do {
            guard let data = FileManager.default.contents(atPath: LedgerInput.resolve(path, workingDirectory).path),
                  let text = LedgerInput.text(data) else { throw LedgerCheckStop(message: "cannot read \(path) as UTF-8 text") }
            let rows = try LedgerInput.objects(text) { "\(path):\($0): " + ($1.map { "parse error: \($0)" } ?? "not a JSON object") }
                .enumerated().map { try LedgerRow($1.value, entry: $0 + 1, line: $1.line) }
            let found = try ordinals(rows, path: path)
            guard let uuid else { return CommandResult(stdout: found.map { "\($0.ordinal) \($0.row.id.pythonText)" }, exitCode: 0) }
            guard let one = found.first(where: { $0.row.key == PythonKey(uuid) }) else {
                return CommandResult(stderr: ["✗ UUID \(uuid) not present in \(path)"], exitCode: 1)
            }
            return CommandResult(stdout: [one.ordinal], exitCode: 0)
        } catch {
            return CommandResult(stderr: ["✗ \((error as? LedgerCheckStop)?.message ?? "\(error)")"], exitCode: 2)
        }
    }
}
