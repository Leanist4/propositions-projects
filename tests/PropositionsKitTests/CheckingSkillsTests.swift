import Foundation
import Testing

/// The checking family after the division (#165): `prop-proofread` examines and records a
/// judgment for each item and fixes nothing, `prop-fix` fixes the findings the author names,
/// `prop-clarify` rewrites the one passage the author points at, and `prop-audit` audits the
/// whole manuscript. Each is text a model follows, so these tests pin what it must say: its
/// name, its guarantees, and which skill does the next thing.
///
/// Specs: openspec/changes/idd-165-prop-skills-by-action/specs/skill-division/spec.md
/// (requirement "A skill that judges does not fix"), article-analysis/spec.md ("Three steps run
/// only on request").
///
/// The retired names are not written out here: this file is tracked, and the search for retired
/// names reads it too. `SkillDivision` builds them from their parts.
enum CheckingSkill {
    static let setupDirectory = "plugins/propositions/docs/skill-setup"
    /// The two files the checking family shares: the nine reader stumbles, and the rewriting method.
    static let stumbles = "reader-stumbles.md"
    static let rewriting = "rewriting-method.md"
    static let setupFiles = [stumbles, rewriting]

    /// How a SKILL.md names a shared file, for Claude Code to replace the plugin root when it loads it.
    static func named(_ file: String) -> String { "${CLAUDE_PLUGIN_ROOT}/docs/skill-setup/\(file)" }

    static func setupText(_ file: String) throws -> String {
        try String(contentsOf: repositoryRoot.appendingPathComponent("\(setupDirectory)/\(file)"), encoding: .utf8)
    }

    /// The sentence each skill of the family uses when a shared file cannot be read.
    static let stop = "stop and name the file that is missing"

    /// The heading of the entry point's section that lists the steps run only on request.
    static let onRequestHeading = "\n## Steps that run only on request\n"

    /// The skills of the rows of the table in that section, in order: each row that begins with
    /// a skill written as `/propositions:<name>`.
    static func onRequestSkills(_ section: String) -> [String] {
        section.matches(of: /^\| `\/propositions:([a-z-]+)` \|/.anchorsMatchLineEndings()).map { String($0.1) }
    }
}

/// `propositions:prop-proofread` judges only (task 3.1, requirement "A skill that judges does not fix").
struct ProofreadJudgesOnlyTests {
    @Test func `The proofread skill declares its name`() throws {
        #expect(SkillDivision.frontmatter(try LedgerSkill.text("prop-proofread"))["name"] == "prop-proofread")
    }

    /// The walk's former Step 5 routed each finding to an edit; those routes are prop-fix's now.
    @Test func `It has no fixing step`() throws {
        let text = try LedgerSkill.text("prop-proofread")
        let flat = LedgerSkill.flat(text)
        #expect(!text.contains("### Step 5"), "the skill still has a Step 5")
        for route in ["Ship fixes", "Route each finding through", "Mode B routes differently",
                      "Commit with a cross-link to the `.proofread` ledger entry."] {
            #expect(!flat.contains(route), "the skill still routes fixes: \(route)")
        }
        #expect(flat.contains("Fixing the findings the author names is `propositions:prop-fix`"))
    }

