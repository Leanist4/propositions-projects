import Foundation
import Testing

/// The skills of the ledger family after the division (#165): onboarding, validation, bringing a
/// ledger up to a revised manuscript, and extraction. Each is text a model follows, so these
/// tests pin what it must say: its name, its guarantees, and which skill does the next thing.
///
/// Specs: openspec/changes/idd-165-prop-skills-by-action/specs/manuscript-onboarding/spec.md,
/// skill-division/spec.md, citation-order/spec.md, proposition-extraction/spec.md.
enum LedgerSkill {
    static let skills = repositoryRoot.appendingPathComponent("plugins/propositions/skills")

    static func text(_ name: String) throws -> String {
        try String(contentsOf: skills.appendingPathComponent(name).appendingPathComponent("SKILL.md"), encoding: .utf8)
    }

    /// The text from the first `start` to the first `end` after it (to the end when `end` is nil).
    static func section(_ text: String, from start: String, to end: String? = nil) throws -> String {
        let begin = try #require(text.range(of: start), "the text has no \(start)")
        let rest = text[begin.lowerBound...]
        guard let end else { return String(rest) }
        let stop = try #require(rest.range(of: end, range: rest.index(after: rest.startIndex)..<rest.endIndex),
                                "the text has no \(end) after \(start)")
        return String(rest[..<stop.lowerBound])
    }

    /// The text with every run of white space as one space, so that rewrapping a line breaks no test.
    static func flat(_ text: String) -> String {
        text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }
}

/// `propositions:prop-onboard`: start using propositions on a manuscript (task 2.1).
struct OnboardSkillTests {
    @Test func `The onboarding skill declares its name`() throws {
        #expect(SkillDivision.frontmatter(try LedgerSkill.text("prop-onboard"))["name"] == "prop-onboard")
    }

    /// Requirement "Scaffold writes are dry-run gated": every file is listed, and nothing is
    /// written before the user confirms.
    @Test func `Nothing is written before the confirmation`() throws {
        let text = try LedgerSkill.text("prop-onboard")
        let listing = LedgerSkill.flat(try LedgerSkill.section(text, from: "**Dry-run listing.**", to: "**Scaffold on confirm.**"))
        for file in ["`README.md`", "`SCHEMA.md`", "`EXTRACTION-PROMPT.md`", "`_meta.json`", "`main.jsonl`", "`_smoke_tests/README.md`"] {
            #expect(listing.contains(file), "the dry-run listing does not show \(file)")
        }
        #expect(listing.contains("AskUserQuestion"))
        #expect(listing.contains("On abort, write nothing."))
        #expect(LedgerSkill.flat(text).contains("never write into a user's repo unconfirmed"))
        let scaffold = LedgerSkill.flat(try LedgerSkill.section(text, from: "**Scaffold on confirm.**", to: "**Hand off.**"))
        #expect(scaffold.contains("empty `main.jsonl`"))
    }

    /// Requirement "Onboarding hands off to extraction and validation".
    @Test func `It names extraction as the next step and does not extract`() throws {
        let handOff = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-onboard"), from: "**Hand off.**"))
        #expect(handOff.contains("propositions:prop-extract"))
        #expect(handOff.contains("ledger validator gate"))
        #expect(handOff.contains("`--jsonl` and `--tex`"))
        #expect(handOff.contains("never extracts"))
    }

    /// Scenario "scaffold on a bare manuscript repo": the skill applies when no ledger exists at the
    /// chosen placement layer, the layer its refusal to overwrite checks, and not only when the
    /// repository holds no ledger anywhere.
    @Test func `It applies when the chosen placement layer holds no ledger`() throws {
        let opening = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-onboard"), from: "\n# Onboard", to: "**Flow"))
        #expect(opening.contains("at the placement layer chosen in step 2"))
        #expect(!opening.contains("anywhere"))
    }

