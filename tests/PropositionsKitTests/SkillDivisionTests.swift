import Foundation
import Testing

/// The division of the propositions skills by request (Spectra change idd-165-prop-skills-by-action).
///
/// Spec: openspec/changes/idd-165-prop-skills-by-action/specs/skill-division/spec.md, the
/// requirements "The plugin ships one skill for each request", "Retired skill names are not
/// used", "A lookup table lists the skills by what they work on" and "Descriptions carry the
/// words of the request".
///
/// The tests of the checking functions run on temporary directories and strings. The tests of the
/// repository's own tree assert the final state of the division, and each holds:
///
/// - the eighteen directories, and the descriptions;
/// - the lookup table and the change log;
/// - no retired name in a tracked file. While the change is open, the specifications it holds
///   deltas for are left out of the search, with the change's directory; once it is archived
///   they are searched in the form the deltas give them. The specification
///   `openspec/specs/skill-division/spec.md` names the retired skills in order to retire them,
///   and stays an excepted place.
///
/// The retired names are not written out here: this file is tracked, and the search for retired
/// names reads it too. `SkillDivision` builds them from their parts.
struct SkillDivisionTests {
    static let skillsDirectory = repositoryRoot.appendingPathComponent("plugins/propositions/skills")
    static let skillsDocument = repositoryRoot.appendingPathComponent("plugins/propositions/docs/SKILLS.md")
    static let changelog = repositoryRoot.appendingPathComponent("CHANGELOG.md")

    /// A SKILL.md for `name` whose frontmatter declares `declared` (default: `name`).
    static func skill(_ name: String, description: String? = nil, declared: String? = nil) -> String {
        let description = description ?? "Answers the request of \(name): explain, next, reorganize, onboard, revision, organize."
        return "---\nname: \(declared ?? name)\ndescription: >-\n  \(description)\nallowed-tools:\n  - Read\n---\n\n# \(name)\n"
    }

    /// The eighteen skills in a temporary directory; `skills/` under its root is the skills directory.
    static func eighteen(_ changed: [String: String] = [:]) throws -> Manuscript {
        var files: [String: String] = [:]
        for name in SkillDivision.skills { files["skills/\(name)/SKILL.md"] = skill(name) }
        for (name, text) in changed { files["skills/\(name)/SKILL.md"] = text }
        return try Manuscript(files)
    }

