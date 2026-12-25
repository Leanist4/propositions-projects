import ArgumentParser
import Foundation

/// A proofread checklist as verification records: the port of `proofread-to-verification.py` (issue 62).
/// Without a note in the checklist and without the options for it, the records are those of the Python
/// tool, byte for byte. With them each record also says which checks the reading did, what it read, who
/// read it and when.
enum ProofreadRecords {
    static let statuses: [(mark: String, status: String)] = [("x", "supported"), ("X", "supported"), ("~", "partial"), ("-", "not_attempted")]

    /// What a reading says about itself: the note of the checklist and the options, put together.
    struct Facts {
        var reading: Reading?
        var readAt: String?
        var model: String?
        var run: String?
        /// The files that were read, each from the ledger's directory.
        var files: [VerificationRecord.Input] = []
        /// The SHA-256 of the ledger that was read.
        var ledger: String?
    }

    // MARK: - The checklist

    /// Python's `\s`.
    private static let space = #"[\t-\r\x{1C}-\x{20}\x{85}\x{A0}\x{1680}\x{2000}-\x{200A}\x{2028}\x{2029}\x{202F}\x{205F}\x{3000}]"#
    /// `[ ]` ends the mark whatever follows it: a line not walked yet may carry a note in brackets.
    private static let line = try! NSRegularExpression(pattern:
        #"\A\#(space)*-\#(space)*\[(?! \](?!\#(space)*\*\*))([^\n]*?)\]\#(space)*\*\*[PC]\p{Nd}+\*\*\#(space)*`([0-9a-fA-F-]+)`"#)
    /// The quoted text after the dash. It ends at the first closing quote that is followed by the
    /// `(asserts …)` tail, a `[` note, or the end of the line.
    private static let snippet = try! NSRegularExpression(pattern:
        #"[—–-]\#(space)*["“]([^\n]+?)["”]\#(space)*(?=\(|\[|\z)"#)
    private static let fullID = try! NSRegularExpression(pattern: #"\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z"#)

    /// White space that some readers take for the end of a line. A checklist line does not end there.
    private static let breaks: Set<Unicode.Scalar> = ["\u{0B}", "\u{0C}", "\u{1C}", "\u{1D}", "\u{1E}", "\u{85}", "\u{2028}", "\u{2029}"]

    private static func groups(_ pattern: NSRegularExpression, in text: String) -> [String]? {
        let whole = text as NSString
        guard let match = pattern.firstMatch(in: text, range: NSRange(location: 0, length: whole.length)) else { return nil }
        return (0..<match.numberOfRanges).map { whole.substring(with: match.range(at: $0)) }
    }

    /// `" ".join(text.split())`.
    static func collapsed(_ text: String) -> String {
        String(String.UnicodeScalarView(text.unicodeScalars.split(whereSeparator: PythonText.isSpace).joined(separator: [" "])))
    }

    private static func quoted(in line: String) -> String? {
        guard var text = groups(snippet, in: line)?[1] else { return nil }
        for tail in ["…", "..."] where text.utf8.count >= tail.utf8.count && text.utf8.suffix(tail.utf8.count).elementsEqual(tail.utf8) {
            text = String(String.UnicodeScalarView(text.unicodeScalars.dropLast(tail.unicodeScalars.count)))
        }
        let collapsed = collapsed(text)
        return collapsed.isEmpty ? nil : collapsed
    }

    struct Entry {
        let line: Int
        let status: String
        let row: LedgerRow
        /// The whole line, for the notes at its end.
        let text: String
    }

    /// The lines of a checklist. A line ends at U+000A, U+000D or both, and at no other character: a snippet
    /// may hold U+2028 and the others where `str.splitlines` ends a line, and they are white space in it.
    static func lines(_ text: String) -> [String] {
        var lines: [String] = [], current = String.UnicodeScalarView(), afterReturn = false
        for scalar in text.unicodeScalars {
            if scalar == "\n", afterReturn { afterReturn = false; continue }
            afterReturn = scalar == "\r"
            if afterReturn || scalar == "\n" {
                lines.append(String(current))
                current = String.UnicodeScalarView()
            } else {
                current.append(scalar)
            }
        }
        return lines + [String(current)]
    }

    /// The character in front of a walked entry that begins inside the line, after `skipped` characters, or nil.
    private static func entryAfterABreak(_ line: String, skipped: Int) -> Unicode.Scalar? {
        var rest = line.unicodeScalars.dropFirst(skipped)
        while let index = rest.firstIndex(where: { breaks.contains($0) }) {
            let scalar = rest[index]
            rest = rest[rest.index(after: index)...]
            if let found = groups(Self.line, in: String(String.UnicodeScalarView(rest))), found[1] != " " { return scalar }
        }
        return nil
    }

    /// Whether the path, an absolute one, is that of a second checklist, `.proofread/ledger/<file>.md`.
    static func isLedgerWalk(_ path: String) -> Bool {
        let directories = URL(fileURLWithPath: path).standardizedFileURL.pathComponents.dropLast()
        return zip(directories, directories.dropFirst()).contains { $0.0 == ".proofread" && $0.1 == "ledger" }
    }

    /// The walked lines with the proposition of each, what keeps the run from being trusted, and what is left
    /// out because `allowUnmatched` says so. Identity comes from the full id alone.
    static func read(_ text: String, ledger: VerificationLedger, allowUnmatched: Bool) -> (entries: [Entry], problems: [String], skipped: [String]) {
        var entries: [Entry] = [], problems: [String] = [], skipped: [String] = []
        for (index, line) in lines(text).enumerated() {
            let number = "L\(index + 1)", entry = groups(Self.line, in: line)
            if let scalar = entryAfterABreak(line, skipped: entry?[0].unicodeScalars.count ?? 0) {
                let hex = String(scalar.value, radix: 16, uppercase: true)
                let name = "U+" + String(repeating: "0", count: max(0, 4 - hex.count)) + hex
                problems.append("\(number): has a checklist entry after \(name), which ends no line; put each entry on a line of its own")
                continue
            }
            guard let found = entry, found[1] != " " else { continue }
            guard let status = statuses.first(where: { JSONKey($0.mark) == JSONKey(found[1]) })?.status else {
                let shown = found[1].unicodeScalars.map { scalar -> String in
                    if PythonText.isPrintable(scalar) { return String(scalar) }
                    let hex = String(scalar.value, radix: 16)
                    return "\\x" + (hex.count < 2 ? "0" : "") + hex
                }.joined()
                problems.append("\(number): unknown checklist mark [\(shown)]")
                continue
            }
            let id = found[2].lowercased()
            guard let quote = quoted(in: line) else {
                problems.append("\(number): has no quoted text snippet to confirm which proposition it means")
                continue
            }
            guard groups(fullID, in: id) != nil else {
                let why = "\(number): gives only an id prefix, which cannot identify a proposition; regenerate the checklist with full ids"
                if allowUnmatched { skipped.append(why) } else { problems.append(why) }
                continue
            }
            let matches = ledger.rows.filter { row in
                guard let own = row.id.string, JSONKey(own.lowercased()) == JSONKey(id) else { return false }
                return collapsed(row.value["text"]?.string ?? "").utf8.starts(with: quote.utf8)
            }
            if matches.count == 1 {
                entries.append(Entry(line: index + 1, status: status, row: matches[0], text: line))
            } else if matches.isEmpty {
                if allowUnmatched { skipped.append("\(number): prefix `\(id)` matches no ledger proposition") }
                else { problems.append("\(number): prefix `\(id)` matches no ledger proposition") }
            } else {
                problems.append("\(number): prefix `\(id)` and its text snippet still match \(matches.count) propositions")
            }
        }
        return (entries, problems, skipped)
    }

    // MARK: - What the reading says about itself

    private static let noteStart = "<!-- proofread-record:"

    /// The note of a checklist: one line, `<!-- proofread-record: {…} -->`, whose object has the keys
    /// `reading`, `read_at`, `reader`, `inputs` (files) and `ledger_sha256`, each optional.
    static func note(in text: String) throws -> Facts {
        var facts = Facts()
        let lines = Self.lines(text).enumerated().filter { PythonText.stripped($0.element).utf8.starts(with: noteStart.utf8) }
        guard let (index, raw) = lines.first else { return facts }
        func refuse(_ why: String, line: Int? = nil) -> VerificationLedger.Failure { .init(message: "L\((line ?? index) + 1): \(why)") }
        if lines.count > 1 { throw refuse("a second proofread-record note", line: lines[1].offset) }
        let line = PythonText.stripped(raw)
        guard line.utf8.suffix(3).elementsEqual("-->".utf8),
              let value = try? JSONValue.parse(String(line.dropFirst(noteStart.count).dropLast(3))), let members = value.members else {
            throw refuse("the proofread-record note is not `\(noteStart) {…} -->` with a JSON object on one line")
        }
        let known = ["reading", "read_at", "reader", "inputs", "ledger_sha256"]
        if let other = members.first(where: { member in !known.contains { JSONKey($0) == JSONKey(member.key) } }) {
            throw refuse("the proofread-record note has the key \(PythonText.repr(.string(other.key))), which is not one of \(known.joined(separator: ", "))")
        }
        // The fields are those of a record, so the rules for a record judge them.
        let shape = VerificationRecord.shapeProblems(.object(members.filter { $0.key != "reading" && $0.key != "ledger_sha256" }))
        if let problem = shape.first { throw refuse("the proofread-record note: \(problem)") }
        let record = VerificationRecord(line: 0, value: value)
        if let input = record.inputs.first(where: { !$0.isFile }) {
            throw refuse("the proofread-record note lists a \(input.kind); the propositions are taken from the ledger")
        }
        if let reading = value["reading"] {
            guard let walk = reading.string.flatMap(Reading.init(rawValue:)) else {
                throw refuse("the proofread-record note: reading \(PythonText.repr(reading)) not in \(Reading.allCases.map(\.rawValue).joined(separator: "/"))")
            }
            facts.reading = walk
        }
        if let digest = value["ledger_sha256"] {
            guard let text = digest.string, VerificationRecord.isDigest(text) else { throw refuse("the proofread-record note: ledger_sha256 is not 64 characters of 0-9 and a-f") }
            facts.ledger = text
        }
        if let date = record.readAt, !VerificationRecord.isDate(date) {
            throw refuse("the proofread-record note: read_at \(PythonText.repr(.string(date))) is not a YYYY-MM-DD date")
        }
        facts.readAt = record.readAt
        facts.model = record.model
        facts.run = record.run
        facts.files = record.inputs
        return facts
    }

    // MARK: - The records

    /// The record of one line. Its first members are those of the Python tool, in its order.
    static func record(_ entry: Entry, evidence: String, checkedAt: String, checker: String?, facts: Facts,
                       inputs: [VerificationRecord.Input]) -> JSONValue {
        func text(_ key: String, _ value: String) -> JSONMember { JSONMember(key: key, value: .string(value)) }
        var members = [JSONMember(key: "prop_id", value: entry.row.id), text("method", "proofread"), text("status", entry.status),
                       text("checked_at", checkedAt), text("evidence_ref", "\(evidence):L\(entry.line)")]
        if let checker, !checker.isEmpty { members.append(text("checker", checker)) }
        if let date = facts.readAt { members.append(text("read_at", date)) }
        if let model = facts.model {
            members.append(JSONMember(key: "reader", value: .object([text("model", model)] + (facts.run.map { [text("run", $0)] } ?? []))))
        }
        if let reading = facts.reading { members.append(JSONMember(key: "covers", value: .array(reading.checks.map(JSONValue.string)))) }
        // A line out of scope was not read.
        if !inputs.isEmpty, entry.status != "not_attempted" {
            members.append(JSONMember(key: "inputs", value: .array(inputs.map {
                .object([text("kind", $0.kind), text("ref", $0.ref), text("sha256", $0.sha256)])
            })))
        }
        return .object(members)
    }

    /// What the walk of one proposition read of the ledger: its row and, unless the walk is about the data,
    /// the rows it cites. Throws the citation that names no row.
    static func propositions(of row: LedgerRow, reading: Reading, in ledger: VerificationLedger) throws -> [VerificationRecord.Input] {
        guard let id = row.id.string, let own = ledger[id] else { throw VerificationLedger.Failure(message: "its proposition is not in the ledger that was read") }
        var inputs = [VerificationRecord.Input(kind: "proposition", ref: id, sha256: CanonicalJSON.digest(ofRow: own.value))]
        guard reading != .empirical else { return inputs }
        for cited in own.value["cites"]?.array ?? [] {
            guard let ref = cited.string, let row = ledger[ref] else {
                throw VerificationLedger.Failure(message: "its proposition cites \(PythonText.repr(cited)), which is not in the ledger")
            }
            if !inputs.contains(where: { JSONKey($0.ref) == JSONKey(ref) }) {
                inputs.append(.init(kind: "cited_proposition", ref: ref, sha256: CanonicalJSON.digest(ofRow: row.value)))
            }
        }
        return inputs
    }
}

// MARK: - The command

struct RecordsOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "records",
        abstract: "Turn the result of a check into verification records.",
        subcommands: [ProofreadRecordsOptions.self])
}

extension Reading: ExpressibleByArgument {}

struct ProofreadRecordsOptions: ResultCommand {
    static let configuration = CommandConfiguration(
        commandName: "proofread",
        abstract: "Print one verification record for each walked line of a proofread checklist.",
        discussion: """
            [x] becomes supported, [~] partial, [-] not_attempted; [ ] is not walked and gives none. A \
            line names its proposition by the full id, and the text of that proposition has to begin \
            with the text the line quotes. One line that cannot be used stops the run.
            --reading adds the checks the walk did (covers) and what it read (inputs): the \
            proposition, the propositions it cites unless the walk is empirical, and the files given \
            with --input. --read-at, --model and --run add the day of the reading and the reader. A \
            checklist can state the same in a line `<!-- proofread-record: {...} -->`. The digests are \
            those of the files as they are now, unless that line gives them, so convert a checklist \
            before anything it read changes. --read-ledger gives the ledger as it was, and so the \
            propositions; it gives no other file. Each file of which nothing shows that it is as it \
            was read is named on standard error.
            A checklist under .proofread/ledger/ is that of the second walk of an empirical section and \
            needs --reading ledger. --reading empirical takes a walked line only with its note [E6: ...], \
            which a checklist of the walk that read E1 to E7 does not have.
            Exit codes: 0 the records were printed; 1 a line or the note cannot be used; 2 a file \
            cannot be read or an argument is wrong.
            """)

