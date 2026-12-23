import Foundation
import Testing

/// The skills of the structure and writing family after the division (#165): annotating how the
/// sentences of a manuscript relate, saying how one paragraph is built, saying what the next
/// sentence is to do, writing the next paragraph, and rewriting a finished manuscript from its
/// outline. Each is text a model follows, so these tests pin what it must say: the one request it
/// claims, its guarantees, and which skill does the next thing.
///
/// Specs: openspec/changes/idd-165-prop-skills-by-action/specs/article-construction/spec.md,
/// skill-division/spec.md.
enum ConstructionSkill {
    /// The description of a skill, with every run of white space as one space.
    static func description(_ name: String) throws -> String {
        LedgerSkill.flat(SkillDivision.frontmatter(try LedgerSkill.text(name))["description"] ?? "")
    }

    /// The tools that a skill's frontmatter pre-approves.
    static func tools(_ name: String) throws -> [String] {
        (SkillDivision.frontmatter(try LedgerSkill.text(name))["allowed-tools"] ?? "")
            .split(whereSeparator: { $0 == " " || $0 == "-" }).map(String.init)
    }

    /// The heading of the first step of each request: a skill holds its own and no other.
    static let firstSteps = [
        "prop-annotate": "### A1 ",
        "prop-next": "### N1 ",
        "prop-structure": "### E1 ",
        "prop-write": "### W1 ",
        "prop-reorganize": "**G1 ",
    ]
}

/// Requirements "Each construction request is its own skill" and "Construction requests route to
/// the skill of the request" (task 4.1).
struct ConstructionRoutingTests {
    // spec-example: article-construction / the five requests
    /// The five requests of the example, each with its skill.
    static let requests = [
        "prop-annotate": "annotate the structure of this manuscript",
        "prop-next": "say what the next sentence is to do",
        "prop-write": "write the next paragraph",
        "prop-reorganize": "rewrite the manuscript from its approved outline",
        "prop-structure": "how do the sentences of this paragraph relate",
    ]
    static let skills = requests.keys.sorted()

    @Test(arguments: skills)
    func `A description claims its own request and not the request of another`(skill: String) throws {
        let request = try #require(Self.requests[skill])
        #expect(try ConstructionSkill.description(skill).lowercased().contains(request),
                "the description of \(skill) does not claim '\(request)'")
        for other in Self.skills where other != skill {
            #expect(!(try ConstructionSkill.description(other).lowercased().contains(request)),
                    "the description of \(other) claims '\(request)', the request of \(skill)")
        }
    }

    /// Each of the five sends a request to split text into propositions to the extraction skill.
    @Test(arguments: skills)
    func `A description sends splitting into propositions to extraction`(skill: String) throws {
        #expect(try ConstructionSkill.description(skill).contains("propositions:prop-extract"))
    }

    /// Requirement "Descriptions carry the words of the request", for the skills of this family.
    @Test(arguments: skills)
    func `A description carries its mode word and no retired name`(skill: String) throws {
        let description = try ConstructionSkill.description(skill)
        #expect(SkillDivision.retiredNames(in: description) == [])
        for (name, word) in SkillDivision.modeWords where name == skill {
            let pattern = try Regex("\\b\(word)\\b").wordBoundaryKind(.simple).ignoresCase()
            #expect(description.firstMatch(of: pattern) != nil, "the description of \(skill) lacks '\(word)'")
        }
    }

    @Test(arguments: skills)
    func `A skill declares its name`(skill: String) throws {
        #expect(SkillDivision.frontmatter(try LedgerSkill.text(skill))["name"] == skill)
    }

    /// "No skill SHALL offer two of them."
    @Test(arguments: skills)
    func `A skill holds the steps of its own request only`(skill: String) throws {
        let text = try LedgerSkill.text(skill)
        for (name, step) in ConstructionSkill.firstSteps {
            if name == skill {
                #expect(text.contains(step), "\(skill) lacks its step \(step)")
            } else {
                #expect(!text.contains(step), "\(skill) holds \(step), a step of \(name)")
            }
        }
    }
}

