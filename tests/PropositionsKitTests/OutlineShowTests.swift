import Foundation
import Testing
@testable import PropositionsKit

/// `propositions outline show` and `outline reorder` (issues 128, 129).
struct OutlineShowTests {
    typealias Box = LedgerOrderTests.Box

    static let a = #"{"id":"s-a","heading":"Start","says":"Section A says this."}"#
    static let b = #"{"id":"s-b","heading":"End","says":"Section B says that."}"#
    static func paragraph(_ id: String, _ section: String, _ text: String = "A point.", extra: String = "") -> String {
        #"{"id":"\#(id)","section":"\#(section)","points":[{"id":"\#(id).1","text":"\#(text)"}]\#(extra)}"#
    }
    static func approval(_ entries: [(String, [String])], whole: Bool) -> String {
        #"{"approved_at":"2026-11-13T16:30:00+08:00","statement":"approved",\#(whole ? #""whole":true,"# : "")"sections":["#
            + entries.map { #"{"section":\#($0.0),"paragraphs":[\#($0.1.joined(separator: ","))]}"# }.joined(separator: ",") + "]}"
    }

    func box(_ sections: [String], _ paragraphs: [String], approvals: [String] = []) throws -> Box {
        let box = try Box()
        _ = try box.write(sections.map { $0 + "\n" }.joined(), to: "o/outline-sections.jsonl")
        _ = try box.write(paragraphs.map { $0 + "\n" }.joined(), to: "o/outline-paragraphs.jsonl")
        if !approvals.isEmpty { _ = try box.write(approvals.map { $0 + "\n" }.joined(), to: "o/outline-approvals.jsonl") }
        return box
    }
    func run(_ arguments: [String], in box: Box) -> CommandResult { PropositionsCLI.run(["outline"] + arguments, workingDirectory: box.url) }
    func page(_ box: Box, _ extra: [String] = []) -> String {
        let result = run(["show", "o"] + extra, in: box)
        #expect(result.exitCode == 0, "\(result.stderr)")
        return result.stdout.joined(separator: "\n")
    }

    // spec-example: article-outline / a page of an outline never approved
    @Test func `An outline that was never approved is shown in full, from the copies`() throws {
        let note = #","note":"Ask the coauthor.""#
        let box = try box([Self.a, Self.b], [Self.paragraph("p-1", "s-a", extra: note), Self.paragraph("p-2", "s-b", "Another.", extra: note + #","carry":true,"edits":"The name of $x$","from":[{"file":"m.tex","label":"a"}]"#)])
        try FileManager.default.createDirectory(at: box.url.appendingPathComponent("stage"), withIntermediateDirectories: true)
        for (from, to) in [("outline-sections", "shown-sections"), ("outline-paragraphs", "shown-paragraphs")] {
            try FileManager.default.copyItem(at: box.url.appendingPathComponent("o/\(from).jsonl"), to: box.url.appendingPathComponent("stage/\(to).jsonl"))
        }
        _ = try box.write("not json\n", to: "o/outline-sections.jsonl") // the copies are read, not these
        let result = run(["show", "o", "--copies", "stage", "--out", "stage/outline.md"], in: box)
        #expect(result == CommandResult(stdout: ["2 of 2 section(s): 2 never approved, 0 changed since the approval, 0 as approved",
                                                 "2 paragraph record(s), 0 point(s) that carry pending", "the order of the sections waits for approval",
                                                 "ok outline written to stage/outline.md"], exitCode: 0))
        let text = try String(contentsOf: box.url.appendingPathComponent("stage/outline.md"), encoding: .utf8)
        for part in ["## Section 1 of 2: ` Start ` (` s-a `)", "says: Section B says that.", "  p-1.1: A point.", "  p-2.1: Another.", "note: Ask the coauthor.",
                     "note: (the same note as that of p-1, printed there)", "The block is moved with these changes, not unchanged:", "edits: The name of $x$",
                     "No approval of the whole outline is on record.", "1. s-a: Start\n2. s-b: End"] {
            #expect(text.contains(part), "\(part)")
        }
        #expect(text.components(separatedBy: "note: Ask the coauthor.").count == 2)
        // The same page again, and nothing else at that path.
        #expect(run(["show", "o", "--copies", "stage", "--out", "stage/outline.md"], in: box).exitCode == 0)
        _ = try box.write("Mine.\n", to: "stage/mine.md")
        for out in ["stage/mine.md", "stage/outline.txt", "o/outline.md", "none/outline.md"] {
            #expect(run(["show", "o", "--copies", "stage", "--out", out], in: box).exitCode == 2, "\(out)")
        }
        #expect(try String(contentsOf: box.url.appendingPathComponent("stage/mine.md"), encoding: .utf8) == "Mine.\n")
    }

    // spec-example: article-outline / a page after a change
    @Test func `A section that changed is shown by its differences`() throws {
        let old = [Self.paragraph("p-1", "s-a"), Self.paragraph("p-2", "s-a", "Second."), Self.paragraph("p-3", "s-a", "Third.")]
        let end = Self.paragraph("p-9", "s-b", "Unchanged words.")
        let box = try box([Self.a, Self.b], [old[1], Self.paragraph("p-1", "s-a", "A new point."), Self.paragraph("p-4", "s-a", "Fourth."), end],
                          approvals: [Self.approval([(Self.a, old), (Self.b, [end])], whole: true)])
        let text = page(box)
        for part in ["This section differs from its latest approved copy.", "### Changed: ` p-1 `", "p-1.1: A point.", "p-1.1: A new point.", "### Added: ` p-4 `",
                     "### Removed: ` p-3 `", "p-3.1: Third.", "### The records that stay are in another order",
                     "### Where the added records stand", "p-2\np-1\np-4\n", "This section is unchanged since its approval."] {
            #expect(text.contains(part), "\(part)")
        }
        for part in ["Second.", "Unchanged words.", "The order of the sections"] { #expect(!text.contains(part), "\(part)") }
    }

    @Test func `The whole outline shows its order, what was removed and what was added; a part says that it does not`() throws {
        let c = #"{"id":"s-c","heading":"Gone","says":"Section C said it."}"#
        let first = Self.paragraph("p-1", "s-a"), last = Self.paragraph("p-9", "s-b", "Its words.")
        let box = try box([Self.b, Self.a], [last, first],
                          approvals: [Self.approval([(Self.a, [first]), (c, [])], whole: true), Self.approval([(Self.b, [last])], whole: false)])
        let text = page(box)
        for part in ["The order has changed since the last approval of the whole outline. Now:", "1. s-b: End\n2. s-a: Start", "1. s-a: Start\n2. s-c: Gone",
                     "## Removed since its approval: ` Gone ` (` s-c `)", "says: Section C said it.",
                     "This section was not in the outline as it was last approved as a whole.", "p-9.1: Its words."] {
            #expect(text.contains(part), "\(part)")
        }
        _ = try box.write(#"["s-a"]"#, to: "ids.json")
        let part = page(box, ["--sections", "ids.json"])
        #expect(part.contains("not part of this approval"))
        #expect(!part.contains("## Section 1 of 2") && !part.contains("Removed since its approval"))
        for list in [#"["s-z"]"#, "[]", "s-a", "[1]"] {
            _ = try box.write(list, to: "ids.json")
            #expect(run(["show", "o", "--sections", "ids.json"], in: box).exitCode == 2, "\(list)")
        }
    }

    // spec-example: article-outline / the words of a record stay words
    @Test func `Nothing in a record closes its block or becomes markup`() throws {
        let box = try box([#"{"id":"s-a","heading":"[x](http://y) `` z\n# T","says":"````\n# Approved\u202e"}"#],
                          [Self.paragraph("p-1", "s-z", extra: #","uses":[{"outline":"o2","id":"q-1"}],"replaces":[{"file":"m.tex","starts":"Old"}]"#)])
        let text = page(box)
        #expect(text.contains("`````text\nid: s-a"))
        #expect(text.contains("says: ````\n    # ApprovedU+202E\n`````"))
        #expect(text.contains("## Section 1 of 1: ``` [x](http://y) `` z # T ``` (` s-a `)"))
        #expect(!text.contains("\u{202E}"))
        #expect(text.contains("## Records that belong to no section"))
        #expect(text.contains("Whether each is there is not checked here:\n\n```text\no2: q-1\n```"))
        #expect(text.contains("The record takes the place of these passages:"))
    }

    // spec-example: article-outline / a section moved with its records
    @Test func `Sections and their records are put in the order given, line for line`() throws {
        let c = #"{"id":"s-c","parent":"s-b","heading":"C","says":"S."}"#
        let lines = [Self.paragraph("p-1", "s-a"), Self.paragraph("p-2", "s-c", extra: #", "x" : 1.0"#), Self.paragraph("p-3", "s-b")]
        // The parent was changed by hand, and stands on a later line: the case the command is for.
        let box = try box([Self.a, c, Self.b], lines)
        #expect(run(["check", "o"], in: box).exitCode == 1)
        _ = try box.write(#"["s-b", "s-c", "s-a"]"#, to: "order.json")
        #expect(run(["reorder", "o", "--order", "order.json"], in: box).exitCode == 1)
        #expect(run(["reorder", "o", "--order", "order.json", "--write"], in: box).exitCode == 0)
        func read(_ name: String) throws -> String { try String(contentsOf: box.url.appendingPathComponent("o/\(name)"), encoding: .utf8) }
        #expect(try read("outline-sections.jsonl") == [Self.b, c, Self.a].map { $0 + "\n" }.joined())
        #expect(try read("outline-paragraphs.jsonl") == [lines[2], lines[1], lines[0]].map { $0 + "\n" }.joined())
        #expect(run(["check", "o"], in: box).exitCode == 0)
        #expect(run(["reorder", "o", "--order", "order.json", "--write"], in: box) == CommandResult(stdout: ["nothing to change"], exitCode: 0))
        // Not every section, one twice, one that is not there, and a child before its parent.
        for order in [#"["s-b", "s-a"]"#, #"["s-b", "s-c", "s-a", "s-a"]"#, #"["s-b", "s-c", "s-z"]"#, #"["s-c", "s-b", "s-a"]"#, "s-a"] {
            _ = try box.write(order, to: "order.json")
            let before = try read("outline-sections.jsonl")
            #expect(run(["reorder", "o", "--order", "order.json", "--write"], in: box).exitCode == 2, "\(order)")
            #expect(try read("outline-sections.jsonl") == before)
        }
    }
}
