import Foundation
import Testing

/// The entry points after the division (#165): `prop-status` says how far a manuscript has got and
/// invokes no skill, and `prop-all` runs the next steps through the other skills. The procedure
/// that determines the state, the read-out and the report are one shared file,
/// `plugins/propositions/docs/skill-setup/article-state.md`, moved from the retired entry point,
/// and both skills read it. Each is text a model follows, so these tests pin what it must say: the
/// one request it claims, its guarantees, and which skill does the next thing.
///
/// Specs: openspec/changes/idd-165-prop-skills-by-action/specs/article-analysis/spec.md
/// (requirements "Reading the state and running the next step are two skills", "Each state has
/// one action", "Whole-article requests route to the entry point"), skill-division/spec.md.
///
/// The retired names, and the sentences that must stay in one file, are not written out here: this
/// file is tracked, and both searches read it too. They are built from their parts.
enum CompositionSkill {
    static let shared = "article-state.md"
    static let sharedRel = "\(CheckingSkill.setupDirectory)/\(shared)"
    static let skills = ["prop-status", "prop-all"]

    static func sharedText() throws -> String { try CheckingSkill.setupText(shared) }

    /// The seven states, in the order in which they are checked.
    static let states = ["no-ledger", "ledger-invalid", "ledger-incomplete", "no-structure",
                         "structure-invalid", "no-moves", "ready"]

    /// Sentences of the procedure that determines the state, and of the fingerprint both skills
    /// take; each must be in exactly one tracked file, the shared one.
    static let unique = [
        "The first state that holds" + " is the current one",
        "a finished ledger" + " exits 1 too",
        "> \"$STAGE/before" + ".sha256\"",
    ]

    /// The rows of the state table of the shared file, by state: the cells after the first.
    static func stateRows() throws -> [String: [String]] {
        let section = try LedgerSkill.section(try sharedText(), from: "\n## Determine the state\n", to: "\n## ")
        var rows: [String: [String]] = [:]
        for row in SkillDivision.tableRows(section) {
            guard let first = row.first, first.hasPrefix("`"), first.hasSuffix("`") else { continue }
            rows[String(first.dropFirst().dropLast())] = Array(row.dropFirst())
        }
        return rows
    }

    /// The states of the table, in table order.
    static func stateOrder() throws -> [String] {
        let section = try LedgerSkill.section(try sharedText(), from: "\n## Determine the state\n", to: "\n## ")
        return SkillDivision.tableRows(section).compactMap { row in
            guard let first = row.first, first.hasPrefix("`"), first.hasSuffix("`") else { return nil }
            return String(first.dropFirst().dropLast())
        }
    }
}

/// The shared procedure (task 6.1, design "prop-status 與 prop-all 共用一套狀態判定").
struct ArticleStateFileTests {
    /// The order is stated once: each skill reads the shared file first and then runs its own
    /// lines, and the shared file says that those lines come before its commands, not that they
    /// have run before it is read.
    @Test func `The shared file and its readers state one order`() throws {
        let opening = LedgerSkill.flat(try LedgerSkill.section(try CompositionSkill.sharedText(), from: "# ", to: "\n## "))
        #expect(!opening.contains("has already run"), "\(opening)")
        #expect(opening.contains("before the commands of this file"), "\(opening)")
        for skill in CompositionSkill.skills {
            let text = LedgerSkill.flat(try LedgerSkill.text(skill))
            let read = try #require(text.range(of: "first read that file"), "\(skill) does not say that it reads the shared file first")
            let lines = try #require(text.range(of: "```bash"))
            #expect(read.lowerBound < lines.lowerBound, "\(skill) runs its lines before it reads the shared file")
        }
    }

