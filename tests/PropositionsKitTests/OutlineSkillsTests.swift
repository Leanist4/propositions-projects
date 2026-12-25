import Foundation
import Testing

/// The outline after the division (#165). The procedure of the six outline actions is one shared
/// file, `plugins/propositions/docs/skill-setup/outline-actions.md`, moved whole from the retired
/// outline skill together with its command blocks, and four skills read it: `prop-outline-draft`
/// (derive and draft), `prop-outline-revise` (revise), `prop-approve` (approve, and the check it
/// runs first) and `prop-proofread` (the premise check the author asks for). Each skill is text a
/// model follows, so these tests pin what it must say: the outline files it writes, that it writes
/// no manuscript text, the sections of the shared file it follows, and which skill does the next
/// thing.
///
/// Specs: openspec/changes/idd-165-prop-skills-by-action/specs/article-outline/spec.md
/// (requirements "Each outline action belongs to one skill" and "The outline actions write only
/// the three outline files"), skill-division/spec.md ("A skill that judges does not fix").
///
/// The command blocks are read from the shared file when the tests run, never copied here: the
/// repository's Swift rule allows them in that one file only.
///
/// The retired names are not written out here: this file is tracked, and the search for retired
/// names reads it too. `SkillDivision` builds them from their parts.
enum OutlineSkill {
    static let shared = "outline-actions.md"
    static let sharedRel = "\(CheckingSkill.setupDirectory)/\(shared)"
    /// The three skills that carry out outline actions of their own.
    static let skills = ["prop-outline-draft", "prop-outline-revise", "prop-approve"]
    /// Every skill that reads the shared file.
    static let readers = skills + ["prop-proofread"]
    static let premiseHeading = "\n## Premise check of an outline\n"
    static let rule = ".claude/rules/swift-is-the-implementation-language.md"

    static func sharedText() throws -> String { try CheckingSkill.setupText(shared) }

    /// The part of a reader's SKILL.md that holds its outline procedure: the whole skill, or, in
    /// prop-proofread, the section of the premise check.
    static func procedure(_ skill: String) throws -> String {
        let text = try LedgerSkill.text(skill)
        return skill == "prop-proofread" ? try LedgerSkill.section(text, from: premiseHeading, to: "\n## ") : text
    }

    /// The sections of the shared file every reader follows.
    static let setup = [
        "What the outline actions write", "What this skill keeps, and what it does not", "How commands are run",
        "Resolve paths", "The root is the repository of the outline directory", "The lines that begin every call",
        "The write check", "Locators: do they resolve", "References to another outline: do they resolve", "Hard rules",
    ]

    /// The sections of the shared file each reader names, as the packet of task 5.1 assigns them.
    static let followed: [String: [String]] = [
        "prop-outline-draft": setup + ["Pick the action", "derive", "draft", "The report"],
        "prop-outline-revise": setup + ["revise", "draft", "status", "The report"],
        "prop-approve": setup + ["status", "check", "approve", "The report"],
        "prop-proofread": setup + ["check"],
    ]

    /// The names of the headings of a markdown text: the words after the `#` marks, up to a
    /// " — " that begins a gloss ("derive — an outline from a finished manuscript" is "derive").
    static func headingNames(_ text: String) -> Set<String> {
        var names: Set<String> = []
        for line in text.split(separator: "\n") where line.hasPrefix("#") {
            let title = line.drop(while: { $0 == "#" }).trimmingCharacters(in: .whitespaces)
            names.insert(title.components(separatedBy: " — ").first ?? title)
        }
        return names
    }

