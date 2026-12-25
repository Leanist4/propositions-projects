import ArgumentParser
import Foundation

/// Rule R3: the names of the analysis code against the names in backticks of the Markdown documents.
///
/// The port of `plugins/propositions/scripts/audit-code-manuscript.py` (issue 68). A name that a document
/// writes in backticks and no script defines is `definite`; when it is a label, a citation key or a key of
/// a bibliography it is `FYI`; a name that a script defines and no document mentions is `FYI`. What a run
/// prints and its exit code are the same as the script's, except for the differences the specification
/// `manuscript-audit` lists.
enum AuditCode {
    struct Stop: Error {
        let message: String
        /// The warnings that came before it.
        let notes: [String]
    }

    /// What a run was asked to compare. The paths are as given.
    struct Request {
        let manuscript: String
        let code: String
        /// Directories that are searched for LaTeX names as well.
        let latex: [String]
        let shortest: Int
        let workingDirectory: URL
        let read: FilesRead
    }

    struct Outcome {
        var findings: [Audit.Finding] = []
        var notes: [String] = []
        var inputs: [CheckReport.Input] = []
        var rules: [CheckReport.Rule] = []
    }

    /// Directories under `docs` that hold a frozen record.
    static let frozen = ["rounds", "legacy", "audit", "archive", "archived"]
    private static let words: Set<String> = ["and", "the", "for", "not", "but"]
    private static let unremarkable: Set<String> = ["main", "args", "parser", "__name__"]

    // MARK: - Files

    /// A file or directory found under a directory, with its path as a report shows it.
    private struct Found {
        let shown: String
        let path: String
        /// The names from the directory that was searched.
        let parts: [String]
    }

    /// `str(Path(directory) / name)`.
    static func joined(_ directory: String, _ name: String) -> String {
        directory == "." ? name : directory.hasSuffix("/") ? directory + name : directory + "/" + name
    }

    /// Everything under a directory whose name ends as asked, hidden files too, in the order of the
    /// names, a link to a directory not entered (`sorted(root.rglob("*.py"))`); and the directories that
    /// cannot be listed.
    private static func files(_ request: Request, under root: String, _ ending: String) -> (found: [Found], unlisted: [String]) {
        var found: [Found] = [], unlisted: [String] = []
        let base = PythonFiles.url(root, request.workingDirectory).path
        guard PythonFiles.kind(base) == .directory else { return ([], []) }
        func visit(_ parts: [String]) {
            let path = ([base] + parts).joined(separator: "/")
            guard let names = try? FileManager.default.contentsOfDirectory(atPath: path) else {
                unlisted.append(joined(root, parts.joined(separator: "/")))
                return
            }
            for name in names {
                let here = parts + [name], file = path + "/" + name
                if name.utf8.reversed().starts(with: ending.utf8.reversed()) {
                    found.append(Found(shown: joined(root, here.joined(separator: "/")), path: file, parts: here))
                }
                var info = stat()
                if lstat(file, &info) == 0, info.st_mode & S_IFMT == S_IFDIR { visit(here) }
            }
        }
        visit([])
        func order(_ item: Found) -> [[UInt32]] { item.parts.map { $0.unicodeScalars.map(\.value) } }
        return (found.map { ($0, order($0)) }.sorted { a, b in
            for (x, y) in zip(a.1, b.1) where x != y { return x.lexicographicallyPrecedes(y) }
            return a.1.count < b.1.count
        }.map(\.0), unlisted)
    }

    /// The scripts and the documents that a run on these directories finds, as paths.
    static func found(manuscript: String, code: String, workingDirectory: URL, read: FilesRead) -> [String] {
        let request = Request(manuscript: manuscript, code: code, latex: [], shortest: 0, workingDirectory: workingDirectory, read: read)
        return (files(request, under: code, ".py").found + files(request, under: joined(manuscript, "docs"), ".md").found).map(\.path)
    }

    /// Whether a script or a document is a file; false for a directory and a link to nothing.
    private static func isFile(_ item: Found, _ notes: [String]) throws(Stop) -> Bool {
        do throws(PythonFiles.Unreadable) {
            return try PythonFiles.kind(item.path, shown: item.shown) == .file
        } catch { throw Stop(message: "cannot read \(item.shown): \(error.reason)", notes: notes) }
    }

    // MARK: - What the files hold