    /// The procedures of the requirement: the walk, the readability sweep, the premise check
    /// of an outline (added in task 5.1), and the sequential reading and the sentence check of a
    /// flow (idd-142, task 4.1), the agreement check (issue 190) and the readings (issues 61, 66, 70, 222).
    @Test func `It names its seven procedures`() throws {
        let text = try LedgerSkill.text("prop-proofread")
        #expect(text.contains("It hosts these seven procedures:"))
        #expect(text.contains("**The per-proposition semantic walk**"))
        #expect(text.contains("**The readability sweep**"))
        #expect(text.contains("**The premise check**"))
        #expect(text.contains("**The sequential reading**"))
        #expect(text.contains("**The sentence check**"))
        #expect(text.contains("**The agreement check**"))
        #expect(text.contains("**The readings for the obligations table**"))
        #expect(text.contains("\n## Readability sweep\n"))
        #expect(text.contains("\n## Premise check of an outline\n"))
        #expect(text.contains("\n## Judging a flow\n"))
        #expect(text.contains("\n## Readings for the obligations table\n"))
        let description = try #require(SkillDivision.frontmatter(text)["description"])
        #expect(description.contains("per-proposition semantic walk") && description.contains("readability sweep")
                && description.contains("premise check") && description.contains("sequential reading")
                && description.contains("sentence check") && description.contains("agreement check")
                && description.contains("readings for the obligations table"), "\(description)")
    }

    /// Claude Code shows a skill's description in its skill listing cut at 1,536 characters
    /// (code.claude.com/docs/en/skills, the `description` field). A request that starts after the
    /// cut does not reach the listing, so each procedure's request starts before it.
    @Test func `The request of each procedure is within the part of the description the listing shows`() throws {
        let description = try #require(SkillDivision.frontmatter(try LedgerSkill.text("prop-proofread"))["description"])
        let late = ["per-proposition semantic walk", "proofread this derivation", "read §3 and check it's coherent",
                    "where does a reader stall", "check this outline", "examine the outline before I read it", "審綱要",
                    "read this flow", "找沒看過的人讀這份 flow", "check every sentence of the flow", "逐句檢查這份 flow",
                    "does the manuscript still say what the flow says"].filter { phrase in
            guard let found = description.range(of: phrase) else { return true }
            return description.distance(from: description.startIndex, to: found.upperBound) > 1536
        }
        #expect(late.isEmpty, "the description of prop-proofread lacks, or starts after character 1,536, \(late)")
    }

    /// The listing shows no more than that, so the whole description fits in it, with the
    /// sentences that send a request to another skill.
    // spec-example: skill-division / what the description of prop-proofread sends away
    @Test func `The whole description of prop-proofread is shown and sends away what is not its own`() throws {
        let description = LedgerSkill.flat(try #require(SkillDivision.frontmatter(try LedgerSkill.text("prop-proofread"))["description"]))
        #expect(description.utf16.count <= 1536, "\(description.utf16.count) characters")
        for sentence in ["Fixing the findings is /propositions:prop-fix",
                         "rewriting one passage the author points at is /propositions:prop-clarify",
                         "laying out, revising, approving or reporting on a flow is /flow:flow-draft, /flow:flow-revise, /flow:flow-approve or /flow:flow-status"] {
            #expect(description.contains(sentence), "the description lacks '\(sentence)'")
        }
    }

    /// The sweep is the "Proactive" use of the retired clarity skill without its rewrite: it lists.
    @Test func `The sweep reads the stumbles, stops without them, and rewrites nothing`() throws {
        let sweep = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-proofread"),
                                                             from: "\n## Readability sweep\n", to: "\n## "))
        #expect(sweep.contains(CheckingSkill.named(CheckingSkill.stumbles)))
        #expect(sweep.contains(CheckingSkill.stop))
        #expect(sweep.contains("The sweep does not rewrite"))
        #expect(sweep.contains("its category") && sweep.contains("its place"))
        #expect(!sweep.contains(CheckingSkill.rewriting), "the sweep reads the rewriting method")
    }

    /// The rule that E2, E5, E7, E8, E9 and E10 belong to the authors went to prop-fix with the routes; the
    /// walk still says that it reports them without deciding.
    @Test func `Findings that change what the paper claims are reported, not decided`() throws {
        let flat = LedgerSkill.flat(try LedgerSkill.text("prop-proofread"))
        #expect(flat.contains("The walk reports findings on E2, E5, E7, E8, E9 and E10 without deciding them"))
    }

    @Test func `The gate and the extraction it points to are the new skills`() throws {
        let text = try LedgerSkill.text("prop-proofread")
        let step0 = try LedgerSkill.section(text, from: "### Step 0:", to: "### Step 1:")
        #expect(step0.contains("/propositions:prop-validate   # R1-R13 must be green (or WARN-only) before walking"))
        let notUse = LedgerSkill.flat(try LedgerSkill.section(text, from: "## When NOT to use", to: "\n## "))
        #expect(notUse.contains("Pre-extraction phase (no JSONL yet) → for the walk, run `/propositions:prop-extract` first"))
        #expect(notUse.contains("the readability sweep and the premise check need no ledger"))
    }

    /// The skill fixes nothing, so Step 0 says who fixes the mechanical drift it finds, and that
    /// this skill does not; the skill that brings a ledger up to its manuscript is named.
    @Test func `Step 0 sends mechanical drift to the skills that fix it`() throws {
        let step0 = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-proofread"), from: "### Step 0:", to: "### Step 1:"))
        #expect(!step0.contains("fix mechanical drift first"), "\(step0)")
        #expect(step0.contains("the triage of `/propositions:prop-validate`") && step0.contains("`/propositions:prop-sync`"))
        #expect(step0.contains("this skill does not fix it"))
    }

    /// Mode A walks six layers; the Mode B walk has its own list. The clean mark names both.
    @Test func `A clean mark means all six layers in Mode A`() throws {
        let step3 = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-proofread"), from: "### Step 3:", to: "### Step 4:"))
        #expect(step3.contains("CLEAN on all six layers in Mode A; in Mode B, CLEAN on E1 to E10 and location"), "\(step3)")
    }

    /// Daily micro-edits are the sync rule's, with the skills that validate and that bring a
    /// ledger up to its manuscript.
    @Test func `The description names the skills for daily micro-edits`() throws {
        let description = try #require(SkillDivision.frontmatter(try LedgerSkill.text("prop-proofread"))["description"])
        let microEdits = try #require(description.range(of: "Not for daily micro-edits"))
        let tail = description[microEdits.lowerBound...]
        #expect(tail.contains("/propositions:prop-validate") && tail.contains("/propositions:prop-sync") && tail.contains("sync rule"), "\(tail)")
    }

    @Test func `It holds no retired name or operation label`() throws {
        #expect(SkillDivision.retiredNames(in: try LedgerSkill.text("prop-proofread")) == [])
    }
}

