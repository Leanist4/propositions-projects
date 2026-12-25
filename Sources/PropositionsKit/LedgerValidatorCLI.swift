import ArgumentParser
import Foundation

/// `propositions validate ledger`.
struct ValidateLedgerOptions: ResultCommand {
    static let configuration = CommandConfiguration(
        commandName: "ledger",
        abstract: "Check a propositions ledger against its manuscript, rules R1 to R13.",
        discussion: """
            It writes neither the ledger nor the manuscript. With --report it also writes, for each rule, \
            which propositions the rule examined, which gave it nothing to compare and which it skipped, \
            with the reason, and the SHA-256 of every file it read. The lines it prints are the same \
            with and without that option.
            Exit codes: 0 no error; 1 at least one error, or a warning with --strict; 2 a file cannot \
            be read, a field is not of its type so that a rule cannot use it, or an argument is wrong. \
            With 2 there is no report.
            """,
        subcommands: [ViewOrdinalOptions.self])

    @Option(help: "The ledger, one proposition to a line (default: \(LedgerValidation.defaultDirectory)/main.jsonl with the _meta.json beside it).")
    var jsonl: String?

    @Option(help: "A ledger of the older layout, one JSON object; not together with --jsonl.")
    var json: String?

    @Option(help: "The metadata of the ledger given with --jsonl, _meta.json.")
    var meta: String?

    @Option(help: "The manuscript's main file.")
    var tex = "manuscript/main.tex"

    @Flag(help: "Fail on a warning too.")
    var strict = false

    @Option(help: "Write what each rule looked at to this file, as JSON.")
    var report: String?

    func validate() throws {
        if json != nil, jsonl != nil { throw ValidationError("--json and --jsonl cannot be given together.") }
    }

    func result(workingDirectory: URL) -> CommandResult {
        let paths = LedgerValidation.paths(jsonl: jsonl, json: json, meta: meta, tex: tex, workingDirectory)
        let (result, found) = LedgerValidation.run(paths, strict: strict, workingDirectory: workingDirectory)
        guard let report, let found else { return result }
        let target = LedgerInput.resolve(report, workingDirectory)
        func place(_ url: URL) -> String { url.resolvingSymlinksInPath().standardizedFileURL.path }
        let isInput = found.inputs.contains { place(LedgerInput.resolve($0.path, workingDirectory)) == place(target) }
        func refuse(_ problem: String) -> CommandResult {
            CommandResult(stdout: result.stdout, stderr: result.stderr + ["✗ the report was not written: \(problem)"], exitCode: 2)
        }
        if isInput { return refuse("\(report) is a file the check reads") }
        do {
            try Data((found.json.joined(separator: "\n") + "\n").utf8).write(to: target, options: .atomic)
        } catch {
            return refuse("\(report) cannot be written")
        }
        return result
    }
}

struct ViewOrdinalOptions: ResultCommand {
    static let configuration = CommandConfiguration(
        commandName: "view-ordinal",
        abstract: "Print the display ordinal of each proposition of a ledger, such as P037.",
        discussion: """
            The ordinal is the place of a proposition by its containing_block and then by its line; it is \
            stored nowhere. Exit codes: 0 printed; 1 the ledger does not hold the id given with --uuid; 2 the \
            ledger cannot be read, or an argument is wrong.
            """)

    @Argument(help: "The ledger, one proposition to a line.")
    var path: String

    @Option(help: "Print the ordinal of this id only.")
    var uuid: String?

    func result(workingDirectory: URL) -> CommandResult {
        LedgerValidation.viewOrdinal(path: path, uuid: uuid, workingDirectory: workingDirectory)
    }
}