    /// The names in backticks of a document with their lines, those in fenced blocks left out.
    static func references(_ text: String) -> [(name: String, line: Int)] {
        var found: [(String, Int)] = []
        var fence: String?
        for (index, line) in PythonText.lines(text).enumerated() {
            let start = line.unicodeScalars.drop(while: PythonText.isSpace)
            func opens(_ mark: String) -> Bool { start.starts(with: mark.unicodeScalars) }
            if let mark = fence {
                if opens(mark) { fence = nil }
                continue
            }
            if let mark = ["```", "~~~"].first(where: opens) { fence = mark; continue }
            let scalars = Array(line.unicodeScalars)
            var at = 0
            while let open = scalars[at...].firstIndex(of: "`") {
                let name = scalars[(open + 1)...].prefix { $0.value < 0x80 && MappedText.isWord($0) }
                let close = name.endIndex
                if let first = name.first, !("0"..."9").contains(first), close < scalars.count, scalars[close] == "`" {
                    found.append((name.asText, index + 1))
                    at = close + 1
                } else {
                    at = open + 1
                }
            }
        }
        return found
    }

    /// The labels and the citation keys of a LaTeX file, wherever they stand in it.
    static func latexNames(_ text: [Unicode.Scalar]) -> [String] {
        func group(_ open: Int) -> ArraySlice<Unicode.Scalar>? {
            guard open < text.count, text[open] == "{", let close = text[open...].firstIndex(of: "}"), close > open + 1 else { return nil }
            return text[(open + 1)..<close]
        }
        let label = Array("\\label".unicodeScalars), cite = Array("\\cite".unicodeScalars)
        var names: [String] = [], index = 0
        // The labels and the citations are looked for apart: one may stand inside the other.
        while index < text.count {
            if let end = MappedText.holds(text, label, at: index), let name = group(end) {
                names.append(PythonText.stripped(name.asText))
                index = name.endIndex + 1
            } else { index += 1 }
        }
        index = 0
        while index < text.count {
            guard var at = MappedText.holds(text, cite, at: index) else { index += 1; continue }
            while at < text.count, ("a"..."z").contains(text[at]) { at += 1 }
            if at < text.count, text[at] == "*" { at += 1 }
            at = MappedText.afterSpace(text, at)
            if at < text.count, text[at] == "[", let close = text[at...].firstIndex(of: "]") { at = MappedText.afterSpace(text, close + 1) }
            guard let keys = group(at) else { index += 1; continue }
            names += keys.split(separator: ",").map { PythonText.stripped($0.asText) }.filter { !$0.isEmpty }
            index = keys.endIndex + 1
        }
        return names
    }

    // MARK: - The comparison

