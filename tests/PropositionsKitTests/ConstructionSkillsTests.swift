import Foundation
import Testing

/// The skills of the structure and writing family after the division (#165): annotating how the
/// sentences of a manuscript relate, saying how one paragraph is built, and saying what the next
/// sentence is to do. Each is text a model follows, so these tests pin what it must say: the one
/// request it claims, its guarantees, and which skill does the next thing.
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
    ]
}

/// Requirements "Each construction request is its own skill" and "Construction requests route to
/// the skill of the request" (task 4.1).
struct ConstructionRoutingTests {
    // spec-example: article-construction / the five requests
    /// The requests of the example whose skills this task creates, each with its skill.
    static let requests = [
        "prop-annotate": "annotate the structure of this manuscript",
        "prop-next": "say what the next sentence is to do",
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
    static let before = #"BEFORE=$(shasum -a 256 "$MAIN" "$LEDGER/main.jsonl" "$LEDGER/structure.json" "$LEDGER/discourse.jsonl")"#
    static let after = #"AFTER=$(shasum -a 256 "$MAIN" "$LEDGER/main.jsonl" "$LEDGER/structure.json" "$LEDGER/discourse.jsonl")"#
    /// The comparison and its message, as they were.
    static let comparisons = [
        "prop-structure": #"[ "$BEFORE" = "$AFTER" ] || echo "a file changed in explain mode — stop and report""#,
        "prop-next": #"[ "$BEFORE" = "$AFTER" ] || echo "a file changed in next mode — stop and report""#,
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

    @Test func `The batched path and the moves-only path are in the skill`() throws {
        let text = try LedgerSkill.text("prop-annotate")
        for command in Self.splitAndMerge {
            #expect(text.contains(command), "the skill does not run \(command)")
        }
        let flat = LedgerSkill.flat(text)
        for sentence in ["about 100 propositions or more", "the instruction to label only the tree.",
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

    /// The fingerprint of the ledger is taken in the setup and compared in A6.
    @Test func `The fingerprint of the ledger is taken first and compared on writing`() throws {
        let text = try LedgerSkill.text("prop-annotate")
        let taken = try #require(text.range(of: #"LEDGER_SHA=$(shasum -a 256 "$LEDGER/main.jsonl" | cut -d' ' -f1)"#))
        let compared = try #require(text.range(of: #"= "$LEDGER_SHA" ] || echo "main.jsonl CHANGED — stop and report""#))
        #expect(taken.lowerBound < compared.lowerBound)
    }
}
