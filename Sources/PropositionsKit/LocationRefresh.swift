import ArgumentParser
import Foundation

/// `propositions locations`: writes the lines at which the text of each proposition stands into its
/// `location`. The port of refresh-prop-locations.py; the specification `location-refresh` lists where the
/// two differ.
///
/// `revise relocate` serves another purpose: it takes a ledger over to a revised manuscript. It looks for
/// the text as it is written, in every file, and can write a new text. This command looks for the
/// normalized text, in the file that the `location` names, and changes nothing but the `location`.
public enum LocationRefresh {
    struct Failure: Error {
        let message: String
    }

    /// One proposition of the ledger, with what the command reads of it.
    private struct Row {
        let line: Int
        let members: [JSONMember]
        let text: String
        /// Whether the location is a string or absent, and which file and line it names.
        let location: JSONValue?
        let claim: Location?

        init(_ value: JSONValue, line: Int) throws {
            guard let members = value.members else { throw Failure(message: "line \(line) of the ledger is not a JSON object") }
            (self.line, self.members, location) = (line, members, value["location"])
            guard let text = value["text"].map({ $0.string }) ?? "" else { throw Failure(message: "the text on line \(line) of the ledger is not a string") }
            self.text = text
            switch location {
            case .string(let written): claim = Location.parse(written)
            // What Python takes for no location.
            case nil, .null, .bool(false): claim = nil
            case .number(let number) where number.digits.isEmpty: claim = nil
            case .array(let items) where items.isEmpty: claim = nil
            case .object(let items) where items.isEmpty: claim = nil
            default: throw Failure(message: "the location on line \(line) of the ledger is not a string")
            }
        }

        /// The file named, as the input tree has it: nil for the main file.
        var file: String? { claim?.file == "main.tex" ? nil : claim?.file }

        /// The location as a message shows it, `?` when the key is missing.
        var shown: String { location == nil ? "?" : location!.string ?? PythonText.repr(location) }

        func id() throws -> String {
            guard case .string(let id)? = members.last(where: { JSONKey($0.key) == JSONKey("id") })?.value else {
                throw Failure(message: "the proposition on line \(line) of the ledger has no id that is a string")
            }
            return Array(id.unicodeScalars.prefix(8)).asText
        }
    }

    private static func rows(_ data: Data) throws -> [Row] {
        guard !data.starts(with: [0xEF, 0xBB, 0xBF]), let text = PythonText.decoded(data) else {
            throw Failure(message: "the ledger begins with a byte-order mark, or is not UTF-8")
        }
        return try LatexLine.splitLines(text).enumerated().compactMap { index, line in
            let body = PythonText.stripped(line)
            if body.isEmpty { return nil }
            guard let value = try? JSONValue.parse(body) else { throw Failure(message: "line \(index + 1) of the ledger is not JSON") }
            return try Row(value, line: index + 1)
        }
    }

    /// A value whose numbers are written as Python writes them once it has read them (`1.50` as `1.5`).
    private static func pythonNumbers(_ value: JSONValue) -> JSONValue {
        switch value {
        case .number(let number):
            let text = PythonText.repr(value)
            let literal = text == "inf" ? "Infinity" : text == "-inf" ? "-Infinity" : text
            return .number(JSONNumber(negative: number.negative, integer: "0", fraction: "", exponent: 0, literal: literal))
        case .array(let items): return .array(items.map(pythonNumbers))
        case .object(let members): return .object(members.map { JSONMember(key: $0.key, value: pythonNumbers($0.value)) })
        default: return value
        }
    }

    /// Why the input tree could not be read, in the words of the Python tool.
    private static func message(_ error: any Error, directory: URL) -> String {
        func name(_ file: String) -> String { PythonText.parts(file).last ?? file }
        func path(_ file: String) -> String { directory.appendingPathComponent(file).standardizedFileURL.path }
        switch error as? InputTreeError {
        case .missing(let target, let file, let line): return "\\input target not found: \(target) (referenced at \(name(file)):\(line))"
        case .absolute(let target, let file, let line): return "absolute \\input path refused at \(name(file)):\(line): \(target)"
        case .tooDeep(let file, let limit): return "\\input nesting exceeds max depth \(limit) at \(path(file))"
        case .unreadable(let file): return "cannot read \(path(file))"
        default: return "\(error)"
        }
    }