/// `propositions:prop-fix`: fix the findings of an examination or an audit (task 3.1, design
/// "prop-fix 的輸入是既有的發現").
struct FixSkillTests {
    @Test func `The fix skill declares its name`() throws {
        #expect(SkillDivision.frontmatter(try LedgerSkill.text("prop-fix"))["name"] == "prop-fix")
    }

    /// The input is a closed list: these five sources and no other, in this order.
    @Test func `It takes findings from exactly five sources`() throws {
        let section = try LedgerSkill.section(try LedgerSkill.text("prop-fix"), from: "## Its input", to: "\n## ")
        let items = section.split(separator: "\n").map(String.init).filter { $0.firstMatch(of: #/^\d+\. /#) != nil }
        #expect(items.count == 5, "\(items)")
        for (item, source) in zip(items, ["per-proposition walk", "premise check", "readability sweep", "audit report", "paragraphs of one sentence"]) {
            #expect(item.contains(source), "\(item) does not name \(source)")
        }
        #expect(LedgerSkill.flat(section).contains("these five sources and no other"))
    }

    /// Issue 219: where an added sentence goes is written once, in the shared file, in the order of
    /// the three steps; the skills that add a sentence send to it, and none runs a command the
    /// pinned tool lacks.
    @Test func `An added sentence goes into a paragraph that is there`() throws {
        let method = try String(contentsOf: repositoryRoot.appendingPathComponent("\(CheckingSkill.setupDirectory)/rewriting-method.md"), encoding: .utf8)
        let places = LedgerSkill.flat(try LedgerSkill.section(method, from: "## Where an added sentence goes", to: "\n## "))
        var previous = places.startIndex
        for step in ["the paragraph before or after it", "the paragraph that leads to that definition or result", "a paragraph of its own. Write the reason"] {
            let found = try #require(places.range(of: step), "the section lacks: \(step)")
            #expect(found.lowerBound > previous, "\(step) is out of order")
            previous = found.lowerBound
        }
        #expect(places.contains(#""single_sentence_paragraphs": false"#))
        for skill in ["prop-fix", "prop-write"] {
            let text = LedgerSkill.flat(try LedgerSkill.text(skill))
            #expect(text.contains("§ Where an added sentence goes") && text.contains(CheckingSkill.named("rewriting-method.md")), "\(skill)")
        }
        for skill in ["prop-fix", "prop-write", "prop-clarify", "prop-validate"] {
            #expect(!(try LedgerSkill.text(skill)).contains(#"}" single-sentence-paragraphs"#), "\(skill) runs a command the pinned tool lacks")
        }
    }

    @Test func `It does not look for problems of its own`() throws {
        #expect(LedgerSkill.flat(try LedgerSkill.text("prop-fix")).contains("does not look for problems of its own"))
    }

    /// Scenario "Fixing starts from findings the author names": each edit is shown, and written
    /// only after the author confirms it. This is the prop-fix row of the example "who does what
    /// after a sweep"; the example's other rows are not asserted here.
    @Test func `Each fix is shown before it is written`() throws {
        let section = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-fix"),
                                                               from: "## Each fix is shown before it is written", to: "\n## "))
        #expect(section.contains("write it only after the author confirms it"))
        #expect(section.contains("AskUserQuestion"))
    }

