import Foundation

/// What a command prints and the exit code it asks for. The executables only print this and
/// exit, so that the behaviour a specification states can be tested without starting a process.
public struct CommandResult: Equatable, Sendable {
    public let stdout: [String]
    public let stderr: [String]
    public let exitCode: Int32

    public init(stdout: [String] = [], stderr: [String] = [], exitCode: Int32) {
        self.stdout = stdout
        self.stderr = stderr
        self.exitCode = exitCode
    }
}

/// `propositions cite-order`.
///
/// Exit codes: 0 when nothing is forward or there are warnings only; 1 when something could
/// not be read, so the check is incomplete; 2 when the ledger or the main file cannot be
/// read or the input tree cannot be resolved.
public enum CiteOrderRun {
    public static let defaultLedger = "manuscript/propositions/main.jsonl"
    public static let defaultMainFile = "manuscript/main.tex"

    /// Paths that are not absolute are taken from `workingDirectory`. Messages show a path as
    /// it was given, and text that comes from a file with its control characters escaped. Without
    /// `structure`, `structure.json` beside the ledger is read when it is there.
    public static func run(jsonl: String, tex: String, discourse: String? = nil, structure: String? = nil,
                           json: Bool, report path: String? = nil, workingDirectory: URL) -> CommandResult {
        let files = FilesRead()
        let (result, report) = judge(jsonl: jsonl, tex: tex, discourse: discourse, structure: structure, json: json,
                                     files: files, workingDirectory: workingDirectory)
        return result.reporting(report ?? .stopped("cite-order", rules: [("order:cites", .proposition)], reason: result.reason),
                                to: path, workingDirectory: workingDirectory, inputs: files.asked)
    }

    /// The result, and what was judged; no report when the run stopped before that.
    private static func judge(jsonl: String, tex: String, discourse: String?, structure: String?, json: Bool,
                              files: FilesRead, workingDirectory: URL) -> (CommandResult, CheckReport?) {
        func resolve(_ path: String) -> URL {
            path.hasPrefix("/") ? URL(fileURLWithPath: path) : workingDirectory.appendingPathComponent(path)
        }
        let ledgerURL = resolve(jsonl)
        let mainURL = resolve(tex)
        guard let text = files.textWithoutMark(ledgerURL) else {
            return (CommandResult(stderr: ["cite-order: cannot read the ledger \(jsonl)"], exitCode: 2), nil)
        }
        guard FileManager.default.fileExists(atPath: mainURL.path) else {
            return (CommandResult(stderr: ["cite-order: cannot read the main file \(tex)"], exitCode: 2), nil)
        }
        var announcers: Announcers?
        if let discourse {
            guard let records = files.textWithoutMark(resolve(discourse)) else {
                return (CommandResult(stderr: ["cite-order: cannot read the discourse file \(discourse)"], exitCode: 2), nil)
            }
            announcers = Announcers(jsonl: records)
        }
        let structureURL = structure.map(resolve)
            ?? ledgerURL.deletingLastPathComponent().appendingPathComponent("structure.json")
        let sections = files.text(structureURL)
        if let structure, sections == nil {
            return (CommandResult(stderr: ["cite-order: cannot read the structure file \(structure)"], exitCode: 2), nil)
        }
        let order: ReadingOrder
        do {
            order = try ReadingOrder(mainFile: mainURL, source: files.source)
        } catch {
            return (CommandResult(stderr: ["cite-order: \(CiteOrder.visible("\(error)"))"], exitCode: 2), nil)
        }
        var notes = order.skippedImports.map {
            "[warn] non-standard import macro skipped at \(CiteOrder.visible($0)) (\\subimport/\\subfile/\\import unsupported)"
        }
        // The abstract's propositions. A section list that cannot be used changes no result: its citations
        // stay warnings, and the reason is said.
        var abstract: Set<String>?
        var unknownAbstract: [String] = []
        if sections != nil || FileManager.default.fileExists(atPath: structureURL.path) {
            do {
                guard let sections else { throw SectionPlacement.Failure(message: "the structure file cannot be read") }
                abstract = try SectionPlacement.abstract(structure: sections, ledger: text)
            } catch {
                let reason = (error as? SectionPlacement.Failure)?.message ?? "\(error)"
                unknownAbstract = ["the abstract is not known: \(reason)"]
                notes.append("[warn] citations made in the abstract are not counted apart: \(reason)")
            }
        }
        let report = CiteOrder.check(ledger: Ledger(jsonl: text), order: order, announcers: announcers, abstract: abstract)
        let lines: [String]
        if json {
            guard let object = try? CiteOrder.renderJSON(report) else {
                return (CommandResult(stderr: notes + ["cite-order: the report could not be written as JSON"], exitCode: 2), nil)
            }
            lines = [object]
        } else {
            lines = CiteOrder.render(report)
        }
        // The two files by which a forward citation is no warning.
        var mode: [String: String] = [:]
        if let discourse { mode["discourse"] = discourse }
        let structurePath = structure ?? FilesRead.beside(jsonl, "structure.json")
        if abstract != nil { mode["structure"] = structurePath }
        var units = report.units
        units.scope += unknownAbstract
        let inputs = [(jsonl, ledgerURL)] + FilesRead.tree(order, main: mainURL, given: tex)
            + (discourse.map { [($0, resolve($0))] } ?? []) + (sections == nil ? [] : [(structurePath, structureURL)])
        return (CommandResult(stdout: lines, stderr: notes, exitCode: report.isComplete ? 0 : 1),
                CheckReport(command: "cite-order", mode: mode, inputs: files.inputs(inputs), rules: [units]))
    }
}