    /// The fenced blocks of a markdown text, each as its lines between the fences with the
    /// indentation of every line removed, so that a block indented under a list item and the same
    /// block written flush are one block. A fence is three or more backticks or three or more
    /// tildes; a block ends at a line of the same character, at least as many, and nothing else,
    /// or, when no such line comes, at the end of the text.
    static func fencedBlocks(_ text: String) -> [String] {
        var blocks: [String] = []
        var current: [String]?
        var fence: (character: Character, count: Int)?
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let stripped = line.drop(while: { $0 == " " || $0 == "\t" })
            let run = stripped.prefix(while: { $0 == stripped.first })
            if let open = fence {
                if run.first == open.character, run.count >= open.count, stripped.dropFirst(run.count).allSatisfy(\.isWhitespace) {
                    blocks.append((current ?? []).joined(separator: "\n"))
                    current = nil
                    fence = nil
                } else {
                    current?.append(String(stripped))
                }
            } else if let first = run.first, first == "`" || first == "~", run.count >= 3 {
                fence = (first, run.count)
                current = []
            }
        }
        if fence != nil { blocks.append((current ?? []).joined(separator: "\n")) }
        return blocks
    }

    /// The number of fenced blocks of `text` that run `jq`.
    static func jqBlocks(_ text: String) -> Int {
        fencedBlocks(text).filter { $0.firstMatch(of: /\bjq\b/.wordBoundaryKind(.simple)) != nil }.count
    }

    /// A text with the indentation of every line removed, as `fencedBlocks` removes it.
    static func unindented(_ text: String) -> String {
        text.split(separator: "\n", omittingEmptySubsequences: false)
            .map { String($0.drop(while: { $0 == " " || $0 == "\t" })) }.joined(separator: "\n")
    }

    /// Every SKILL.md of the plugin, by the name of its directory.
    static func allSkills() throws -> [String: String] {
        var texts: [String: String] = [:]
        for name in SkillDivision.skillDirectories(LedgerSkill.skills) { texts[name] = try LedgerSkill.text(name) }
        return texts
    }
}

/// The shared file of the outline actions (task 5.1, design "綱要的本文整份搬成一份共用檔，指令只搬一次").
struct OutlineActionsFileTests {
    @Test(.enabled(if: SkillDivisionTests.trackedFiles != nil, "git cannot say which files are tracked"))
    func `The shared file exists, is tracked, and is not a skill`() throws {
        #expect(try #require(SkillDivisionTests.trackedFiles).contains(OutlineSkill.sharedRel), "\(OutlineSkill.sharedRel) is not tracked by git")
        let text = try OutlineSkill.sharedText()
        #expect(!text.hasPrefix("---"), "the shared file still has a frontmatter")
        #expect(SkillDivision.frontmatter(text).isEmpty)
    }

    @Test func `The skill-setup README lists it with the skills that read it`() throws {
        let rows = SkillDivision.tableRows(try CheckingSkill.setupText("README.md"))
        let row = try #require(rows.first { $0.first == "`\(OutlineSkill.shared)`" }, "README.md of skill-setup does not list \(OutlineSkill.shared)")
        for skill in OutlineSkill.readers {
            #expect(SkillDivision.skillNames(in: row.joined(separator: " ")).contains(skill), "the README's row does not name \(skill)")
        }
    }

    /// "this skill" is each reader, and no single reader writes all three files: the actions
    /// together write them, and each skill's own text says which it writes.
    @Test func `What the skill keeps speaks of the actions together`() throws {
        let keeps = LedgerSkill.flat(try LedgerSkill.section(try OutlineSkill.sharedText(), from: "\n## What this skill keeps, and what it does not\n", to: "\n2. "))
        #expect(!keeps.contains("1. In the repository it writes the three outline files"), "\(keeps)")
        #expect(keeps.contains("the outline actions together write the outline files (the three, and `outline-choices.jsonl`) and no other file"))
        #expect(keeps.contains("each skill's own text says which of them it writes"))
    }