    // spec-example: manuscript-onboarding / the proposed directory
    @Test func `The outline and the ledger are proposed the same directory`() throws {
        let placement = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-onboard"), from: "**Pick the ledger placement layer.**", to: "**Pick the ledger profile.**"))
        let actions = LedgerSkill.flat(try String(contentsOf: repositoryRoot.appendingPathComponent("plugins/propositions/docs/skill-setup/outline-actions.md"), encoding: .utf8))
        // The rule is written twice, so the two texts have to hold the same words.
        let rule = "`propositions/` beside the main file, or, when the main file is in a directory that holds one version of the manuscript and is replaced by the next (`05xx-2026`, `v2`), beside the outermost such directory below the root of the outermost repository; a version directory that is a submodule counts. A date in the name of the paper's own directory (`20260502_A`) makes it no version directory. For `manuscript/<paper>/05xx-2026/main_new.tex` that is `manuscript/<paper>/propositions/`. When the ledger or the outline of another manuscript is there already, say so and do not propose it"
        let own = "One that names a file of this paper in another version directory, or a file that is not there any more, may be this manuscript's own: ask before calling it another's."
        for (name, text) in [("prop-onboard", placement), ("outline-actions.md", actions)] {
            #expect(text.contains(rule), "\(name) does not hold the rule of the place")
            #expect(text.contains(own), "\(name) does not say when a ledger may be this manuscript's own")
        }
        #expect(actions.contains("When no ledger names `MAIN` and the request names no directory, offer also the directory that `/propositions:prop-onboard` proposes"))
        let format = LedgerSkill.flat(try String(contentsOf: repositoryRoot.appendingPathComponent("plugins/propositions/docs/OUTLINE.md"), encoding: .utf8))
        #expect(format.contains("the directory that `/propositions:prop-onboard` proposes for the ledger"))
        #expect(!format.contains("where a ledger is put by convention"))
    }

    // spectra-scenario: manuscript-onboarding / an outline is found elsewhere
    @Test func `It offers the directory of an outline that exists and moves no file`() throws {
        let placement = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-onboard"), from: "**Pick the ledger placement layer.**", to: "**Pick the ledger profile.**"))
        for phrase in ["Before proposing, look for the files of an outline (`outline-sections.jsonl`, `outline-paragraphs.jsonl`) in the repository of the main file and, when that is a submodule, in the outermost repository.",
                       "When a record names a file of this manuscript, name that directory to the user and offer it as the placement",
                       "An outline drafted from a topic names no file: name its directory too, and ask whether it is the outline of this manuscript.",
                       "this skill does not move them"] {
            #expect(placement.contains(phrase), "\(phrase)")
        }
    }

    // spectra-scenario: manuscript-onboarding / a file of the listing is there already
    // spectra-scenario: manuscript-onboarding / an old copy of the schema is there already
    @Test func `It keeps a file that is there already and says so in the listing`() throws {
        let text = try LedgerSkill.text("prop-onboard")
        let refuse = LedgerSkill.flat(try LedgerSkill.section(text, from: "**Refuse to overwrite.**", to: "**Dry-run listing.**"))
        #expect(refuse.contains("A `README.md` that is there already is kept: the scaffold does not write it."))
        #expect(refuse.contains("A `SCHEMA.md` or `EXTRACTION-PROMPT.md` that is there and differs from the copy to be made is replaced"))
        #expect(refuse.contains("when git does not hold the old file as it is, abort"))
        let listing = LedgerSkill.flat(try LedgerSkill.section(text, from: "**Dry-run listing.**", to: "**Scaffold on confirm.**"))
        #expect(listing.contains("Mark each one that is there already as kept or replaced."))
    }

    /// Scenario "refuse to overwrite an existing ledger": the skills to use instead are named.
    @Test func `It refuses to overwrite a ledger and names the skills for one`() throws {
        let refuse = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-onboard"), from: "**Refuse to overwrite.**",
                                                              to: "**Dry-run listing.**"))
        for skill in ["propositions:prop-validate", "propositions:prop-sync", "propositions:prop-extract"] {
            #expect(refuse.contains(skill), "the refusal does not name \(skill)")
        }
    }

    /// Requirement "Onboarding scaffolds a ledger for a manuscript without one": the profile is
    /// asked for, with exactly the two choices.
    @Test func `It asks which profile the manuscript uses`() throws {
        let step = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-onboard"), from: "**Pick the ledger profile.**",
                                                            to: "**Refuse to overwrite.**"))
        #expect(step.contains("AskUserQuestion") && step.contains("`default`") && step.contains("`empirical`"))
    }

    /// Requirement "Onboarding surfaces the lifecycle playbook".
    @Test func `It points to the lifecycle playbook`() throws {
        #expect(try LedgerSkill.text("prop-onboard").contains("(../../docs/PLAYBOOK.md)"))
    }

    @Test func `It holds no retired name or operation label`() throws {
        #expect(SkillDivision.retiredNames(in: try LedgerSkill.text("prop-onboard")) == [])
    }
}