/// `propositions:prop-structure` and `propositions:prop-next` write nothing (task 4.1).
struct ReadOnlyConstructionSkillTests {
    static let before = #"shasum -a 256 "$MAIN" "$LEDGER/main.jsonl" "$LEDGER/structure.json" "$LEDGER/discourse.jsonl" > "$RUN/before.sha256""#
    static let after = #"shasum -a 256 "$MAIN" "$LEDGER/main.jsonl" "$LEDGER/structure.json" "$LEDGER/discourse.jsonl" | diff "$RUN/before.sha256" -"#
    /// What the comparison prints when it fails.
    static let comparisons = [
        "prop-structure": #"|| echo "a file changed in explain mode, or the first fingerprint is gone — stop and report""#,
        "prop-next": #"|| echo "a file changed in next mode, or the first fingerprint is gone — stop and report""#,
    ]

    @Test(arguments: ["prop-structure", "prop-next"])
    func `It fingerprints the files before its steps and compares them after`(skill: String) throws {
        let text = try LedgerSkill.text(skill)
        let before = try #require(text.range(of: Self.before), "\(skill) takes no fingerprint")
        let after = try #require(text.range(of: Self.after), "\(skill) does not fingerprint the files again")
        #expect(before.lowerBound < after.lowerBound)
        #expect(text.contains(try #require(Self.comparisons[skill])))
    }

    @Test(arguments: ["prop-structure", "prop-next"])
    func `It states that it writes nothing and pre-approves no write`(skill: String) throws {
        #expect(LedgerSkill.flat(try LedgerSkill.text(skill)).contains("writes nothing: not the manuscript, not the ledger, not the sidecars."))
        let tools = try ConstructionSkill.tools(skill)
        #expect(!tools.contains("Write") && !tools.contains("Edit"), "allowed-tools: \(tools)")
    }

    @Test func `The paragraph is described, not judged`() throws {
        #expect(LedgerSkill.flat(try LedgerSkill.text("prop-structure")).contains("describes the paragraph; it does not judge it."))
    }

    /// Missing sidecars or labels: the skill names the annotating skill and repairs nothing.
    @Test func `Missing sidecars send the user to annotation and nothing is repaired`() throws {
        let text = try LedgerSkill.text("prop-structure")
        let e1 = LedgerSkill.flat(try LedgerSkill.section(text, from: "### E1 ", to: "### E2 "))
        #expect(e1.contains("/propositions:prop-annotate") && e1.contains("Write nothing and stop here."))
        let e3 = LedgerSkill.flat(try LedgerSkill.section(text, from: "### E3 ", to: "### E4 "))
        #expect(e3.contains("do not repair anything here") && e3.contains("/propositions:prop-annotate"))
        let e4 = LedgerSkill.flat(try LedgerSkill.section(text, from: "### E4 ", to: "### E5 "))
        #expect(e4.contains("/propositions:prop-annotate"))
    }

    /// N6: adding the sentence is the author's act; the skills that bring the files up are named,
    /// and so is the skill a written paragraph belongs to.
    @Test func `Adding the sentence is the author's act`() throws {
        let text = try LedgerSkill.text("prop-next")
        let n6 = LedgerSkill.flat(try LedgerSkill.section(text, from: "### N6 ", to: "## Report"))
        #expect(n6.contains("Adding the chosen sentence to the manuscript is the author's act"))
        #expect(n6.contains("/propositions:prop-extract") && n6.contains("/propositions:prop-annotate"))
        let opening = try LedgerSkill.section(text, from: "# ", to: "## Resolve scripts and paths")
        #expect(opening.contains("/propositions:prop-write"), "the opening does not say where a written paragraph goes")
    }
}