    /// A step of one action that sends the reader to an action outside the reading skill's own list
    /// (step 6 of approve sends a change to revise) is carried out with the skill that owns that
    /// action; a section the list includes ("Then run status" after a revision) is followed in place.
    @Test func `A step goes to another skill only for an action outside the reader's own list`() throws {
        let opening = LedgerSkill.flat(try LedgerSkill.section(try OutlineSkill.sharedText(), from: "# Outline actions", to: "\n## "))
        #expect(!opening.contains("A step that sends the reader to an action another skill owns is carried out with that skill:"), "\(opening)")
        #expect(opening.contains("A step that sends the reader to an action whose section is not in the reading skill's own list of sections"), "\(opening)")
        #expect(opening.contains("A section that the reading skill's own list includes is followed in place, by that skill."), "\(opening)")
        // Where the step goes: the skill that owns the action, as the table of "Pick the action" names it.
        #expect(opening.contains("A step that sends the reader to an action whose section is not in the reading skill's own list of sections "
                                 + "to follow (as step 6 of \"approve\" sends it to revise) is carried out with the skill that owns that action, "
                                 + "which the table under \"Pick the action\" names."), "\(opening)")
    }

    /// Each action a step of the shared file sends a reader to resolves one way: in place when the
    /// reader's own list names its section, with the skill of "Pick the action" when it does not.
    @Test(arguments: [
        ("prop-outline-revise", ["revise", "status"], ["approve", "check"]),
        ("prop-approve", ["status", "check", "approve"], ["revise"]),
        ("prop-outline-draft", ["derive", "draft"], ["revise", "status", "check", "approve"]),
        ("prop-proofread", ["check"], ["revise", "status"]),
    ])
    func `A reader's own list decides where a step it is sent to runs`(skill: String, included: [String], excluded: [String]) throws {
        let text = try LedgerSkill.text(skill)
        let list = skill == "prop-proofread"
            ? try LedgerSkill.section(try OutlineSkill.procedure(skill), from: "Follow these sections of the shared file", to: "\n\n")
            : try LedgerSkill.section(text, from: "\n## The sections to follow\n", to: "\n## ")
        let flat = LedgerSkill.flat(list)
        for name in included { #expect(flat.contains("\"\(name)\""), "\(skill) does not list \"\(name)\"") }
        for name in excluded { #expect(!flat.contains("\"\(name)\""), "\(skill) lists \"\(name)\", which another skill owns") }
    }

    /// `propositions outline check` exists and `propositions:prop-validate` runs it, so no text
    /// says that no format check or validator of the outline files exists; the outline actions'
    /// own write check is the one they run. The specification is read in the delta while the
    /// change is open, and in `openspec/specs/` once it is archived.
    static var outlineSpecification: String {
        SkillDivision.isDirectory(repositoryRoot.appendingPathComponent(SkillDivision.openChange))
            ? "\(SkillDivision.openChange)/specs/article-outline/spec.md" : "openspec/specs/article-outline/spec.md"
    }

    @Test(arguments: [
        OutlineSkill.sharedRel, "plugins/propositions/docs/OUTLINE.md", "plugins/propositions/README.md", "CLAUDE.md",
        outlineSpecification,
    ])
    func `No text says the outline files have no format check`(rel: String) throws {
        let text = LedgerSkill.flat(try String(contentsOf: repositoryRoot.appendingPathComponent(rel), encoding: .utf8))
        for phrase in ["exists until issue 78", "No validator of the outline files exists", "no validator of the files exists",
                       "Until issue #78 no tool checks", "現在沒有驗證器"] {
            #expect(!text.contains(phrase), "\(rel) says: \(phrase)")
        }
    }

    /// "What is checked today" says what `propositions outline check` is, the format check of the
    /// outline files, and leaves what the premise check judges with its agent; it claims no more.
    @Test func `OUTLINE.md says what the format check is and no more`() throws {
        let text = try String(contentsOf: repositoryRoot.appendingPathComponent("plugins/propositions/docs/OUTLINE.md"), encoding: .utf8)
        let today = LedgerSkill.flat(try LedgerSkill.section(text, from: "\n## What is checked today\n", to: "\n## "))
        #expect(!today.contains("the author's reading stands in for the rest"), "\(today)")
        #expect(today.contains("`propositions outline check`, which `/propositions:prop-validate` runs, is the format check of the outline files; what the premise check judges stays with its agent."), "\(today)")
        // Having said that, the section describes none of the agent's judgments: a sentence of it
        // that names the premise check or an agent is one of these four, and no other.
        let allowed = ["The task message for the agent of the premise check is held to the same rule",
                       "Each time the premise check runs, and after a revision that wrote one,",
                       "When derive or draft has written locators, and each time the premise check runs,",
                       "`propositions outline check`, which `/propositions:prop-validate` runs, is the format check"]
        for sentence in today.components(separatedBy: ". ") where sentence.contains("premise check") || sentence.contains("agent") {
            #expect(allowed.contains { sentence.trimmed.hasPrefix($0) },
                    "a sentence of \"What is checked today\" speaks of the premise check or its agent: \(sentence)")
        }
    }

    @Test(arguments: OutlineSkill.readers)
    func `A reader names the shared file`(skill: String) throws {
        #expect(try OutlineSkill.procedure(skill).contains(CheckingSkill.named(OutlineSkill.shared)), "\(skill) does not name \(OutlineSkill.shared)")
    }

    /// The repository's Swift rule allows the outline's command blocks in one named file only.
    @Test func `No SKILL.md holds a command block of the shared file`() throws {
        let blocks = OutlineSkill.fencedBlocks(try OutlineSkill.sharedText()).filter { !$0.isEmpty }
        #expect(!blocks.isEmpty, "the shared file holds no command block")
        for (name, text) in try OutlineSkill.allSkills() {
            let flush = OutlineSkill.unindented(text)
            for (index, block) in blocks.enumerated() {
                #expect(!flush.contains(block), "\(name) holds block \(index + 1) of the shared file")
            }
        }
    }

    @Test func `No SKILL.md runs jq`() throws {
        for (name, text) in try OutlineSkill.allSkills() {
            #expect(OutlineSkill.jqBlocks(text) == 0, "\(name) runs jq in a command block")
        }
    }

    /// A command fence is three backticks or three tildes, indented or not: a jq program in either
    /// is seen, and one in prose is not a command block.
    @Test(arguments: [
        ("~~~bash\njq -r '.id' outline-sections.jsonl\n~~~\n", 1),
        ("  ~~~\n  jq '.' f\n  ~~~\n", 1),
        ("```bash\njq '.' f\n```\n", 1),
        ("````\n~~~\njq '.' f\n~~~\n````\n", 1),
        // A fence never closed runs to the end of the file, as markdown renders it.
        ("```bash\njq -r '.id' outline-sections.jsonl\n", 1),
        ("~~~\n  jq '.' f", 1),
        ("Run `jq` by hand.\n", 0),
    ])
    func `A jq program in a tilde or backtick fence is seen`(text: String, blocks: Int) {
        #expect(OutlineSkill.jqBlocks("# Skill\n\n" + text) == blocks, "\(text)")
    }

    /// Exception 4 of the Swift rule names the shared file, and the number of command blocks it
    /// says that file holds is the number the file holds.
    @Test func `Exception 4 of the Swift rule names the shared file and counts its blocks`() throws {
        let rule = try String(contentsOf: repositoryRoot.appendingPathComponent(OutlineSkill.rule), encoding: .utf8)
        let exception = LedgerSkill.flat(try LedgerSkill.section(rule, from: "\n4. **", to: "\n5. **"))
        #expect(exception.contains("`\(OutlineSkill.sharedRel)` 的指令區塊"), "exception 4 does not name the shared file")
        let stated = try #require(exception.firstMatch(of: /現有的 (\d+) 段指令/), "exception 4 does not say how many blocks the file holds")
        #expect(Int(stated.1) == OutlineSkill.fencedBlocks(try OutlineSkill.sharedText()).count)
    }

    // spec-example: article-outline / the six actions
    /// The table of "Pick the action" names the skill of each action.
    @Test func `The table of the actions names the skill of each`() throws {
        let section = try LedgerSkill.section(try OutlineSkill.sharedText(), from: "\n## Pick the action\n", to: "\n## ")
        let rows = SkillDivision.tableRows(section)
        let expected = [("derive", "prop-outline-draft"), ("draft", "prop-outline-draft"), ("revise", "prop-outline-revise"),
                        ("check", "prop-proofread"), ("approve", "prop-approve"), ("status", "prop-status")]
        for (action, skill) in expected {
            let row = try #require(rows.first { $0.count > 2 && $0[1].hasPrefix(action) }, "no row for \(action)")
            #expect(row[2].contains("`propositions:\(skill)`"), "the row of \(action) does not name \(skill): \(row)")
        }
        let check = try #require(rows.first { $0.count > 2 && $0[1] == "check" })
        #expect(check[2].contains("`propositions:prop-approve`"), "the row of check does not name the approval that runs it")
    }

    @Test func `The checker is dispatched from the proofreading and the approving skills`() throws {
        let text = try String(contentsOf: repositoryRoot.appendingPathComponent("plugins/propositions/agents/outline-checker.md"), encoding: .utf8)
        let description = SkillDivision.frontmatter(text)["description"] ?? ""
        #expect(description.contains("Dispatch only from"))
        #expect(description.contains("propositions:prop-proofread") && description.contains("propositions:prop-approve"), "\(description)")
    }

    @Test func `The old outline skill is gone`() {
        #expect(!SkillDivision.isDirectory(LedgerSkill.skills.appendingPathComponent(SkillDivision.outline)))
    }

    static let family = OutlineSkill.readers.map { "plugins/propositions/skills/\($0)/SKILL.md" } + [
        OutlineSkill.sharedRel,
        "\(CheckingSkill.setupDirectory)/README.md",
        "plugins/propositions/agents/outline-checker.md",
        "plugins/propositions/docs/OUTLINE.md",
        "tests/PropositionsKitTests/OutlineSkillsTests.swift",
    ]

    @Test(arguments: family)
    func `A file of the outline family holds no retired name`(rel: String) throws {
        let text = try String(contentsOf: repositoryRoot.appendingPathComponent(rel), encoding: .utf8)
        #expect(SkillDivision.retiredNames(in: rel + "\n" + text) == [], "\(rel)")
    }
}

