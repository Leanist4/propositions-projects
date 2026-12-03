import Foundation
import Testing

/// Round 4 of #170, after the corrections were checked: two places where two sentences that ship
/// said opposite things (Spectra change idd-170-round4-agreement). Every rule pinned here is the
/// coordinator's reading under the maintainer's word of 2026-12-03 「沒問題，照著你的方式改就好」;
/// none is a choice the maintainer made.
struct FlowRound4AgreementTests {
    static let judgingRequirement = "Judging a flow belongs to prop-proofread and is done by agents that can only read"
    static let approvalRequirement = "Only the author's statement in the current message approves a flow"

    static func absent(_ phrases: [String], _ text: String) -> [String] { FlowPlugin.missing(phrases, in: text) }
    static func says(_ text: String, _ phrase: String) -> Bool { FlowPlugin.plain(text).contains(FlowPlugin.plain(phrase)) }

    /// A value or the list that differs asks for the flow to be shown again; a condition that no
    /// longer holds asks for nothing again. When both happen, the condition decides.
    // spec-example: flow-skills / a condition that no longer holds after the showing
    @Test func `a condition that no longer holds is decided before a value or a list that differs`() throws {
        let rule = try SecondReadingFix1.specRequirement("flow-skills", Self.approvalRequirement)
        #expect(Self.absent([
            "which condition no longer holds, whether or not a value or the list differs",
            "when the four conditions still hold and either value or the list differs from what was shown, it SHALL write no entry, show the flow again and ask again",
        ], rule).isEmpty, "the approval requirement does not say which outcome comes first")
        #expect(!Self.says(rule, "again from it; when either value or the list differs from what was shown"),
                "the approval requirement still acts on a value or the list before the four conditions")

        let approve = try SecondReading.skill("flow-approve")
        #expect(Self.absent([
            "The four conditions come before a value or a list that differs. From the same reading, decide the four conditions of step 3 once more",
            "do not ask again, and do not show the flow again, whether or not a value or the list differs",
            "and decides the four conditions again. When a condition no longer holds it records nothing and does not ask again; otherwise, when either differs from what was shown, it shows the flow again and asks again",
            "When the four conditions still hold, act on what differs. When either value differs from what was shown in step 6, write no entry",
        ], approve).isEmpty, "flow-approve does not decide the four conditions first")
        #expect(!Self.says(approve, "from the records read again, and when either differs from what was shown it shows the flow again"),
                "the guarantees of flow-approve still show the flow again whatever the four conditions are")
        #expect(!Self.says(approve, "again in the directory of the flow. When either value differs from what was shown in step 6"),
                "flow-approve still acts on a changed value before it decides the four conditions")

        // Round 5 fix (X3): the row of a condition that no longer holds moved under a scenario of its own.
        let rows = try SecondReading.specExample("flow-skills", "a condition that no longer holds after the showing")
        #expect(rows.contains(["the two values, and the four conditions hold", "another value of `FLOW.md`, and the third condition no longer holds", "no: says which condition, not shown again"]), "\(rows)")
    }

    /// An appendix that holds no idea gets no reader, in a flow of appendices only as in any other.
    @Test func `a flow of appendices only gets a reader for each appendix that holds an idea`() throws {
        let rule = try SecondReadingFix1.specRequirement("flow-skills", Self.judgingRequirement)
        #expect(Self.says(rule, "one reader is dispatched for each appendix that holds an idea and none for the main sections"),
                "the scenario of a flow of appendices only does not leave out an appendix with no idea")
        #expect(!Self.says(rule, "one reader is dispatched for each appendix and none for the main sections"),
                "the scenario of a flow of appendices only still dispatches a reader for every appendix")
    }
}
