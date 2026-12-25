import Foundation

/// The commands `revise retire`, `revise check` and `revise redirect`.
public enum ReviseRun {
    static func resolve(_ path: String, _ directory: URL) -> URL {
        path.hasPrefix("/") ? URL(fileURLWithPath: path) : directory.appendingPathComponent(path)
    }

    static func refuse(_ message: String) -> CommandResult { CommandResult(stderr: ["error: \(message)"], exitCode: 2) }

    static func readLedger(_ jsonl: String, _ directory: URL) -> LedgerOrder.Snapshot? {
        LedgerOrder.read(resolve(jsonl, directory))
    }

    /// The other ledgers named by `<ledger>#<id>`, relative to `ledgerDir` when given (the place of
    /// the original when `jsonl` is a copy), else to the ledger's own directory (issue 133).
    static func others(_ jsonl: String, ledgerDir: String?, _ directory: URL) -> ReviseLedger.OtherLedgers {
        let ledger = resolve(jsonl, directory)
        let base = ledgerDir.map { resolve($0, directory) } ?? ledger.deletingLastPathComponent()
        return ReviseLedger.OtherLedgers(directory: base, itself: .init([ledger, base.appendingPathComponent(ledger.lastPathComponent)]))
    }

    /// Writes the ledger when `write` is set and it changed. A dry run that would change it exits
    /// with 1; a write, and a run that changes nothing, with 0.
    static func finish(_ out: [String], new: Data, snapshot: LedgerOrder.Snapshot, jsonl: String, write: Bool,
                       directory: URL, notes: [String] = []) -> CommandResult {
        guard new != snapshot.data else { return CommandResult(stdout: out + ["nothing to change"], stderr: notes, exitCode: 0) }
        guard write else { return CommandResult(stdout: out, stderr: notes, exitCode: 1) }
        do {
            let synced = try LedgerOrder.write(new, to: resolve(jsonl, directory), replacing: snapshot)
            let warn = synced ? [] : ["[warn] the ledger was replaced, but its directory could not be synced"]
            return CommandResult(stdout: out + ["written: \(CiteOrder.visible(jsonl))"], stderr: notes + warn, exitCode: 0)
        } catch let failure as LedgerOrder.Failure {
            return CommandResult(stdout: out, stderr: notes + ["error: \(failure.message)"], exitCode: 2)
        } catch {
            return CommandResult(stdout: out, stderr: notes + ["error: the ledger could not be written"], exitCode: 2)
        }
    }

    /// Exit codes: 0 written; 1 a dry run; 2 an argument is wrong, an id does not name one live
    /// proposition, a replacement is not a live proposition, or the ledger cannot be read.
    public static func retire(jsonl: String, retirements: [String], since: String, mechanism: String, match: String,
                              reason: String, ref: String?, ledgerDir: String? = nil, write: Bool, workingDirectory: URL) -> CommandResult {
        guard !retirements.isEmpty else { return refuse("name at least one proposition with --retire") }
        guard let snapshot = readLedger(jsonl, workingDirectory) else {
            return refuse("ledger not found, or not a regular file that can be read: \(CiteOrder.visible(jsonl))")
        }
        do {
            let (new, out) = try ReviseLedger.retire(snapshot.data, retirements: try retirements.map { try ReviseLedger.retirement($0) },
                                                     since: since, mechanism: mechanism, match: match, reason: reason, ref: ref,
                                                     others: others(jsonl, ledgerDir: ledgerDir, workingDirectory))
            return finish(out, new: new, snapshot: snapshot, jsonl: jsonl, write: write, directory: workingDirectory)
        } catch let failure as Revise.Failure {
            return refuse(failure.message)
        } catch {
            return refuse("the ledger could not be read")
        }
    }

    /// Exit codes: 0 written, or nothing to change; 1 a dry run that would change the ledger; 2 an
    /// argument is wrong, an id does not name one retired proposition, a replacement is not a live
    /// proposition, or the ledger cannot be read.
    public static func repoint(jsonl: String, retirements: [String], ledgerDir: String? = nil, write: Bool, workingDirectory: URL) -> CommandResult {
        guard !retirements.isEmpty else { return refuse("name at least one retired proposition with --repoint") }
        guard let snapshot = readLedger(jsonl, workingDirectory) else {
            return refuse("ledger not found, or not a regular file that can be read: \(CiteOrder.visible(jsonl))")
        }
        do {
            let items = try retirements.map { try ReviseLedger.retirement($0, option: "--repoint") }
            let (new, out) = try ReviseLedger.repoint(snapshot.data, retirements: items, others: others(jsonl, ledgerDir: ledgerDir, workingDirectory))
            return finish(out, new: new, snapshot: snapshot, jsonl: jsonl, write: write, directory: workingDirectory)
        } catch let failure as Revise.Failure {
            return refuse(failure.message)
        } catch {
            return refuse("the ledger could not be read")
        }
    }