/// `propositions:prop-outline-draft`, `propositions:prop-outline-revise` and
/// `propositions:prop-approve` (task 5.1, requirement "Each outline action belongs to one skill").
struct OutlineSkillTests {
    @Test(arguments: OutlineSkill.skills)
    func `A skill declares its name`(skill: String) throws {
        #expect(SkillDivision.frontmatter(try LedgerSkill.text(skill))["name"] == skill)
    }

    @Test(arguments: OutlineSkill.skills)
    func `A skill reads the shared file first and stops when it cannot`(skill: String) throws {
        let text = try LedgerSkill.text(skill)
        let named = try #require(text.range(of: CheckingSkill.named(OutlineSkill.shared)), "\(skill) does not name the shared file")
        let firstSection = try #require(text.range(of: "\n## "))
        #expect(named.lowerBound < firstSection.lowerBound, "\(skill) names the shared file after its first section")
        #expect(LedgerSkill.flat(text).contains(CheckingSkill.stop))
    }

    @Test(arguments: OutlineSkill.readers)
    func `A reader names the sections it follows, each a heading of the shared file`(skill: String) throws {
        let headings = OutlineSkill.headingNames(try OutlineSkill.sharedText())
        let text = LedgerSkill.flat(try OutlineSkill.procedure(skill))
        for name in try #require(OutlineSkill.followed[skill]) {
            #expect(text.contains("\"\(name)\""), "\(skill) does not name the section \"\(name)\"")
            #expect(headings.contains(name), "the shared file has no heading \"\(name)\"")
        }
    }

    /// Requirement "The outline actions write only the three outline files": each skill says
    /// which of them it writes, and that it writes no manuscript text.
    static let writes = [
        "prop-outline-draft": "this skill writes only the section file and the paragraph file of the outline",
        "prop-outline-revise": "this skill changes only the section file and the paragraph file of the outline, and only as the author instructs",
        "prop-approve": "this skill writes one thing: it appends one approval record to the approvals file",
    ]

    @Test(arguments: OutlineSkill.skills)
    func `A skill declares the outline files it writes and that it writes no manuscript text`(skill: String) throws {
        let section = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text(skill), from: "\n## What this skill writes\n", to: "\n## "))
        #expect(section.contains(try #require(Self.writes[skill])), "\(skill): \(section)")
        #expect(section.contains("It writes no manuscript text."))
        #expect(section.contains("not the manuscript, not the ledger, not the structure sidecars, not the verification records"))
    }

    @Test func `The draft skill writes after the author agrees and never overwrites an outline`() throws {
        let section = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-outline-draft"), from: "\n## What this skill writes\n", to: "\n## "))
        #expect(section.contains("only after the author agrees"))
        #expect(section.contains("It never overwrites an outline that exists"))
        #expect(section.contains("the request is a revision") && section.contains("`propositions:prop-outline-revise`"))
    }

    /// "revise" ends with "Then run status", and status begins with the write check on both files.
    @Test func `The revise skill runs status as a whole`() throws {
        let sections = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-outline-revise"), from: "\n## The sections to follow\n", to: "\n## "))
        #expect(!sections.contains("the commands of \"status\""), "\(sections)")
        #expect(sections.contains("\"status\" as a whole"))
    }

    @Test func `The revise skill keeps ids stable and leaves the approvals file alone`() throws {
        let section = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-outline-revise"), from: "\n## What this skill writes\n", to: "\n## "))
        #expect(section.contains("A record and a point keep their `id` when their content changes and when they move"))
        #expect(section.contains("It does not change or remove a line of the approvals file"))
    }

    /// The three sentences of task 5.1 that have to be in the approving skill itself.
    @Test func `Only the author approves, only the checker judges the kinds that are not counted, and the approvals file is only appended to`() throws {
        let flat = LedgerSkill.flat(try LedgerSkill.text("prop-approve"))
        for sentence in [
            "An approval is recorded only from words the author typed in the message being answered.",
            "It is not an answer to AskUserQuestion",
            "It is not an earlier message",
            "and it is not this skill's inference",
            "The seven kinds of finding that are not counted are judged only by the agent `propositions:outline-checker`, never by this skill itself or by another agent.",
            "When that agent cannot be started, stop and say so.",
            "The approvals file is only ever appended to: this skill does not edit or remove a line of it.",
        ] {
            #expect(flat.contains(sentence), "prop-approve does not say: \(sentence)")
        }
    }

    /// Scenario "Approval runs the check itself".
    @Test func `The approving skill runs the check itself and sends changes to revise`() throws {
        let flat = LedgerSkill.flat(try LedgerSkill.text("prop-approve"))
        #expect(flat.contains("this skill runs the premise check on the copies that are shown"))
        #expect(flat.contains("without the author asking for it"))
        #expect(flat.contains("that is a revision, made with `propositions:prop-outline-revise`, not here"))
    }

    /// The tools each skill pre-approves are the ones it uses: only approval starts the checker,
    /// revise edits and does not write whole files, and approval writes only stage files.
    @Test func `Each skill pre-approves the tools it uses`() throws {
        let draft = try ConstructionSkill.tools("prop-outline-draft")
        #expect(!draft.contains("Agent") && draft.contains("Write"), "prop-outline-draft: \(draft)")
        let revise = try ConstructionSkill.tools("prop-outline-revise")
        // Write is for the file of changes in the stage directory (issue 281).
        #expect(!revise.contains("Agent") && revise.contains("Write") && revise.contains("Edit"), "prop-outline-revise: \(revise)")
        let approve = try ConstructionSkill.tools("prop-approve")
        #expect(approve.contains("Agent") && approve.contains("Write") && !approve.contains("Edit"), "prop-approve: \(approve)")
    }

    @Test(arguments: OutlineSkill.skills)
    func `A skill sends writing from the outline to the writing skills`(skill: String) throws {
        let flat = LedgerSkill.flat(try LedgerSkill.text(skill))
        #expect(flat.contains("`propositions:prop-write`") && flat.contains("`propositions:prop-reorganize`"))
    }

    static let actionWords = ["prop-outline-draft": ["derive", "draft"], "prop-outline-revise": ["revise"], "prop-approve": ["approve"]]

    @Test(arguments: OutlineSkill.skills)
    func `A description carries its action words and no retired name`(skill: String) throws {
        let description = try ConstructionSkill.description(skill)
        #expect(SkillDivision.retiredNames(in: description) == [])
        for word in try #require(Self.actionWords[skill]) {
            let pattern = try Regex("\\b\(word)\\b").wordBoundaryKind(.simple).ignoresCase()
            #expect(description.firstMatch(of: pattern) != nil, "the description of \(skill) lacks '\(word)'")
        }
    }

    /// The phrases of the retired skill's description that ask for an outline action other than
    /// status (status goes to prop-status, task 6.1). Each is in exactly one description.
    static let phrases = ["先排綱要", "段落綱要", "每段一句話", "把這篇反推出綱要", "這篇要重排", "先定綱要再寫", "綱要通過",
                          "outline this paper", "derive an outline from the manuscript", "approve the outline"]

    @Test(arguments: phrases)
    func `A phrase of the old description reaches exactly one outline skill`(phrase: String) throws {
        let holders = try OutlineSkill.readers.filter { try ConstructionSkill.description($0).contains(phrase) }
        #expect(holders.count == 1, "'\(phrase)' is in the descriptions of \(holders)")
    }

    // spec-example: skill-division / which description names which skill
    @Test(arguments: [
        ("prop-annotate", "outlining the paper or reordering its sections and paragraphs", "/propositions:prop-outline-draft"),
        ("prop-next", "planning the sections and paragraphs of the paper", "/propositions:prop-outline-draft"),
        ("prop-status", "outlining the paper or reordering it", "/propositions:prop-outline-draft"),
        ("prop-all", "outlining the paper or reordering it", "/propositions:prop-outline-draft"),
        ("prop-reorganize", "reordering a paper that has no approved outline yet", "/propositions:prop-outline-draft"),
        ("prop-outline-draft", "putting the lines of its ledger in reading order", "/propositions:prop-annotate"),
        ("prop-outline-revise", "putting the lines of the ledger in reading order", "/propositions:prop-annotate"),
    ])
    func `Reordering the paper is told apart from reordering its ledger`(skill: String, request: String, named: String) throws {
        let shown = LedgerSkill.flat(try ConstructionSkill.description(skill)).prefix(1536)
        #expect(shown.contains("\(request) (\(named))"), "\(skill): \(shown.suffix(200))")
    }
}