    /// The lines of the walk's former Step 5, moved as they were.
    static let walkRoutes = [
        "Route each finding through `manuscript-jsonl-sync.md`:",
        "- L1 / L3 cite-completeness → jsonl-only edit (add the missing UUID)",
        "- L2 misclassification → fix `prop.claim_type`, then re-validate",
        "- L5 mismatch → fix `evidence_class`, verify against the schema",
        "Mode B routes differently, because most findings are **not** ledger edits:",
        "- E7 → disclose the analytic N; do not quietly change the stated cohort.",
        "- E8 → resolve what the variable *is* before touching any sentence that uses it.",
        "- E9 → restate the claim for the components for which it holds, or report each component with its",
        "- E10 → the authors choose which of the two exposures stays, or report the two as one. No sentence",
        "**Discipline**: E2, E5, E7, E8, E9 and E10 change what the paper claims. Those belong to the authors.",
        "Produce the evidence and the options; do not decide.",
        "Commit with a cross-link to the `.proofread` ledger entry.",
    ]

    @Test func `The routes of the walk are moved whole`() throws {
        let text = try LedgerSkill.text("prop-fix")
        for line in Self.walkRoutes { #expect(text.contains(line), "prop-fix lacks the route line: \(line)") }
        #expect(text.contains("`/propositions:prop-validate`"), "re-validation does not name the validation skill")
    }

    /// The three sources the walk's routes do not cover each have a route of their own.
    @Test func `Every other source has its route`() throws {
        let text = try LedgerSkill.text("prop-fix")
        let premise = LedgerSkill.flat(try LedgerSkill.section(text, from: "### Findings of the premise check", to: "\n### "))
        #expect(premise.contains("`propositions:prop-outline-revise`"))
        let stumbles = LedgerSkill.flat(try LedgerSkill.section(text, from: "### Stumbles from the readability sweep", to: "\n### "))
        #expect(stumbles.contains(CheckingSkill.rewriting) && stumbles.contains(CheckingSkill.stumbles))
        let audit = LedgerSkill.flat(try LedgerSkill.section(text, from: "### Items of an audit report", to: "\n## "))
        #expect(audit.contains("`propositions:prop-audit`") && audit.contains("shown and confirmed"))
    }

    /// Only the route for stumbles uses the two shared files, so that route's first step reads
    /// them (README.md of skill-setup); a ledger fix or an audit item does not stop without them.
    @Test func `The route for stumbles reads the shared files first and stops when one is missing`() throws {
        let text = try LedgerSkill.text("prop-fix")
        let opening = try LedgerSkill.section(text, from: "\n# Fix", to: "## Its input")
        let stumbles = try LedgerSkill.section(text, from: "### Stumbles from the readability sweep", to: "\n### ")
        let firstStep = try #require(stumbles.range(of: "Each stumble is rewritten"))
        for file in CheckingSkill.setupFiles {
            #expect(!opening.contains(file), "prop-fix reads \(file) before its input, for every route")
            let named = try #require(stumbles.range(of: CheckingSkill.named(file)), "the route for stumbles does not name \(file)")
            #expect(named.lowerBound < firstStep.lowerBound, "the route for stumbles names \(file) after its first step")
        }
        #expect(LedgerSkill.flat(stumbles).contains(CheckingSkill.stop))
        #expect(LedgerSkill.flat(stumbles).contains("§ Voice and honesty of `\(CheckingSkill.rewriting)`"))
    }

    /// The old Step 5 routed every finding of the walk, one it escalated to an issue as well.
    @Test func `A finding the walk escalated to an issue is an input`() throws {
        let section = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-fix"), from: "## Its input", to: "\n## "))
        #expect(section.contains("or the `audit-finding` issue the walk escalated it to"), "\(section)")
    }

    /// The walk re-checks a value against its artifact after every prose correction (§ Mode B ROI,
    /// § Provenance of prop-proofread); the Mode B routes that make the correction point there.
    @Test func `A Mode B correction points to the walk's re-check`() throws {
        let section = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-fix"), from: "Mode B routes differently", to: "**Discipline**"))
        #expect(section.contains("re-checked against the artifact"))
        #expect(section.contains("§ Mode B ROI") && section.contains("§ Provenance") && section.contains("`propositions:prop-proofread`"))
    }

    /// The audit files an issue for each Definite or Likely item (its Step 4); following that
    /// triage here does not file it a second time.
    @Test func `An issue the audit filed is not filed again`() throws {
        let audit = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-fix"), from: "### Items of an audit report", to: "\n## "))
        #expect(audit.contains("is not filed again"), "\(audit)")
    }

    @Test func `It holds no retired name or operation label`() throws {
        #expect(SkillDivision.retiredNames(in: try LedgerSkill.text("prop-fix")) == [])
    }
}

/// `propositions:prop-clarify`: this passage is hard to read; rewrite it (task 3.1).
struct ClarifySkillTests {
    @Test func `The clarify skill declares its name`() throws {
        #expect(SkillDivision.frontmatter(try LedgerSkill.text("prop-clarify"))["name"] == "prop-clarify")
    }

