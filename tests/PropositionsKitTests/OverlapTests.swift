import Foundation
import Testing
@testable import PropositionsKit

/// `propositions overlap` (issue 138).
struct OverlapTests {
    typealias Box = LedgerOrderTests.Box

    static func row(_ id: String, _ location: String, _ text: String, retired: Bool = false) -> String {
        "{\"id\": \"\(id)\", \"text\": \(JSONValue.quoted(text)), \"location\": \"\(location)\"\(retired ? ", \"retired\": {\"reason\": \"x\"}" : "")}\n"
    }

    func run(_ manuscript: String, _ rows: [String], files: [String: String] = [:]) throws -> CommandResult {
        let box = try Box()
        _ = try box.write(manuscript, to: "main.tex")
        for (name, text) in files { _ = try box.write(text, to: name) }
        _ = try box.write(rows.joined(), to: "main.jsonl")
        return PropositionsCLI.run(["overlap", "--jsonl", "main.jsonl", "--tex", "main.tex"], workingDirectory: box.url)
    }

    static let twoSentences = "The map is open. It is also\nclosed. Hence it is constant.\n"

    // spec-example: ledger-overlap / a text that runs into the next sentence
    @Test func `A text that runs into the next sentence is an overlap`() throws {
        let result = try run(Self.twoSentences, [Self.row("a", "main.tex:L1-L2", "The map is open. It is also"),
                                                 Self.row("b", "main.tex:L1-L2", "It is also closed."),
                                                 Self.row("c", "main.tex:L2", "Hence it is constant."),
                                                 Self.row("d", "main.tex:L2", "Hence it is constant.", retired: true)])
        #expect(result == CommandResult(stdout: ["overlap a and b: main.tex:L1: It is also",
                                                 "1 overlap(s) among 3 proposition(s); 0 without a settled place, 0 not found as written"], exitCode: 1))
    }

    @Test func `Texts that follow one another share nothing, and the same text twice does`() throws {
        let rows = [Self.row("a", "main.tex:L1", "The map is open."), Self.row("b", "main.tex:L1-L2", "It is also\nclosed.")]
        #expect(try run(Self.twoSentences, rows).exitCode == 0)
        let twice = try run(Self.twoSentences, rows + [Self.row("e", "main.tex:L1", "The map is open.")])
        #expect(twice.stdout.first == "overlap a and e: main.tex:L1: The map is open.")
        #expect(twice.exitCode == 1)
    }

    // spec-example: ledger-overlap / a sentence with a comment line in it
    @Test func `A comment line inside a sentence hides no overlap`() throws {
        let rows = [Self.row("a", "main.tex:L1-L3", "The map is\nopen."), Self.row("b", "main.tex:L3", "open.")]
        #expect(try run("The map is\n% why\nopen.\n", rows).stdout.first == "overlap a and b: main.tex:L3: open.")
    }

    // spec-example: ledger-overlap / a short text that is repeated
    @Test func `A repeated text is placed by its location, or named in a warning`() throws {
        let manuscript = "This is clear. So we stop.\nOther words.\nThis is clear.\nThis is clear. This is clear.\n"
        let settled = try run(manuscript, [Self.row("a", "main.tex:L1", "This is clear."), Self.row("b", "main.tex:L3", "This is clear."),
                                           Self.row("c", "main.tex:L1", "So we stop.")])
        #expect(settled.exitCode == 0)
        #expect(settled.stdout.count == 1)
        for location in ["main.tex:L4", "main.tex:L2"] {
            let result = try run(manuscript, [Self.row("a", location, "This is clear.")])
            #expect(result.exitCode == 0)
            #expect(result.stdout.first == "[warn] a: its text stands at main.tex:L1, main.tex:L3, main.tex:L4, main.tex:L4, and its location does not settle which")
        }
    }

    @Test func `A repeated text is found where its lines break in another place`() throws {
        let manuscript = "This is clear. So we stop.\n\nWe go on. This is\nclear. Then we end.\n"
        let first = Self.row("a", "main.tex:L1", "This is clear."), second = Self.row("b", "main.tex:L3-L4", "This is clear.")
        #expect(try run(manuscript, [first, second]) == CommandResult(
            stdout: ["0 overlap(s) among 2 proposition(s); 0 without a settled place, 0 not found as written"], exitCode: 0))
        let shared = try run(manuscript, [second, Self.row("c", "main.tex:L3", "We go on. This is")])
        #expect(shared.stdout.first == "overlap c and b: main.tex:L3: This is")
        #expect(shared.exitCode == 1)
    }

    // spec-example: ledger-overlap / the text of a footnote
    @Test func `The text of a footnote may stand beside the sentence that holds it whole`() throws {
        let manuscript = "The effect is large\\footnote{It is small in one group. We return to it.} here.\n"
        let sentence = Self.row("a", "main.tex:L1", "The effect is large\\footnote{It is small in one group. We return to it.} here.")
        #expect(try run(manuscript, [sentence, Self.row("n", "main.tex:L1", "It is small in one group.")]).exitCode == 0)
        #expect(try run(manuscript, [sentence, Self.row("n", "main.tex:L1", "The effect is large")]).exitCode == 1)
        #expect(try run(manuscript, [Self.row("a", "main.tex:L1", "small in one group. We return"), Self.row("n", "main.tex:L1", "It is small in one group.")]).exitCode == 1)
    }

    @Test func `Files of the input tree are compared one by one, and a text not found is said`() throws {
        let result = try run("\\input{part}\nOne sentence here.\n", [Self.row("a", "main.tex:L2", "One sentence here."), Self.row("b", "part.tex:L1", "One sentence here."),
                                                                   Self.row("z", "main.tex:L2", "Not there.")], files: ["part.tex": "One sentence here.\n"])
        #expect(result == CommandResult(stdout: ["[warn] z: its text is not in the manuscript as written, so it was not compared",
                                                 "0 overlap(s) among 2 proposition(s); 0 without a settled place, 1 not found as written"], exitCode: 0))
    }

    @Test func `What cannot be read is refused`() throws {
        #expect(try run("A.\n", ["not json\n"]).exitCode == 2)
        #expect(try run("A.\n", ["{\"id\": \"a\"}\n"]).exitCode == 2)
        #expect(try run("\\input{none}\n", []).exitCode == 2)
        #expect(PropositionsCLI.run(["overlap", "--help"], workingDirectory: repositoryRoot).exitCode == 0)
    }
}