/// `propositions:prop-annotate`: one skill annotates, in one pass, in batches, or moves only
/// (task 4.1, requirement "Each construction request is its own skill").
struct AnnotateSkillTests {
    static let splitAndMerge = [
        #"python3 "$SCRIPTS/structure-batch.py" split --jsonl"#,
        #"python3 "$SCRIPTS/structure-batch.py" merge --jsonl"#,
        #"python3 "$SCRIPTS/structure-batch.py" split --moves-only"#,
        #"python3 "$SCRIPTS/structure-batch.py" merge --moves-only"#,
    ]

    /// "check the structure" meant annotate in the retired construction skill; in this description
    /// it is worded so that it is not a request to validate sidecars that exist (prop-validate's).
    @Test func `Its description does not claim validating the sidecars`() throws {
        let description = LedgerSkill.flat(try ConstructionSkill.description("prop-annotate"))
        #expect(!description.contains("\"check the structure\","), "\(description)")
        #expect(description.contains("\"check the structure\" meaning annotate it"), "\(description)")
        #expect(description.contains("validating sidecars that exist is /propositions:prop-validate"), "\(description)")
    }

    @Test func `The batched path and the moves-only path are in the skill`() throws {
        let text = try LedgerSkill.text("prop-annotate")
        for command in Self.splitAndMerge {
            #expect(text.contains(command), "the skill does not run \(command)")
        }
        let flat = LedgerSkill.flat(text)
        // Decision 2-1 (#170): the threshold is exactly 100; "about 100" is checked as absent in FlowSecondReadingTests.
        for sentence in ["of 100 propositions or more", "the instruction to label only the tree.",
                         "It does not draft or change the tree.", "This is the one step here that changes the ledger"] {
            #expect(flat.contains(sentence), "the skill does not say '\(sentence)'")
        }
    }

    /// Scenario "A long ledger is annotated in batches by the same skill".
    @Test func `The batches invoke no other skill of the plugin`() throws {
        let batches = try LedgerSkill.section(try LedgerSkill.text("prop-annotate"), from: "## Annotate in batches", to: "## Report")
        #expect(!batches.contains("propositions:prop-"), "the batched path names another skill")
    }

    /// A6 asks before the sidecars are copied, and the reading order is written only after its own question.
    @Test func `Nothing is written before a confirmation`() throws {
        let text = try LedgerSkill.text("prop-annotate")
        let a6 = try LedgerSkill.section(text, from: "### A6 ", to: "## Annotate in batches")
        let ask = try #require(a6.range(of: "Ask (AskUserQuestion) whether to write the staged sidecars into `LEDGER`."))
        let copy = try #require(a6.range(of: #"cp "$STAGE/structure.json" "$STAGE/discourse.jsonl" "$LEDGER/""#))
        #expect(ask.lowerBound < copy.lowerBound)
        #expect(LedgerSkill.flat(a6).contains("If the user declines, stop: nothing in `LEDGER` changes"))
        let order = LedgerSkill.flat(try LedgerSkill.section(text, from: "### 1. Put the ledger in reading order", to: "### 2. "))
        #expect(order.contains("show the count and ask (AskUserQuestion) before running it again with `--write`"))
    }

    @Test func `It keeps the tools of the batches`() throws {
        let tools = try ConstructionSkill.tools("prop-annotate")
        for tool in ["Read", "Write", "Bash", "Agent", "AskUserQuestion"] {
            #expect(tools.contains(tool), "allowed-tools lacks \(tool): \(tools)")
        }
    }