    /// Requirement "A skill that judges does not fix": it SHALL run without a ledger.
    @Test func `It needs no ledger`() throws {
        let text = try LedgerSkill.text("prop-clarify")
        #expect(LedgerSkill.flat(text).contains("It needs no ledger"))
        let description = try #require(SkillDivision.frontmatter(text)["description"])
        #expect(description.contains("Needs no ledger"), "\(description)")
    }

    @Test func `It reads the stumbles and the rewriting method first and stops when one is missing`() throws {
        let text = try LedgerSkill.text("prop-clarify")
        let firstSection = try #require(text.range(of: "\n## "))
        for file in CheckingSkill.setupFiles {
            let named = try #require(text.range(of: CheckingSkill.named(file)), "prop-clarify does not name \(file)")
            #expect(named.lowerBound < firstSection.lowerBound, "prop-clarify names \(file) after its first section")
        }
        #expect(LedgerSkill.flat(text).contains(CheckingSkill.stop))
    }

    @Test func `It keeps what it is not and when to organize`() throws {
        let text = try LedgerSkill.text("prop-clarify")
        #expect(text.contains("This is not grammar or style copy-editing."))
        #expect(text.contains("\n## Organize last, not first\n"))
    }

    /// A sweep of a whole section is prop-proofread's, and fixing what it lists is prop-fix's.
    @Test func `It names the skills that sweep and fix a sweep`() throws {
        let text = LedgerSkill.flat(try LedgerSkill.text("prop-clarify"))
        #expect(text.contains("`propositions:prop-proofread`") && text.contains("`propositions:prop-fix`"))
    }

    @Test func `It holds no retired name or operation label`() throws {
        #expect(SkillDivision.retiredNames(in: try LedgerSkill.text("prop-clarify")) == [])
    }
}

/// The two shared files of the checking family (task 3.1, design "共用的設定文字只有一份").
struct CheckingSetupTests {
    @Test(.enabled(if: SkillDivisionTests.trackedFiles != nil, "git cannot say which files are tracked"),
          arguments: CheckingSkill.setupFiles)
    func `The shared file exists and is tracked`(file: String) throws {
        let rel = "\(CheckingSkill.setupDirectory)/\(file)"
        #expect(FileManager.default.fileExists(atPath: repositoryRoot.appendingPathComponent(rel).path), "\(rel) does not exist")
        #expect(try #require(SkillDivisionTests.trackedFiles).contains(rel), "\(rel) is not tracked by git")
    }

    @Test func `The stumbles file holds the nine categories in order`() throws {
        let text = try CheckingSkill.setupText(CheckingSkill.stumbles)
        var previous = text.startIndex
        for number in 1...9 {
            let found = try #require(text.range(of: "\n### \(number). "), "the stumbles file has no category \(number)")
            #expect(found.lowerBound > previous, "category \(number) is out of order")
            previous = found.lowerBound
        }
        #expect(text.range(of: "\n### 10. ") == nil)
    }

    @Test func `The rewriting method holds the five steps in order`() throws {
        let text = try CheckingSkill.setupText(CheckingSkill.rewriting)
        var previous = text.startIndex
        for step in ["1. **Diagnose out loud.**", "2. **Explain the mathematics first, in chat.**", "3. **Rewrite to anchor.**",
                     "4. **Verify — and remember that a clean compile is not proof.**", "5. **Confirm the connection actually lands.**"] {
            let found = try #require(text.range(of: step), "the rewriting method lacks \(step)")
            #expect(found.lowerBound > previous, "\(step) is out of order")
            previous = found.lowerBound
        }
    }

    @Test(arguments: CheckingSkill.setupFiles)
    func `The directory's README lists the shared file`(file: String) throws {
        let rows = SkillDivision.tableRows(try CheckingSkill.setupText("README.md"))
        #expect(rows.contains { $0.first == "`\(file)`" }, "README.md of skill-setup does not list \(file)")
    }

    /// The shared text is read from its file, not copied into the skills.
    @Test(arguments: ["prop-proofread", "prop-fix", "prop-clarify"])
    func `No skill repeats the shared text`(skill: String) throws {
        let text = try LedgerSkill.text(skill)
        for line in ["### 1. Unanchored name or term", "### 9. Attribution the cited work itself contradicts",
                     "1. **Diagnose out loud.**", "## Voice and honesty"] {
            #expect(!text.contains(line), "\(skill) repeats \(line)")
        }
    }
}

/// `propositions:prop-audit`: audit the whole manuscript before submission (task 3.2). The steps
/// of the retired audit skill are moved unchanged; the one addition is that items to be fixed go
/// to prop-fix.
struct AuditSkillTests {
    @Test func `The audit skill declares its name`() throws {
        #expect(SkillDivision.frontmatter(try LedgerSkill.text("prop-audit"))["name"] == "prop-audit")
    }

