import Foundation

/// Helpers for the tests of the division of the propositions skills (#165).
///
/// Spec: openspec/changes/idd-165-prop-skills-by-action/specs/skill-division/spec.md.
///
/// The functions take a directory or a text, so that a test can run them on a temporary copy as
/// well as on the repository's own tree:
///
/// - `skillDirectories`: the directories under a skills directory that hold a SKILL.md.
/// - `frontmatter`: the top-level keys of a SKILL.md's frontmatter.
/// - `retiredNames(in:)`: the retired skill names and operation labels in a text, matched as the
///   search of task 7.2 matches them.
/// - `retiredNameHits`: the same over a list of files, with the excepted places left out.
/// - `tables` and `tableRows`: the markdown tables of a text (a header, a delimiter line with as
///   many cells, and rows) and the cells of their rows, split at bars that are not escaped, and
///   `skillCellNames`: the names in one cell of a Skill column.
/// - `*Problems`: one list of problems per requirement; an empty list means it holds.
///
/// The retired names are never written out in this file or in the tests: those files are
/// tracked, and the search for retired names reads them too. The names are built from their parts.
enum SkillDivision {
    /// The eighteen skills, in the order of the table of the requirement "The plugin ships one
    /// skill for each request".
    static let skills = [
        "prop-onboard",
        "prop-extract",
        "prop-sync",
        "prop-validate",
        "prop-audit",
        "prop-proofread",
        "prop-fix",
        "prop-clarify",
        "prop-annotate",
        "prop-structure",
        "prop-next",
        "prop-write",
        "prop-reorganize",
        "prop-outline-draft",
        "prop-outline-revise",
        "prop-approve",
        "prop-status",
        "prop-all",
    ]

    private static let prefix = "prop-"
    static let ledger = prefix + "ledger"
    static let construct = prefix + "construct"
    static let constructBatch = prefix + "construct-batch"
    static let outline = prefix + "outline"
    static let analyze = prefix + "analyze"
    static let clarityAudit = prefix + "clarity-audit"
    static let manuscriptAudit = prefix + "manuscript-audit"
    /// The seven retired skill names.
    static let retired = [ledger, construct, constructBatch, outline, analyze, clarityAudit, manuscriptAudit]
    /// The four operation labels of the retired ledger skill.
    static let labels = ["A", "B", "C", "D"].map { "Operation " + $0 }

    /// The change that divides the skills names the retired skills in order to retire them. Its
    /// directory is left out of the search only while it exists: once the change is archived it
    /// lies under openspec/changes/archive/, which is left out anyway.
    static let openChange = "openspec/changes/idd-165-prop-skills-by-action"

    // MARK: - Skills and their frontmatter