    @Test(.enabled(if: SkillDivisionTests.trackedFiles != nil, "git cannot say which files are tracked"))
    func `The shared file exists, is tracked, and is not a skill`() throws {
        #expect(try #require(SkillDivisionTests.trackedFiles).contains(CompositionSkill.sharedRel),
                "\(CompositionSkill.sharedRel) is not tracked by git")
        #expect(SkillDivision.frontmatter(try CompositionSkill.sharedText()).isEmpty)
    }

    @Test func `The skill-setup README lists it with the two skills that read it`() throws {
        let rows = SkillDivision.tableRows(try CheckingSkill.setupText("README.md"))
        let row = try #require(rows.first { $0.first == "`\(CompositionSkill.shared)`" },
                               "README.md of skill-setup does not list \(CompositionSkill.shared)")
        for skill in CompositionSkill.skills {
            #expect(SkillDivision.skillNames(in: row.joined(separator: " ")).contains(skill), "the README's row does not name \(skill)")
        }
        let outline = try #require(rows.first { $0.first == "`\(OutlineSkill.shared)`" })
        #expect(SkillDivision.skillNames(in: outline.joined(separator: " ")).contains("prop-status"),
                "the README's row of the outline actions does not name prop-status")
    }

    /// The scenario "Both skills report the same state": the procedure is in one file only.
    @Test(.enabled(if: SkillDivisionTests.trackedFiles != nil, "git cannot say which files are tracked"),
          arguments: CompositionSkill.unique)
    func `A sentence of the state procedure is in exactly one tracked file`(sentence: String) throws {
        var holders: [String] = []
        for rel in try #require(SkillDivisionTests.trackedFiles) {
            let path = repositoryRoot.appendingPathComponent(rel).path
            let type = (try? FileManager.default.attributesOfItem(atPath: path))?[.type] as? FileAttributeType
            guard type == .typeRegular, let data = FileManager.default.contents(atPath: path) else { continue }
            if LedgerSkill.flat(String(decoding: data, as: UTF8.self)).contains(sentence) { holders.append(rel) }
        }
        #expect(holders == [CompositionSkill.sharedRel], "'\(sentence)' is in \(holders)")
    }

    @Test func `The seven states are checked in order`() throws {
        #expect(try CompositionSkill.stateOrder() == CompositionSkill.states)
    }

    /// What a row of the Example says about the files, as the facts the first four states test,
    /// each with the words of its "Holds when" cell.
    static let factOf = [("no-ledger", "`$LEDGER/_meta.json` is missing", "no _meta.json"),
                         ("ledger-invalid", "`validate-propositions.py` exits non-zero", "the ledger validator fails"),
                         ("ledger-incomplete", "the coverage check leaves uncovered sentences of the body", "uncovered sentences"),
                         ("no-structure", "`structure.json` or `discourse.jsonl` is missing", "no structure.json")]

    // spec-example: article-analysis / one manuscript, two skills
    /// The Example's rows: the files present, as the facts of the first four states, decide the
    /// state `prop-status` reports, the first state of the table whose "Holds when" holds; and
    /// `prop-all` does first what that state's action says: invoke a skill, or stop and point to one.
    @Test(arguments: [
        (["no _meta.json"], "no-ledger", "`/propositions:prop-onboard`", false),
        (["the ledger validator fails"], "ledger-invalid", "`/propositions:prop-validate`", true),
        (["no structure.json"], "no-structure", "`/propositions:prop-annotate`", false),
    ])
    func `The files of a row of the Example decide its state and what prop-all does first`(
        facts: [String], state: String, skill: String, stops: Bool) throws {
        let rows = try CompositionSkill.stateRows()
        for (name, holds, _) in Self.factOf {
            #expect(rows[name]?.first?.contains(holds) == true, "\(name) does not hold when \(holds): \(rows[name] ?? [])")
        }
        let order = try CompositionSkill.stateOrder()
        let first = order.first { name in Self.factOf.first { $0.0 == name }.map { facts.contains($0.2) } ?? false }
        #expect(first == state, "the first state that holds is \(first ?? "none"), not \(state)")
        let action = try #require(rows[state]?.last)
        #expect(action.contains(skill), "the action of \(state) does not name \(skill): \(action)")
        #expect(action.hasPrefix("Stop") == stops, "the action of \(state): \(action)")
        let all = LedgerSkill.flat(try LedgerSkill.text("prop-all"))
        let stopList = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-all"), from: "\n## When to stop\n", to: "Do not retry"))
        #expect(all.contains("Invoke the skill in the table"), "prop-all does not invoke the skill of the table")
        #expect(stopList.contains("`\(state)`") == stops, "prop-all's stop list and \(state): \(stopList)")
    }

    /// Requirement "Each state has one action": the Action column names the skill of each state.
    @Test(arguments: [
        ("no-ledger", ["`/propositions:prop-onboard`"]),
        ("ledger-invalid", ["Stop", "`/propositions:prop-validate`"]),
        ("ledger-incomplete", ["`/propositions:prop-extract`", "one section at a time"]),
        ("no-structure", ["`/propositions:prop-annotate`", "100", "in batches", "one pass", "not in reading order"]),
        ("structure-invalid", ["Stop", "`/propositions:prop-annotate`"]),
        ("no-moves", ["moves-only path", "`/propositions:prop-annotate`"]),
        ("ready", ["read-out", "report"]),
    ])
    func `Each state names its action`(state: String, needles: [String]) throws {
        let row = try #require(try CompositionSkill.stateRows()[state], "the table has no row for \(state)")
        let action = try #require(row.last)
        for needle in needles { #expect(action.contains(needle), "the action of \(state) lacks \(needle): \(action)") }
    }

    /// Scenario "A short manuscript without moves": the moves are labelled at any length.
    @Test func `The moves are labelled at any length`() throws {
        let action = try #require(try CompositionSkill.stateRows()["no-moves"]?.last)
        #expect(!action.contains("100") && !action.contains("one pass") && !action.contains("in batches"), "\(action)")
    }

    @Test func `It holds no retired name`() throws {
        #expect(SkillDivision.retiredNames(in: CompositionSkill.sharedRel + "\n" + (try CompositionSkill.sharedText())) == [])
    }
}

