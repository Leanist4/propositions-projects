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
