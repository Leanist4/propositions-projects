import ArgumentParser
import Foundation

/// The `tschema-check` command: its arguments, what it prints and its exit code. Everything is decided
/// here so that it can be tested without starting a process.
public enum TschemaCheckCLI {
    public static func run(_ arguments: [String], workingDirectory: URL) -> CommandResult {
        do {
            let options = try TschemaCheckOptions.parse(arguments)
            return check(records: options.records, document: options.document, workingDirectory: workingDirectory)
        } catch {
            let message = TschemaCheckOptions.fullMessage(for: error).components(separatedBy: "\n")
            if TschemaCheckOptions.exitCode(for: error) == .success { return CommandResult(stdout: message, exitCode: 0) }
            return CommandResult(stderr: message, exitCode: 2)
        }
    }

    private static func check(records recordsPath: String, document documentPath: String, workingDirectory: URL) -> CommandResult {
        func resolve(_ path: String) -> URL {
            path.hasPrefix("/") ? URL(fileURLWithPath: path) : workingDirectory.appendingPathComponent(path)
        }
        var texts: [String] = []
        for path in [recordsPath, documentPath] {
            guard let text = PythonText.decoded(FileManager.default.contents(atPath: resolve(path).path)) else {
                return CommandResult(stderr: ["✗ cannot read input: \(PythonText.path(path))"], exitCode: 2)
            }
            texts.append(text)
        }
        let records = TschemaCheck.records(texts[0])
        let report = TschemaCheck.check(records: records, document: texts[1],
                                        directory: resolve(recordsPath).deletingLastPathComponent(),
                                        latex: PythonText.suffix(documentPath) == ".tex")
        var lines = ["Records:  \(PythonText.path(recordsPath)) (\(records.count) line(s))",
                     "Document: \(PythonText.path(documentPath))"]
        lines += (report.errors + report.warnings).map(\.rendered)
        lines.append("Source coverage (per type; never merged):")
        if report.coverage.isEmpty { lines.append("  (no claim names a source)") }
        for (type, count) in report.coverage.sorted(by: { $0.key < $1.key }) {
            lines.append("  \(type): \(count.checked) checked against the source, \(count.noPath + count.noEvidence) not machine-checked "
                + "(\(count.noPath) no local path, \(count.noEvidence) no evidence)")
        }
        if !report.errors.isEmpty {
            return CommandResult(stdout: lines + ["=== \(report.errors.count) ERROR(s) ==="], exitCode: 1)
        }
        let checked = report.coverage.values.reduce(0) { $0 + $1.checked }
        let total = report.coverage.values.reduce(0) { $0 + $1.checked + $1.noPath + $1.noEvidence }
        return CommandResult(stdout: lines + ["✓ NO ERRORS — \(checked) of \(total) claim(s) checked against their source"], exitCode: 0)
    }
}

struct TschemaCheckOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "tschema-check",
        abstract: "Mechanical checks for a tschema-check record file.",
        discussion: """
            Every recorded statement has to be in the checked document, and every quoted piece of \
            evidence in the source file it names. How well the source supports the statement is \
            judged by the reviewer.
            Exit codes: 0 no error; 1 at least one error; 2 a file cannot be read or an argument is wrong.
            """,
        version: PropositionsVersion.current)

    @Option(help: "The record file, tschema.jsonl. Source paths are relative to its directory.")
    var records: String

    @Option(help: "The checked document.")
    var document: String
}
