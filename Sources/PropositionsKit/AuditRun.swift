import Foundation

/// `propositions audit symbols` and `propositions audit citations`: the reports, and the exit codes
/// the Python tools had. 0 nothing found; 1 at least one finding, of any severity; 2 an input
/// cannot be read or an argument is wrong.
public enum AuditRun {
    public enum Kind: String, Sendable {
        case symbols, citations

        var rule: String { self == .symbols ? "R1" : "R2 + R2-bis" }
        var title: String { self == .symbols ? "R1 symbols" : "R2 + R2-bis citations" }
    }

    public static func run(_ kind: Kind, manuscriptRoot: String, tex: String?, format: String, report path: String? = nil,
                           workingDirectory: URL) -> CommandResult {
        // A wrong argument, not a run that stopped: it leaves no report.
        guard format == "md" || format == "json" else {
            return CommandResult(stderr: ["error: --report-format is md or json"], exitCode: 2)
        }
        let files = FilesRead()
        let (result, report) = judge(kind, manuscriptRoot: manuscriptRoot, tex: tex, format: format, read: files,
                                     workingDirectory: workingDirectory)
        let rules = (kind == .symbols ? ["R1"] : ["R2", "R2-bis"]).map { ($0, CheckReport.Unit.article) }
        return result.reporting(report ?? .stopped("audit \(kind.rawValue)", rules: rules, reason: result.reason),
                                to: path, workingDirectory: workingDirectory, inputs: files.asked)
    }

    /// The result, and what was judged; no report when the run stopped before that.
    private static func judge(_ kind: Kind, manuscriptRoot: String, tex: String?, format: String, read: FilesRead,
                              workingDirectory: URL) -> (CommandResult, CheckReport?) {
        func resolve(_ path: String) -> URL {
            path.hasPrefix("/") ? URL(fileURLWithPath: path) : workingDirectory.appendingPathComponent(path)
        }
        let root = resolve(manuscriptRoot)
        let main = tex.map(resolve) ?? root.appendingPathComponent("main.tex")
        var notes: [String] = []
        do {
            let manuscript = try Audit.read(root: root, rootShown: manuscriptRoot, main: main, files: read)
            notes = manuscript.notes
            var files = manuscript.sources.map(\.shown)
            let findings: [Audit.Finding]
            var units: [CheckReport.Rule]
            var inputs = read.inputs(FilesRead.tree(manuscript.order, main: main, given: tex ?? FilesRead.under(manuscriptRoot, "main.tex")))
            switch kind {
            case .symbols:
                let names = Set(AuditCitations.declared(manuscript).names.flatMap { item -> [String] in
                    let name = item.name
                    return name.hasSuffix(".bib") ? [name, String(name.dropLast(4))] : [name]
                })
                let examined = AuditSymbols.examine(manuscript, bibliographyNames: names)
                (findings, units) = (examined.findings, [examined.unit])
            case .citations:
                let declared = AuditCitations.declared(manuscript)
                notes += declared.notes
                let bibliography = try AuditCitations.bibliography(manuscript, declared: declared)
                files += bibliography.files
                inputs += bibliography.inputs
                let examined = AuditCitations.findings(manuscript, bibliography: bibliography)
                (findings, units) = (examined.findings, AuditCitations.units(examined.looked, bibliography, declared: declared))
            }
            add(findings, unread: unread(manuscript), to: &units)
            let report = format == "json" ? json(kind, findings: findings, files: files) : markdown(kind, findings: findings, files: files)
            return (CommandResult(stdout: report, stderr: notes, exitCode: findings.isEmpty ? 0 : 1),
                    CheckReport(command: "audit \(kind.rawValue)", inputs: inputs, rules: units))
        } catch let failure as Audit.Failure {
            return (CommandResult(stderr: notes + ["error: \(failure.message)"], exitCode: 2), nil)
        } catch {
            return (CommandResult(stderr: notes + ["error: the manuscript could not be read"], exitCode: 2), nil)
        }
    }

    /// The files that the manuscript names and the audit does not read.
    private static func unread(_ manuscript: Audit.Manuscript) -> [String] {
        zip(manuscript.sources, Placeholders.unread(manuscript, manuscript.sources.map { Placeholders.Reading($0.lines) }))
            .flatMap { source, commands in commands.map { "not read: \($0.command) at \(source.shown):\($0.line)" } }
    }

