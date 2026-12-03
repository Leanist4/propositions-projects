import Foundation
import Testing

/// The maintainer's choice of 2026-12-03 for item 5 of the sentence check (#170): when the lines
/// `Applied:` of more than one entry name a sentence, those entries are to be met together; when
/// they cannot all be met, the author decides, and the note names the entries.
struct FlowItem5EveryEntryTests {
    static let conflictLine = "K4.2 | cannot-tell 5 | conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare)"
    static let requirement = "Judging a flow belongs to prop-proofread and is done by agents that can only read"

    @Test func `The sentence checker judges a sentence against every entry that names it`() throws {
        let text = try SecondReading.sentenceChecker()
        let absent = FlowPlugin.missing([
            "When the lines Applied: of more than one entry name the sentence, it is judged against the author's words of all of those entries together",
            "it meets item 5 when it does what each of them asks and does nothing that none of them asks",
            "When those entries cannot all be met, the author decides: if no item fails, the line is cannot-tell 5; if another item fails, the line is that finding",
            "the note names the headings of the entries that cannot all be met",
            "item 5 does not hold (finding 5) if the sentence fails what another of them asks, and otherwise item 5 cannot be told (cannot-tell 5)",
            Self.conflictLine,
        ], in: text)
        #expect(absent.isEmpty, "flow-sentence-checker lacks \(absent)")
        for old in ["it meets item 5 only when it does what each of them asks and no more", "two of them cannot both be met"] {
            #expect(!FlowPlugin.plain(text).contains(FlowPlugin.plain(old)), "flow-sentence-checker still says \(old)")
        }
    }

    // spec-example: flow-skills / two entries that conflict on a sentence
    // spec-example: flow-skills / two entries that agree on a sentence
    // spec-example: flow-skills / a conflict on a sentence that fails another item
    // spec-example: flow-skills / an entry without the author's words among several
    @Test func `The specification's example of conflicting entries is the agent's example`() throws {
        let rule = try SecondReadingFix1.specRequirement("flow-skills", Self.requirement)
        let absent = FlowPlugin.missing([
            "SHALL judge it against the author's words of all of those entries together",
            "SHALL hold item (5) met only when the sentence does what each of them asks and does nothing that none of them asks",
            "When those entries cannot all be met, the checker SHALL give cannot-tell 5 if no item fails and the finding of that item if another item fails",
            "the headings of the entries that cannot all be met",
            "the checker SHALL hold that item (5) does not hold when the sentence fails what another of them asks, and otherwise that item (5) cannot be told",
            "the line SHALL then give one of the three results as for any sentence, so that it gives cannot-tell 5 only when no item fails, and a finding lists every item that does not hold",
            "the second asks K4.2 to give the departure time of the second ferry, and no other item fails for K4.2",
        ], in: rule)
        #expect(absent.isEmpty, "the specification lacks \(absent)")
        for old in ["does what each of them asks and no more", "two of them cannot both be met", "does both and no more",
                    "otherwise the finding of the item that fails",
                    "the checker SHALL give finding 5 when the sentence fails what another of them asks"] {
            #expect(!FlowPlugin.plain(rule).contains(FlowPlugin.plain(old)), "the specification still says \(old)")
        }
        let conflict = try SecondReading.specExample("flow-skills", "two entries that conflict on a sentence")
        let cell = (conflict.last?.last ?? "")
            .replacingOccurrences(of: "\\|", with: "|").replacingOccurrences(of: "`", with: "")
        #expect(conflict.count == 1 && cell == Self.conflictLine, "the specification gives \(cell)")
        #expect(conflict.first?.dropFirst().first == "\"The fare of the second ferry is 40 crowns.\"",
                "the sentence of the conflict example is not a single statement")
        #expect(try SecondReading.sentenceChecker().contains(cell), "the agent's examples do not hold \(cell)")
        let agree = try SecondReading.specExample("flow-skills", "two entries that agree on a sentence")
        #expect(agree.count == 2 && agree.first?.last == "`K4.2 \\| ok`" && (agree.last?.last ?? "").hasPrefix("`K4.2 \\| finding 5 \\|"),
                "the example of agreeing entries does not give ok and then finding 5")
        let failing = try SecondReading.specExample("flow-skills", "a conflict on a sentence that fails another item")
        let line = failing.first?.last ?? ""
        #expect(failing.count == 1 && line.hasPrefix("`K4.2 \\| finding 1 \\|")
                && line.contains("conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare)"),
                "the conflict that fails another item does not give that finding with the entries")
        let unworded = try SecondReading.specExample("flow-skills", "an entry without the author's words among several")
        #expect(unworded.count == 2 && (unworded.first?.last ?? "").hasPrefix("`K4.2 \\| finding 5 \\|")
                && (unworded.last?.last ?? "").hasPrefix("`K4.2 \\| cannot-tell 5 \\|"),
                "the example of an entry without the author's words does not give finding 5 and then cannot-tell 5")
        #expect(unworded.map { $0.last ?? "" } == [
            "`K4.2 \\| finding 5 \\| no departure time, which 2026-12-02, version 3 asks for`",
            "`K4.2 \\| cannot-tell 5 \\| 2026-12-01, version 2 gives no words of the author for its change`",
        ], "the report lines of the example of an entry without the author's words changed")
    }

    /// The change log says what the three files now say of item 5, and lists the two rules of
    /// item 5 that are the coordinator's as readings, with what is not written.
    @Test func `The change log keeps the coordinator's rules of item 5 among the readings`() throws {
        let section = try SecondReadingFix1.release0241()
        let choices = try LedgerSkill.section(section, from: "The maintainer's two further choices of 2026-12-03", to: "What answers the findings of the readers")
        let absentChoices = FlowPlugin.missing([
            "「每一則都要符合」",
            "propositions:flow-sentence-checker and the specification judge the sentence against those entries together: it meets item 5 when it does what each of them asks and nothing that none of them asks",
            "when they cannot all be met the author decides, the line giving cannot-tell 5 if no item fails",
            "the summary of item 5 in propositions:prop-proofread says the same in short, and that entries that cannot all be met give cannot-tell 5 unless another item fails",
        ], in: choices)
        #expect(absentChoices.isEmpty, "the maintainer's choice on item 5 does not say \(absentChoices)")
        #expect(!FlowPlugin.plain(choices).contains(FlowPlugin.plain("names each entry whose Applied: names the sentence")),
                "the choice on item 5 still describes the old summary")
        let readings = try LedgerSkill.section(section, from: "Readings that the records did not settle", to: "### Fixed")
        let absentReadings = FlowPlugin.missing([
            "two rules of item 5 are the coordinator's, not the maintainer's choice",
            "when the entries whose Applied: names a sentence cannot all be met and another item fails, the line is the finding of that item and its note names the entries",
            "when one of several entries has no words of the author, item 5 does not hold if the sentence fails what another of them asks and otherwise cannot be told",
            "how an author's decision on a conflict, or a withdrawn entry, reaches the next check is not written",
        ], in: readings)
        #expect(absentReadings.isEmpty, "the readings do not say \(absentReadings)")
    }
}