    /// Step 1 of the batched path may put `main.jsonl` in reading order after its own
    /// confirmation: the gate table says so, A6's refusal does not undo it, and A6 says what the
    /// comparison of the fingerprint shows after it.
    @Test func `The texts agree on the one write of the ledger`() throws {
        let text = try LedgerSkill.text("prop-annotate")
        let row = LedgerSkill.flat(try LedgerSkill.section(text, from: "| The skill alters the ledger |", to: "\n"))
        #expect(!row.contains("it never writes `main.jsonl`"), "\(row)")
        #expect(row.contains("it writes `main.jsonl` only to put it in reading order, in step 1 of the batched path after the author confirms"), "\(row)")
        let a6 = LedgerSkill.flat(try LedgerSkill.section(text, from: "### A6 ", to: "## Annotate in batches"))
        #expect(a6.contains("nothing in `LEDGER` changes beyond a reorder confirmed in step 1 of the batched path"), "\(a6)")
        #expect(a6.contains("After a reorder confirmed in step 1 of the batched path, the comparison prints `main.jsonl CHANGED`"), "\(a6)")
        // The comparison cannot tell the reorder from another change, and only A6 runs it.
        #expect(!a6.contains("that change is the reorder"), "\(a6)")
        #expect(a6.contains("it cannot show whether the reorder is the only change"), "\(a6)")
        #expect(a6.contains("it cannot show whether the reorder is the only change. Say so in the report."), "\(a6)")
        let setup = LedgerSkill.flat(try LedgerSkill.section(text, from: "Record the ledger's fingerprint", to: "```"))
        #expect(!setup.contains("every exit path compares it"), "\(setup)")
        #expect(setup.contains("A6 compares it once the sidecars are written, and no other stop of this skill compares it"), "\(setup)")
    }

    /// The fingerprint of the ledger is taken in the setup and compared in A6.
    @Test func `The fingerprint of the ledger is taken first and compared on writing`() throws {
        let text = try LedgerSkill.text("prop-annotate")
        let taken = try #require(text.range(of: #"shasum -a 256 "$LEDGER/main.jsonl" | cut -d' ' -f1 > "$RUN/ledger.sha256""#))
        let compared = try #require(text.range(of: #"= "$(cat "$RUN/ledger.sha256")" ] || echo "main.jsonl CHANGED, or the first fingerprint is gone — stop and report""#))
        #expect(taken.lowerBound < compared.lowerBound)
    }
}

/// `propositions:prop-write`: write the next paragraph (task 4.2, requirements "Write mode writes
/// one paragraph through the write commands, behind one confirmation", "Write mode writes from an
/// approved outline record, read back by a reader" and "Write mode and reorganize mode follow the
/// article file, the plan of commitments and the destinations").
struct WriteSkillTests {
    static let commit = #""${CLI[@]}" write commit --stage "$STAGE""#

    @Test func `The gates run on the copies before the one question, and the commit comes after it`() throws {
        let text = try LedgerSkill.text("prop-write")
        let w7 = try LedgerSkill.section(text, from: "### W7 ", to: "### W8 ")
        for gate in [#""${CLI[@]}" write check --stage "$STAGE""#,
                     #"python3 "$VALIDATOR" --jsonl "<staged ledger>" --meta "$STAGE/ledger/_meta.json" --tex "<staged main file>""#,
                     "--discourse \"<staged discourse.jsonl>\" --partial",
                     #""${CLI[@]}" cite-order --jsonl "<staged ledger>" --tex "<staged main file>""#] {
            #expect(w7.contains(gate), "W7 does not run \(gate)")
        }
        let w8 = LedgerSkill.flat(try LedgerSkill.section(text, from: "### W8 ", to: "### W9 "))
        #expect(w8.contains("Then ask once (AskUserQuestion): write it, change something, or stop."))
        #expect(w8.contains("If anything in the copies changes afterwards, run W7 again and ask again."))
        let ask = try #require(text.range(of: "### W8 "))
        let commit = try #require(text.range(of: Self.commit))
        #expect(ask.lowerBound < commit.lowerBound, "the commit comes before the question")
    }

    @Test func `The commit writes nothing unless the files are as they were`() throws {
        let flat = LedgerSkill.flat(try LedgerSkill.text("prop-write"))
        #expect(flat.contains("only through `propositions write commit`, which writes nothing unless the files are as they were when the copies were made"))
        #expect(flat.contains("Never invent a result, a number or a citation."))
    }

    @Test func `The reader of a paragraph written from the outline is the agent`() throws {
        let o4 = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-write"), from: "**O4 ", to: "**O5 "))
        #expect(o4.contains("dispatch the agent `propositions:outline-point-reader`"))
        #expect(o4.contains("they are a reader's judgment, not a check"))
    }