    /// The names of the directories under `skillsDirectory` that hold a SKILL.md, sorted.
    static func skillDirectories(_ skillsDirectory: URL) -> [String] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: skillsDirectory.path)) ?? []
        return names.filter { name in
            var isDirectory: ObjCBool = false
            let skill = skillsDirectory.appendingPathComponent(name).appendingPathComponent("SKILL.md")
            return FileManager.default.fileExists(atPath: skill.path, isDirectory: &isDirectory) && !isDirectory.boolValue
        }.sorted()
    }

    /// The SKILL.md of `name` under `skillsDirectory`, or the empty text when it cannot be read.
    static func skillText(_ skillsDirectory: URL, _ name: String) -> String {
        let url = skillsDirectory.appendingPathComponent(name).appendingPathComponent("SKILL.md")
        return (try? String(contentsOf: url, encoding: .utf8)) ?? ""
    }

    private static let blockIndicators: Set<String> = [">", ">-", ">+", "|", "|-", "|+"]

    /// The top-level keys of a SKILL.md's frontmatter, each value as one string.
    ///
    /// Enough YAML for these files: `key: value` lines, quoted values, and block scalars (`>-`,
    /// `|` and the like) or lists whose lines are indented under their key; the lines of a block
    /// are joined with spaces. A file without frontmatter has no keys, so a missing `name` is
    /// reported, not taken from the directory.
    static func frontmatter(_ text: String) -> [String: String] {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        guard let first = lines.first, first.trimmed == "---" else { return [:] }
        guard let end = lines.indices.dropFirst().first(where: { lines[$0].trimmed == "---" }) else { return [:] }
        var keys: [String: String] = [:]
        var key: String?
        for line in lines[1..<end] where !line.trimmed.isEmpty {
            if let head = line.first, head != " ", head != "\t", let colon = line.firstIndex(of: ":") {
                let name = String(line[..<colon]).trimmed
                var value = String(line[line.index(after: colon)...]).trimmed
                if blockIndicators.contains(value) {
                    value = ""
                } else if value.count >= 2, let open = value.first, open == value.last, open == "\"" || open == "'" {
                    value = String(value.dropFirst().dropLast())
                }
                keys[name] = value
                key = name
            } else if let key {
                keys[key] = "\(keys[key] ?? "") \(line.trimmed)".trimmed
            }
        }
        return keys
    }

    // MARK: - Retired names

    /// Every retired skill name and operation label in `text`, in order.
    ///
    /// A name is matched as the search of task 7.2 matches it (`git grep -P`): it ends at a word
    /// boundary that is not a hyphen, because a retired name followed by a hyphen is the
    /// beginning of another name (the outline-draft skill is not the outline skill); nothing is
    /// asked of the character before it, so a name right after an escape such as `\n` in a string
    /// literal is found. The longer names come first, so that the construct batch skill is
    /// reported as itself, not as the construct skill.
    static func retiredNames(in text: String) -> [String] {
        text.matches(of: retiredPattern()).map { String(text[$0.range]) }
    }

    private static func alternatives(_ words: [String]) -> String {
        words.map(NSRegularExpression.escapedPattern(for:)).joined(separator: "|")
    }

    private static func retiredPattern() -> Regex<AnyRegexOutput> {
        let names = alternatives(retired.sorted { $0.count > $1.count })
        // The pattern is built from the constants above; it cannot fail to compile.
        return try! Regex("(?:\(names))\\b(?!-)|(?:\(alternatives(labels)))\\b").wordBoundaryKind(.simple)
    }

    /// The specification that names the retired skills in order to retire them.
    static let retiringSpecification = "openspec/specs/skill-division/spec.md"

    /// The capabilities for which the open change holds a delta: the names of the directories
    /// under its `specs/`. None once the change's directory is gone.
    static func pendingCapabilities(root: URL) -> Set<String> {
        let specs = root.appendingPathComponent(openChange).appendingPathComponent("specs")
        let names = (try? FileManager.default.contentsOfDirectory(atPath: specs.path)) ?? []
        return Set(names.filter { isDirectory(specs.appendingPathComponent($0)) })
    }

    /// Whether the tracked file `rel` lies in a place where retired names may appear.
    ///
    /// The four places of the requirement are `CHANGELOG.md`, the directory
    /// `openspec/changes/archive/`, the `@trace` blocks of the files under `openspec/specs/`
    /// (`searchableText` removes them), and `openspec/specs/skill-division/spec.md`. While the
    /// change that retires the names is open, its directory is left out too, and so is each
    /// specification it holds a delta for: such a specification is searched in the form the
    /// delta gives it, once the change is archived. `pending` is `pendingCapabilities(root:)`.
    static func isExcepted(_ rel: String, root: URL, pending: Set<String>? = nil) -> Bool {
        if rel == "CHANGELOG.md" || rel.hasPrefix("openspec/changes/archive/") || rel == retiringSpecification { return true }
        guard isDirectory(root.appendingPathComponent(openChange)) else { return false }
        if rel.hasPrefix(openChange + "/") { return true }
        return (pending ?? pendingCapabilities(root: root)).contains { rel.hasPrefix("openspec/specs/\($0)/") }
    }

    static func isDirectory(_ url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) && isDirectory.boolValue
    }

    /// The text of the tracked file `rel` in which retired names may not appear.
    static func searchableText(_ rel: String, _ text: String) -> String {
        guard rel.hasPrefix("openspec/specs/") else { return text }
        return text.replacing(try! Regex(#"(?s)<!--\s*@trace\b.*?-->"#), with: "")
    }

    /// For each file of `paths` (relative to `root`), the retired names its path or text holds.
    ///
    /// Files in an excepted place are left out. A path that is a symbolic link or not a regular
    /// file (a tracked file deleted from the work tree) is searched by its path only. Text is
    /// read as UTF-8, and a byte that is not UTF-8 does not stop the search.
    static func retiredNameHits(root: URL, paths: [String]) -> [String: [String]] {
        var hits: [String: [String]] = [:]
        let pending = pendingCapabilities(root: root)
        for rel in paths where !isExcepted(rel, root: root, pending: pending) {
            var found = retiredNames(in: rel)
            let path = root.appendingPathComponent(rel).path
            let type = (try? FileManager.default.attributesOfItem(atPath: path))?[.type] as? FileAttributeType
            if type == .typeRegular, let data = FileManager.default.contents(atPath: path) {
                found += retiredNames(in: searchableText(rel, String(decoding: data, as: UTF8.self)))
            }
            if !found.isEmpty { hits[rel] = Array(Set(found)).sorted() }
        }
        return hits
    }

    // MARK: - Tables

    /// The cells of every row of every markdown table in `text`, separator rows left out.
    static func tableRows(_ text: String) -> [[String]] {
        tables(text).flatMap { $0 }
    }

    /// The markdown tables of `text`, each as the cells of its header and its rows, the delimiter
    /// line left out. A table is a header line, a delimiter line (`|---|…`) under it with as many
    /// cells as the header, and the lines that begin with `|` after them; lines that begin with `|`
    /// with no such delimiter under the first are not a table.
    static func tables(_ text: String) -> [[[String]]] {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map { String($0).trimmed }
        var tables: [[[String]]] = []
        var index = 0
        while index < lines.count {
            guard lines[index].hasPrefix("|"), index + 1 < lines.count, isDelimiter(lines[index + 1]),
                  cells(lines[index + 1]).count == cells(lines[index]).count else {
                index += 1
                continue
            }
            var table = [cells(lines[index])]
            index += 2
            while index < lines.count, lines[index].hasPrefix("|") {
                table.append(cells(lines[index]))
                index += 1
            }
            tables.append(table)
        }
        return tables
    }

    /// The cells of one table line, split at every bar that is not escaped; an escaped bar (`\|`)
    /// stays in its cell as written. The flow tests read table rows the same way.
    static func cells(_ line: String) -> [String] {
        FlowPlugin.cells(line)
    }

    /// Whether a line is the delimiter line of a table.
    static func isDelimiter(_ line: String) -> Bool {
        let filled = line.hasPrefix("|") ? cells(line).filter { !$0.isEmpty } : []
        return !filled.isEmpty && filled.allSatisfy { $0.wholeMatch(of: /:?-+:?/) != nil }
    }

    /// Every skill name (`prop-` and its hyphenated words) in `text`, in order.
    static func skillNames(in text: String) -> [String] {
        text.matches(of: /\bprop-[a-z0-9]+(?:-[a-z0-9]+)*/.wordBoundaryKind(.simple)).map { String(text[$0.range]) }
    }

    // MARK: - The requirements

    /// Requirement "The plugin ships one skill for each request", for one skills directory.
    static func skillDivisionProblems(_ skillsDirectory: URL) -> [String] {
        let present = skillDirectories(skillsDirectory)
        var problems = present.filter { !skills.contains($0) }.map { "\($0): a skill directory that is not one of the eighteen" }
        problems += skills.filter { !present.contains($0) }.map { "\($0): one of the eighteen skills, with no directory that holds a SKILL.md" }
        for name in present {
            let declared = frontmatter(skillText(skillsDirectory, name))["name"]
            if declared != name {
                problems.append("\(name): its SKILL.md declares the name \(declared.map { "'\($0)'" } ?? "None")")
            }
        }
        return problems
    }

    /// Requirement "A lookup table lists the skills by what they work on". `skillNames` are the
    /// names of the skill directories; one table has to name exactly these, each of them one of
    /// the eighteen. The names are read from the column whose header is "Skill" (or "Skills"),
    /// and only from it: a name in that column that is not one of the eighteen is named whether or
    /// not it begins with `prop-`, and a skill mentioned only in another column does not appear.
    static func lookupTableProblems(_ documentText: String, skillNames: [String]) -> [String] {
        let naming = tables(documentText).compactMap { table -> Set<String>? in
            guard let column = table.first?.firstIndex(where: { $0.lowercased() == "skill" || $0.lowercased() == "skills" }) else { return nil }
            return Set(table.dropFirst().flatMap { $0.count > column ? skillCellNames($0[column]) : [] })
        }.filter { !$0.isEmpty }
        let inTable = naming.reduce(into: Set<String>()) { $0.formUnion($1) }
        let expected = Set(skillNames).intersection(skills)
        var problems = naming.count == 1 ? [] : ["the skill names are in \(naming.count) tables, not one"]
        problems += expected.subtracting(inTable).sorted().map { "\($0): a skill directory that the table does not name" }
        problems += inTable.subtracting(expected).sorted().map {
            "\($0): named in the table, but it is not one of the eighteen skills, or no skill directory has that name"
        }
        return problems
    }

    /// The names in one cell of the Skill column: each item between commas, without backticks, a
    /// leading `/` or the plugin's `propositions:` prefix.
    static func skillCellNames(_ cell: String) -> [String] {
        cell.split(separator: ",").map { item in
            var name = item.trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: "`")))
            if name.hasPrefix("/") { name.removeFirst() }
            if name.hasPrefix("propositions:") { name.removeFirst("propositions:".count) }
            return name
        }.filter { !$0.isEmpty }
    }

    /// Mode or operation words of the retired names, each in the description of the skill that
    /// now answers that request (requirement "Descriptions carry the words of the request").
    static let modeWords: [(skill: String, word: String)] = [
        ("prop-structure", "explain"),
        ("prop-next", "next"),
        ("prop-reorganize", "reorganize"),
        ("prop-onboard", "onboard"),
        ("prop-sync", "revision"),
        ("prop-clarify", "organize"),
    ]

    /// Requirement "Descriptions carry the words of the request", for one skills directory.
    static func descriptionProblems(_ skillsDirectory: URL) -> [String] {
        let names = skillDirectories(skillsDirectory)
        let descriptions = Dictionary(uniqueKeysWithValues: names.map {
            ($0, frontmatter(skillText(skillsDirectory, $0))["description"] ?? "")
        })
        var problems = skills.filter { descriptions[$0] == nil }
            .map { "\($0): one of the eighteen skills, with no SKILL.md to hold a description" }
        for name in names {
            let description = descriptions[name] ?? ""
            if description.isEmpty { problems.append("\(name): its SKILL.md has no description") }
            for retiredName in Set(retiredNames(in: description)).sorted() {
                problems.append("\(name): the description names \(retiredName), a retired name")
            }
        }
        for (name, word) in modeWords {
            guard let description = descriptions[name], !description.isEmpty else { continue }
            let pattern = try! Regex("\\b\(NSRegularExpression.escapedPattern(for: word))\\b")
                .wordBoundaryKind(.simple).ignoresCase()
            if description.firstMatch(of: pattern) == nil {
                problems.append("\(name): the description does not contain the word '\(word)'")
            }
        }
        return problems
    }

    /// Each mode or operation that the scenario "The change log maps every retired name" lists,
    /// with the skill the specification gives that request (the table of requirement "The plugin
    /// ships one skill for each request", and the requirements that move each mode): the old
    /// skill, a word or phrase of its row's mode cell, and the skill that replaces it. The words
    /// are the names the old skills gave their modes (an operation label, a mode, a path, an
    /// action, a section heading of the retired entry point, a use of the clarity skill).
    static let changelogModes: [(skill: String, mode: String, replacement: String)] = [
        (ledger, labels[0], "prop-validate"), (ledger, labels[1], "prop-sync"),
        (ledger, labels[2], "prop-extract"), (ledger, labels[3], "prop-onboard"),
        (construct, "annotate", "prop-annotate"), (construct, "explain", "prop-structure"),
        (construct, "next", "prop-next"), (construct, "write", "prop-write"),
        (construct, "reorganize", "prop-reorganize"),
        (constructBatch, "batched", "prop-annotate"), (constructBatch, "moves only", "prop-annotate"),
        (outline, "derive", "prop-outline-draft"), (outline, "draft", "prop-outline-draft"),
        (outline, "revise", "prop-outline-revise"), (outline, "check", "prop-proofread"),
        (outline, "approve", "prop-approve"), (outline, "status", "prop-status"),
        (analyze, "determine the state", "prop-status"), (analyze, "act on the state", "prop-all"),
        (clarityAudit, "reactive", "prop-clarify"), (clarityAudit, "proactive", "prop-proofread"),
        (clarityAudit, "organize", "prop-clarify"),
        (manuscriptAudit, "audit", "prop-audit"),
        ("prop-extract", "revision mode", "prop-sync"),
        ("prop-proofread", "Step 5", "prop-fix"),
    ]

    /// The scenario "The change log maps every retired name", for the text of a change log.
    ///
    /// Only a table whose header has a cell "New skill" maps names; that cell's column is the row's
    /// destination. A row of such a table belongs to an old skill when its first cell names that
    /// skill and its destination names one of the eighteen skills other than it; its second cell
    /// is its mode. A row whose first cell names an old skill and whose destination names no skill
    /// of the eighteen is a problem: it maps the name to nothing. A row that sends a skill to
    /// itself (a name that stays) is left out. Each mode of `changelogModes` needs exactly one row,
    /// and that row's destination names the skill that replaces it, whatever its other cells
    /// mention; a row whose mode is none of them, or more than one, is named too. So a repeated row
    /// does not make up for a missing one. A row is reported as its first cell, its mode and its
    /// destination.
    static func changelogProblems(_ text: String) -> [String] {
        let olds = Set(changelogModes.map(\.skill))
        var rowsOf: [String: [[String]]] = [:]
        var problems: [String] = []
        for table in tables(text) {
            guard let destination = table.first?.firstIndex(where: { $0.lowercased() == "new skill" }), destination > 1 else { continue }
            for cells in table.dropFirst() {
                let row = [cells.first ?? "", cells.count > 1 ? cells[1] : "", cells.count > destination ? cells[destination] : ""]
                let named = skillNames(in: row[0]).filter { olds.contains($0) }
                guard let old = named.first else { continue }
                if Set(named).count > 1 {
                    problems.append("a row names more than one old skill in its first cell: \(row.joined(separator: " | "))")
                    continue
                }
                let new = Set(skillNames(in: row[2]).filter { skills.contains($0) })
                if new.isEmpty {
                    problems.append("\(old): a row names no skill that replaces it: \(row.joined(separator: " | "))")
                } else if !new.subtracting([old]).isEmpty {
                    rowsOf[old, default: []].append(row)
                }
            }
        }
        func modes(of row: [String], _ old: String) -> [String] {
            let cell = row.count > 1 ? row[1] : ""
            return changelogModes.filter { $0.skill == old && containsPhrase(cell, $0.mode) }.map(\.mode)
        }
        for (old, mode, replacement) in changelogModes {
            let matching = (rowsOf[old] ?? []).filter { modes(of: $0, old).contains(mode) }
            if matching.isEmpty {
                problems.append("\(old): no row for \(mode)")
            } else if matching.count > 1 {
                problems.append("\(old): \(matching.count) rows for \(mode), one expected")
            } else if !skillNames(in: matching[0][2]).contains(replacement) {
                problems.append("\(old): the row for \(mode) does not name \(replacement): \(matching[0].joined(separator: " | "))")
            }
        }
        for (old, rows) in rowsOf.sorted(by: { $0.key < $1.key }) {
            for row in rows where modes(of: row, old).count != 1 {
                problems.append("\(old): a row is for \(modes(of: row, old).count) of its modes, one expected: \(row.joined(separator: " | "))")
            }
        }
        return problems
    }

    /// Whether `phrase` occurs in `text` as whole words, ignoring case.
    static func containsPhrase(_ text: String, _ phrase: String) -> Bool {
        let pattern = try! Regex("\\b\(NSRegularExpression.escapedPattern(for: phrase))\\b").wordBoundaryKind(.simple).ignoresCase()
        return text.firstMatch(of: pattern) != nil
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
