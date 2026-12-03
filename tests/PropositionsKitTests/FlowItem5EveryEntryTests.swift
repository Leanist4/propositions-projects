import Foundation
import Testing

/// The maintainer's choice of 2026-12-03 for item 5 of the sentence check (#170): when the lines
/// `Applied:` of more than one entry name a sentence, each of those entries is to be met, and when
/// two of them cannot both be met the result is `cannot-tell 5`, naming the entries, for the author.
struct FlowItem5EveryEntryTests {
    static let conflictLine = "K4.2 | cannot-tell 5 | conflicting entries: 2026-12-01, version 2 (add the fare); 2026-12-02, version 3 (drop the fare)"

    @Test func `The sentence checker judges a sentence against every entry that names it`() throws {
        let text = try SecondReading.sentenceChecker()
        let absent = FlowPlugin.missing([
            "When the lines Applied: of more than one entry name the sentence, it is judged against the author's words of each of those entries",
            "it meets item 5 only when it does what each of them asks and no more",
            "when two of them cannot both be met, the result is cannot-tell 5",
            "the note names the headings of the entries that conflict, so that the author decides",
            Self.conflictLine,
        ], in: text)
        #expect(absent.isEmpty, "flow-sentence-checker lacks \(absent)")
    }

    // spec-example: flow-skills / two entries that conflict on a sentence
    // spec-example: flow-skills / two entries that agree on a sentence
    @Test func `The specification's example of conflicting entries is the agent's example`() throws {
        let conflict = try SecondReading.specExample("flow-skills", "two entries that conflict on a sentence")
        let cell = (conflict.last?.last ?? "")
            .replacingOccurrences(of: "\\|", with: "|").replacingOccurrences(of: "`", with: "")
        #expect(conflict.count == 1 && cell == Self.conflictLine, "the specification gives \(cell)")
        #expect(try SecondReading.sentenceChecker().contains(cell), "the agent's examples do not hold \(cell)")
        let agree = try SecondReading.specExample("flow-skills", "two entries that agree on a sentence")
        #expect(agree.count == 2 && agree.allSatisfy { ($0.last ?? "").hasPrefix("`K4.2 \\|") },
                "the example of agreeing entries does not give two lines for K4.2")
    }
}