/// Both skills read the shared file first and name it the same way.
struct CompositionSkillTests {
    @Test(arguments: CompositionSkill.skills)
    func `A skill declares its name`(skill: String) throws {
        #expect(SkillDivision.frontmatter(try LedgerSkill.text(skill))["name"] == skill)
    }

    @Test(arguments: CompositionSkill.skills)
    func `A skill reads the shared file first and stops when it cannot`(skill: String) throws {
        let text = try LedgerSkill.text(skill)
        let named = try #require(text.range(of: CheckingSkill.named(CompositionSkill.shared)), "\(skill) does not name the shared file")
        let firstSection = try #require(text.range(of: "\n## "))
        #expect(named.lowerBound < firstSection.lowerBound, "\(skill) names the shared file after its first section")
        #expect(LedgerSkill.flat(text).contains(CheckingSkill.stop))
    }

    @Test(arguments: CompositionSkill.skills)
    func `A skill follows the sections of the shared file that determine the state`(skill: String) throws {
        let headings = OutlineSkill.headingNames(try CompositionSkill.sharedText())
        let text = LedgerSkill.flat(try LedgerSkill.text(skill))
        for name in ["The ledger and the manuscript", "Determine the state", "Coverage: read the runs", "Read-out", "Report"] {
            #expect(text.contains("\"\(name)\""), "\(skill) does not name the section \"\(name)\"")
            #expect(headings.contains(name), "the shared file has no heading \"\(name)\"")
        }
    }

    /// Requirement "Whole-article requests route to the entry point": both send the narrow
    /// requests to their own skills.
    @Test(arguments: CompositionSkill.skills)
    func `A description sends the narrow requests to their skills`(skill: String) throws {
        let description = try ConstructionSkill.description(skill)
        for narrow in ["prop-extract", "prop-next", "prop-clarify", "prop-validate"] {
            #expect(description.contains("/propositions:\(narrow)"), "the description of \(skill) does not name \(narrow)")
        }
        #expect(SkillDivision.retiredNames(in: description) == [])
    }

    /// The phrases of the retired entry point's description, each in the description of the skill
    /// of its request and in no other.
    static let phrases = [
        ("分析這篇文章", "prop-status"), ("整篇分析", "prop-status"), ("這篇做到哪裡了", "prop-status"),
        ("analyze this paper", "prop-status"), ("這篇文章跑一遍", "prop-all"), ("go through the whole article", "prop-all"),
        ("what changed in the outline since I approved it", "prop-status"),
    ]

    @Test(arguments: phrases)
    func `A phrase of an old description reaches exactly one skill`(phrase: String, skill: String) throws {
        let holders = try SkillDivision.skillDirectories(LedgerSkill.skills).filter { try ConstructionSkill.description($0).contains(phrase) }
        #expect(holders == [skill], "'\(phrase)' is in the descriptions of \(holders)")
    }

    @Test func `Each skill names the other for the request it does not answer`() throws {
        #expect(try ConstructionSkill.description("prop-status").contains("/propositions:prop-all"))
        #expect(try ConstructionSkill.description("prop-all").contains("/propositions:prop-status"))
    }