    /// Exit codes: 0 every `replaced_by` names live propositions; 1 at least one does not; 2 the
    /// ledger cannot be read.
    public static func check(jsonl: String, ledgerDir: String? = nil, report path: String? = nil, workingDirectory: URL) -> CommandResult {
        let files = FilesRead(), mode = ledgerDir.map { ["ledger-dir": $0] } ?? [:]
        let (result, report) = judge(jsonl, ledgerDir: ledgerDir, mode: mode, files, workingDirectory)
        return result.reporting(report ?? .stopped("revise check", mode: mode, rules: [("ledger:replaced-by", .article)], reason: result.reason),
                                to: path, workingDirectory: workingDirectory, inputs: files.asked)
    }

    /// The result, and what was judged; no report when the run stopped before that.
    private static func judge(_ jsonl: String, ledgerDir: String?, mode: [String: String], _ files: FilesRead, _ workingDirectory: URL) -> (CommandResult, CheckReport?) {
        guard let snapshot = readLedger(jsonl, workingDirectory) else {
            return (refuse("ledger not found, or not a regular file that can be read: \(CiteOrder.visible(jsonl))"), nil)
        }
        files.take(snapshot.data, from: resolve(jsonl, workingDirectory))
        do {
            let others = others(jsonl, ledgerDir: ledgerDir, workingDirectory)
            let result = try ReviseLedger.check(snapshot.data, others: others)
            let summary = "\(result.replaced) replaced, \(result.deleted) deleted, \(result.unrecorded) without replaced_by, "
                + "\(result.problems.count) problem(s)"
            var rule = CheckReport.Rule("ledger:replaced-by", unit: .article)
            rule.scope = ["the replaced_by of each retired proposition; \(result.unrecorded) have none"]
            // Without a problem, `replaced` counts every list that names something.
            if result.problems.isEmpty, result.replaced == 0 { rule.nothingToCompare = [CheckReport.article] } else { rule.examined = [CheckReport.article] }
            rule.findings = result.problems.map { .init(CheckReport.article, "error", $0) }
            let given = ledgerDir.map { $0.hasSuffix("/") ? $0 : $0 + "/" } ?? FilesRead.beside(jsonl, "")
            others.ledgers.forEach { files.take($0.data, from: $0.url) }
            let inputs = [CheckReport.Input(path: jsonl, bytes: snapshot.data)] + others.ledgers.map { CheckReport.Input(path: given + $0.path, bytes: $0.data) }
            return (CommandResult(stdout: result.problems + [summary], exitCode: result.problems.isEmpty ? 0 : 1),
                    CheckReport(command: "revise check", mode: mode, inputs: inputs, rules: [rule]))
        } catch let failure as Revise.Failure {
            return (refuse(failure.message), nil)
        } catch {
            return (refuse("the ledger could not be read"), nil)
        }
    }

    /// Exit codes: 0 written, or nothing to redirect; 1 a dry run that would change the ledger;
    /// 2 a file cannot be read, a line is not JSON, or an argument is wrong.
    public static func redirect(jsonl: String, tex: String, ledgerDir: String? = nil, write: Bool, workingDirectory: URL) -> CommandResult {
        guard let snapshot = readLedger(jsonl, workingDirectory) else {
            return refuse("ledger not found, or not a regular file that can be read: \(CiteOrder.visible(jsonl))")
        }
        let main = resolve(tex, workingDirectory)
        guard Audit.text(of: main) != nil else { return refuse("cannot read the main file \(CiteOrder.visible(tex))") }
        do {
            let order: ReadingOrder
            do { order = try ReadingOrder(mainFile: main) } catch { throw Revise.Failure(message: CiteOrder.visible("\(error)")) }
            let (new, out, unplaced) = try ReviseLedger.redirect(snapshot.data, order: order, others: others(jsonl, ledgerDir: ledgerDir, workingDirectory))
            let notes = unplaced.map { "[warn] \($0) has no location in the input tree: the replacements it cites are not checked for order" }
            return finish(out, new: new, snapshot: snapshot, jsonl: jsonl, write: write, directory: workingDirectory, notes: notes)
        } catch let failure as Revise.Failure {
            return refuse(failure.message)
        } catch {
            return refuse("the ledger could not be read")
        }
    }
}
