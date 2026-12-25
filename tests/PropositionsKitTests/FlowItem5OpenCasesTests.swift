import Foundation
import Testing

/// Round 4 of #170, part A: the cases item 5 of the sentence check had left unwritten, under the
/// maintainer's word of 2026-12-03 「沒問題，照著你的方式改就好」. Every rule here is the
/// coordinator's reading: an entry superseded for a sentence is left out (A1); a conflict with a
/// further entry that is not met gives finding 5 (A2); an entry without the author's words while
/// the others conflict is a conflict (A3); any number of entries without words (A4); the agent's
/// examples (A5); and the scenarios whose exact lines assume that no other item fails (A6).
struct FlowItem5OpenCasesTests {
    static let requirement = "Judging a flow belongs to prop-proofread and is done by agents that can only read"
    static let revision = "A flow is revised one version at a time"

    /// The lines the agent's example block held before round 4, kept character for character except
    /// the K3 line, whose note names the heading of the entry without the author's words since the
    /// correction round of round 4 (idd-170-round4-fix-flow, finding L1-7).
    static let earlierExamples = [
        "K2 point | finding 1 | three statements: the withdrawal, the new timetable and the fare",
        "K2.3 | finding 2 | \"its inequality\": none named in K2.3 or before",
        "K2.4 | ok",
        "K3 point | cannot-tell 5 | Applied: names it as changed; 2026-12-01, version 2 gives no words of the author for that change",
        "K4.2 | cannot-tell 5 | conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare)",
    ]
    /// A5: one line each for a conflict with another failing item, an entry without words among
    /// several, and a superseded entry.
    static let newExamples = [
        "K5.1 | finding 1 | two statements: the departure and the fare; conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare)",
        "K5.2 | cannot-tell 5 | 2026-12-01, version 2 gives no words of the author for its change",
        "K5.3 | finding 5 | the fare, which 2026-12-02, version 3 drops; 2026-12-01, version 2 is superseded for K5.3 by 2026-12-03 09:10 +08:00, version 3",
    ]

    /// The line for a step supported only by analogy, item 6 (#259).
    static let analogyExample = ["K5.4 | finding 6 | the study is about office workers; missing: a study in which ferry passengers choose their seat"]

    /// The example block of the agent: the lines between the fence after "Write your report" and
    /// the closing fence.
    static func agentExampleBlock() throws -> [String] {
        let text = try SecondReading.sentenceChecker()
        let block = try LedgerSkill.section(text, from: "Write your report as these lines", to: "Check every point and every position of the range")
        return FlowPlugin.lines(block).filter { !$0.hasPrefix("```") && !$0.hasPrefix("Write your report") && !$0.trimmed.isEmpty }
    }

    @Test func `The sentence checker takes the entries of item 5 in one order`() throws {
        let text = try SecondReading.sentenceChecker()
        let absent = FlowPlugin.missing([
            "Supersedes: names, by its heading, an earlier entry that this entry replaces for one position or point",
            "It is judged against the author's words of the entries whose lines Applied: name it, all of them together, leaving out every entry that a later entry supersedes for that sentence",
            "a later entry supersedes an earlier one for a sentence when its line Supersedes: names the earlier entry by its heading and names that sentence",
            "An entry is among the entries that cannot all be met when it gives the author's words for the sentence and belongs to a group of such entries that no one sentence could all meet, while for each entry of the group a sentence could meet the rest; an entry without the author's words is never in such a group",
            "When an entry that is not among the entries that cannot all be met gives the author's words and the sentence does not do what it asks, item 5 does not hold (finding 5); the note names that request and, when there are any, the headings of the entries that cannot all be met",
            "Otherwise, when some entries cannot all be met, or when any of the entries has no words of the author that say what was asked of the sentence, item 5 cannot be told; the note names the headings of the entries that cannot all be met and of the entries without the author's words, so that the author decides",
            "Otherwise item 5 holds when the sentence does nothing that none of the entries asks, and does not hold (finding 5) when it does",
            "The line then gives one of the three results below as for any sentence: cannot-tell 5 only when no item fails, and a finding lists every item that does not hold, 5 among them when item 5 does not hold; when item 5 cannot be told and another item fails, the line is the finding of the items that fail, and its note also names what the note of item 5 names",
        ], in: text)
        #expect(absent.isEmpty, "flow-sentence-checker lacks \(absent)")
        for old in ["When one of those entries has no words of the author",
                    "if the sentence fails what another of them asks",
                    "When those entries cannot all be met, the author decides: if no item fails",
                    "when another item fails, the line is that finding",
                    "An entry is among the entries that cannot all be met when it belongs to a group of the entries"] {
            #expect(!FlowPlugin.plain(text).contains(FlowPlugin.plain(old)), "flow-sentence-checker still says \(old)")
        }
    }

