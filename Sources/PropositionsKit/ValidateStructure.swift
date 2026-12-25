import ArgumentParser
import Foundation
#if canImport(Darwin)
import Darwin
#endif

/// `propositions validate structure`: the port of `validate-structure.py` (issue 68), with the report of what
/// each rule examined, which the Python does not have.
struct ValidateStructureOptions: ResultCommand {
    enum Format: String, ExpressibleByArgument, CaseIterable { case text, json }

    static let configuration = CommandConfiguration(
        commandName: "structure",
        abstract: "Check a ledger's article-structure sidecars, format 2.0 (S1-S9).",
        discussion: """
            The rules are those of docs/STRUCTURE.md. The command reads the ledger, structure.json and \
            discourse.jsonl, and the vocabulary when a record has a move or a paragraph has a type; then \
            --vocabulary has to be given, because the vocabulary is a file of the plugin and not of this command.
            With --report, the units that each rule examined, those that gave it nothing to compare and \
            those that it skipped, with the reason, are written to a file as JSON, with the SHA-256 of every \
            file that was read. No report is written when the exit code is 2. Nothing else is written.
            Exit codes: 0 no rule fails (warnings and information allowed); 1 at least one rule fails; 2 an \
            input file is missing, unreadable or not valid JSON, structure_version is not "2.0", the \
            vocabulary is needed and cannot be used, the report cannot be written, or an argument is wrong.
            """)

    @Option(help: "The ledger (main.jsonl).")
    var jsonl: String

    @Option(help: "The structure file (default: structure.json beside the ledger).")
    var structure: String?

    @Option(help: "The discourse file (default: discourse.jsonl beside the ledger).")
    var discourse: String?

    @Option(help: "The vocabulary of moves and paragraph types (vocabulary.yaml in the plugin's catalog directory).")
    var vocabulary: String?

    @Flag(help: "An unfinished draft: open commitments and an empty thesis are information, and a head may be pending in the last paragraph.")
    var partial = false

    @Option(help: "What is printed: text or json.")
    var format = Format.text

    @Option(help: "The file to write what each rule examined to, as JSON.")
    var report: String?

    func result(workingDirectory: URL) -> CommandResult {
        let files = Files(workingDirectory: workingDirectory)
        let ledgerPath = PythonText.path(jsonl)
        func beside(_ given: String?, _ name: String) -> String { given.map(PythonText.path) ?? Files.sibling(of: ledgerPath, name) }
        let structurePath = beside(structure, "structure.json"), discoursePath = beside(discourse, "discourse.jsonl")
        var inputs: [CheckReport.Input] = []
        /// The text of a file; the bytes that are judged are the ones the report has the digest of.
        func read(_ path: String, missing: String) throws -> String {
            guard files.isRegular(path) else { throw StructureCheck.Failure(message: "\(missing): \(path)") }
            guard let data = files.data(path), let text = Files.text(data) else {
                throw StructureCheck.Failure(message: "\(path): cannot be read as UTF-8 text")
            }
            inputs.append(.init(path: path, bytes: data))
            return text
        }
        let check: StructureCheck
        do {
            let ledgerText = try read(ledgerPath, missing: "ledger not found")
            let ledger: StructureCheck.Ledger
            do {
                ledger = try StructureCheck.ledger(ledgerText)
            } catch let failure as StructureCheck.Failure {
                throw StructureCheck.Failure(message: "\(ledgerPath): \(failure.message)")
            }
            let records = try StructureCheck.records(try read(discoursePath, missing: "discourse sidecar not found"),
                                                     file: Files.name(discoursePath), positions: ledger.positions)
            let article = try StructureCheck.structure(try read(structurePath, missing: "structure sidecar not found"), file: Files.name(structurePath))
            check = try StructureCheck(ledger: ledger, records: records, structure: article, partial: partial) {
                guard let vocabulary else {
                    throw StructureCheck.Failure(message: "the sidecars have moves or paragraph types; name their vocabulary with "
                        + "--vocabulary (catalog/vocabulary.yaml in the directory of the propositions plugin)")
                }
                let path = PythonText.path(vocabulary)
                return try MoveVocabulary(try read(path, missing: "vocabulary not found"), name: Files.name(path))
            }
        } catch {
            let message = (error as? StructureCheck.Failure)?.message ?? (error as? MoveVocabulary.Failure)?.message ?? "\(error)"
            return CommandResult(stderr: ["error: \(message)"], exitCode: 2)
        }
        let lines = format == .json ? Self.json(check, ledger: ledgerPath) : Self.text(check)
        if let report {
            let made = CheckReport(command: "validate structure", mode: partial ? ["partial": "true"] : [:], inputs: inputs,
                                   rules: StructureReport.rules(check))
            if let problem = files.write(made.json, to: PythonText.path(report), notOver: inputs.map(\.path)) {
                return CommandResult(stdout: lines, stderr: ["error: \(problem)"], exitCode: 2)
            }
        }
        return CommandResult(stdout: lines, exitCode: check.count(.error) > 0 ? 1 : 0)
    }

    // MARK: - What is printed