    /// Lines of the retired skill's three command blocks, moved as they were.
    static let commands = [
        #"RUNNER="$PLUGIN_ROOT/scripts/run-audit.sh""#,
        #"MANUSCRIPT_ROOT='manuscript/'      # or the directory the request names: it holds main.tex + propositions/, not a single file"#,
        #"( cd "$MANUSCRIPT_ROOT" && git status --short )     # expect empty"#,
        #"env -u PROPOSITIONS_CLI PROPOSITIONS_PLUGIN_DATA="${CLAUDE_PLUGIN_DATA}" bash "$RUNNER" "$MANUSCRIPT_ROOT"   # R3 defaults --code-root to analysis/"#,
    ]

    @Test func `It runs the pre-flight and the orchestrator as before`() throws {
        let text = try LedgerSkill.text("prop-audit")
        var previous = text.startIndex
        for command in Self.commands {
            let found = try #require(text.range(of: command), "prop-audit does not run \(command)")
            #expect(found.lowerBound > previous, "\(command) is out of order")
            previous = found.lowerBound
        }
    }

    /// Exit 2 from the orchestrator means the audit did not run, not that it found nothing.
    @Test func `A missing pinned binary is reported as not run`() throws {
        let flat = LedgerSkill.flat(try LedgerSkill.text("prop-audit"))
        #expect(flat.contains("report the audit as not run, not as clean"))
        #expect(flat.contains("`2` tool error"))
    }

    /// The code pass needs a directory. A manuscript without analysis code gets an empty one; code in
    /// another language than Python is not "no code" (#64).
    // spectra-scenario: manuscript-audit / A manuscript without analysis code is audited
    @Test func `The directory of the code pass is decided before the run`() throws {
        let step2 = try LedgerSkill.section(try LedgerSkill.text("prop-audit"), from: "### Step 2:", to: "\n### ")
        let cases = ["| all in `analysis/` | that directory; no option is needed |",
                     "| all in another directory | that directory: add `--code-root path/to/code` |",
                     "| in more than one directory | the closest directory that holds all of it, with `--code-root` |",
                     "| none, in any language | an empty directory made for the run (the second command below) |"]
        #expect(cases.filter { !step2.contains($0) } == [])
        let run = try #require(step2.range(of: #"env -u PROPOSITIONS_CLI"#))
        #expect(try #require(step2.range(of: cases[0])).lowerBound < run.lowerBound, "the directory is decided after the run")
        for line in [#"EMPTY="$(mktemp -d)" && mkdir "$EMPTY/no-analysis-code" || exit 2"#,
                     #"bash "$RUNNER" "$MANUSCRIPT_ROOT" --code-root "$EMPTY/no-analysis-code"; RC=$?"#,
                     #"rmdir "$EMPTY/no-analysis-code" "$EMPTY""#, "(exit $RC)"] {
            #expect(step2.contains(line), "Step 2 does not have \(line)")
        }
        let flat = LedgerSkill.flat(step2)
        #expect(flat.contains("ask the author"))
        #expect(flat.contains("the code pass ran on an empty directory because the manuscript has no analysis code"))
        #expect(flat.contains("does not say that they refer to no code"), "exit code 0 is said to mean more than it does")
        #expect(!step2.contains("at an existing dir"), "any existing directory would be compared with the documents")
    }

    // spectra-scenario: manuscript-audit / The analysis code is not all in Python
    @Test func `A name that unread code defines is no finding`() throws {
        let text = try LedgerSkill.text("prop-audit")
        let step2 = LedgerSkill.flat(try LedgerSkill.section(text, from: "### Step 2:", to: "\n### "))
        #expect(step2.contains("R3 reads only `.py` files") && step2.contains("not checked, not as clean"))
        let step4 = LedgerSkill.flat(try LedgerSkill.section(text, from: "### Step 4:", to: "\n## "))
        #expect(step4.contains("look for the name of each Definite R3 finding in the analysis code that R3 did not read"))
        #expect(step4.contains("file no issue for it"))
    }