    /// An unapproved section is approved with the approving skill; a wrong plan is changed with
    /// the revising skill and approved again, not here.
    @Test func `The outline is approved and revised by the outline skills`() throws {
        let text = try LedgerSkill.text("prop-write")
        let o1 = LedgerSkill.flat(try LedgerSkill.section(text, from: "**O1 ", to: "**O2 "))
        #expect(o1.contains("is approved first, with `/propositions:prop-approve`"))
        let o2 = LedgerSkill.flat(try LedgerSkill.section(text, from: "**O2 ", to: "**O3 "))
        #expect(o2.contains("`/propositions:prop-outline-revise`") && o2.contains("`/propositions:prop-approve`") && o2.contains("not here"))
    }

    @Test func `The lengths are reported after a paragraph from the outline`() throws {
        let o5 = try LedgerSkill.section(try LedgerSkill.text("prop-write"), from: "**O5 ", to: "## Report")
        #expect(o5.contains(#""${CLI[@]}" outline length "$OUTDIR" --jsonl "$LEDGER/main.jsonl" --tex "$MAIN""#))
    }

    /// The default between a suggestion and a written paragraph is the next-sentence skill.
    @Test func `An unclear request belongs to the next-sentence skill`() throws {
        let opening = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-write"), from: "# ", to: "## Resolve scripts and paths"))
        #expect(opening.contains("When it is unclear whether the user wants a suggestion or a written paragraph, it is `/propositions:prop-next`"))
    }
}

/// `propositions:prop-reorganize`: rewrite a finished manuscript from its revised outline (task
/// 4.2, requirement "Reorganize mode rewrites a finished manuscript from its revised outline").
struct ReorganizeSkillTests {
    @Test func `The plan is made and approved by the outline skills, not here`() throws {
        let g1 = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-reorganize"), from: "**G1 ", to: "**G2 "))
        #expect(g1.contains("`/propositions:prop-outline-revise`") && g1.contains("`/propositions:prop-approve`"))
        #expect(g1.contains("not here"))
    }

    @Test func `Five gates run on the copies`() throws {
        let g7 = try LedgerSkill.section(try LedgerSkill.text("prop-reorganize"), from: "**G7 ", to: "**G8 ")
        for gate in [#""${CLI[@]}" write check --stage "$STAGE""#, #"python3 "$VALIDATOR" --jsonl "<staged ledger>""#,
                     #"python3 "$VSTRUCT" --jsonl "<staged ledger>""#, #""${CLI[@]}" revise check --jsonl "<staged ledger>""#,
                     #""${CLI[@]}" cite-order --jsonl "<staged ledger>""#] {
            #expect(g7.contains(gate), "G7 does not run \(gate)")
        }
        #expect(LedgerSkill.flat(g7).contains("All five have to pass"))
    }

    /// W7 of prop-write, which G7 follows, starts again only for the two reports that are not about
    /// the draft; a launcher exit of 3 counts as not run and stops the skill.
    @Test func `A launcher exit of 3 stops the rewrite, as W7 says`() throws {
        let g7 = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-reorganize"), from: "**G7 ", to: "**G8 "))
        #expect(!g7.contains("and a launcher exit of 3, are handled as that step says, starting again from G2"), "\(g7)")
        #expect(g7.contains("a launcher exit of 3 counts as not run, as that step says, and this skill then stops"))
        let w7 = LedgerSkill.flat(try LedgerSkill.section(try LedgerSkill.text("prop-write"), from: "### W7 ", to: "### W8 "))
        #expect(w7.contains("A launcher exit of 3 counts as not run, and this skill then stops"))
    }

    /// The shared file of the tool says what the tool accepts: the skills write a path after its
    /// option (W3, G2) or inside it (the revise commands, `cite-order`), and both run.
    @Test func `The shared file of the tool says both ways a path is written`() throws {
        let text = LedgerSkill.flat(try CheckingSkill.setupText("command-line-tool.md"))
        #expect(!text.contains("A path is written inside its option,"), "the shared file says every path is written inside its option")
        #expect(text.contains("after its option or inside it"))
        #expect(text.contains("a path is never read as an option"))
    }