    @Test func `The agent's example block keeps its lines and gives the three new cases`() throws {
        let block = try Self.agentExampleBlock()
        #expect(block == Self.earlierExamples + Self.newExamples + Self.analogyExample, "the example block is \(block)")
    }

    // spec-example: flow-skills / a superseded entry is left out
    // spec-example: flow-skills / a conflict with a further entry that is not met
    // spec-example: flow-skills / an entry without the author's words while the others conflict
    // spec-example: flow-skills / more than one entry without the author's words
    @Test func `The specification takes the entries of item 5 in the same order`() throws {
        let rule = try SecondReadingFix1.specRequirement("flow-skills", Self.requirement)
        let absent = FlowPlugin.missing([
            "The checker SHALL judge item (5) against the author's words of the entries whose lines Applied: name the sentence, all of them together, and SHALL leave out every entry that a later entry supersedes for that sentence",
            "an earlier entry that the line Supersedes: of a later entry names, by its heading, for that sentence",
            "An entry is among the entries that cannot all be met when it gives the author's words for the sentence and belongs to a group of such entries that no one sentence could all meet, while for each entry of the group a sentence could meet the rest; an entry without the author's words is never in such a group",
            "when an entry that is not among the entries that cannot all be met gives the author's words and the sentence does not do what it asks, item (5) does not hold, and the note names that request and the headings of the entries that cannot all be met, if any",
            "otherwise, when some entries cannot all be met or any entry has no words of the author that say what was asked of the sentence, item (5) cannot be told, and the note names the headings of the entries that cannot all be met and of the entries without the author's words, so that the author decides",
            "otherwise item (5) holds when the sentence does nothing that none of the entries asks, and does not hold when it does",
            "when item (5) cannot be told and another item fails, the note also names what the note of item (5) names",
        ], in: rule)
        #expect(absent.isEmpty, "the specification lacks \(absent)")
        for old in ["When those entries cannot all be met, the checker SHALL give cannot-tell 5 if no item fails",
                    "When one of those entries has no words of the author",
                    "An entry is among the entries that cannot all be met when it belongs to a group of the entries"] {
            #expect(!FlowPlugin.plain(rule).contains(FlowPlugin.plain(old)), "the specification still says \(old)")
        }

        let superseded = try SecondReading.specExample("flow-skills", "a superseded entry is left out")
        #expect(superseded.map { $0.last ?? "" } == [
            "`K4.2 \\| ok`",
            "`K4.2 \\| finding 5 \\| the fare, which 2026-12-02, version 3 leaves out`",
            "`K4.2 \\| cannot-tell 5 \\| conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare)`",
        ], "the example of a superseded entry gives \(superseded.map { $0.last ?? "" })")
        #expect(superseded.map { $0.dropFirst().first ?? "" } == ["`(2026-12-01, version 2) for K4.2`", "`(2026-12-01, version 2) for K4.2`", "none"],
                "the superseded example does not show the line Supersedes: and its absence")

        let unmet = try SecondReading.specExample("flow-skills", "a conflict with a further entry that is not met")
        #expect(unmet.map { $0.last ?? "" } == [
            "`K4.2 \\| finding 5 \\| no departure time, which 2026-12-02, version 3 (2) asks for; conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare)`",
        ], "the example of a conflict with an unmet entry gives \(unmet.map { $0.last ?? "" })")

        let unwordedConflict = try SecondReading.specExample("flow-skills", "an entry without the author's words while the others conflict")
        #expect(unwordedConflict.map { $0.last ?? "" } == [
            "`K4.2 \\| cannot-tell 5 \\| conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare); 2026-12-02, version 3 (2) gives no words of the author for its change`",
        ], "the example of an entry without words among conflicting entries gives \(unwordedConflict.map { $0.last ?? "" })")

        let several = try SecondReading.specExample("flow-skills", "more than one entry without the author's words")
        #expect(several.map { $0.last ?? "" } == [
            "`K4.2 \\| finding 5 \\| no departure time, which 2026-12-02, version 3 (2) asks for`",
            "`K4.2 \\| cannot-tell 5 \\| 2026-12-01, version 2 and 2026-12-02, version 3 give no words of the author for their changes`",
        ], "the example of several entries without words gives \(several.map { $0.last ?? "" })")
    }

    /// A6: a scenario whose Example gives an exact line says that no other item fails.
    @Test func `Scenarios with exact lines say that no other item fails`() throws {
        let rule = try SecondReadingFix1.specRequirement("flow-skills", Self.requirement)
        let absent = FlowPlugin.missing([
            "which hold three points and eleven positions, and in each row of the Example below no item fails but the one its line names",
            "the second asking it to give that ferry's departure time, and no other item fails for K4.2",
            "and K4.2 joins three unrelated statements, and no item other than item 1 fails for K4.2",
            "and the line Supersedes: of the entry 2026-12-03, version 3 names 2026-12-01, version 2 for K4.2, or no entry supersedes it, and no other item fails for K4.2",
        ], in: rule)
        #expect(absent.isEmpty, "the scenarios lack \(absent)")
    }

    /// A1: the format document gives the line one fixed form and an example; flow-revise writes it
    /// only from the author's words and never changes or removes an entry; the summary in
    /// prop-proofread leaves out superseded entries.
    @Test func `A line Supersedes is written only from the author's words`() throws {
        let format = try FlowPlugin.read(repositoryRoot.appendingPathComponent("plugins/flow/docs/FLOW.md"))
        let absentFormat = FlowPlugin.missing([
            "An entry may also carry lines Supersedes:, one for each earlier entry it replaces for one position or point, in the form - Supersedes: (<heading of the earlier entry>) for <position id, or the idea id and the word point>",
            "A line Supersedes: is written only from the author's words: when the author settles a conflict that a sentence check reported, or withdraws a request that an earlier entry recorded",
            "Once completed, an entry is never changed or removed",
            "- Supersedes: (2026-12-01, version 2) for K4.2",
        ], in: format)
        #expect(absentFormat.isEmpty, "the format document lacks \(absentFormat)")
        let revise = try FlowPlugin.read(repositoryRoot.appendingPathComponent("plugins/flow/skills/flow-revise/SKILL.md"))
        let absentRevise = FlowPlugin.missing([
            "When the author's words settle a conflict that a sentence check reported on a position or point, or withdraw a request that an earlier entry recorded, add to the entry one line Supersedes: for each earlier entry so replaced and each position or point",
            "Write it only from the author's words, never from your own reading of which entry should stand",
            "It does not change or remove a completed entry of DECISIONS.md",
        ], in: revise)
        #expect(absentRevise.isEmpty, "flow-revise lacks \(absentRevise)")
        let spec = try SecondReadingFix1.specRequirement("flow-skills", Self.revision)
        let absentSpec = FlowPlugin.missing([
            "flow:flow-revise SHALL record it in the entry that records those words, which for words that ask for no change is a new entry of the current version, by a line Supersedes: that names the earlier entry by its heading and the position or point, written only from the author's words, and SHALL NOT change or remove the earlier entry",
        ], in: spec)
        #expect(absentSpec.isEmpty, "the revision requirement lacks \(absentSpec)")
    }

    // spec-example: flow-skills / a line Supersedes and the words it comes from
    @Test func `The specification shows when a line Supersedes is written`() throws {
        let rows = try SecondReading.specExample("flow-skills", "a line Supersedes and the words it comes from")
        #expect(rows.map { $0.last ?? "" } == ["`- Supersedes: (2026-12-01, version 2) for K4.2`", "`- Supersedes: (2026-12-01, version 2) for K4.2`", "none"],
                "the example of a line Supersedes gives \(rows.map { $0.last ?? "" })")
    }
}