/// `propositions outline check`, `status` and `locators`.
public enum OutlineRun {
    private static func resolve(_ path: String, _ workingDirectory: URL) -> URL {
        path.hasPrefix("/") ? URL(fileURLWithPath: path) : workingDirectory.appendingPathComponent(path)
    }

    /// The outline of a directory, or, with `copies`, the copies the approve action keeps of what it
    /// shows with the approvals of that directory.
    static func read(_ directory: String, copies: String? = nil, _ workingDirectory: URL, _ name: String)
        -> (Outline?, CommandResult?)
    {
        do {
            let place = resolve(directory, workingDirectory)
            guard let copies else { return (try Outline(directory: place), nil) }
            return (try Outline(shownIn: resolve(copies, workingDirectory), approvalsOf: place), nil)
        } catch {
            return (nil, CommandResult(stderr: ["outline \(name): \(error) in \(CiteOrder.visible(copies ?? directory))"], exitCode: 2))
        }
    }

    public static func check(directory: String, copies: String? = nil, workingDirectory: URL) -> CommandResult {
        let (outline, failure) = read(directory, copies: copies, workingDirectory, "check")
        guard let outline else { return failure! }
        let findings = OutlineCheck.findings(outline)
        if findings.isEmpty { return CommandResult(stdout: ["ok outline check"], exitCode: 0) }
        return CommandResult(stdout: findings, exitCode: 1)
    }

    public static func status(directory: String, differences: Bool = false, workingDirectory: URL) -> CommandResult {
        let (outline, failure) = read(directory, workingDirectory, "status")
        guard let outline else { return failure! }
        do {
            return CommandResult(stdout: try differences ? OutlineActions.differences(outline) : OutlineStatus.lines(outline), exitCode: 0)
        } catch {
            return CommandResult(stderr: ["outline status: \(error)"], exitCode: 2)
        }
    }

    /// With `list`, the files that were read are written there, one JSON object a line, for the
    /// premise check: its agent reads those files and no other. The file is written anew, also when
    /// it holds no line.
    public static func locators(directory: String, copies: String? = nil, root: String, list: String? = nil, workingDirectory: URL) -> CommandResult {
        let (outline, failure) = read(directory, copies: copies, workingDirectory, "locators")
        guard let outline else { return failure! }
        let rootURL = resolve(root, workingDirectory)
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: rootURL.path, isDirectory: &isDirectory), isDirectory.boolValue else {
            return CommandResult(stderr: ["outline locators: the root \(CiteOrder.visible(root)) is not a directory"], exitCode: 2)
        }
        guard OutlineLocators.isWorkTreeRoot(rootURL) else {
            return CommandResult(stderr: ["outline locators: the root \(CiteOrder.visible(root)) is not the root of a git repository"], exitCode: 2)
        }
        let (findings, files) = OutlineLocators.resolve(paragraphs: outline.paragraphs, root: rootURL)
        if let list {
            let target = resolve(list, workingDirectory)
            func refuse(_ why: String) -> CommandResult { CommandResult(stderr: ["outline locators: \(CiteOrder.visible(list)) \(why)"], exitCode: 2) }
            // A list and nothing else is written over: a file of the outline or a source is not one.
            if let type = (try? FileManager.default.attributesOfItem(atPath: target.path))?[.type] as? FileAttributeType {
                guard type == .typeRegular else { return refuse("is there and is not a regular file") }
                let held = Outline.lines(of: FileManager.default.contents(atPath: target.path) ?? Data([0]))
                guard held.allSatisfy({ line in line.value?.members.map { $0.map(\.key) == ["file", "path"] } ?? false }) else {
                    return refuse("is there and is not a list this command made")
                }
            }
            let text = files.map { "{\"file\": \(JSONValue.quoted($0.file)), \"path\": \(JSONValue.quoted($0.path))}\n" }.joined()
            do { try Data(text.utf8).write(to: target, options: .atomic) } catch { return refuse("cannot be written") }
        }
        if findings.isEmpty { return CommandResult(stdout: ["ok locators"], exitCode: 0) }
        return CommandResult(stdout: findings, exitCode: 1)
    }
}