    // spectra-scenario: manuscript-audit / A manuscript without analysis code is audited / the code pass on an empty directory
    @Test(.enabled(if: ParityTests.interpreter != nil), arguments: [
        (nil, "", 0, []), ("note.md", "main_thm", 1, ["main_thm FYI"]), ("note.md", "fit_model", 1, ["fit_model definite"]),
        ("note.md", "simulate", 0, []), ("note.md", "fit_model()", 0, []), ("legacy/note.md", "fit_model", 0, []),
    ] as [(String?, String, Int32, [String])])
    func `The code pass on an empty directory`(document: String?, name: String, exitCode: Int32, expected: [String]) throws {
        let box = FileManager.default.temporaryDirectory.appendingPathComponent("code-pass-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: box) }
        let manuscript = box.appendingPathComponent("manuscript"), code = box.appendingPathComponent("code")
        for directory in [manuscript.appendingPathComponent("docs/legacy"), code] {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        try #"\begin{lemma}\label{main_thm}\end{lemma}"#.write(to: manuscript.appendingPathComponent("main.tex"), atomically: true, encoding: .utf8)
        if let document {
            try "See `\(name)`.\n".write(to: manuscript.appendingPathComponent("docs/\(document)"), atomically: true, encoding: .utf8)
        }
        let process = Process(), output = Pipe()
        process.executableURL = URL(fileURLWithPath: try #require(ParityTests.interpreter))
        process.arguments = ["plugins/propositions/scripts/audit-code-manuscript.py", "--manuscript-root", manuscript.path,
                             "--code-root", code.path, "--report-format", "json"]
        process.currentDirectoryURL = repositoryRoot
        process.standardOutput = output
        try process.run()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        #expect(process.terminationStatus == exitCode)
        let report = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let findings = try #require(report["findings"] as? [[String: Any]])
        #expect(findings.map { "\($0["match"] ?? "") \($0["severity"] ?? "")" } == expected)
    }

    @Test func `Definite and Likely findings get an issue, and items to be fixed go to the fix skill`() throws {
        let step4 = try LedgerSkill.section(try LedgerSkill.text("prop-audit"), from: "### Step 4:", to: "\n## ")
        #expect(step4.contains("| Definite + Likely | file an `audit-finding` issue (`scope:manuscript` label) in the manuscript repo |"))
        #expect(LedgerSkill.flat(step4).contains("`propositions:prop-fix`"))
    }

    @Test func `The ledger validator it names is the validation skill`() throws {
        let text = try LedgerSkill.text("prop-audit")
        #expect(text.contains("`/propositions:prop-validate` R1-R13 validator + sync rule is faster"))
        #expect(text.contains("`/propositions:prop-validate` — in-file JSONL R1-R13 validation"))
    }

    @Test func `It holds no retired name or operation label`() throws {
        #expect(SkillDivision.retiredNames(in: try LedgerSkill.text("prop-audit")) == [])
    }
}

/// Requirement "Three steps run only on request" (article-analysis): the entry point runs
/// prop-proofread, prop-audit and prop-clarify only when the user asks. Since task 6.1 the skill
/// that runs the next steps, prop-all, holds the section that says so.
struct StepsOnRequestTests {
    static let skills = ["prop-proofread", "prop-audit", "prop-clarify"]

    /// The reading of the section, on a text in the shape the entry point uses, so that the test
    /// below fails for a missing skill and not for a reading that could never match.
    @Test func `The rows of a section are read in order`() throws {
        let text = "# Entry\n\(CheckingSkill.onRequestHeading)\nThese run only when the user asks.\n\n"
            + "| Skill | What it answers | Needs |\n|---|---|---|\n"
            + Self.skills.map { "| `/propositions:\($0)` | a question | a ledger |\n" }.joined()
            + "\n## Report\n\n| `/propositions:prop-validate` | not a step | none |\n"
        let section = try LedgerSkill.section(text, from: CheckingSkill.onRequestHeading, to: "\n## ")
        #expect(CheckingSkill.onRequestSkills(section) == Self.skills)
        #expect(LedgerSkill.flat(section).contains("only when the user asks"))
    }

    @Test func `The entry point runs the three checking skills only on request`() throws {
        let section = try LedgerSkill.section(try LedgerSkill.text("prop-all"), from: CheckingSkill.onRequestHeading, to: "\n## ")
        #expect(CheckingSkill.onRequestSkills(section) == Self.skills)
        #expect(LedgerSkill.flat(section).contains("only when the user asks"))
    }
}

/// The Example "who does what after a sweep" of requirement "A skill that judges does not fix":
/// each request goes to the skill of its row, and each row's files change as the Example says.
struct SweepThenFixTests {
    // spec-example: skill-division / who does what after a sweep
    /// Row 1: "read section 3 and tell me where a reader stalls" is `prop-proofread`, and no file
    /// changes: the sweep lists the stumbles and rewrites nothing.
    @Test func `A sweep of a section is proofread and changes no file`() throws {
        let text = try LedgerSkill.text("prop-proofread")
        let description = SkillDivision.frontmatter(text)["description"] ?? ""
        #expect(description.contains("where does a reader stall") && description.contains("rewrites nothing"), "\(description)")
        #expect(description.contains("fixes nothing"), "\(description)")
        let sweep = LedgerSkill.flat(try LedgerSkill.section(text, from: "\n## Readability sweep\n", to: "\n## "))
        #expect(sweep.contains("Output: the list of the stumbles found"), "\(sweep)")
        #expect(sweep.contains("The sweep does not rewrite"), "\(sweep)")
    }

    /// Row 2: "fix the stalls you found in section 3" is `prop-fix`, and the manuscript changes
    /// after confirmation: each stumble is rewritten, shown, and written only once the author confirms.
    @Test func `Fixing the stalls of a sweep changes the manuscript after confirmation`() throws {
        let text = try LedgerSkill.text("prop-fix")
        let description = SkillDivision.frontmatter(text)["description"] ?? ""
        #expect(description.contains("fix the stalls you found"), "\(description)")
        let stumbles = LedgerSkill.flat(try LedgerSkill.section(text, from: "\n### Stumbles from the readability sweep\n", to: "\n### "))
        #expect(stumbles.contains("Each stumble is rewritten by § Procedure of `rewriting-method.md`"), "\(stumbles)")
        #expect(stumbles.contains("The rewrite is shown, and written only after the author confirms it"), "\(stumbles)")
    }

    /// Row 3: "this paragraph is hard to read" is `prop-clarify`, and the passage is rewritten as
    /// the rewriting method says: explained first, then edited, then compiled.
    @Test func `A hard paragraph is clarified by the rewriting method`() throws {
        let text = try LedgerSkill.text("prop-clarify")
        let description = SkillDivision.frontmatter(text)["description"] ?? ""
        #expect(description.contains("hard to read") && description.contains("rewrite the passage"), "\(description)")
        let rewrite = LedgerSkill.flat(try LedgerSkill.section(text, from: "\n## Diagnose and rewrite\n", to: "\n## "))
        #expect(rewrite.contains("rewrite it by § Procedure of `rewriting-method.md`"), "\(rewrite)")
        let procedure = LedgerSkill.flat(try LedgerSkill.section(try CheckingSkill.setupText(CheckingSkill.rewriting), from: "\n## Procedure\n", to: "\n## "))
        let explain = try #require(procedure.range(of: "**Explain the mathematics first, in chat.** Before touching the manuscript"), "\(procedure)")
        let edit = try #require(procedure.range(of: "**Rewrite to anchor.**"), "\(procedure)")
        let compile = try #require(procedure.range(of: "compile (build → bib → build → build)"), "\(procedure)")
        #expect(explain.lowerBound < edit.lowerBound && edit.lowerBound < compile.lowerBound,
                "the procedure does not explain first, then edit, then compile")
    }
}

/// The retired clarity and audit skills are gone, and the files of this family name none of the
/// retired skills.
struct CheckingFamilyTests {
    static let family = [
        "plugins/propositions/skills/prop-proofread/SKILL.md",
        "plugins/propositions/skills/prop-fix/SKILL.md",
        "plugins/propositions/skills/prop-clarify/SKILL.md",
        "plugins/propositions/skills/prop-audit/SKILL.md",
        "plugins/propositions/docs/skill-setup/README.md",
        "plugins/propositions/docs/skill-setup/reader-stumbles.md",
        "plugins/propositions/docs/skill-setup/rewriting-method.md",
        "tests/PropositionsKitTests/CheckingSkillsTests.swift",
    ]

    @Test func `The clarity skill directory is gone`() {
        #expect(!SkillDivision.isDirectory(LedgerSkill.skills.appendingPathComponent(SkillDivision.clarityAudit)))
    }

    @Test func `The manuscript audit skill directory is gone`() {
        #expect(!SkillDivision.isDirectory(LedgerSkill.skills.appendingPathComponent(SkillDivision.manuscriptAudit)))
    }

    @Test(arguments: family)
    func `A file of the family holds no retired name`(rel: String) throws {
        let text = try String(contentsOf: repositoryRoot.appendingPathComponent(rel), encoding: .utf8)
        #expect(SkillDivision.retiredNames(in: text) == [], "\(rel)")
    }
}