    static func compare(_ request: Request) throws(Stop) -> Outcome {
        var outcome = Outcome()
        var files = CheckReport.Rule("R3/files", unit: .file)
        func note(_ path: String, _ names: Bool, _ data: Data) {
            outcome.inputs.append(.init(path: path, bytes: data))
            if names { files.examined.append(path) } else { files.nothingToCompare.append(path) }
        }
        func skip(_ path: String, _ reason: String) { files.skipped.append(.init(path, reason)) }

        // The scripts. A name counts for the first of them that defines it.
        var defined: [JSONKey: String] = [:], order: [String] = [], unread: [String] = []
        let scripts = Self.files(request, under: request.code, ".py")
        for item in scripts.found {
            if item.parts.last!.hasPrefix("test_") { skip(item.shown, "its name begins with test_"); continue }
            guard try isFile(item, outcome.notes) else {
                outcome.notes.append("warning: \(item.shown): not a file")
                skip(item.shown, "it is not a file")
                unread.append("not read: \(item.shown) is not a file")
                continue
            }
            let data: Data, text: [Unicode.Scalar]
            do throws(PythonFiles.Unreadable) {
                data = try PythonFiles.bytes(item.path, shown: item.shown, request.read)
                text = try PythonScript.text(data, shown: item.shown)
            } catch { throw Stop(message: "cannot read \(item.shown): \(error.reason)", notes: outcome.notes) }
            do throws(PythonCode.SyntaxProblem) {
                let names = try PythonCode.definitions(text)
                for name in names where defined[JSONKey(name)] == nil { defined[JSONKey(name)] = item.shown; order.append(name) }
                note(item.shown, !names.isEmpty, data)
            } catch {
                let place = "syntax error at line \(error.line.map(String.init) ?? "None")"
                outcome.notes.append("warning: \(item.shown): \(place): \(error.message)")
                outcome.inputs.append(.init(path: item.shown, bytes: data))
                skip(item.shown, "\(place): \(error.message)")
                unread.append("no name taken from \(item.shown): \(place)")
            }
        }

        // The names that belong to LaTeX.
        var latex: Set<JSONKey> = [], unlisted = scripts.unlisted
        for root in [request.manuscript] + request.latex {
            for ending in [".tex", ".bib"] {
                let sources = Self.files(request, under: root, ending)
                unlisted += sources.unlisted
                for item in sources.found {
                    let known = outcome.inputs.contains { $0.path == item.shown } || files.skipped.contains { $0.unit == item.shown }
                    guard let data = try? PythonFiles.bytes(item.path, shown: item.shown, request.read) else {
                        if !known { skip(item.shown, "it cannot be read") }
                        continue
                    }
                    // Bytes that are not UTF-8 are read as U+FFFD.
                    let text = PythonFiles.withLineFeeds(String(decoding: data, as: UTF8.self))
                    let names = ending == ".tex" ? latexNames(text) : bibliographyKeys(text)
                    latex.formUnion(names.map { JSONKey($0) })
                    if !known { note(item.shown, !names.isEmpty, data) }
                }
            }
        }

        // The documents.
        let docs = joined(request.manuscript, "docs")
        let hasDocs = PythonFiles.kind(PythonFiles.url(docs, request.workingDirectory).path) != nil
        var mentioned: [String] = [], places: [String: [(file: String, line: Int)]] = [:]
        let documents = Self.files(request, under: docs, ".md")
        for item in documents.found {
            if frozen.contains(item.parts[0]) { skip(item.shown, "it is under \(docs)/\(item.parts[0]), a frozen record"); continue }
            guard try isFile(item, outcome.notes) else {
                skip(item.shown, "it is not a file")
                unread.append("not read: \(item.shown) is not a file")
                continue
            }
            let data: Data, text: [Unicode.Scalar]
            do throws(PythonFiles.Unreadable) {
                data = try PythonFiles.bytes(item.path, shown: item.shown, request.read)
                text = try PythonFiles.text(data)
            } catch { throw Stop(message: "cannot read \(item.shown): \(error.reason)", notes: outcome.notes) }
            let found = references(text.asText)
            for (name, line) in found {
                if places[name] == nil { mentioned.append(name) }
                places[name, default: []].append((item.shown, line))
            }
            note(item.shown, !found.isEmpty, data)
        }
        for directory in unlisted + documents.unlisted where !files.skipped.contains(where: { $0.unit == directory }) {
            skip(directory, "the directory cannot be listed")
            unread.append("not read: the directory \(directory) cannot be listed")
        }

        var references = CheckReport.Rule("R3/references", unit: .name)
        references.scope = ["the names in backticks of the Markdown files under \(docs)",
                            "not read: fenced code blocks, and the directories \(frozen.joined(separator: ", ")) under \(docs)"]
        if !hasDocs { references.notRun = "there is no \(docs)" }
        for name in mentioned {
            if defined[JSONKey(name)] != nil { references.examined.append(name); continue }
            let scalars = Array(name.unicodeScalars)
            if scalars.count < 3 { references.skipped.append(.init(name, "it is not defined in the code, and is shorter than 3 characters")); continue }
            if words.contains(name.lowercased()) { references.skipped.append(.init(name, "it is a common English word")); continue }
            guard scalars.contains("_") || scalars.dropFirst().contains(where: { ("A"..."Z").contains($0) }) else {
                references.skipped.append(.init(name, "it is not defined in the code, and has neither _ nor a capital letter after its first, so it is taken for a word"))
                continue
            }
            references.examined.append(name)
            let isLatex = latex.contains(JSONKey(name))
            for (file, line) in places[name]! {
                outcome.findings.append(Audit.Finding(
                    rule: "R3", severity: isLatex ? "FYI" : "definite", file: file, line: line, match: name,
                    context: isLatex ? "manuscript references `\(name)` (LaTeX label/cite/bib entry) — not a code symbol; informational only"
                        : "manuscript references `\(name)` but no such symbol in \(request.code)",
                    proposedFix: isLatex ? "OK: `\(name)` 是 LaTeX label / cite key,非 code drift"
                        : "檢查:`\(name)` 是 typo / renamed / removed from code? 對齊命名"))
                references.findings.append(.init(name, isLatex ? "info" : "error", "\(file):\(line): "
                    + (isLatex ? "a label, a citation key or a key of a bibliography" : "no script under \(request.code) defines it")))
            }
        }

        var definitions = CheckReport.Rule("R3/definitions", unit: .name)
        definitions.scope = ["the functions and classes that the scripts under \(request.code) define at any depth, and the names they assign or import at the top level"]
        let known = Set(mentioned.map { JSONKey($0) })
        for name in order {
            if known.contains(JSONKey(name)) { definitions.examined.append(name); continue }
            if name.utf8.first == UInt8(ascii: "_") { definitions.skipped.append(.init(name, "no document mentions it, and it begins with _")); continue }
            if unremarkable.contains(name) { definitions.skipped.append(.init(name, "it is main, args or parser")); continue }
            if name.unicodeScalars.count < request.shortest {
                definitions.skipped.append(.init(name, "no document mentions it, and it is shorter than \(request.shortest) characters"))
                continue
            }
            definitions.examined.append(name)
            let file = defined[JSONKey(name)]!
            outcome.findings.append(Audit.Finding(
                rule: "R3", severity: "FYI", file: file, line: 0, match: name,
                context: "code defines `\(name)` but manuscript never references it",
                proposedFix: "確認 `\(name)` 是 private helper(則 rename `_\(name)`) 或 stale code(可刪)"))
            definitions.findings.append(.init(name, "info", "\(file) defines it and no document mentions it"))
        }
        outcome.rules = [whole(references, definitions, unread), references, definitions, files]
        return outcome
    }