    static func text(_ check: StructureCheck) -> [String] {
        var out: [String] = []
        for (rule, name) in StructureCheck.rules {
            let problems = check.problems(of: rule)
            let counted = problems.filter { $0.severity != .info }.count
            out.append("[\(check.status(of: rule))] \(rule) \(name)" + (counted > 0 ? " (\(counted) problem(s))" : ""))
            for problem in problems {
                out.append(problem.severity == .info ? "  [INFO] \(rule) \(problem.place): \(problem.message)"
                    : "  [\(rule)] \(problem.place): \(problem.message)" + (problem.severity == .warning ? " (warning)" : ""))
            }
        }
        let errors = check.count(.error)
        return out + ["\(errors > 0 ? "FAIL" : "OK"): \(errors) error(s), \(check.count(.warning)) warning(s)"]
    }

    /// The JSON of `json.dumps(…, ensure_ascii=False, indent=1)`.
    static func json(_ check: StructureCheck, ledger: String) -> [String] {
        func q(_ text: String) -> String { PythonText.jsonString(text) }
        func number(_ value: Int?) -> String { value.map(String.init) ?? "null" }
        var out = ["{", " \"ledger\": \(q(ledger)),", " \"partial\": \(check.partial),", " \"rules\": ["]
        for (index, (rule, name)) in StructureCheck.rules.enumerated() {
            out += ["  {", "   \"rule\": \(q(rule)),", "   \"name\": \(q(name)),", "   \"status\": \(q(check.status(of: rule))),"]
            let problems = check.problems(of: rule)
            out.append(problems.isEmpty ? "   \"problems\": []" : "   \"problems\": [")
            for (place, problem) in problems.enumerated() {
                out += ["    {", "     \"severity\": \(q(problem.severity.rawValue)),", "     \"position\": \(number(problem.position)),",
                        "     \"prop_id\": \(PythonText.jsonScalar(problem.position == nil ? nil : problem.id)),",
                        "     \"line\": \(number(problem.line)),", "     \"message\": \(q(problem.message))",
                        place == problems.count - 1 ? "    }" : "    },"]
            }
            if !problems.isEmpty { out.append("   ]") }
            out.append(index == StructureCheck.rules.count - 1 ? "  }" : "  },")
        }
        return out + [" ]", "}"]
    }

    // MARK: - Files

    /// Paths as `pathlib` writes them, and the files they name.
    private struct Files {
        let workingDirectory: URL

        private func resolve(_ path: String) -> String {
            PythonText.isAbsolute(path) ? path : workingDirectory.path + "/" + path
        }

        static func name(_ path: String) -> String { PythonText.parts(path).last ?? "" }

        /// `Path(path).parent / name`
        static func sibling(of path: String, _ name: String) -> String {
            let directory = PythonText.parent(path)
            return PythonText.path(directory + name)
        }

        /// `Path.is_file()`
        func isRegular(_ path: String) -> Bool {
            var info = stat()
            return !path.unicodeScalars.contains("\0") && stat(resolve(path), &info) == 0 && info.st_mode & S_IFMT == S_IFREG
        }

        func data(_ path: String) -> Data? { try? Data(contentsOf: URL(fileURLWithPath: resolve(path))) }

        /// Strict UTF-8 that keeps a byte-order mark, as Python reads a text; nil for anything else.
        static func text(_ data: Data) -> String? {
            let text = String(decoding: data, as: UTF8.self)
            return text.utf8.elementsEqual(data) ? text : nil
        }

        /// Writes the lines, or says why not. A file that was read is not written over.
        func write(_ lines: [String], to path: String, notOver inputs: [String]) -> String? {
            func identity(_ path: String) -> [UInt64]? {
                var info = stat()
                return stat(resolve(path), &info) == 0 ? [UInt64(truncatingIfNeeded: info.st_dev), UInt64(truncatingIfNeeded: info.st_ino)] : nil
            }
            if let target = identity(path), inputs.contains(where: { identity($0) == target }) {
                return "the report would replace \(path), a file that was read"
            }
            do {
                try Data((lines.joined(separator: "\n") + "\n").utf8).write(to: URL(fileURLWithPath: resolve(path)))
                return nil
            } catch {
                return "cannot write the report \(path)"
            }
        }
    }
}

extension PythonText {
    /// A string as `json.dumps(…, ensure_ascii=False)` writes it.
    static func jsonString(_ text: String) -> String {
        var out = "\""
        for scalar in text.unicodeScalars {
            switch scalar {
            case "\"": out += "\\\""
            case "\\": out += "\\\\"
            case "\n": out += "\\n"
            case "\r": out += "\\r"
            case "\t": out += "\\t"
            case "\u{08}": out += "\\b"
            case "\u{0C}": out += "\\f"
            default:
                if scalar.value < 0x20 {
                    let hex = String(scalar.value, radix: 16)
                    out += "\\u" + String(repeating: "0", count: 4 - hex.count) + hex
                } else {
                    out.unicodeScalars.append(scalar)
                }
            }
        }
        return out + "\""
    }

    /// A string, a number, true, false or null as `json.dumps` writes it.
    static func jsonScalar(_ value: JSONValue?) -> String {
        switch value {
        case let .string(text)?: jsonString(text)
        case let .bool(truth)?: truth ? "true" : "false"
        case nil, .null?: "null"
        case let value?: ["inf": "Infinity", "-inf": "-Infinity"][repr(value)] ?? repr(value)
        }
    }
}
