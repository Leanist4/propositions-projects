import ArgumentParser
import Foundation

/// The option `--report <file>` of a check.
struct ReportFileOption: ParsableArguments {
    @Option(name: .customLong("report"), help: "Also write, as JSON, which units each rule examined and which it skipped, to this file (exit code 2 when it cannot be written).")
    var path: String?
}

extension CheckReport {
    /// How every report file begins.
    private static let opening = Data("{\n  \"report\": ".utf8)

    /// Writes the report to `path`, taken from `workingDirectory`. Gives nil, or what kept it from
    /// being written. It takes the place of an earlier report and of nothing else: not of a file in
    /// `inputs`, by whatever path that is named, and not of any other file that holds something.
    func write(to path: String, workingDirectory: URL, inputs: [URL] = []) -> String? {
        let shown = CiteOrder.visible(path)
        guard !path.isEmpty else { return "--report names no file" }
        let target = path.hasPrefix("/") ? URL(fileURLWithPath: path) : workingDirectory.appendingPathComponent(path)
        var there = stat()
        if stat(target.path, &there) == 0 {
            guard there.st_mode & S_IFMT == S_IFREG else { return "the report \(shown) is there and is not a regular file" }
            for input in inputs {
                var read = stat()
                if stat(input.path, &read) == 0, read.st_dev == there.st_dev, read.st_ino == there.st_ino {
                    return "the report \(shown) would be written over a file that the command reads"
                }
            }
            guard let old = try? Data(contentsOf: target), old.isEmpty || old.starts(with: CheckReport.opening) else {
                return "the report \(shown) is there and is not a report"
            }
        }
        do {
            // Links followed, so that a report named through one is replaced and not the link.
            try Data((json.joined(separator: "\n") + "\n").utf8).write(to: target.resolvingSymlinksInPath(), options: .atomic)
            return nil
        } catch {
            return "the report \(shown) cannot be written"
        }
    }

    /// The report of a run that stopped before its rules judged anything.
    static func stopped(_ command: String, mode: [String: String] = [:], rules: [(id: String, unit: Unit)], reason: String) -> CheckReport {
        CheckReport(command: command, mode: mode, rules: rules.map { item in
            var rule = Rule(item.id, unit: item.unit)
            rule.notRun = reason
            return rule
        })
    }

    /// For `scope`: a place whose command names a file that the input tree does not hold.
    static func unreadImport(_ place: String) -> String { "not read: what \\subimport, \\subfile or \\import names at \(place)" }

    /// The one unit of a rule that judges the whole article.
    static let article = "article"

    /// The name of each proposition of a ledger as a unit: its id, or its line in the ledger when it
    /// has none that is a non-empty string, when another one that is not retired has the same id
    /// (docs/OBLIGATIONS.md, "Units"), or when the id itself reads like a line. A retired proposition
    /// gives way to one that is not. `retired` is whether its block is well formed (`Ledger.isRetired`).
    /// `word` is what stands before the number when it is not that of a line.
    static func names(of propositions: [(line: Int, id: String?, retired: Bool)], word: String = "line") -> [String] {
        var live: [JSONKey: Int] = [:], retired: [JSONKey: Int] = [:]
        for item in propositions {
            guard let id = item.id else { continue }
            if item.retired { retired[JSONKey(id), default: 0] += 1 } else { live[JSONKey(id), default: 0] += 1 }
        }
        return propositions.map { item in
            let byLine = "\(word) \(item.line)"
            guard let id = item.id, !id.isEmpty, !readsAsPlace(id, word) else { return byLine }
            let sharers = item.retired ? (live[JSONKey(id)] ?? 0) + (retired[JSONKey(id)] ?? 0) : live[JSONKey(id)] ?? 0
            return sharers == 1 ? id : byLine
        }
    }

    /// Whether an id reads like the place of a unit in its list: the word, a space and digits.
    static func readsAsPlace(_ id: String, _ word: String) -> Bool {
        let scalars = Array(id.unicodeScalars), prefix = Array("\(word) ".unicodeScalars)
        return scalars.count > prefix.count && scalars.starts(with: prefix)
            && scalars[prefix.count...].allSatisfy { ("0"..."9").contains($0) }
    }
}

extension CommandResult {
    /// Why a run stopped: the last line on standard error, without what introduces it.
    var reason: String {
        let line = stderr.last ?? ""
        return ["error: ", "✗ "].first { line.hasPrefix($0) }.map { String(line.dropFirst($0.count)) } ?? line
    }

    /// The result with the report written beside it when `path` is given. When it cannot be written the
    /// result stands as it is, the reason is added on standard error, and the exit code is 2.
    func reporting(_ report: CheckReport, to path: String?, workingDirectory: URL, inputs: [URL]) -> CommandResult {
        guard let path, let problem = report.write(to: path, workingDirectory: workingDirectory, inputs: inputs) else { return self }
        return CommandResult(stdout: stdout, stderr: stderr + ["error: \(problem)"], exitCode: 2)
    }
}