    /// The rule as the obligations table names it, for the article as one unit.
    private static func whole(_ references: CheckReport.Rule, _ definitions: CheckReport.Rule, _ unread: [String]) -> CheckReport.Rule {
        var rule = CheckReport.Rule("R3", unit: .article)
        rule.scope = references.scope + definitions.scope + (references.notRun.map { ["not run: \($0), so no document was read"] } ?? [])
        rule.findings = (references.findings + definitions.findings).map { .init(CheckReport.article, $0.severity, "\($0.unit): \($0.message)") }
            + unread.map { .init(CheckReport.article, "warning", $0) }
        if references.examined.isEmpty, definitions.examined.isEmpty, unread.isEmpty { rule.nothingToCompare = [CheckReport.article] } else { rule.examined = [CheckReport.article] }
        return rule
    }

    /// The keys of a bibliography, read as `propositions audit citations` reads them (issue 226).
    static func bibliographyKeys(_ text: [Unicode.Scalar]) -> [String] {
        AuditCitations.entries(in: text.asText.map { $0 }).map(\.key)
    }
}

/// `propositions audit code`. Exit codes: 0 nothing found; 1 at least one finding; 2 a directory is
/// missing, a script or a document cannot be read, or an argument is wrong.
enum AuditCodeRun {
    static func run(manuscriptRoot: String, codeRoot: String, latexRoots: [String], json: Bool, shortest: Int, report path: String?,
                    workingDirectory: URL) -> CommandResult {
        let manuscript = PythonText.path(manuscriptRoot), code = PythonText.path(codeRoot)
        var mode = shortest == 6 ? [:] : ["fyi-min-length": String(shortest)]
        if !latexRoots.isEmpty { mode["latex-source-root"] = latexRoots.map(PythonText.path).joined(separator: ", ") }
        let files = FilesRead()
        func kind(_ path: String) -> PythonFiles.Kind? { PythonFiles.kind(PythonFiles.url(path, workingDirectory).path) }
        func stop(_ message: String, _ notes: [String] = []) -> CommandResult {
            let names: [(String, CheckReport.Unit)] = [("R3", .article), ("R3/references", .name), ("R3/definitions", .name), ("R3/files", .file)]
            return CommandResult(stderr: notes + ["error: \(message)"], exitCode: 2)
                .reporting(.stopped("audit code", mode: mode, rules: names, reason: message), to: path, workingDirectory: workingDirectory, inputs: files.asked)
        }
        for root in [manuscript, code] where kind(root) == nil { return stop("\(root) not found") }
        // Working notes often stand in a `references` directory beside the manuscript.
        let beside = AuditCode.joined(parent(manuscript), "references")
        let latex = latexRoots.isEmpty ? (kind(beside) == .directory ? [beside] : []) : latexRoots.map(PythonText.path)
        do throws(AuditCode.Stop) {
            let outcome = try AuditCode.compare(.init(manuscript: manuscript, code: code, latex: latex, shortest: shortest,
                                                       workingDirectory: workingDirectory, read: files))
            return CommandResult(stdout: json ? object(outcome.findings) : markdown(outcome.findings), stderr: outcome.notes,
                                 exitCode: outcome.findings.isEmpty ? 0 : 1)
                .reporting(CheckReport(command: "audit code", mode: mode, inputs: outcome.inputs, rules: outcome.rules), to: path,
                           workingDirectory: workingDirectory, inputs: files.asked)
        } catch { return stop(error.message, error.notes) }
    }