    /// The findings under the rule each belongs to; every rule is short of a file that was not read.
    private static func add(_ findings: [Audit.Finding], unread: [String], to units: inout [CheckReport.Rule]) {
        let article = CheckReport.article, levels = ["definite": "error", "FYI": "info"]
        for index in units.indices {
            let own = findings.filter { $0.rule == units[index].id }.map { finding in
                CheckReport.Finding(article, levels[finding.severity] ?? "warning", "\(finding.file):\(finding.line): \(finding.match)"
                    + (finding.severity == "FYI" ? " (an entry that is never cited)" : ""))
            }
            let missing = unread.map { CheckReport.Finding(article, "warning", $0) }
            if !own.isEmpty || !missing.isEmpty {
                units[index].nothingToCompare = []
                units[index].examined = [article]
                units[index].findings = own + missing + units[index].findings
            }
        }
    }

    static func counts(_ findings: [Audit.Finding]) -> [(String, Int)] {
        Audit.severities.map { severity in (severity, findings.filter { $0.severity == severity }.count) }
    }

    /// The report as JSON, with the keys of the Python tools and `files`, the files that were read.
    static func json(_ kind: Kind, findings: [Audit.Finding], files: [String]) -> [String] {
        func q(_ text: String) -> String { JSONValue.quoted(text) }
        var lines = ["{", "  \"rule\": \(q(kind.rule)),", "  \"tool\": \(q("propositions audit \(kind.rawValue)")),",
                     "  \"version\": \(q(PropositionsVersion.current)),", "  \"severity_counts\": {"]
        let tally = counts(findings)
        for (index, item) in tally.enumerated() {
            lines.append("    \(q(item.0)): \(item.1)" + (index == tally.count - 1 ? "" : ","))
        }
        lines.append("  },")
        lines.append("  \"total\": \(findings.count),")
        lines.append(files.isEmpty ? "  \"files\": []," : "  \"files\": [")
        if !files.isEmpty {
            for (index, file) in files.enumerated() { lines.append("    \(q(file))" + (index == files.count - 1 ? "" : ",")) }
            lines.append("  ],")
        }
        if findings.isEmpty {
            lines.append("  \"findings\": []")
        } else {
            lines.append("  \"findings\": [")
            for (index, finding) in findings.enumerated() {
                lines += ["    {", "      \"rule\": \(q(finding.rule)),", "      \"severity\": \(q(finding.severity)),",
                          "      \"file\": \(q(finding.file)),", "      \"line\": \(finding.line),",
                          "      \"match\": \(q(finding.match)),", "      \"context\": \(q(finding.context)),",
                          "      \"proposed_fix\": \(q(finding.proposedFix))", index == findings.count - 1 ? "    }" : "    },"]
            }
            lines.append("  ]")
        }
        lines.append("}")
        return lines
    }

    /// The report as Markdown, in the layout `run-audit.sh` reads (`## <Severity> (<n>)`), with
    /// one line that says which files were read.
    static func markdown(_ kind: Kind, findings: [Audit.Finding], files: [String]) -> [String] {
        let read = "Files read: " + (files.isEmpty ? "none" : files.map { "`\(CiteOrder.visible($0))`" }.joined(separator: ", "))
        if findings.isEmpty {
            return ["# Audit (\(kind.title)) — Clean", "", read, "", "Zero findings."]
        }
        var out = ["# Audit (\(kind.title))", "", read]
        for severity in Audit.severities {
            let items = findings.filter { $0.severity == severity }
            if items.isEmpty { continue }
            // As Python's capitalize() wrote it: `## Fyi (n)`, which run-audit.sh looks for.
            out += ["", "## \(severity.prefix(1).uppercased() + severity.dropFirst().lowercased()) (\(items.count))", ""]
            for (index, finding) in items.enumerated() {
                let tag = String(severity.prefix(3)).uppercased()
                let rule = kind == .citations ? " (\(finding.rule))" : ""
                out.append("### F\(tag)-\(index + 1): `\(CiteOrder.visible(finding.match))`\(rule)")
                out.append("- **Location**: `\(CiteOrder.visible(finding.file)):\(finding.line)`")
                out.append("- **Proposed fix**: \(finding.proposedFix)")
                // A fence longer than any run of backticks in the context, and a space before a line
                // that starts with `#`, so that no line of the manuscript reads as a heading of the report.
                let lines = finding.context.components(separatedBy: "\n").map { $0.hasPrefix("#") ? " " + $0 : $0 }
                var run = 0, most = 0
                for ch in finding.context { run = ch == "`" ? run + 1 : 0; most = max(most, run) }
                let fence = String(repeating: "`", count: max(3, most + 1))
                out += ["- **Context**:", fence] + lines + [fence, ""]
            }
        }
        return out
    }
}