    @Test func `The readers are dispatched together before one question, and the commit comes after it`() throws {
        let text = try LedgerSkill.text("prop-reorganize")
        let g8 = LedgerSkill.flat(try LedgerSkill.section(text, from: "**G8 ", to: "**G9 "))
        #expect(g8.contains("dispatch them together"))
        #expect(g8.contains("Ask once (AskUserQuestion): write it, change something, or stop."))
        let ask = try #require(text.range(of: "**G8 "))
        let commit = try #require(text.range(of: WriteSkillTests.commit))
        #expect(ask.lowerBound < commit.lowerBound)
    }

    /// The launcher is named in the skill's own text, because only a SKILL.md receives the data directory.
    @Test func `It sets the launcher in its own text and keeps the phrasing comparison`() throws {
        let text = try LedgerSkill.text("prop-reorganize")
        #expect(text.contains(#"CLI=(bash "$PLUGIN_ROOT/hooks/run-cli.sh" "${CLAUDE_PLUGIN_DATA}")"#))
        #expect(text.contains(#""${CLI[@]}" phrasing --tex "$MAIN" --article <the article file>"#))
    }

    /// The steps it borrows are named with the skill that holds them.
    @Test func `It names the skills whose steps it runs`() throws {
        let text = try LedgerSkill.text("prop-reorganize")
        let g4 = LedgerSkill.flat(try LedgerSkill.section(text, from: "**G4 ", to: "**G5 "))
        #expect(g4.contains("`/propositions:prop-sync` (R1 to R6 there"))
        let g5 = LedgerSkill.flat(try LedgerSkill.section(text, from: "**G5 ", to: "**G6 "))
        #expect(g5.contains("as `/propositions:prop-annotate` does (A2 to A4)"))
    }
}

/// The vocabulary, the reader agent and the two old skills after the division (task 4.2).
struct ConstructionFilesTests {
    static let plugin = repositoryRoot.appendingPathComponent("plugins/propositions")
    static let vocabulary = "plugins/propositions/docs/vocabulary.md"
    static let agent = "plugins/propositions/agents/outline-point-reader.md"
    static let family = ["prop-annotate", "prop-structure", "prop-next", "prop-write", "prop-reorganize"]

    @Test func `The vocabulary is a document of the plugin`() throws {
        #expect(FileManager.default.fileExists(atPath: repositoryRoot.appendingPathComponent(Self.vocabulary).path))
        let annotate = try LedgerSkill.text("prop-annotate")
        #expect(annotate.contains("`docs/vocabulary.md`"))
        #expect(!annotate.contains("references/vocabulary.md"))
    }

    @Test func `The two old skills are gone`() {
        for name in [SkillDivision.construct, SkillDivision.constructBatch] {
            #expect(!SkillDivision.isDirectory(Self.plugin.appendingPathComponent("skills").appendingPathComponent(name)),
                    "the skills directory still holds \(name)")
        }
    }

    @Test func `The reader is dispatched from the writing and the reorganizing skills`() throws {
        let text = try String(contentsOf: repositoryRoot.appendingPathComponent(Self.agent), encoding: .utf8)
        let description = SkillDivision.frontmatter(text)["description"] ?? ""
        #expect(description.contains("propositions:prop-write") && description.contains("propositions:prop-reorganize"))
        #expect(description.contains("Dispatch only from"))
    }

    static let finalForm = family.map { "plugins/propositions/skills/\($0)/SKILL.md" }
        + [vocabulary, agent, "tests/PropositionsKitTests/ConstructionSkillsTests.swift"]

    @Test(arguments: finalForm)
    func `Files of this family hold no retired name`(rel: String) throws {
        let text = try String(contentsOf: repositoryRoot.appendingPathComponent(rel), encoding: .utf8)
        #expect(SkillDivision.retiredNames(in: rel + "\n" + text) == [])
    }
}