/// The premise check in `propositions:prop-proofread` (task 5.1, requirement "A skill that judges
/// does not fix").
struct ProofreadPremiseCheckTests {
    @Test func `The premise check reads the shared file first and stops without it`() throws {
        let section = try OutlineSkill.procedure("prop-proofread")
        let named = try #require(section.range(of: CheckingSkill.named(OutlineSkill.shared)))
        let follows = try #require(section.range(of: "Follow these sections of the shared file"))
        #expect(named.lowerBound < follows.lowerBound)
        #expect(LedgerSkill.flat(section).contains(CheckingSkill.stop))
    }

    /// Step 4 of "approve" holds the rule for showing what a finding takes from a record or from
    /// the agent, and says it holds also when check is run on its own: the standalone check names it.
    @Test func `The standalone check follows the rule for showing record and agent text`() throws {
        let flat = LedgerSkill.flat(try OutlineSkill.procedure("prop-proofread"))
        #expect(flat.contains("the rule in step 4 of \"approve\""), "the premise check does not name the rule of step 4 of approve")
        let approve = LedgerSkill.flat(try LedgerSkill.section(try OutlineSkill.sharedText(), from: "\n## approve", to: "\n5. "))
        #expect(approve.contains("also when check is run on its own"))
    }

    @Test func `It needs the outline files and not a ledger`() throws {
        #expect(LedgerSkill.flat(try OutlineSkill.procedure("prop-proofread")).contains("the premise check needs the outline's section file and paragraph file, in a git repository, and not a ledger"))
    }

    @Test func `The kinds that are not counted are judged by the checker alone, and nothing is changed`() throws {
        let flat = LedgerSkill.flat(try OutlineSkill.procedure("prop-proofread"))
        #expect(flat.contains("The other seven are judged by the agent `propositions:outline-checker` alone, never by this skill itself or by another agent."))
        #expect(flat.contains("When that agent cannot be started, stop and say so."))
        #expect(flat.contains("the outline is not changed because of a finding"))
        #expect(flat.contains("`propositions:prop-outline-revise`"))
    }

    @Test func `No procedure of the skill changes the outline files`() throws {
        #expect(LedgerSkill.flat(try LedgerSkill.text("prop-proofread"))
            .contains("None of the five procedures changes the manuscript, the ledger, the structure sidecars or the outline files, nor `FLOW.md`, `SOURCES.md`, `REMOVED.md`, `DECISIONS.md` or `APPROVALS.md` of a flow."))
    }

    @Test func `It pre-approves the agent and names the request in its description`() throws {
        #expect(try ConstructionSkill.tools("prop-proofread").contains("Agent"))
        let description = try ConstructionSkill.description("prop-proofread")
        #expect(description.contains("premise check") && description.contains("check this outline"), "\(description)")
    }
}