    /// `git ls-files` of the repository, or nil when git cannot say which files are tracked.
    static let trackedFiles: [String]? = {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["git", "ls-files", "-z"]
        process.currentDirectoryURL = repositoryRoot
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return nil }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        return String(decoding: data, as: UTF8.self).split(separator: "\0").map(String.init)
    }()

    // MARK: - The plugin ships one skill for each request

    @Test func `Eighteen skills that declare their names pass`() throws {
        let tree = try Self.eighteen()
        #expect(SkillDivision.skillDivisionProblems(tree.root.appendingPathComponent("skills")) == [])
    }

    // spec-example: skill-division / a name outside the table
    @Test func `A name outside the table is named`() throws {
        let tree = try Self.eighteen(["prop-check": Self.skill("prop-check")])
        let problems = SkillDivision.skillDivisionProblems(tree.root.appendingPathComponent("skills"))
        #expect(problems.count == 1 && problems[0].contains("prop-check"), "\(problems)")
    }

    @Test func `A missing skill and a wrong name are named`() throws {
        let tree = try Self.eighteen(["prop-next": Self.skill("prop-next", declared: "prop-nxt")])
        try FileManager.default.removeItem(at: tree.root.appendingPathComponent("skills/prop-fix/SKILL.md"))
        let problems = SkillDivision.skillDivisionProblems(tree.root.appendingPathComponent("skills"))
        #expect(problems.count == 2, "\(problems)")
        #expect(problems.contains { $0.contains("prop-fix") }, "\(problems)")
        #expect(problems.contains { $0.contains("prop-next") && $0.contains("prop-nxt") }, "\(problems)")
    }

    /// A SKILL.md without frontmatter declares no name; the directory's name is not taken for it.
    @Test func `A name is read from the frontmatter only`() throws {
        let tree = try Self.eighteen(["prop-all": "# prop-all\n\nname: prop-all\n"])
        let problems = SkillDivision.skillDivisionProblems(tree.root.appendingPathComponent("skills"))
        #expect(problems.count == 1 && problems[0].contains("prop-all") && problems[0].contains("None"), "\(problems)")
    }

    @Test func `The skills directory holds the eighteen names`() {
        let problems = SkillDivision.skillDivisionProblems(Self.skillsDirectory)
        #expect(problems.isEmpty, "\(problems.joined(separator: "\n"))")
    }

    // MARK: - Retired skill names are not used

    // spec-example: skill-division / names that only begin like a retired name
    @Test(arguments: [
        ("propositions:" + SkillDivision.outline, [SkillDivision.outline]),
        ("prop-outline-draft", []),
        (SkillDivision.constructBatch, [SkillDivision.constructBatch]),
        ("prop-audit", []),
    ])
    func `Names that only begin like a retired name`(text: String, expected: [String]) {
        #expect(SkillDivision.retiredNames(in: text) == expected)
    }

    @Test func `Every retired name and label is found`() {
        let names = SkillDivision.retired
        let labels = SkillDivision.labels
        let text = names.map { "`/propositions:\($0)`," }.joined(separator: " ") + " "
            + labels.map { "\($0)." }.joined(separator: ", ")
        #expect(SkillDivision.retiredNames(in: text) == names + labels)
        #expect(SkillDivision.retiredNames(in: "\(SkillDivision.ledger)s \(SkillDivision.analyze)d Operations A \(labels[0])B") == [])
        // Right after an escape in a string literal, as a Swift or Python test writes it.
        #expect(SkillDivision.retiredNames(in: "\\n" + SkillDivision.ledger + "\\t" + labels[1]) == [SkillDivision.ledger, labels[1]])
    }

    @Test func `The search leaves out the excepted places`() throws {
        let labels = SkillDivision.labels
        let files = [
            "CHANGELOG.md": "| \(SkillDivision.outline) | derive | prop-outline-draft |\n",
            "openspec/changes/archive/2026-01-01-old/proposal.md": "\(SkillDivision.ledger) \(labels[0])\n",
            "\(SkillDivision.openChange)/tasks.md": "delete \(SkillDivision.analyze)\n",
            "openspec/specs/skill-division/spec.md": "The names \(SkillDivision.ledger) and \(labels[2]) are retired.\n",
            "openspec/specs/kept/spec.md": "Text.\n\n<!-- @trace\nsource: \(SkillDivision.outline)\n-->\n",
            "openspec/specs/stale/spec.md": "Use \(SkillDivision.construct).\n\n<!-- @trace\nsource: x\n-->\n",
            "README.md": "See \(labels[3]) and prop-outline-draft.\n",
            "plugins/p/skills/\(SkillDivision.ledger)/SKILL.md": "---\nname: x\n---\n",
            "docs/trace.md": "<!-- @trace\n\(SkillDivision.clarityAudit)\n-->\n",
        ]
        let tree = try Manuscript(files)
        #expect(SkillDivision.retiredNameHits(root: tree.root, paths: Array(files.keys)) == [
            "openspec/specs/stale/spec.md": [SkillDivision.construct],
            "README.md": [labels[3]],
            "plugins/p/skills/\(SkillDivision.ledger)/SKILL.md": [SkillDivision.ledger],
            "docs/trace.md": [SkillDivision.clarityAudit],
        ])
    }

    @Test func `The open change is left out only while it exists`() throws {
        let tree = try Manuscript([:])
        let rel = "\(SkillDivision.openChange)/tasks.md"
        #expect(!SkillDivision.isExcepted(rel, root: tree.root))
        try FileManager.default.createDirectory(at: tree.root.appendingPathComponent(SkillDivision.openChange),
                                                withIntermediateDirectories: true)
        #expect(SkillDivision.isExcepted(rel, root: tree.root))
    }

    /// Scenario "A specification with a pending delta is searched after the archive".
    @Test func `A specification with a pending delta is searched after the archive`() throws {
        let analysis = "openspec/specs/article-analysis/spec.md"
        let revise = "openspec/specs/revise/spec.md"
        let delta = "\(SkillDivision.openChange)/specs/article-analysis/spec.md"
        let files = [
            analysis: "The entry point is \(SkillDivision.analyze).\n",
            revise: "Run \(SkillDivision.ledger) first.\n",
            delta: "The entry point is prop-status.\n",
        ]
        let tree = try Manuscript(files)
        let paths = Array(files.keys)
        // Before the archive: the specification with a delta and the change's directory are left out.
        #expect(SkillDivision.retiredNameHits(root: tree.root, paths: paths) == [revise: [SkillDivision.ledger]])
        // The change is archived: its directory moves under openspec/changes/archive/.
        let archive = tree.root.appendingPathComponent("openspec/changes/archive")
        try FileManager.default.createDirectory(at: archive, withIntermediateDirectories: true)
        try FileManager.default.moveItem(at: tree.root.appendingPathComponent(SkillDivision.openChange),
                                         to: archive.appendingPathComponent("2026-12-01-idd-165"))
        #expect(SkillDivision.retiredNameHits(root: tree.root, paths: [analysis, revise]) == [
            analysis: [SkillDivision.analyze],
            revise: [SkillDivision.ledger],
        ])
    }

    /// The capabilities with a pending delta are read from the open change's `specs/` directory,
    /// not from a list in the test.
    @Test func `Only the capabilities the open change holds deltas for are left out`() throws {
        let files = [
            "\(SkillDivision.openChange)/specs/write/spec.md": "x\n",
            "openspec/specs/write/spec.md": "\(SkillDivision.ledger)\n",
            "openspec/specs/article-analysis/spec.md": "\(SkillDivision.analyze)\n",
        ]
        let tree = try Manuscript(files)
        #expect(SkillDivision.retiredNameHits(root: tree.root, paths: Array(files.keys)) == [
            "openspec/specs/article-analysis/spec.md": [SkillDivision.analyze],
        ])
    }

    @Test func `The retiring specification is excepted with or without the open change`() throws {
        let tree = try Manuscript([:])
        #expect(SkillDivision.isExcepted("openspec/specs/skill-division/spec.md", root: tree.root))
        #expect(!SkillDivision.isExcepted("openspec/specs/skill-division/notes.md", root: tree.root))
    }

    @Test func `A tracked file that is not on disk is searched by its path`() throws {
        let tree = try Manuscript([:])
        let gone = "gone/\(SkillDivision.manuscriptAudit).md"
        #expect(SkillDivision.retiredNameHits(root: tree.root, paths: [gone, "gone/other.md"]) == [gone: [SkillDivision.manuscriptAudit]])
    }

    /// Files this change writes in their final form are clean now, not only at the end. Names
    /// that begin with a dot (`.DS_Store`) are not setup text, as in the payload test.
    static let finalForm: [String] = {
        let setup = repositoryRoot.appendingPathComponent("plugins/propositions/docs/skill-setup")
        let names = ((try? FileManager.default.contentsOfDirectory(atPath: setup.path)) ?? [])
            .filter { !$0.hasPrefix(".") }.sorted()
        return ["tests/PropositionsKitTests/SkillDivisionTests.swift", "tests/PropositionsKitTests/SkillDivisionCase.swift",
                "tests/PropositionsKitTests/LedgerSkillsTests.swift"]
            + names.map { "plugins/propositions/docs/skill-setup/\($0)" }
    }()

    @Test(arguments: SkillDivisionTests.finalForm)
    func `Files in their final form hold no retired name`(rel: String) throws {
        let text = try String(contentsOf: repositoryRoot.appendingPathComponent(rel), encoding: .utf8)
        #expect(SkillDivision.retiredNames(in: rel + "\n" + text) == [])
    }

    @Test(.enabled(if: SkillDivisionTests.trackedFiles != nil, "git cannot say which files are tracked"))
    func `No tracked file uses a retired name`() throws {
        let tracked = try #require(Self.trackedFiles)
        let hits = SkillDivision.retiredNameHits(root: repositoryRoot, paths: tracked)
        let report = hits.keys.sorted().map { "  \($0): \(hits[$0]!.joined(separator: ", "))" }.joined(separator: "\n")
        #expect(hits.isEmpty, "retired names in tracked files:\n\(report)")
    }

    static func changelog(_ rows: [(String, String, String)]) -> String {
        "| Old skill | Mode or operation | New skill |\n|---|---|---|\n"
            + rows.map { "| `\($0.0)` | \($0.1) | `propositions:\($0.2)` |\n" }.joined()
    }

    static let changelogExample: [(String, String, String)] = [
        (SkillDivision.ledger, SkillDivision.labels[0], "prop-validate"),
        (SkillDivision.ledger, SkillDivision.labels[1], "prop-sync"),
        (SkillDivision.ledger, SkillDivision.labels[2], "prop-extract"),
        (SkillDivision.ledger, SkillDivision.labels[3], "prop-onboard"),
        (SkillDivision.construct, "annotate", "prop-annotate"),
        (SkillDivision.construct, "explain", "prop-structure"),
        (SkillDivision.construct, "next", "prop-next"),
        (SkillDivision.construct, "write", "prop-write"),
        (SkillDivision.construct, "reorganize", "prop-reorganize"),
        (SkillDivision.constructBatch, "the batched path", "prop-annotate"),
        (SkillDivision.constructBatch, "moves only", "prop-annotate"),
        (SkillDivision.outline, "derive", "prop-outline-draft"),
        (SkillDivision.outline, "draft", "prop-outline-draft"),
        (SkillDivision.outline, "revise", "prop-outline-revise"),
        (SkillDivision.outline, "check", "prop-proofread"),
        (SkillDivision.outline, "approve", "prop-approve"),
        (SkillDivision.outline, "status", "prop-status"),
        (SkillDivision.analyze, "determine the state", "prop-status"),
        (SkillDivision.analyze, "act on the state", "prop-all"),
        (SkillDivision.clarityAudit, "reactive", "prop-clarify"),
        (SkillDivision.clarityAudit, "organize: tidy", "prop-clarify"),
        (SkillDivision.clarityAudit, "proactive: sweep", "prop-proofread"),
        (SkillDivision.manuscriptAudit, "the audit", "prop-audit"),
        ("prop-extract", "revision mode", "prop-sync"),
        ("prop-proofread", "Step 5", "prop-fix"),
    ]

    @Test func `A change log with a row for each mode passes`() {
        #expect(SkillDivision.changelogModes.count == Self.changelogExample.count)
        #expect(SkillDivision.changelogProblems(Self.changelog(Self.changelogExample)) == [])
    }

    /// The scenario "The change log maps every retired name" counts the modes of each old skill;
    /// the list the check reads has that many for each.
    @Test func `The list of modes has the number the specification gives each old skill`() {
        let counts = Dictionary(grouping: SkillDivision.changelogModes, by: \.skill).mapValues(\.count)
        #expect(counts == [SkillDivision.ledger: 4, SkillDivision.construct: 5, SkillDivision.constructBatch: 2,
                           SkillDivision.outline: 6, SkillDivision.analyze: 2, SkillDivision.clarityAudit: 3,
                           SkillDivision.manuscriptAudit: 1, "prop-extract": 1, "prop-proofread": 1])
    }

    @Test func `A change log without a row or a replacement is named`() {
        let rows = Self.changelogExample.filter { !($0.0 == SkillDivision.outline && $0.1 == "status") }
        let problems = SkillDivision.changelogProblems(Self.changelog(rows) + "| `\(SkillDivision.analyze)` | report | (gone) |\n")
        #expect(problems.contains { $0.hasPrefix("\(SkillDivision.outline): no row for status") }, "\(problems)")
        #expect(problems.contains { $0.hasPrefix("\(SkillDivision.analyze): a row names no skill") }, "\(problems)")
        #expect(problems.count == 2, "\(problems)")
    }

    /// A repeated row does not make up for a missing one: the count of rows is right, and the
    /// missing mode and the repeated one are both named.
    @Test func `A repeated row does not make up for a missing one`() {
        let rows = Self.changelogExample.map { $0.0 == SkillDivision.outline && $0.1 == "status" ? (SkillDivision.outline, "derive", "prop-outline-draft") : $0 }
        let problems = SkillDivision.changelogProblems(Self.changelog(rows))
        #expect(problems.contains { $0.hasPrefix("\(SkillDivision.outline): no row for status") }, "\(problems)")
        #expect(problems.contains { $0.hasPrefix("\(SkillDivision.outline): 2 rows for derive") }, "\(problems)")
        #expect(problems.count == 2, "\(problems)")
    }

    /// The replacing skill has to be in the cell the header names "New skill", wherever that column
    /// is: here it is the fourth, and the third column names the right skill in every row. A row
    /// whose New skill cell names another skill is named, so the check does not read the third
    /// column, or any cell other than the one under "New skill".
    @Test func `The replacing skill counts only in the New skill cell`() {
        let text = "| Old skill | Mode or operation | Notes | New skill |\n|---|---|---|---|\n"
            + Self.changelogExample.map { row in
                let new = row.0 == SkillDivision.construct && row.1 == "explain" ? "prop-next" : row.2
                return "| `\(row.0)` | \(row.1) | once `propositions:\(row.2)` | `propositions:\(new)` |\n"
            }.joined()
        let problems = SkillDivision.changelogProblems(text)
        #expect(problems.count == 1 && problems[0].hasPrefix("\(SkillDivision.construct): the row for explain does not name prop-structure"),
                "\(problems)")
    }

    /// A row that maps a mode to another skill than the one the specification gives it is named.
    @Test func `A mode mapped to the wrong skill is named`() {
        let rows = Self.changelogExample.map { $0.0 == SkillDivision.construct && $0.1 == "explain" ? (SkillDivision.construct, "explain", "prop-next") : $0 }
        let problems = SkillDivision.changelogProblems(Self.changelog(rows))
        #expect(problems == ["\(SkillDivision.construct): the row for explain does not name prop-structure: "
                             + "`\(SkillDivision.construct)` | explain | `propositions:prop-next`"], "\(problems)")
    }

    @Test func `The change log maps every retired name`() throws {
        let text = try String(contentsOf: Self.changelog, encoding: .utf8)
        let problems = SkillDivision.changelogProblems(text)
        #expect(problems.isEmpty, "\(problems.joined(separator: "\n"))")
    }

    // MARK: - A lookup table lists the skills by what they work on

    static func lookupTable(_ names: [String]) -> String {
        let cells = names.map { "`propositions:\($0)`" }.joined(separator: ", ")
        return "# Skills\n\nStart from `propositions:prop-status`.\n\n| Works on | Skills |\n|---|---|\n| the whole article | \(cells) |\n"
    }

    @Test func `A table that names every skill passes`() throws {
        let tree = try Self.eighteen()
        let directories = SkillDivision.skillDirectories(tree.root.appendingPathComponent("skills"))
        #expect(SkillDivision.lookupTableProblems(Self.lookupTable(SkillDivision.skills), skillNames: directories) == [])
    }

    // spec-example: skill-division / a skill missing from the table
    @Test func `A skill missing from the table is named`() throws {
        let tree = try Self.eighteen()
        let directories = SkillDivision.skillDirectories(tree.root.appendingPathComponent("skills"))
        let problems = SkillDivision.lookupTableProblems(Self.lookupTable(SkillDivision.skills.filter { $0 != "prop-fix" }),
                                                         skillNames: directories)
        #expect(problems.count == 1 && problems[0].contains("prop-fix"), "\(problems)")
    }

    /// The requirement asks for one table: names spread over two tables are named, even when
    /// together they are the eighteen.
    @Test func `Names spread over two tables are named`() throws {
        let tree = try Self.eighteen()
        let directories = SkillDivision.skillDirectories(tree.root.appendingPathComponent("skills"))
        let half = SkillDivision.skills.count / 2
        let first = Self.lookupTable(Array(SkillDivision.skills.prefix(half)))
        let second = "\nMore.\n\n| Works on | Skills |\n|---|---|\n| the outline | "
            + SkillDivision.skills.dropFirst(half).map { "`propositions:\($0)`" }.joined(separator: ", ") + " |\n"
        let problems = SkillDivision.lookupTableProblems(first + second, skillNames: directories)
        #expect(problems == ["the skill names are in 2 tables, not one"], "\(problems)")
    }

    /// A Skill cell may name something that is not one of the eighteen without the `prop-` prefix,
    /// such as an agent of the plugin, written with its plugin or bare: it is named.
    @Test(arguments: ["`propositions:outline-checker`", "`outline-checker`", "outline-checker"])
    func `A name in the table that is not one of the eighteen is named`(cell: String) throws {
        let tree = try Self.eighteen()
        let directories = SkillDivision.skillDirectories(tree.root.appendingPathComponent("skills"))
        let text = Self.lookupTable(SkillDivision.skills) + "| the outline | \(cell) |\n"
        let problems = SkillDivision.lookupTableProblems(text, skillNames: directories)
        #expect(problems.count == 1 && problems[0].contains("outline-checker"), "\(problems)")
    }

    /// A table is a header line, a delimiter line and rows: lines that begin with `|` and have no
    /// delimiter under their first line are not a table, so the names in them are not counted.
    @Test func `Pipe lines without a delimiter are not a table`() throws {
        let tree = try Self.eighteen()
        let directories = SkillDivision.skillDirectories(tree.root.appendingPathComponent("skills"))
        let cells = SkillDivision.skills.map { "`propositions:\($0)`" }.joined(separator: ", ")
        let text = "# Skills\n\nStart from `propositions:prop-status`.\n\n| Works on | Skills |\n| the whole article | \(cells) |\n"
        let problems = SkillDivision.lookupTableProblems(text, skillNames: directories)
        #expect(problems.first == "the skill names are in 0 tables, not one", "\(problems)")
        #expect(problems.count == 1 + SkillDivision.skills.count, "\(problems)")
    }

    /// A delimiter line with another number of cells than the header line does not make a table
    /// (GitHub's table extension recognizes none then), so the names under it are not counted.
    @Test func `A delimiter line with another number of cells is not a table`() throws {
        let tree = try Self.eighteen()
        let directories = SkillDivision.skillDirectories(tree.root.appendingPathComponent("skills"))
        let text = Self.lookupTable(SkillDivision.skills).replacingOccurrences(of: "|---|---|", with: "|---|---|---|")
        #expect(SkillDivision.tables("| a | b |\n|---|---|---|\n| c | d |\n").isEmpty)
        let problems = SkillDivision.lookupTableProblems(text, skillNames: directories)
        #expect(problems.first == "the skill names are in 0 tables, not one", "\(problems)")
        #expect(problems.count == 1 + SkillDivision.skills.count, "\(problems)")
    }

    /// A bar written `\|` is part of its cell: it does not split the row, so the Skill column of
    /// that row is still the column under the header "Skills".
    @Test func `An escaped bar does not split a cell`() throws {
        let tree = try Self.eighteen()
        let directories = SkillDivision.skillDirectories(tree.root.appendingPathComponent("skills"))
        #expect(SkillDivision.cells(#"| the ledger \| the sidecars | `propositions:prop-validate` |"#)
                == [#"the ledger \| the sidecars"#, "`propositions:prop-validate`"])
        let text = Self.lookupTable(SkillDivision.skills) + #"| the ledger \| the sidecars | `propositions:prop-validate` |"# + "\n"
        let problems = SkillDivision.lookupTableProblems(text, skillNames: directories)
        #expect(problems == [], "\(problems)")
    }

    /// Names are read from the Skill column only: a skill mentioned in another column does not
    /// count as appearing in the table.
    @Test func `A skill named only in another column does not appear`() throws {
        let tree = try Self.eighteen()
        let directories = SkillDivision.skillDirectories(tree.root.appendingPathComponent("skills"))
        let text = Self.lookupTable(SkillDivision.skills.filter { $0 != "prop-fix" })
            + "| fix what `propositions:prop-fix` would fix | `propositions:prop-validate` |\n"
        let problems = SkillDivision.lookupTableProblems(text, skillNames: directories)
        #expect(problems == ["prop-fix: a skill directory that the table does not name"], "\(problems)")
    }

    @Test func `A name in the table without a directory is named`() throws {
        let tree = try Self.eighteen()
        let directories = SkillDivision.skillDirectories(tree.root.appendingPathComponent("skills"))
        let problems = SkillDivision.lookupTableProblems(Self.lookupTable(SkillDivision.skills + ["prop-check"]), skillNames: directories)
        #expect(problems.count == 1 && problems[0].contains("prop-check"), "\(problems)")
    }

    /// prop-all runs the next steps until the state is ready or a stop; the outline row offers the
    /// rewrite of the manuscript from the approved outline as well as the next paragraph.
    @Test func `The lookup table says what prop-all runs and what the outline is used for`() throws {
        let rows = SkillDivision.tableRows(try String(contentsOf: Self.skillsDocument, encoding: .utf8))
        let all = try #require(rows.first { $0.count == 3 && $0[2] == "`propositions:prop-all`" })
        #expect(all[1].contains("next steps") && all[1].contains("`ready`"), "\(all)")
        #expect(rows.contains { $0.count == 3 && $0[0] == "the outline" && $0[2] == "`propositions:prop-reorganize`" },
                "the outline rows do not offer the rewrite of the manuscript from it")
    }

    @Test func `The lookup table names exactly the skill directories`() throws {
        let text = try String(contentsOf: Self.skillsDocument, encoding: .utf8)
        let problems = SkillDivision.lookupTableProblems(text, skillNames: SkillDivision.skillDirectories(Self.skillsDirectory))
        #expect(problems.isEmpty, "\(problems.joined(separator: "\n"))")
        // "The document SHALL say that propositions:prop-status is where to start": before the table.
        let beforeTable = text.split(separator: "\n").prefix { !String($0).trimmed.hasPrefix("|") }.joined(separator: "\n")
        #expect(beforeTable.contains("propositions:prop-status"), "the text above the table does not say where to start from a manuscript")
    }

    // MARK: - Descriptions carry the words of the request

    @Test func `Descriptions with their words pass`() throws {
        let tree = try Self.eighteen()
        #expect(SkillDivision.descriptionProblems(tree.root.appendingPathComponent("skills")) == [])
    }

    @Test func `A description is read from a folded block`() {
        let text = "---\nname: prop-x\ndescription: >-\n  Says how the sentences\n  relate (explain).\nallowed-tools:\n  - Read\n---\n"
        #expect(SkillDivision.frontmatter(text)["description"] == "Says how the sentences relate (explain).")
    }

    // Scenario "A mode word reaches its skill", on a temporary skills directory.
    @Test func `A description without its mode word is named`() throws {
        let tree = try Self.eighteen(["prop-structure": Self.skill("prop-structure", description: "Says how the sentences of a paragraph relate.")])
        let problems = SkillDivision.descriptionProblems(tree.root.appendingPathComponent("skills"))
        #expect(problems.count == 1 && problems[0].contains("prop-structure") && problems[0].contains("'explain'"), "\(problems)")
    }

    @Test func `A description that names a retired skill is named`() throws {
        let description = "Explain how sentences relate; formerly \(SkillDivision.construct)."
        let tree = try Self.eighteen(["prop-structure": Self.skill("prop-structure", description: description)])
        let problems = SkillDivision.descriptionProblems(tree.root.appendingPathComponent("skills"))
        #expect(problems.count == 1 && problems[0].contains("prop-structure") && problems[0].contains(SkillDivision.construct), "\(problems)")
    }

    @Test func `Descriptions carry the words of the request`() {
        let problems = SkillDivision.descriptionProblems(Self.skillsDirectory)
        #expect(problems.isEmpty, "\(problems.joined(separator: "\n"))")
    }
}