    /// Exit codes: 0 every proposition is placed; 1 at least one is not; 2 a file cannot be read, a line is
    /// not a proposition, the ledger cannot be written, or an argument is wrong.
    public static func run(jsonl: String, tex: String, dryRun: Bool, workingDirectory: URL) -> CommandResult {
        var out: [String] = []
        func stop(_ message: String) -> CommandResult { CommandResult(stderr: out + ["error: \(message)"], exitCode: 2) }
        let ledger = ReviseRun.resolve(jsonl, workingDirectory), main = ReviseRun.resolve(tex, workingDirectory)
        guard FileManager.default.fileExists(atPath: ledger.path) else { return stop("jsonl not found: \(PythonText.path(jsonl))") }
        guard FileManager.default.fileExists(atPath: main.path) else { return stop("tex not found: \(PythonText.path(tex))") }

        let resolved = main.resolvingSymlinksInPath().standardizedFileURL
        let directory = resolved.deletingLastPathComponent()
        let order: ReadingOrder
        do {
            order = try ReadingOrder(mainFile: main)
        } catch {
            return CommandResult(stderr: ["✗ input-tree resolution failed: \(message(error, directory: directory))"], exitCode: 2)
        }
        out = order.skippedImports.map {
            "[warn] non-standard import macro skipped at \(PythonText.parts($0).last ?? $0) (\\subimport/\\subfile unsupported)"
        }
        guard let snapshot = LedgerOrder.read(ledger) else { return stop("the ledger is not a regular file that can be read: \(PythonText.path(jsonl))") }

        var updated = 0, unmatched = 0, unplaced = 0
        var written = "", total = 0
        do {
            let rows = try rows(snapshot.data)
            total = rows.count
            // The part files by the name a location gives them; the main file under no name.
            var files: [JSONKey?: URL] = [nil: resolved]
            for key in order.files.dropFirst() { files[JSONKey(key)] = directory.appendingPathComponent(key) }
            let groups = Dictionary(grouping: rows) { $0.file.map { JSONKey($0) } }
            var finders: [JSONKey?: LocationFinder] = [:]
            for (key, group) in groups {
                guard let url = files[key] else { continue }
                guard let content = Audit.text(of: url) else { throw Failure(message: "cannot read \(url.path) as UTF-8") }
                finders[key] = LocationFinder(content, texts: group.map { MatchText.normalized($0.text) })
            }
            for row in rows {
                var members = Revise.deduplicated(row.members)
                defer { written += Revise.dumps(pythonNumbers(.object(members))) + "\n" }
                func leave(_ reason: String) throws { out.append("⚠ \(try row.id()) (\(row.shown)): \(reason)") }
                guard let finder = finders[row.file.map { JSONKey($0) }] else {
                    unmatched += 1
                    try leave("location file not in input tree — leaving location unchanged")
                    continue
                }
                let file = row.file ?? "main.tex"
                guard let wanted = LocationFinder.Wanted(row.text) else {
                    unmatched += 1
                    try leave("prop.text empty / whitespace-only — cannot locate")
                    continue
                }
                guard finder.holds(wanted.normalized) else {
                    unmatched += 1
                    try leave("text (normalized) NOT in \(file) — leaving location unchanged")
                    continue
                }
                let spans = finder.spans(of: wanted.normalized)
                guard !spans.isEmpty else {
                    unplaced += 1
                    try leave("R1 passes but anchor failed — location unchanged")
                    continue
                }
                let place = finder.place(wanted, among: spans, claimed: row.claim?.start)
                let location = "\(file):L\(place.start)" + (place.end > place.start ? "-L\(place.end)" : "")
                if row.location != .string(location) {
                    updated += 1
                    members = Revise.setting(members, "location", to: .string(location))
                    out.append("✓ \(try row.id()): \(row.shown) → \(location)")
                }
            }
        } catch {
            return stop((error as? Failure)?.message ?? "\(error)")
        }

        if !dryRun, Data(written.utf8) != snapshot.data {
            // The rename below asks for no permission on the ledger itself; the script does.
            guard access(ledger.path, W_OK) == 0 || errno != EACCES && errno != EROFS else {
                return stop("the ledger is write-protected; nothing was written")
            }
            do {
                if !(try LedgerOrder.write(Data(written.utf8), to: ledger, replacing: snapshot)) {
                    out.append("[warn] the ledger was replaced, but its directory could not be synced")
                }
            } catch {
                return stop((error as? LedgerOrder.Failure)?.message ?? "the ledger could not be written")
            }
        }
        out += ["", "=== \(PythonText.parts(jsonl).last ?? jsonl) ===", "total props: \(total)", "updated: \(updated)",
                "R1 match failed: \(unmatched)", "anchor failed: \(unplaced)"]
        if dryRun { out.append("(dry-run — no changes written)") }
        return CommandResult(stderr: out, exitCode: unmatched > 0 || unplaced > 0 ? 1 : 0)
    }
}

struct LocationsOptions: ResultCommand {
    static let configuration = CommandConfiguration(
        commandName: "locations",
        abstract: "Write the lines at which the text of each proposition stands into its location.",
        discussion: """
            Writes the ledger unless --dry-run is given. For a ledger whose text fits the manuscript and \
            whose line numbers have drifted: each text is looked for in the file its location names \
            (without one, in the main file), with math delimiters, comments, line breaks and structural \
            commands left out of the comparison, and only the location is changed. Of several places \
            the one nearest the stored line is taken. The lines run from the first delimiter of the \
            text, such as \\[, to the last. A text that is not found is named, and its location stays.
            After a revision that moved text to another file, changed it or took it out, use \
            `propositions revise relocate`, which looks for the text as it is written in every file, can \
            write a new text and writes only with --write. The report goes to standard error.
            Exit codes: 0 every text is found; 1 at least one is not, and the others are written; 2 a \
            file cannot be read, a line of the ledger is not a proposition, the ledger cannot be \
            written, or an argument is wrong. With 2 nothing is written.
            """)

    @Option(help: "The ledger.")
    var jsonl: String

    @Option(help: "The manuscript's main file.")
    var tex = CiteOrderRun.defaultMainFile

    @Flag(help: "Show what would change and write nothing.")
    var dryRun = false

    func result(workingDirectory: URL) -> CommandResult {
        LocationRefresh.run(jsonl: jsonl, tex: tex, dryRun: dryRun, workingDirectory: workingDirectory)
    }
}