/// `propositions:prop-validate`: check that the files are well formed (task 2.2, requirement
/// "One skill runs every validator").
struct ValidateSkillTests {
    @Test func `The validation skill declares its name`() throws {
        #expect(SkillDivision.frontmatter(try LedgerSkill.text("prop-validate"))["name"] == "prop-validate")
    }

    /// The five validators, each by the command line that runs it, in the order of the requirement.
    static let validators = [
        #"python3 "$VALIDATOR" --jsonl "$JSONL""#,
        #"bash "$PLUGIN_ROOT/hooks/run-cli.sh" "${CLAUDE_PLUGIN_DATA}" cite-order --jsonl="$JSONL" --tex="$TEX""#,
        #"python3 "$VSTRUCT" --jsonl "$LEDGER/main.jsonl""#,
        #"bash "$PLUGIN_ROOT/hooks/run-cli.sh" "${CLAUDE_PLUGIN_DATA}" outline check -- "$LEDGER""#,
        #"python3 "$VERIFY" --records "$LEDGER/verification.jsonl" --ledger "$JSONL""#,
    ]

    @Test func `It runs the five validators in order`() throws {
        let text = try LedgerSkill.text("prop-validate")
        var previous = text.startIndex
        for command in Self.validators {
            let found = try #require(text.range(of: command), "the skill does not run \(command)")
            #expect(found.lowerBound > previous, "\(command) does not come after the validator before it")
            previous = found.lowerBound
        }
    }

    @Test func `It changes no file`() throws {
        let text = LedgerSkill.flat(try LedgerSkill.text("prop-validate"))
        #expect(text.contains("This skill changes no file"))
        let tools = SkillDivision.frontmatter(try LedgerSkill.text("prop-validate"))["allowed-tools"] ?? ""
        #expect(!tools.contains("Write") && !tools.contains("Edit"), "allowed-tools: \(tools)")
    }

    /// The validators of the table of input files, by the short name the Example uses, with the
    /// words that name each in its row.
    static let validatorRows = [("ledger validator", "the ledger validator"), ("cite-order", "propositions cite-order"),
                                ("structure validator", "the structure validator"),
                                ("outline check", "the format check of the outline"),
                                ("verification validator", "the verification validator")]

