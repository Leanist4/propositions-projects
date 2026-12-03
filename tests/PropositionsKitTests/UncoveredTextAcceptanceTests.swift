import Foundation
import Testing

/// Round 4 of #170, part C: only the author accepts text that no proposition covers. The article
/// state lists the uncovered runs it did not count and asks the author once; it passes to
/// prop-annotate only the runs the author accepted, and says so; prop-annotate goes on when every
/// uncovered run is one the author accepted in this conversation and stops otherwise, naming the
/// runs not accepted. No file records an acceptance. Written under the maintainer's word of
/// 2026-12-03 「沒問題，照著你的方式改就好」; the rule is the coordinator's reading.
struct UncoveredTextAcceptanceTests {
    static func state() throws -> String {
        try FlowPlugin.read(repositoryRoot.appendingPathComponent("plugins/propositions/docs/skill-setup/article-state.md"))
    }

    @Test func `The article state asks the author and passes only what the author accepted`() throws {
        let state = try Self.state()
        let absent = FlowPlugin.missing([
            "Which runs count is a judgment that decides the state; it accepts nothing",
            "Ask the author once, in one question that lists them all, which of them the author accepts leaving out",
            "only the author accepts, and you never accept one on the author's behalf",
            "Pass these runs to /propositions:prop-annotate when you invoke it, only those the author accepted, and say that the author accepted them in this conversation",
            "No file records the acceptance",
            "The uncovered runs not counted, by location, and which of them the author accepted",
        ], in: state)
        #expect(absent.isEmpty, "article-state.md lacks \(absent)")
        #expect(!FlowPlugin.plain(state).contains(FlowPlugin.plain("as runs already read and accepted")),
                "article-state.md still passes the runs it judged as accepted")
    }

    @Test func `prop-annotate goes on only over runs the author accepted`() throws {
        let annotate = try LedgerSkill.text("prop-annotate")
        let absent = FlowPlugin.missing([
            "If the validator exits non-zero, or any range reports uncovered text that the author has not accepted, **stop**",
            "name each uncovered run the author has not accepted",
            "An uncovered run counts as accepted only when the author accepted leaving it out in this conversation",
            "This skill never accepts one itself",
            "When every uncovered run is one the author accepted, go on",
        ], in: annotate)
        #expect(absent.isEmpty, "prop-annotate lacks \(absent)")
    }

    // spec-example: article-analysis / uncovered runs and the author's answer
    // spec-example: article-construction / uncovered runs at annotation
    @Test func `The specifications say that only the author accepts`() throws {
        let analysis = try SecondReadingFix1.specRequirement("article-analysis", "Coverage is judged from the uncovered text")
        #expect(FlowPlugin.missing([
            "SHALL ask the author once which of them the author accepts leaving out, SHALL NOT accept one on the author's behalf, and SHALL pass to `propositions:prop-annotate` only the runs the author accepted",
        ], in: analysis).isEmpty, "article-analysis does not leave acceptance to the author")
        let construction = try SecondReadingFix1.specRequirement("article-construction", "Annotation starts from a validated, fully covered ledger")
        #expect(FlowPlugin.missing([
            "any range has uncovered text that the author has not accepted in this conversation",
            "Only the author accepts an uncovered run; no skill accepts one on the author's behalf",
        ], in: construction).isEmpty, "article-construction does not stop on runs the author did not accept")
        let answers = try SecondReading.specExample("article-analysis", "uncovered runs and the author's answer")
        #expect(answers.map { $0.last ?? "" } == ["`\\vspace{1em}` and the funding statement", "none", "none"], "\(answers)")
        let annotation = try SecondReading.specExample("article-construction", "uncovered runs at annotation")
        #expect(annotation.map { $0.last ?? "" } == ["goes on", "stops and names the paragraph of Section 2", "stops and names it"], "\(annotation)")
    }
}