    /// `str(Path(path).parent)` of a tidied path.
    private static func parent(_ path: String) -> String {
        var parts = PythonText.parts(path)
        let slashes = String(path.prefix { $0 == "/" })
        if !parts.isEmpty { parts.removeLast() }
        return parts.isEmpty && slashes.isEmpty ? "." : slashes + parts.joined(separator: "/")
    }

    private static func object(_ findings: [Audit.Finding]) -> [String] {
        let number = PythonFiles.number
        return PythonFiles.dumps(.object([
            JSONMember(key: "rule", value: .string("R3")),
            JSONMember(key: "tool", value: .string("propositions audit code")),
            JSONMember(key: "version", value: .string(PropositionsVersion.current)),
            JSONMember(key: "severity_counts", value: .object(AuditRun.counts(findings).map { JSONMember(key: $0.0, value: number($0.1)) })),
            JSONMember(key: "total", value: number(findings.count)),
            JSONMember(key: "findings", value: .array(findings.map {
                PythonFiles.object(["rule": .string($0.rule), "severity": .string($0.severity), "file": .string($0.file), "line": number($0.line),
                                    "match": .string($0.match), "context": .string($0.context), "proposed_fix": .string($0.proposedFix)])
            })),
        ]), indent: 2)
    }

    private static func markdown(_ findings: [Audit.Finding]) -> [String] {
        if findings.isEmpty { return ["# Audit (R3 code-manuscript drift) — Clean", "", "Zero findings."] }
        var out = ["# Audit (R3 code-manuscript drift)", ""]
        for severity in Audit.severities {
            let items = findings.filter { $0.severity == severity }
            if items.isEmpty { continue }
            // As Python's capitalize() writes it: `## Fyi (n)`, which run-audit.sh looks for.
            out += ["", "## \(severity.prefix(1).uppercased() + severity.dropFirst().lowercased()) (\(items.count))", ""]
            for (index, finding) in items.enumerated() {
                out += ["### FR3-\(severity.prefix(3).uppercased())-\(index + 1): `\(finding.match)`",
                        "- **Location**: `\(finding.file)" + (finding.line > 0 ? ":\(finding.line)`" : "` (code-only)"),
                        "- **Proposed fix**: \(finding.proposedFix)", "- **Context**: \(finding.context)", ""]
            }
        }
        return out.dropLast()
    }
}

struct AuditCodeOptions: ResultCommand {
    static let configuration = CommandConfiguration(
        commandName: "code",
        abstract: "Rule R3: names in the Markdown documents that the analysis code does not define, and the reverse.",
        discussion: """
            Compares the names in backticks of the Markdown files under docs of the manuscript directory \
            with the functions, classes, top-level variables and imports of the Python files of the code \
            directory. A file whose name begins with test_ is not read, nor are the directories rounds, \
            legacy, audit, archive and archived under docs. A name that is a \\label, a citation key or a \
            key of a bibliography is FYI. A script is read by its tokens, not by the whole grammar of \
            Python. The report file names each name that was compared, each that was passed over with \
            the reason, and each file.
            Exit codes: 0 no finding; 1 at least one finding; 2 a directory is missing, a script or a \
            document cannot be read, or an argument is wrong.
            """)

    enum Format: String, ExpressibleByArgument, CaseIterable { case json, md }

    @Option(help: "The manuscript directory.")
    var manuscriptRoot: String

    @Option(help: "The directory of the analysis code.")
    var codeRoot: String

    @Option(help: "Another directory whose .tex and .bib files are searched for labels and keys. Repeat for each (default: references beside the manuscript directory, when it is there).")
    var latexSourceRoot: [String] = []

    @Option(help: "md or json.")
    var reportFormat = Format.md

    @Option(help: "The shortest name of the code that is listed when no document mentions it.")
    var fyiMinLength = 6

    @OptionGroup var report: ReportFileOption

    func result(workingDirectory: URL) -> CommandResult {
        AuditCodeRun.run(manuscriptRoot: manuscriptRoot, codeRoot: codeRoot, latexRoots: latexSourceRoot, json: reportFormat == .json,
                         shortest: fyiMinLength, report: report.path, workingDirectory: workingDirectory)
    }
}