    // spec-example: skill-division / what runs for which files
    /// The Example's rows: the files in the ledger directory, and the validators that run. A
    /// validator runs when every input file its row of the table names is there; the manuscript
    /// `MAIN` is there in every row.
    @Test(arguments: [
        (["main.jsonl", "_meta.json"], ["ledger validator", "cite-order"]),
        (["main.jsonl", "_meta.json", "structure.json", "discourse.jsonl"],
         ["ledger validator", "cite-order", "structure validator"]),
        (["main.jsonl", "_meta.json", "structure.json", "discourse.jsonl", "verification.jsonl"],
         ["ledger validator", "cite-order", "structure validator", "verification validator"]),
    ])
    func `The validators that run for the files of a row of the Example`(files: [String], expected: [String]) throws {
        let table = try LedgerSkill.section(try LedgerSkill.text("prop-validate"), from: "| Validator | Its input files |", to: "\n\n")
        var inputs: [String: Set<String>] = [:]
        for row in SkillDivision.tableRows(table).dropFirst() where row.count == 2 {
            guard let name = Self.validatorRows.first(where: { row[0].contains($0.1) })?.0 else { continue }
            inputs[name] = Set(row[1].matches(of: /`([^`]+)`/).map { String($0.1) })
        }
        #expect(Set(inputs.keys) == Set(Self.validatorRows.map(\.0)), "the table of input files: \(inputs)")
        let present = Set(files + ["MAIN"])
        let run = Self.validatorRows.map(\.0).filter { inputs[$0].map { !$0.isEmpty && $0.isSubset(of: present) } ?? false }
        #expect(run == expected, "with \(files) the table runs \(run)")
    }

    /// Scenario "A missing file is reported as not present": each validator is run only on the
    /// files that exist, and one whose input is not there is reported as not run.
    @Test func `A validator whose input is absent is reported as not run`() throws {
        let text = LedgerSkill.flat(try LedgerSkill.text("prop-validate"))
        #expect(text.contains("`not run: <file> absent`"))
        #expect(text.contains("never reported as passed"))
        let table = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-validate"), from: "| Validator | Its input files |",
                                                             to: "\n\n"))
        for file in ["`main.jsonl`", "`structure.json`", "`discourse.jsonl`", "`outline-sections.jsonl`",
                     "`outline-paragraphs.jsonl`", "`verification.jsonl`"] {
            #expect(table.contains(file), "the table of input files does not name \(file)")
        }
    }

    /// Scenario "The verification records are validated".
    @Test func `It validates the verification records and reports V1 to V6`() throws {
        let section = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-validate"), from: "## The verification records",
                                                               to: "\n## "))
        #expect(section.contains("validate-verification.py"))
        for rule in ["V1", "V5", "V6"] { #expect(section.contains(rule), "the section does not name \(rule)") }
    }

    /// The other validators still run after the ledger validator passes, so its exit-0 row ends
    /// only that validator.
    @Test func `A passing ledger validator ends only that validator`() throws {
        let row = try LedgerSkill.section(try LedgerSkill.text("prop-validate"), from: "| `✓ ALL VALIDATION CHECKS PASSED` (exit 0) |", to: "\n")
        #expect(row.contains("this validator is done"), "\(row)")
    }

    @Test func `It keeps the R1 to R13 table`() throws {
        let text = try LedgerSkill.text("prop-validate")
        for rule in ["| R1 |", "| R1.5 |", "| R2 |", "| R3 |", "| R4 |", "| R7 |", "| R8 |", "| R9 |", "| R10 |", "| R11 |", "| R12 |", "| R13 |"] {
            #expect(text.contains(rule), "the coverage table lacks \(rule)")
        }
    }

    @Test func `It holds no retired name or operation label`() throws {
        #expect(SkillDivision.retiredNames(in: try LedgerSkill.text("prop-validate")) == [])
    }
}

/// `propositions:prop-sync`: the manuscript changed; bring the ledger up to it (task 2.3,
/// requirement "A revised manuscript is brought up through the revise commands").
struct SyncSkillTests {
    @Test func `The sync skill declares its name and carries the word revision`() throws {
        let keys = SkillDivision.frontmatter(try LedgerSkill.text("prop-sync"))
        #expect(keys["name"] == "prop-sync")
        #expect(keys["description"]?.range(of: "revision", options: .caseInsensitive) != nil)
    }

    /// The refresh of drifted locations: a dry run, then a write only on confirmation.
    @Test func `A location refresh is written only after confirmation`() throws {
        let section = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-sync"), from: "## Refresh location drift",
                                                               to: "\n## "))
        let dryRun = try #require(section.range(of: #"python3 "$REFRESH" --jsonl "$JSONL" --tex "$TEX" --dry-run"#))
        let ask = try #require(section.range(of: "AskUserQuestion"))
        let write = try #require(section.range(of: #"python3 "$REFRESH" --jsonl "$JSONL" --tex "$TEX" # idempotent"#))
        #expect(dryRun.lowerBound < ask.lowerBound && ask.lowerBound < write.lowerBound)
        #expect(section.contains("Only on explicit confirm"))
    }

    /// The eight steps keep their labels: other skills cite them by label.
    static let revisionSteps = [
        "| R1. Find every text again |", "| R2. Look at what is missing |", "| R3. Extract the new text |",
        "| R4. Retire what is gone |", "| R5. Follow the citations |", "| R6. Put the ledger in reading order |",
        "| R7. Gates |", "| R8. A second reading of the claim types |",
    ]

    @Test func `A revision runs the eight steps in order`() throws {
        let text = try LedgerSkill.text("prop-sync")
        var previous = text.startIndex
        for step in Self.revisionSteps {
            let found = try #require(text.range(of: step), "the skill lacks the step \(step)")
            #expect(found.lowerBound > previous, "\(step) is out of order")
            previous = found.lowerBound
        }
        let commands = [#"revise relocate --jsonl="$LEDGER/main.jsonl""#, #"revise retire --jsonl="$LEDGER/main.jsonl""#,
                        #"revise redirect --jsonl="$LEDGER/main.jsonl""#, #"ledger-order --jsonl="$LEDGER/main.jsonl""#,
                        #"revise check --jsonl="$LEDGER/main.jsonl""#]
        previous = text.startIndex
        for command in commands {
            let found = try #require(text.range(of: command), "the skill does not run \(command)")
            #expect(found.lowerBound > previous, "\(command) is out of order")
            previous = found.lowerBound
        }
    }

    @Test func `Every write of a revision waits for confirmation, and a revision stops without the tool`() throws {
        let section = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-sync"), from: "## Revision"))
        #expect(section.contains("shown as a dry run first, and written only after the user confirms it"))
        #expect(section.contains("`propositions: NOT RUN` (exit 3), stop"))
        #expect(section.contains("ask the user which place it is"))
    }

    /// The new text of a revision is extracted by the extraction skill, whose steps are not restated.
    @Test func `New text is extracted by the extraction skill`() throws {
        let row = try LedgerSkill.section(try LedgerSkill.text("prop-sync"), from: "| R3. Extract the new text |", to: "\n")
        #expect(row.contains("propositions:prop-extract"))
    }

    /// Steps 3–9 of the extraction skill draw their vocabulary from the reference its Step 1
    /// loads; the revision mode had it because it was in the same skill, and R3 now says so.
    @Test func `The reference of the profile is loaded before the new text is extracted`() throws {
        let row = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-sync"), from: "| R3. Extract the new text |", to: "\n"))
        let reference = try #require(row.range(of: "Step 1"), "R3 does not say that Step 1 loads the reference first")
        let steps = try #require(row.range(of: "Steps 3–9"))
        #expect(reference.lowerBound < steps.lowerBound)
        #expect(row.contains("reference"))
    }

    /// The old refresh re-ran the whole validation, the citation direction with it; the gate
    /// after a refresh is the validation of `propositions:prop-validate`, whose commands stay there.
    @Test func `A location refresh is gated by the validation of prop-validate`() throws {
        let refresh = try LedgerSkill.section(try LedgerSkill.text("prop-sync"), from: "## Refresh location drift", to: "\n## ")
        let afterWrite = LedgerSkill.flat(try LedgerSkill.section(refresh, from: "Only on explicit confirm"))
        #expect(afterWrite.contains("`/propositions:prop-validate`"))
        #expect(!refresh.contains(#"python3 "$VALIDATOR""#), "the refresh runs the ledger validator alone as its gate")
    }

    @Test func `A revision is done on four conditions`() throws {
        let text = LedgerSkill.flat(try LedgerSkill.text("prop-sync"))
        let done = try #require(text.range(of: "Done means:"))
        let rest = String(text[done.lowerBound...])
        for condition in ["the validator passes", "no uncovered text in the revised ranges", "`revise check` reports no problem",
                          "has a `replaced_by`"] {
            #expect(rest.contains(condition), "the conditions of done lack \(condition)")
        }
    }

    @Test func `It holds no retired name or operation label`() throws {
        #expect(SkillDivision.retiredNames(in: try LedgerSkill.text("prop-sync")) == [])
    }

    /// The playbook's procedure for a major revision sends rewritten sections to the revision of
    /// this skill, not to retiring by hand and extracting again; its worked example stays as history.
    @Test func `The playbook sends a major revision to the revision of this skill`() throws {
        let playbook = try String(contentsOf: repositoryRoot.appendingPathComponent("plugins/propositions/docs/PLAYBOOK.md"), encoding: .utf8)
        let stage4 = LedgerSkill.flat(try LedgerSkill.section(playbook, from: "## 階段 4", to: "**Worked example"))
        #expect(!stage4.contains("先把該節的舊 prop 標 `retired`，再**用 `/propositions:prop-extract` 重抽**"), "\(stage4)")
        #expect(stage4.contains("`/propositions:prop-sync` 的改版程序"), "\(stage4)")
        // Which old propositions stand and which are retired is that procedure's (its R2 keeps one
        // that still matches): the playbook points to it and states no rule of its own.
        #expect(!stage4.contains("一律標 `retired`") && !stage4.contains("把找不到的舊 prop 標"), "\(stage4)")
        #expect(stage4.contains("照它的 R1 到 R4 判斷"), "\(stage4)")
        // The whole decision goes to the procedure (which old propositions stand, which are retired
        // and what replaces them), and no other sentence of stage 4 says when one is retired: a
        // sentence that names `retired` is that one or the one about the fields of a retirement.
        #expect(stage4.contains("哪些舊 prop 仍在稿件裡、 留著不退役，哪些標 `retired`、由哪些新 prop 取代，照它的 R1 到 R4 判斷"), "\(stage4)")
        for sentence in stage4.split(separator: "。").map(String.init) where sentence.contains("`retired`") {
            #expect(sentence.contains("照它的 R1 到 R4 判斷") || sentence.trimmed.hasPrefix("退役的 prop 標 `retired`（v1.4+ 欄位"),
                    "a sentence of stage 4 says when a proposition is retired: \(sentence)")
        }
    }
}

/// `propositions:prop-extract` keeps extraction only (task 2.3, requirement "Extraction ships as
/// its own skill").
struct ExtractSkillTests {
    /// Scenario "Skill is present in the published payload".
    @Test func `Only the extraction skill declares its name`() throws {
        let declaring = try FileManager.default.contentsOfDirectory(atPath: LedgerSkill.skills.path).filter { name in
            let url = LedgerSkill.skills.appendingPathComponent(name).appendingPathComponent("SKILL.md")
            guard let text = try? String(contentsOf: url, encoding: .utf8) else { return false }
            return SkillDivision.frontmatter(text)["name"] == "prop-extract"
        }
        #expect(declaring == ["prop-extract"])
    }

    @Test func `It describes extraction and not a revision`() throws {
        let text = try LedgerSkill.text("prop-extract")
        let description = try #require(SkillDivision.frontmatter(text)["description"])
        #expect(description.range(of: "extract", options: .caseInsensitive) != nil)
        #expect(description.range(of: "revis", options: .caseInsensitive) == nil, "\(description)")
        #expect(!text.contains("Revision mode"))
        #expect(text.contains("propositions:prop-sync"))
    }

    /// Text with no ledger entries yet is extracted; text whose entries exist and must follow a
    /// change is the sync skill's. The two descriptions claim disjoint requests.
    @Test func `Its description and the sync skill's claim disjoint text`() throws {
        let extract = LedgerSkill.flat(try #require(SkillDivision.frontmatter(try LedgerSkill.text("prop-extract"))["description"]))
        let sync = LedgerSkill.flat(try #require(SkillDivision.frontmatter(try LedgerSkill.text("prop-sync"))["description"]))
        #expect(!extract.contains("a rewritten passage that needs re-extraction"), "\(extract)")
        #expect(extract.contains("text that has no ledger entries yet"), "\(extract)")
        #expect(extract.contains("ledger entries that exist") && extract.contains("/propositions:prop-sync"), "\(extract)")
        #expect(sync.contains("its ledger entries exist and must follow the change"), "\(sync)")
        #expect(sync.contains("text that has no ledger entries yet") && sync.contains("/propositions:prop-extract"), "\(sync)")
    }

    @Test func `A manuscript without a ledger is sent to onboarding`() throws {
        #expect(try LedgerSkill.text("prop-extract").contains("propositions:prop-onboard"))
    }

    @Test func `It holds no retired name or operation label`() throws {
        #expect(SkillDivision.retiredNames(in: try LedgerSkill.text("prop-extract")) == [])
    }
}

/// The ledger skill is gone, and the files of its family no longer use its name or its four
/// operation labels (task 2.4). `tests/test_plugin_payload_tracked.py` is not in the list: its
/// assertions about the entry-point skill read that skill's text, which task 6.1 moves.
struct LedgerFamilyTests {
    static let family = [
        "plugins/propositions/skills/prop-onboard/SKILL.md",
        "plugins/propositions/skills/prop-validate/SKILL.md",
        "plugins/propositions/skills/prop-sync/SKILL.md",
        "plugins/propositions/skills/prop-extract/SKILL.md",
        "plugins/propositions/templates/ledger/README.md",
        "plugins/propositions/templates/ledger/_smoke_tests/README.md",
        "plugins/propositions/scripts/validate-propositions.py",
        "tests/test_multifile_support.py",
        "tests/test_validate_propositions.py",
        "tests/test_check_extraction_coverage.py",
    ]

    @Test func `The ledger skill directory is gone`() {
        #expect(!SkillDivision.isDirectory(LedgerSkill.skills.appendingPathComponent(SkillDivision.ledger)))
    }

    @Test(arguments: family)
    func `A file of the family holds neither the ledger skill's name nor an operation label`(rel: String) throws {
        let text = try String(contentsOf: repositoryRoot.appendingPathComponent(rel), encoding: .utf8)
        let found = SkillDivision.retiredNames(in: text).filter { $0 == SkillDivision.ledger || SkillDivision.labels.contains($0) }
        #expect(found.isEmpty, "\(rel): \(found)")
    }
}

/// The skills of the family that use the shared setup text read it first, and stop when it is
/// missing (design: "共用的設定文字只有一份"; failure mode "新 skill 的共用檔讀不到").
struct LedgerSetupTests {
    @Test(arguments: ["prop-validate", "prop-sync"])
    func `It reads the shared setup files before its first command and stops when one is missing`(skill: String) throws {
        let text = try LedgerSkill.text(skill)
        let firstCommand = try #require(text.range(of: "```bash"))
        for file in ["${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/scripts-and-paths.md",
                     "${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/command-line-tool.md"] {
            let named = try #require(text.range(of: file), "\(skill) does not name \(file)")
            #expect(named.lowerBound < firstCommand.lowerBound, "\(skill) names \(file) after its first command")
        }
        #expect(LedgerSkill.flat(text).contains("stop and name the file that is missing"))
    }

    /// The location refresh never needed `_meta.json`: it runs on a ledger directory without it,
    /// and the validation run after it, that of `propositions:prop-validate`, takes `--meta` only
    /// when the file is there.
    @Test func `A location refresh runs without _meta.json`() throws {
        let text = try LedgerSkill.text("prop-sync")
        #expect(LedgerSkill.flat(text).contains("a refresh of drifted locations needs `main.jsonl` and the manuscript, not `_meta.json`"))
        let refresh = try LedgerSkill.section(text, from: "## Refresh location drift", to: "\n## ")
        #expect(refresh.contains("`/propositions:prop-validate`"))
        #expect(LedgerSkill.flat(try LedgerSkill.text("prop-validate"))
            .contains("a ledger directory without `_meta.json` is still validated (the ledger validator runs without `--meta`)"))
        #expect(!refresh.contains("--meta \"$LEDGER/_meta.json\""))
    }
}

/// The validate and refresh operations of the retired ledger skill took the conventional layout
/// when no path was given; the skills that took them over keep that, in their own text, and say
/// which paths were used (the shared setup file has no default, and other skills read it).
struct ConventionalLayoutTests {
    static let sentence = "When the request gives no path, the conventional layout is tried before asking: "
        + "`manuscript/propositions/` for `LEDGER` and `manuscript/main.tex` for `MAIN`; the report says which paths "
        + "were used. When they are not there, ask as `scripts-and-paths.md` says."

    @Test(arguments: [("prop-validate", "## What runs, for which files"), ("prop-sync", "## Refresh location drift")])
    func `The conventional layout is tried before asking`(skill: String, nextSection: String) throws {
        let text = try LedgerSkill.text(skill)
        let setup = LedgerSkill.flat(try LedgerSkill.section(text, from: "## Resolve", to: nextSection))
        #expect(setup.contains(Self.sentence), "\(skill) does not say that the conventional layout is tried first")
    }
}