    @Option(help: "The checklist.")
    var checklist: String

    @Option(help: "The ledger, main.jsonl.")
    var ledger: String

    @Option(help: "The day the records are made, YYYY-MM-DD (default: today in Taipei).")
    var checkedAt: String?

    @Option(help: "Who ran the check.")
    var checker: String?

    @Flag(help: "Skip and list a line whose proposition is not in the ledger with that text.")
    var allowUnmatched = false

    @Option(help: "The walk: derivation (L1 to L5), empirical (E1 to E10) or ledger (L1, L2, L3 and L5).")
    var reading: Reading?

    @Option(help: "The day of the reading, YYYY-MM-DD.")
    var readAt: String?

    @Option(help: "The model that read.")
    var model: String?

    @Option(help: "The run it read in: a session or a job.")
    var run: String?

    @Option(help: "A file that was read: manuscript=<path>, artifact=<path> or sidecar=<path>. Repeat for each file.")
    var input: [String] = []

    @Option(help: "The directory from which the `artifacts` of the propositions are written. Each record then lists those of its proposition.")
    var artifactRoot: String?

    @Option(help: "The ledger as it was when it was read, when it has changed since.")
    var readLedger: String?

    /// Why the run stops, with the exit code.
    private struct Stop: Error {
        let lines: [String]
        let code: Int32
        init(_ line: String, code: Int32 = 2) { lines = ["✗ \(line)"]; self.code = code }
    }