/// plugins/propositions/docs/skill-setup/: the setup text several skills read first (task 1.2).
struct SkillSetupTests {
    static let setup = repositoryRoot.appendingPathComponent("plugins/propositions/docs/skill-setup")
    static let setupRel = "plugins/propositions/docs/skill-setup"

    /// The files under `setup`, recursively, relative to the repository root; names that begin
    /// with a dot (`.DS_Store`) are not setup text and are left out.
    static func setupFiles() -> [String] {
        guard let walker = FileManager.default.enumerator(at: setup, includingPropertiesForKeys: [.isRegularFileKey]) else { return [] }
        var files: [String] = []
        for case let url as URL in walker where !url.lastPathComponent.hasPrefix(".") {
            guard (try? url.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true else { continue }
            files.append(setupRel + "/" + url.path.dropFirst(setup.path.count + 1))
        }
        return files.sorted()
    }

    /// The setup text that skills read first must reach a clone (#165).
    ///
    /// A skill whose first step reads a file under `docs/skill-setup/` stops when the file cannot
    /// be read, so a file that is on the author's disk and not in the index breaks every skill
    /// that names it, in every installed copy, and nothing on the author's disk shows it.
    @Test(.enabled(if: SkillDivisionTests.trackedFiles != nil, "git cannot say which files are tracked"))
    func `The skill-setup files are tracked`() throws {
        let tracked = Set(try #require(SkillDivisionTests.trackedFiles))
        #expect(FileManager.default.fileExists(atPath: Self.setup.appendingPathComponent("README.md").path),
                "\(Self.setupRel)/README.md does not exist")
        let untracked = Self.setupFiles().filter { !tracked.contains($0) }
        #expect(untracked.isEmpty, "files under docs/skill-setup/ that are not tracked by git (a skill that reads one stops in every installed copy): \(untracked)")
    }

    /// No command in a setup file writes `${CLAUDE_PLUGIN_ROOT}` or `${CLAUDE_PLUGIN_DATA}` (#165).
    ///
    /// Claude Code replaces those names only in the text of a SKILL.md when it loads it, and the
    /// Bash tool's environment holds neither. Copied from a file a skill reads later, the plugin
    /// root falls back to a cached copy of the plugin and the launcher gets no data directory, so
    /// the skill sets both in its own text and the setup files use what it set.
    @Test func `No command in a skill-setup file names a variable only a SKILL.md gets`() throws {
        var offenders: [String] = []
        for rel in Self.setupFiles() where rel.hasSuffix(".md") {
            let text = try String(contentsOf: repositoryRoot.appendingPathComponent(rel), encoding: .utf8)
            var fenced = false
            for (number, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
                if line.wholeMatch(of: /\s*(```|~~~).*/) != nil {
                    fenced.toggle()
                } else if fenced, line.contains("CLAUDE_PLUGIN_ROOT") || line.contains("CLAUDE_PLUGIN_DATA") {
                    offenders.append("\(rel):\(number + 1): \(line.trimmingCharacters(in: .whitespaces))")
                }
            }
        }
        #expect(offenders.isEmpty, "commands in setup files that name a variable only a SKILL.md gets:\n\(offenders.joined(separator: "\n"))")
    }
}
