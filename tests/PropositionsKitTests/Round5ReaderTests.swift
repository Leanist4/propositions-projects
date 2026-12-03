import Foundation
import Testing

/// The four places where a reader of the merged round 5 of #170 found two shipped sentences that
/// give opposite outcomes for one case. Each is settled by a clause added beside the sentences,
/// which stay as they were. Every rule here is the coordinator's reading under the maintainer's
/// general answer of 2026-12-03 「沒問題，照著你的方式改就好」; none of them is a choice the maintainer
/// made.
struct Round5ReaderTests {
    static func text(_ rel: String) throws -> String {
        try FlowPlugin.read(repositoryRoot.appendingPathComponent(rel))
    }

    /// Step 8 of `flow:flow-approve` sends the run back to step 2 and says "asking again"; the
    /// guarantee says nothing is shown or asked when the version is then found incomplete. Step 8
    /// now says that step 3 decides first.
    @Test func `step 8 of flow-approve shows and asks again only when step 3 still finds the version complete`() throws {
        let approve = FlowPlugin.plain(try Self.text("plugins/flow/skills/flow-approve/SKILL.md"))
        #expect(approve.contains(FlowPlugin.plain(
            "Going back to step 2 runs step 3 again before anything is shown: when step 3 then finds the version incomplete, nothing is shown and nothing is asked again, and the reply is the one step 3 gives for a run that step 8 sent back.")),
            "step 8 still sends an incomplete version to a second showing")
        #expect(approve.contains(FlowPlugin.plain("show it again from step 2, asking again")), "the sentence of step 8 is gone")
    }

    /// The format document says an entry is completed at the end of the run and, one sentence on,
    /// that an entry written in one step is completed when it is written. The first sentence now
    /// excepts the second case.
    @Test func `an entry written in one step is excepted from completion at the end of the run`() throws {
        let format = FlowPlugin.plain(try Self.text("plugins/flow/docs/FLOW.md"))
        #expect(format.contains(FlowPlugin.plain(
            "at the end of that run, except an entry written in one step, which the next sentence covers.")),
            "docs/FLOW.md gives one entry two moments of completion")
        #expect(format.contains(FlowPlugin.plain(
            "An entry that `flow:flow-draft` writes, or that `flow:flow-revise` writes in one step to record comments, is completed when it is written.")),
            "the sentence on entries written in one step is gone")
    }

    /// The description of `propositions:prop-annotate` gave the moves-only path to every tree that
    /// "already exists"; the scenario of `no-moves` gives a tree with a `pending` head one full
    /// annotation. The description and the body now say that such a tree is not in place.
    @Test func `a tree with a pending head is not in place and does not take the moves-only path`() throws {
        let skill = try Self.text("plugins/propositions/skills/prop-annotate/SKILL.md")
        let description = try #require(SkillDivision.frontmatter(skill)["description"])
        #expect(LedgerSkill.flat(description).contains("sidecars whose tree already exists, with no head still `pending`, get only their moves and paragraph types"),
                "the description still gives the moves-only path to a tree with a pending head: \(description)")
        #expect(FlowPlugin.plain(skill).contains(FlowPlugin.plain(
            "A tree with a head still `pending` is not in place and does not already exist in the sense used here: it gets one full annotation.")),
            "the body does not say what a pending head means for the path")
    }

    /// Step 3 of the release procedure asks for exactly one contract statement in the section;
    /// step 5 said "one statement for every plugin", which reads as one for each. Step 5 now says
    /// that the one statement covers them all.
    @Test func `step 5 asks for one contract statement that covers every plugin`() throws {
        let notes = try Round5PropositionsTests.step(5, in: try Self.text("docs/RELEASE-FLOW.md"))
        #expect(notes.contains("Each release has one section, which carries one statement that covers every plugin the release changes, and its heading is `## [<release>] - <YYYY-MM-DD>`, ending in the date of the release."),
                "step 5 can still be read as one statement for each plugin")
        #expect(!notes.contains("one statement for every plugin"), "the older wording is still there")
    }
}