    func result(workingDirectory: URL) -> CommandResult {
        do {
            return try convert(workingDirectory)
        } catch let stop as Stop {
            return CommandResult(stderr: stop.lines, exitCode: stop.code)
        } catch {
            return CommandResult(stderr: ["✗ \((error as? VerificationLedger.Failure)?.message ?? "\(error)")"], exitCode: 2)
        }
    }

    private func convert(_ workingDirectory: URL) throws -> CommandResult {
        func resolve(_ path: String) -> String {
            PythonText.isAbsolute(path) ? PythonText.path(path) : workingDirectory.path + "/" + PythonText.path(path)
        }
        let date = checkedAt ?? Self.today()
        for (name, value) in [("--checked-at", date), ("--read-at", readAt ?? date)] where !VerificationRecord.isDate(value) {
            throw Stop("\(name) \(PythonText.repr(.string(value))) is not a YYYY-MM-DD date")
        }
        let shown = PythonText.path(checklist)
        guard let text = PythonText.decoded(FileManager.default.contents(atPath: resolve(checklist))) else { throw Stop("cannot read \(shown)") }
        func rows(_ path: String) throws -> (VerificationLedger, String) {
            guard let bytes = FileManager.default.contents(atPath: resolve(path)) else { throw Stop("cannot read \(PythonText.path(path))") }
            return (try VerificationLedger(bytes), CheckReport.digest(bytes))
        }
        let (present, presentDigest) = try rows(ledger)

        let (entries, problems, skipped) = ProofreadRecords.read(text, ledger: present, allowUnmatched: allowUnmatched)
        var notes = skipped.map { "⚠ \(shown) \($0) — skipped" }
        func refuse(_ problems: [String]) -> CommandResult {
            CommandResult(stderr: notes + problems.map { "✗ \(shown) \($0)" } + ["✗ no records written"], exitCode: 1)
        }
        if !problems.isEmpty { return refuse(problems) }

        var facts: ProofreadRecords.Facts
        do { facts = try ProofreadRecords.note(in: text) } catch let failure as VerificationLedger.Failure { return refuse([failure.message]) }
        func settle<T: Equatable>(_ name: String, _ given: T?, _ noted: inout T?) throws {
            guard let given else { return }
            if let noted, noted != given { throw Stop("--\(name) says \(given), and the checklist says \(noted)") }
            noted = given
        }
        try settle("reading", reading, &facts.reading)
        try settle("read-at", readAt, &facts.readAt)
        try settle("model", model, &facts.model)
        try settle("run", run, &facts.run)
        for (name, value) in [("--model", facts.model), ("--run", facts.run)] {
            if let value, PythonText.stripped(value).isEmpty { throw Stop("\(name) is empty") }
        }
        if facts.run != nil, facts.model == nil { throw Stop("--run needs --model") }
        if let read = facts.readAt, read > date { throw Stop("the day of the reading, \(read), is after --checked-at, \(date)") }

        guard let walk = facts.reading else {
            if !input.isEmpty || artifactRoot != nil || readLedger != nil || !facts.files.isEmpty || facts.ledger != nil {
                throw Stop("what was read is recorded together with the walk: give --reading")
            }
            if ProofreadRecords.isLedgerWalk(resolve(checklist)) {
                let why = "is the checklist of the second walk of an empirical section, and a record that does not say so would stand for the empirical walk"
                throw Stop("\(shown) \(why); only `propositions records proofread --reading ledger` writes it")
            }
            return CommandResult(stdout: entries.map { record($0, shown, date, facts, []) }, stderr: notes, exitCode: 0)
        }
        if walk != .empirical, let entry = entries.first(where: { PythonText.contains($0.text, "[E6: ") }) {
            return refuse(["L\(entry.line): has the note [E6: …] of an empirical walk, and the reading is \(walk.rawValue)"])
        }
        // An older walk read E1 to E7 and wrote no note, and its marks say nothing about the other three.
        if walk == .empirical, let entry = entries.first(where: { $0.status != "not_attempted" && !PythonText.contains($0.text, "[E6: ") }) {
            return refuse(["L\(entry.line): has no note [E6: …], which the walk of E1 to E10 writes on each line it reads; walk the line again"])
        }

        // The ledger that was read: the one given for it, or the present one.
        var (read, readDigest) = (present, presentDigest)
        if let readLedger { (read, readDigest) = try rows(readLedger) }
        if let noted = facts.ledger, noted != readDigest {
            throw Stop(readLedger == nil ? "the ledger has changed since the checklist was made; give the one that was read with --read-ledger"
                : "--read-ledger is not the ledger that the checklist names")
        }
        if facts.ledger == nil, readLedger == nil {
            notes.append("⚠ nothing shows that \(PythonText.path(ledger)) is the ledger that was read; the digests are those of the ledger as it is now")
        }

        let directory = PythonText.parent(resolve(ledger))
        func file(_ kind: String, _ path: String) throws -> VerificationRecord.Input {
            let ref = ReadingOrder.relativePath(of: URL(fileURLWithPath: path).standardizedFileURL, from: URL(fileURLWithPath: directory).standardizedFileURL)
            guard let bytes = VerificationCheck.contents(ofFile: directory + "/" + ref) else { throw Stop("cannot read the \(kind) \(path)") }
            return .init(kind: kind, ref: ref, sha256: CheckReport.digest(bytes))
        }
        var files = facts.files
        func add(_ new: VerificationRecord.Input, to list: inout [VerificationRecord.Input]) throws {
            guard let old = list.first(where: { $0.kind == new.kind && JSONKey($0.ref) == JSONKey(new.ref) }) else { list.append(new); return }
            if old.sha256 != new.sha256 { throw Stop("the \(new.kind) \(new.ref) has changed since the checklist was made") }
        }
        /// The files whose digest is that of today and of which the note says nothing.
        var unshown: [String] = []
        func addPresent(_ new: VerificationRecord.Input, to list: inout [VerificationRecord.Input]) throws {
            try add(new, to: &list)
            let name = "\(new.kind) \(new.ref)"
            if !facts.files.contains(where: { $0.kind == new.kind && JSONKey($0.ref) == JSONKey(new.ref) }), !unshown.contains(where: { JSONKey($0) == JSONKey(name) }) {
                unshown.append(name)
            }
        }
        for item in input {
            let parts = item.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
            guard parts.count == 2, VerificationRecord.fileKinds.contains(parts[0]), !parts[1].isEmpty else {
                throw Stop("--input \(PythonText.repr(.string(item))) is not <kind>=<path> with a kind of \(VerificationRecord.fileKinds.joined(separator: "/"))")
            }
            try addPresent(file(parts[0], resolve(parts[1])), to: &files)
        }

        var lines: [String] = [], unusable: [String] = [], artifactsLeft = 0
        for entry in entries {
            do {
                // A line out of scope was not read, so what its proposition cites is not looked up.
                guard entry.status != "not_attempted" else { lines.append(record(entry, shown, date, facts, [])); continue }
                var inputs = try ProofreadRecords.propositions(of: entry.row, reading: walk, in: read) + files
                if walk == .empirical, let artifacts = entry.row.value["artifacts"]?.array, !artifacts.isEmpty {
                    if let artifactRoot {
                        for artifact in artifacts {
                            guard let path = artifact["path"]?.string, !path.isEmpty else { throw VerificationLedger.Failure(message: "its proposition has an artifact without a path") }
                            try addPresent(file("artifact", PythonText.isAbsolute(path) ? path : resolve(artifactRoot) + "/" + path), to: &inputs)
                        }
                    } else {
                        artifactsLeft += 1
                    }
                }
                lines.append(record(entry, shown, date, facts, inputs))
            } catch let failure as VerificationLedger.Failure {
                unusable.append("L\(entry.line): \(failure.message)")
            }
        }
        if !unusable.isEmpty { return refuse(unusable) }
        if !unshown.isEmpty {
            notes.append("⚠ nothing shows that these files are as they were read; the digests are those of the files as they are now: \(unshown.joined(separator: ", "))")
        }
        if artifactsLeft > 0 { notes.append("⚠ the artifacts of \(artifactsLeft) proposition(s) are not among the inputs; --artifact-root adds them") }
        return CommandResult(stdout: lines, stderr: notes, exitCode: 0)
    }

    private func record(_ entry: ProofreadRecords.Entry, _ evidence: String, _ date: String, _ facts: ProofreadRecords.Facts,
                        _ inputs: [VerificationRecord.Input]) -> String {
        Revise.dumps(ProofreadRecords.record(entry, evidence: evidence, checkedAt: date, checker: checker, facts: facts, inputs: inputs))
    }

    /// Today in Taipei, UTC+8.
    static func today(_ now: Date = Date()) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        let day = calendar.dateComponents([.year, .month, .day], from: now)
        return String(format: "%04d-%02d-%02d", day.year!, day.month!, day.day!)
    }
}
