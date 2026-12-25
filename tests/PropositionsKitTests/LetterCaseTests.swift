import Foundation
import Testing
@testable import PropositionsKit

/// The commands on a manuscript whose `\input{Chapter}` finds `chapter.tex`, on a volume that ignores
/// letter case, and a ledger that writes the file either way (issue 154).
@Suite(.enabled(if: ReadingOrderTests.ignoresCase))
struct LetterCaseTests {
    typealias Box = LedgerOrderTests.Box

    func setUp(_ rows: [String]) throws -> (Box, URL) {
        let box = try Box()
        _ = try box.write("Intro.\n\n\\input{Chapter}\n\nEnd.\n", to: "main.tex")
        _ = try box.write("First.\n\nTwice.\n\nTwice.\n", to: "chapter.tex")
        return (box, try box.write(rows.map { $0 + "\n" }.joined(), to: "main.jsonl"))
    }

    func row(_ id: String, _ location: String, _ text: String, cites: [String] = [], more: String = "") -> String {
        #"{"id": "\#(id)", "text": "\#(text)", "location": "\#(location)", "cites": [\#(cites.map { "\"\($0)\"" }.joined(separator: ", "))]\#(more)}"#
    }

    func run(_ arguments: [String], in box: Box) -> CommandResult {
        PropositionsCLI.run(arguments + ["--jsonl", "main.jsonl", "--tex", "main.tex"], workingDirectory: box.url)
    }

    @Test(arguments: ["Chapter.tex", "chapter.tex"])
    func `Every command that places a location takes either spelling`(file: String) throws {
        let (box, _) = try setUp([row("i", "L1", "Intro."), row("a", "\(file):L1", "First."), row("e", "main.tex:L5", "End.", cites: ["a"])])
        #expect(run(["cite-order"], in: box).exitCode == 0)
        #expect(run(["ledger-order"], in: box) == CommandResult(stdout: ["already in reading order"], exitCode: 0))
        #expect(run(["paragraphs"], in: box).exitCode == 0)
    }

    @Test func `Two spellings of one file are one place and one paragraph`() throws {
        let (box, _) = try setUp([row("a", "Chapter.tex:L1", "First."), row("b", "chapter.tex:L1", "First.")])
        #expect(run(["ledger-order"], in: box).stdout.first == "1 place(s) hold several propositions on the same line, check their order: Chapter.tex:1")
        let paragraphs = try JSONValue.parse(run(["paragraphs"], in: box).stdout.joined(separator: "\n"))
        #expect(paragraphs.array?.count == 1)
    }

