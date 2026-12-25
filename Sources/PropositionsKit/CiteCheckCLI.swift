import ArgumentParser
import Foundation

/// The `cite-check` command: its arguments, what it prints and its exit code. Everything is decided
/// here so that it can be tested without starting a process.
public enum CiteCheckCLI {
    public static func run(_ arguments: [String], workingDirectory: URL) -> CommandResult {
        do {
            let command = try CiteCheckRoot.parseAsRoot(arguments)
            if let list = command as? CiteCheckListOptions { return try self.list(list, workingDirectory) }
            if let pages = command as? CiteCheckPagesOptions { return try self.pages(pages, workingDirectory) }
            if let check = command as? CiteCheckCheckOptions { return try self.check(check, workingDirectory) }
            return CommandResult(stdout: CiteCheckRoot.helpMessage().components(separatedBy: "\n"), exitCode: 0)
        } catch let failure as Audit.Failure {
            return CommandResult(stderr: ["error: \(failure.message)"], exitCode: 2)
        } catch {
            let message = CiteCheckRoot.fullMessage(for: error).components(separatedBy: "\n")
            let done = CiteCheckRoot.exitCode(for: error) == .success  // --help, --version
            return done ? CommandResult(stdout: message, exitCode: 0) : CommandResult(stderr: message, exitCode: 2)
        }
    }

    private static func resolve(_ path: String, _ workingDirectory: URL) -> URL {
        path.hasPrefix("/") ? URL(fileURLWithPath: path) : workingDirectory.appendingPathComponent(path)
    }

    // MARK: - list

    private static func list(_ options: CiteCheckListOptions, _ workingDirectory: URL) throws -> CommandResult {
        let manuscript = try CitationPlaces(main: resolve(options.tex, workingDirectory))
        let warnings = manuscript.notRead.map { "[warn] not read: \($0)" }
        if options.records { return CommandResult(stdout: records(manuscript), stderr: warnings, exitCode: warnings.isEmpty ? 0 : 1) }
        func visible(_ text: String) -> String { CiteOrder.visible(text) }
        var lines = ["Entries of the bibliography: \(manuscript.entries.count)"]
        lines += manuscript.entries.map { "  \(visible("\($0.file):L\($0.line)  \($0.key)  \($0.text)"))" }
        lines.append("Citations: \(manuscript.places.count)")
        lines += manuscript.places.map { "  \(visible("\($0.at)  \($0.key)  \\\($0.command)\($0.note)"))" }
        lines.append("Cited, not listed: \(manuscript.unlisted.count)")
        lines += manuscript.unlisted.map { "  \(visible("\($0.at)  \($0.key)"))" }
        lines.append("Listed, not cited: \(manuscript.uncited.count)")
        lines += manuscript.uncited.map { "  \(visible("\($0.file):L\($0.line)  \($0.key)"))" }
        return CommandResult(stdout: lines, stderr: warnings, exitCode: warnings.isEmpty ? 0 : 1)
    }

    /// A record for each entry and each citation, with what the manuscript gives filled in. The
    /// judgments are empty, so `check` refuses each record until it is filled in.
    private static func records(_ manuscript: CitationPlaces) -> [String] {
        func q(_ text: String) -> String { JSONValue.quoted(text) }
        return manuscript.entries.map {
            #"{"kind": "entry", "key": \#(q($0.key)), "work": "", "fulltext": "", "quote": "", "notice": "", "notice_source": "", "access": ""}"#
        } + manuscript.places.map {
            #"{"kind": "citation", "key": \#(q($0.key)), "file": \#(q($0.file)), "line": \#($0.line), "note": \#(q($0.note)), "claim": "", "verdict": "", "quote": "", "challenge": ""}"#
        }
    }

    // MARK: - pages

    /// The text as a reader sees it: a form feed does not show, and Akashic's JSON holds a page in one line.
    private static func pages(_ options: CiteCheckPagesOptions, _ workingDirectory: URL) throws -> CommandResult {
        let url = resolve(options.file, workingDirectory)
        guard let text = PythonText.decoded(FileManager.default.contents(atPath: url.path)),
              let pages = CiteCheck.FullTexts.written(text, json: PythonText.suffix(options.file) == ".json") else {
            throw Audit.Failure(message: "cannot read the full text \(CiteOrder.visible(options.file)) as text")
        }
        let lines = pages.enumerated().flatMap { [CiteCheck.FullTexts.pageLine($0.offset + 1, of: pages.count), $0.element] }
        return CommandResult(stdout: lines, exitCode: 0)
    }