    @Test(arguments: CompositionSkill.skills)
    func `It holds no retired name`(skill: String) throws {
        #expect(SkillDivision.retiredNames(in: try LedgerSkill.text(skill)) == [])
    }
}

/// `propositions:prop-status`: say how far this manuscript has got (task 6.1).
struct StatusSkillTests {
    /// The words a user says for it (packet of task 6.1).
    @Test(arguments: ["where am I", "what is done", "status", "which sections are approved", "start here"])
    func `The description carries the words of the request`(word: String) throws {
        #expect(try ConstructionSkill.description("prop-status").contains(word))
    }

    /// Scenario "Asking for the state changes nothing".
    @Test func `It invokes no skill and writes nothing`() throws {
        let tools = try ConstructionSkill.tools("prop-status")
        for tool in ["Skill", "Write", "Edit", "Agent"] { #expect(!tools.contains(tool), "allowed-tools: \(tools)") }
        let flat = LedgerSkill.flat(try LedgerSkill.text("prop-status"))
        #expect(flat.contains("It invokes no skill and writes nothing to the repository"))
    }

    @Test func `It names the next skill without running it`() throws {
        let section = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-status"), from: "\n## The next skill\n", to: "\n## "))
        #expect(section.contains("Action column"))
        #expect(section.contains("Do not invoke it"))
    }

    /// With no write, the fingerprints are the same, in every state and not only in `ready`.
    @Test func `It compares the fingerprints whatever the state`() throws {
        let section = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-status"), from: "\n## Compare the fingerprints\n"))
        #expect(section.contains("Whatever the state"))
        #expect(section.contains("the diff must be empty"))
    }

    /// The outline's status: which sections stand as approved and what changed since.
    @Test func `It reports the outline's status from the outline actions`() throws {
        let section = try LedgerSkill.section(try LedgerSkill.text("prop-status"), from: "\n## The outline\n", to: "\n## ")
        let flat = LedgerSkill.flat(section)
        #expect(section.contains(CheckingSkill.named(OutlineSkill.shared)))
        #expect(flat.contains(CheckingSkill.stop))
        let headings = OutlineSkill.headingNames(try OutlineSkill.sharedText())
        for name in ["How commands are run", "Resolve paths", "The lines that begin every call", "The write check", "status", "Hard rules"] {
            #expect(flat.contains("\"\(name)\""), "prop-status does not name the section \"\(name)\"")
            #expect(headings.contains(name), "the outline file has no heading \"\(name)\"")
        }
        #expect(flat.contains("the manuscript has no outline"))
        #expect(!flat.contains("\"approve\"") && !flat.contains("\"revise\""))
    }

    /// A scaffold older than 0.10.0 has `_meta.json` and no `main.jsonl`: status tells the user
    /// what to do, as the retired entry point did, and creates nothing itself.
    @Test func `It tells the user how to go on from a scaffold without main.jsonl`() throws {
        let section = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-status"), from: "\n## Determine the state\n", to: "\n## "))
        #expect(section.contains("A ledger scaffolded before version 0.10.0 has `_meta.json` but no `main.jsonl`"))
        #expect(section.contains("tell the user to create an empty `main.jsonl` and run this skill again"))
        #expect(!section.contains("this skill creates nothing"), "\(section)")
        #expect(section.contains("this skill creates no file in the repository (its scratch files go to the stage directory)"))
    }

    /// Its fingerprints and its read-out are files in the stage directory, so what it does not
    /// write is the repository: no sentence about status says that it writes no file at all.
    @Test func `It says it writes nothing to the repository, not nothing at all`() throws {
        let unqualified = /[Ww]rites (nothing|no file)(?! to the repository)/
        let skill = LedgerSkill.flat(try LedgerSkill.text("prop-status"))
        #expect(skill.matches(of: unqualified).isEmpty, "prop-status: \(skill.matches(of: unqualified).map { String(skill[$0.range]) })")
        #expect(skill.contains("its scratch files go to the stage directory"))
        let readme = LedgerSkill.flat(try String(contentsOf: repositoryRoot.appendingPathComponent("README.md"), encoding: .utf8))
        let quickStart = try #require(readme.range(of: "/propositions:prop-status"))
        let line = String(readme[quickStart.lowerBound...].prefix(160))
        #expect(line.matches(of: unqualified).isEmpty && line.contains("Writes nothing to the repository"), "README.md: \(line)")
        let claude = try String(contentsOf: repositoryRoot.appendingPathComponent("CLAUDE.md"), encoding: .utf8)
        let row = try #require(claude.split(separator: "\n").first { $0.hasPrefix("| `/propositions:prop-status` |") })
        #expect(!row.contains("不寫任何檔案") && row.contains("不寫入 repository"), "CLAUDE.md: \(row)")
    }

    /// The section of the outline file that names the skill of status names this one.
    @Test func `The outline actions send status here`() throws {
        let section = try LedgerSkill.section(try OutlineSkill.sharedText(), from: "\n## Pick the action\n", to: "\n## ")
        #expect(section.contains("`propositions:prop-status`"))
    }
}

/// `propositions:prop-all`: run the next steps for me (task 6.1).
struct AllSkillTests {
    @Test func `It is an orchestration skill that holds the order of the others`() throws {
        let flat = LedgerSkill.flat(try LedgerSkill.text("prop-all"))
        #expect(flat.contains("This skill is an orchestration skill."))
        #expect(flat.contains("It holds the order of the other skills and what each one needs first; they hold how each step is done."))
    }