    // spec-example: revise / a location in another letter case is written as the tree has it
    @Test func `Relocate writes the tree's own name for the file`() throws {
        let (box, file) = try setUp([row("a", "chapter.tex:L1", "First."), row("t", "chapter.tex:L5", "Twice.")])
        #expect(run(["revise", "relocate", "--write"], in: box).exitCode == 0)
        let ledger = try String(contentsOf: file, encoding: .utf8)
        #expect(ledger.contains(#""location": "Chapter.tex:L1""#) && ledger.contains(#""location": "Chapter.tex:L5""#), "\(ledger)")
        #expect(run(["revise", "relocate"], in: box)
            == CommandResult(stdout: ["2 in place, 0 moved, 0 rewrapped, 0 ambiguous, 0 missing"], exitCode: 0))
    }

    // spec-example: revise / a citation follows a replacement in another letter case
    @Test(arguments: [("Chapter.tex", "chapter.tex"), ("chapter.tex", "Chapter.tex"), ("chapter.tex", "chapter.tex")])
    func `Redirect places a replacement whose file is in another letter case`(replacement: String, citing: String) throws {
        let retired = #", "retired": {"since": "2026-12-24", "mechanism": "removed", "match": "exact", "reason": "x", "replaced_by": ["new"]}"#
        let (box, file) = try setUp([row("old", "L1", "Old.", more: retired), row("new", "\(replacement):L3", "Twice."),
                                     row("before", "\(citing):L1", "First.", cites: ["old"]), row("after", "\(citing):L5", "Twice.", cites: ["old"])])
        let result = run(["revise", "redirect", "--write"], in: box)
        #expect(result.exitCode == 0 && result.stderr.isEmpty, "\(result)")
        #expect(result.stdout.contains("drop before: new, which replaces old, does not come before it"))
        #expect(result.stdout.contains("redirect after: old -> new"))
        #expect(try String(contentsOf: file, encoding: .utf8).contains(#""text": "Twice.", "location": "\#(citing):L5", "cites": ["new"]"#))
    }

    /// The structure fixture with an included file that `\input{Part}` finds as `part.tex`.
    func rewriting() throws -> (WriteRewriteTests, Box) {
        let tests = WriteRewriteTests()
        let box = try tests.setUp()
        try tests.edit(box, "paper/main.tex") { $0.replacingOccurrences(of: "\\end{document}", with: "\\input{Part}\n\\end{document}") }
        _ = try box.write("Part.\n", to: "paper/part.tex")
        return (tests, box)
    }

    // spec-example: write / a rewrite that changes only the letter case of an include
    @Test func `A rewrite that changes only the letter case of an include adds no file`() throws {
        let (tests, box) = try rewriting()
        #expect(tests.run(WriteRewriteTests.prepare, in: box).exitCode == 0)
        try tests.rewrite(box)
        try tests.edit(box, "stage/manuscript/main.tex") { $0.replacingOccurrences(of: "\\input{Part}", with: "\\input{part}") }
        let check = tests.run(["check", "--stage", "stage"], in: box)
        #expect(check.exitCode == 0, "\(check)")
        #expect(tests.run(["commit", "--stage", "stage"], in: box).exitCode == 0)
        #expect(try FileManager.default.contentsOfDirectory(atPath: box.url.appendingPathComponent("paper").path).contains("part.tex"))
    }

    // spec-example: write / a staged file included in another letter case and gone after it was read
    @Test func `A rewrite that includes a staged file in another letter case does not ask the disk for it again`() throws {
        let gone = try WriteRewriteTests().otherCase { stage, _ in try FileManager.default.removeItem(at: stage.appendingPathComponent("part.tex")) }
        #expect(gone.before.isEmpty && gone.after.isEmpty, "\(gone)")
    }

    // spec-example: write / the last proposition is located in another letter case
    @Test func `Prepare places the paragraph after a proposition located in another letter case`() throws {
        let (tests, box) = try rewriting()
        try tests.edit(box, "paper/propositions/main.jsonl") { $0 + row("p", "part.tex:L1", "Part.") + "\n" }
        let prepared = tests.run(WriteParagraphTests.prepare, in: box)
        #expect(prepared.exitCode == 0 && prepared.stdout.first == "the new paragraph goes after line 1 of Part.tex", "\(prepared)")
    }

    // spec-example: write / the first new proposition is located in another letter case
    @Test(arguments: [("Part.tex:L3", 0), ("part.tex:L3", 0), ("part.tex:L1", 1), ("other.tex:L3", 1)])
    func `A paragraph from an outline record takes either spelling of its file`(location: String, code: Int32) throws {
        let (tests, box) = try rewriting()
        let outlined = WriteFromOutlineTests()
        try outlined.outline(in: box)
        try tests.edit(box, "paper/propositions/main.jsonl") { $0 + row("p", "part.tex:L1", "Part.") + "\n" }
        #expect(tests.run(WriteParagraphTests.prepare + ["--outline", "paper/outline", "--outline-paragraph", "p-1"], in: box).exitCode == 0)
        try tests.edit(box, "stage/manuscript/Part.tex") { $0 + "\nThe effect was large.\n" }
        try tests.edit(box, "stage/ledger/main.jsonl") { $0 + WriteParagraphTests.newProposition.replacingOccurrences(of: "main.tex:L32", with: location) + "\n" }
        try tests.edit(box, "stage/ledger/discourse.jsonl") { $0 + #"{"prop_id": "019a3c5e-7a00-7000-8000-00000000000d"}"# + "\n" }
        let check = tests.run(["check", "--stage", "stage"], in: box)
        #expect(check.exitCode == code && check.stdout.contains { $0.contains("does not start in the new lines") } == (code == 1), "\(check)")
    }
}