    // MARK: - check

    private static func check(_ options: CiteCheckCheckOptions, _ workingDirectory: URL) throws -> CommandResult {
        let manuscript = try CitationPlaces(main: resolve(options.tex, workingDirectory))
        let url = resolve(options.records, workingDirectory)
        guard let text = PythonText.decoded(FileManager.default.contents(atPath: url.path)) else {
            throw Audit.Failure(message: "cannot read the records \(CiteOrder.visible(options.records)) as UTF-8")
        }
        let directory = options.fulltext.map { resolve($0, workingDirectory) } ?? url.deletingLastPathComponent()
        let result = CiteCheck(manuscript: manuscript, records: text, fulltext: directory.path)

        var lines = result.problems.map(\.rendered) + manuscript.notRead.map { "[C6] not read, so not checked: \($0)" }
        let problems = lines.count
        let waiting = result.rows.filter(\.needsAuthor)
        let shown = options.all ? result.rows : waiting
        if !shown.isEmpty {
            if !lines.isEmpty { lines.append("") }
            lines += ["| Key | Where | The manuscript says | Found | Page and passage | Suggestion |", "|---|---|---|---|---|---|"]
            lines += shown.map { row in
                let found = (row.isClear ? "ok" : row.findings.joined(separator: ", ")) + (row.decided ? " (decided by the author)" : "")
                return "| " + [row.key, row.place, row.claim, found, row.passage, row.suggestion].map(cell).joined(separator: " | ") + " |"
            }
            lines.append("")
        }
        var counts: [(finding: String, count: Int)] = []
        for finding in waiting.flatMap(\.findings) {
            if let index = counts.firstIndex(where: { $0.finding == finding }) { counts[index].count += 1 } else { counts.append((finding, 1)) }
        }
        let decided = result.rows.filter { !$0.isClear && $0.decided }.count
        let clear = problems == 0 && waiting.isEmpty
        lines.append("cite-check: \(clear ? "CLEAR" : "STOP"): \(waiting.count) for the author"
            + (counts.isEmpty ? "" : " (" + counts.map { "\($0.count) \($0.finding)" }.joined(separator: ", ") + ")")
            + ", \(decided) decided by the author, \(result.rows.filter(\.isClear).count) ok, \(problems) not checked or not recorded properly")
        return CommandResult(stdout: lines, exitCode: clear ? 0 : 1)
    }

    /// Text in a cell of a Markdown table.
    private static func cell(_ text: String) -> String {
        CiteOrder.visible(AuditCitations.collapsed(text)).replacingOccurrences(of: "|", with: "\\|")
    }
}

struct CiteCheckRoot: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "cite-check",
        abstract: "The mechanical part of a check of a manuscript's citations.",
        discussion: """
            It lists what has to be checked, and says whether the records of a check cover it and rest on \
            full texts that were read. What a work says is judged by the readers.
            """,
        version: PropositionsVersion.current,
        subcommands: [CiteCheckListOptions.self, CiteCheckPagesOptions.self, CiteCheckCheckOptions.self])
}

struct CiteCheckListOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "list",
        abstract: "List every entry of the bibliography and every citation.",
        discussion: "Exit codes: 0 everything was read; 1 a file, a citation or an entry of the manuscript was not read; 2 an input cannot be read or an argument is wrong.")

    @Option(help: "The main file of the manuscript.")
    var tex: String

    @Flag(help: "Print an empty record for each, to be filled in, instead of the list.")
    var records = false
}

struct CiteCheckPagesOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "pages",
        abstract: "Print a full text with a line before each page that gives its number.",
        discussion: "Exit codes: 0 printed; 2 the file cannot be read as text or an argument is wrong.")

    @Argument(help: "The full text: the JSON of `akashic fulltext text`, or plain text with a form feed after each page.")
    var file: String
}

struct CiteCheckCheckOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "check",
        abstract: "Check the records of a citation check, and list what the author has to see.",
        discussion: """
            Exit codes: 0 every citation and every entry is recorded and nothing waits for the author; \
            1 something waits for the author, a record is missing or does not hold, or something of the \
            manuscript was not read; 2 an input cannot be read or an argument is wrong.
            """)

    @Option(help: "The main file of the manuscript.")
    var tex: String

    @Option(help: "The records, cite-check.jsonl.")
    var records: String

    @Option(help: "The directory of the full texts the records name; by default the directory of the records.")
    var fulltext: String?

    @Flag(help: "Print every row of the table, not only what waits for the author.")
    var all = false
}