    /// The guarantees of the retired entry point, each still stated by the skill that acts.
    @Test(arguments: [
        "It keeps no progress file.",
        "determine the state again and continue",
        "this skill never answers a confirmation on the user's behalf",
        "This skill writes nothing to the manuscript, the ledger or the sidecars.",
        "Do not retry, and do not work around the failure.",
        "An invalid ledger or sidecar is not repaired here.",
        "A request for readability alone runs nothing else above: the readability sweep of `/propositions:prop-proofread` "
            + "for a request to sweep a section or the manuscript, or `/propositions:prop-clarify` for a passage the author "
            + "points at; neither needs a ledger or creates one.",
    ])
    func `It keeps the guarantees of the entry point`(sentence: String) throws {
        #expect(LedgerSkill.flat(try LedgerSkill.text("prop-all")).contains(sentence))
    }

    /// The readability sweep is prop-proofread's; prop-clarify rewrites a passage the author
    /// points at, so its row does not answer the sweep's question.
    @Test func `The row of prop-clarify answers for a passage the author points at`() throws {
        let section = try LedgerSkill.section(try LedgerSkill.text("prop-all"), from: CheckingSkill.onRequestHeading, to: "\n## ")
        let row = try #require(SkillDivision.tableRows(section).first { $0.first == "`/propositions:prop-clarify`" })
        #expect(row[1].contains("a passage the author points at"), "\(row)")
        #expect(row[1] != "Can a reader follow the prose?", "\(row)")
    }

    @Test func `The files that differ are the files written`() throws {
        let readOut = LedgerSkill.flat(try LedgerSkill.section(try CompositionSkill.sharedText(), from: "\n## Read-out\n", to: "\n## "))
        #expect(readOut.contains("The files that differ are the files written."))
        #expect(readOut.contains("If no write was confirmed, the diff must be empty"))
    }

    @Test func `It pre-approves the invocation of skills and no write`() throws {
        let tools = try ConstructionSkill.tools("prop-all")
        #expect(tools.contains("Skill") && !tools.contains("Write") && !tools.contains("Edit"), "allowed-tools: \(tools)")
    }

    @Test func `The words of the request are in its description`() throws {
        let description = try ConstructionSkill.description("prop-all")
        #expect(description.contains("run the next step") && description.contains("go through the whole article"), "\(description)")
    }
}

/// The retired entry point is gone, and the files of this family name none of the retired skills.
struct CompositionFamilyTests {
    @Test func `The old entry point is gone`() {
        #expect(!SkillDivision.isDirectory(LedgerSkill.skills.appendingPathComponent(SkillDivision.analyze)))
    }

    static let family = CompositionSkill.skills.map { "plugins/propositions/skills/\($0)/SKILL.md" } + [
        CompositionSkill.sharedRel,
        "\(CheckingSkill.setupDirectory)/README.md",
        "tests/PropositionsKitTests/CompositionSkillsTests.swift",
    ]

    @Test(arguments: family)
    func `A file of the family holds no retired name`(rel: String) throws {
        let text = try String(contentsOf: repositoryRoot.appendingPathComponent(rel), encoding: .utf8)
        #expect(SkillDivision.retiredNames(in: rel + "\n" + text) == [], "\(rel)")
    }
}
