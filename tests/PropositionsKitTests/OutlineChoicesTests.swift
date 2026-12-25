import Foundation
import Testing
@testable import PropositionsKit

/// Paragraphs of which only some will stay (issue 99): `outline-choices.jsonl`.
struct OutlineChoicesTests {
    typealias Box = LedgerOrderTests.Box

    static func section(_ id: String) -> String { #"{"id":"\#(id)","heading":"H","says":"It says so."}"# }
    static func paragraph(_ id: String, _ section: String, _ extra: String = "") -> String {
        #"{"id":"\#(id)","section":"\#(section)","points":[{"id":"\#(id).1","text":"It is so."}]\#(extra)}"#
    }
    static let sections = [section("s-a"), section("s-b")]
    /// `p-2` in the first section and `p-3` in the second are two places for one paragraph.
    static let paragraphs = [paragraph("p-1", "s-a"), paragraph("p-2", "s-a"), paragraph("p-3", "s-b"), paragraph("p-4", "s-b")]
    static func group(_ chosen: Int? = nil, _ options: String = #"[["p-2"],["p-3"]]"#) -> String {
        #"{"id":"g-1","options":\#(options)\#(chosen.map { ",\"chosen\":\($0)" } ?? "")}"#
    }
    static func outline(_ choices: [String], paragraphs: [String] = paragraphs, approvals: [String]? = nil) -> Outline {
        Outline(sections: sections.joined(separator: "\n"), paragraphs: paragraphs.joined(separator: "\n"),
                approvals: approvals?.joined(separator: "\n"), choices: choices.joined(separator: "\n"))
    }
    /// An approval of the sections `ids` with the groups `choices`.
    static func approval(_ ids: [String], _ choices: [String], whole: Bool = false) -> String {
        let entries = ids.map { id in
            "{\"section\":\(section(id)),\"paragraphs\":[\(paragraphs.filter { $0.contains("\"section\":\"\(id)\"") }.joined(separator: ","))]}"
        }
        return "{\"approved_at\":\"2026-12-25T16:30:00+08:00\",\"statement\":\"I approve.\",\"sections\":[\(entries.joined(separator: ","))]"
            + (choices.isEmpty ? "" : ",\"choices\":[\(choices.joined(separator: ","))]") + (whole ? ",\"whole\":true}" : "}")
    }
    static func write(_ outline: (choices: [String], approvals: [String]), to box: Box) throws -> URL {
        _ = try box.write(sections.map { $0 + "\n" }.joined(), to: "o/outline-sections.jsonl")
        _ = try box.write(paragraphs.map { $0 + "\n" }.joined(), to: "o/outline-paragraphs.jsonl")
        if !outline.choices.isEmpty { _ = try box.write(outline.choices.map { $0 + "\n" }.joined(), to: "o/outline-choices.jsonl") }
        if !outline.approvals.isEmpty { _ = try box.write(outline.approvals.map { $0 + "\n" }.joined(), to: "o/outline-approvals.jsonl") }
        return box.url.appendingPathComponent("o")
    }

    // spec-example: article-outline / what a group of choices may hold
    @Test func `What a group of choices may hold`() throws {
        let shape = "options is not a list of two or more options, each a list of one or more paragraph ids"
        let number = "chosen is not the number of one of the options, counted from 1"
        for (line, expected) in [(Self.group(), nil), (Self.group(2), nil), (Self.group(nil, #"[["p-1","p-2"],["p-3"]]"#), nil),
                                 (Self.group(3), number), (Self.group(0), number),
                                 (Self.group(nil, #"[["p-2"]]"#), shape), (Self.group(nil, #"[["p-2"],[]]"#), shape), (Self.group(nil, #"["p-2","p-3"]"#), shape),
                                 (#"{"options":[["p-2"],["p-3"]]}"#, "a group has no id"),
                                 (Self.group(nil, #"[["p-2"],["p-9"]]"#), #"an option names "p-9", which is no paragraph record"#),
                                 (Self.group(nil, #"[["p-2"],["p-3","p-2"]]"#), #""p-2" is named"#),
                                 (#"{"id":"g-1","options":[["p-2"],["p-3"]],"chosen":1,"chosen":2}"#, "chosen"),
                                 ] as [(String, String?)] {
            let box = try Box()
            let directory = try Self.write(([line], []), to: box)
            let found = OutlineCheck.findings(try Outline(directory: directory))
            #expect(expected.map { text in found.contains { $0.contains(text) } } ?? found.isEmpty, "\(line) → \(found)")
            // The command of the skill, on a machine that has jq, finds the same.
            guard OutlineActionCommands.available else { continue }
            let command = try OutlineActionCommands.choiceCheck(in: directory)
            #expect(expected.map { text in command.contains { $0.contains(text) } } ?? (command == ["ok choices: 1 groups"]), "\(line) → \(command)")
        }
        let left = Self.paragraphs.map { $0.replacingOccurrences(of: #""id":"p-3","#, with: #""id":"p-3","dropped":"cut","#) }
        #expect(OutlineCheck.findings(Self.outline([Self.group()], paragraphs: left)).contains { $0.contains(#"an option names "p-3", which carries dropped"#) })
        #expect(OutlineCheck.findings(Self.outline([Self.group(), Self.group(nil, #"[["p-1"],["p-4"]]"#)])).contains { $0.contains("is on lines 1, 2") })
    }

    // spec-example: article-outline / a record relies on a paragraph that may not stay
    @Test func `A record relies on a paragraph that may not stay`() {
        func findings(_ user: String, _ id: String, _ choice: Int?, _ extra: String = "") -> [String] {
            let lines = Self.paragraphs.map { $0.contains("\"id\":\"\(user)\",") ? String($0.dropLast()) + ",\"uses\":[\"\(id)\"]\(extra)}" : $0 }
            return OutlineCheck.findings(Self.outline([Self.group(choice)], paragraphs: lines))
        }
        #expect(findings("p-4", "p-2", nil).isEmpty)
        #expect(findings("p-4", "p-2.1", 1).isEmpty)
        #expect(findings("p-4", "p-2.1", 2).contains { $0.contains(#"uses names "p-2.1", which is in an option that was not chosen"#) })
        #expect(findings("p-3", "p-2", nil).contains { $0.contains("which is in another option of the same group") })
    }

    /// The same promise can be planned in both places; it is opened once in the article.
    // spec-example: article-outline / two options plan the same commitment
    @Test func `Two options plan the same commitment`() {
        let opens = #","opens":[{"id":"c-1","kind":"aim"}]"#
        func outline(_ choices: [String], _ first: String = opens, _ second: String = opens) -> [String] {
            let lines = [Self.paragraph("p-1", "s-a"), Self.paragraph("p-2", "s-a", first), Self.paragraph("p-3", "s-b", second),
                         Self.paragraph("p-4", "s-b", #","discharges":["c-1"]"#)]
            return OutlineCheck.findings(Self.outline(choices, paragraphs: lines))
        }
        #expect(outline([Self.group()]).isEmpty)
        #expect(outline([Self.group(1)]).isEmpty)
        #expect(outline([]).contains { $0.contains("is opened more than once") })
        #expect(outline([Self.group(2)], opens, "").contains { $0.contains("discharges names") })
        // A discharge in one option does not rest on an opening that only the other option has.
        let closes = #","discharges":["c-1"]"#
        #expect(outline([Self.group()], opens, closes).contains { $0.contains("which only a record in another option of the same group opens") })
        #expect(outline([], opens, closes).isEmpty)
    }

    // spec-example: article-outline / sections with options are put in another order
    @Test func `Sections with options are put in another order`() throws {
        let box = try Box()
        let opens = #","opens":[{"id":"c-1","kind":"aim"}]"#
        let directory = try Self.write(([Self.group()], []), to: box)
        let lines = [Self.paragraph("p-1", "s-a"), Self.paragraph("p-2", "s-a", opens), Self.paragraph("p-3", "s-b", opens), Self.paragraph("p-4", "s-b")]
        _ = try box.write(lines.map { $0 + "\n" }.joined(), to: "o/outline-paragraphs.jsonl")
        _ = try box.write(#"["s-b", "s-a"]"#, to: "order.json")
        let result = PropositionsCLI.run(["outline", "reorder", "o", "--order", "order.json", "--write"], workingDirectory: box.url)
        #expect(result.exitCode == 0, "\(result)")
        #expect(OutlineCheck.findings(try Outline(directory: directory)).isEmpty)
    }

    // spec-example: article-outline / an approval covers the options
    @Test func `An approval covers the options`() throws {
        // Approved with the group open: choosing changes nothing that was approved.
        for (approved, now, stands) in [([Self.group()], [Self.group()], true), ([Self.group()], [Self.group(2)], true),
                                        ([Self.group(1)], [Self.group(1)], true), ([Self.group(1)], [Self.group(2)], false),
                                        ([Self.group(1)], [Self.group()], false), ([], [Self.group()], false), ([Self.group()], [], false),
                                        ([Self.group()], [Self.group(nil, #"[["p-2"],["p-3","p-4"]]"#)], false)] {
            let box = try Box()
            let directory = try Self.write((now, [Self.approval(["s-a", "s-b"], approved, whole: true)]), to: box)
            let outline = try Outline(directory: directory)
            #expect(OutlineCheck.findings(outline).isEmpty)
            let lines = try OutlineStatus.lines(outline)
            let expected = stands ? "stands as approved" : "differs from its latest approved copy"
            #expect(lines.prefix(2) == ["\"s-a\"\t\(expected)", "\"s-b\"\t\(expected)"], "\(approved) → \(now): \(lines)")
            guard OutlineActionCommands.available else { continue }
            #expect(try OutlineActionCommands.status(in: directory) == lines)
            let differences = try OutlineActionCommands.differences(in: directory)
            #expect(differences.last == "ok differences listed")
            #expect(differences.contains { $0.hasPrefix("\"s-a\"\tchoices\tapproved ") } == !stands, "\(differences)")
        }
    }

    /// A group that names no paragraph of a section does not concern it.
    // spec-example: article-outline / a group in another section
    @Test func `A group in another section`() throws {
        let sections = Self.sections + [Self.section("s-c")]
        let copy = "{\"section\":\(Self.section("s-c")),\"paragraphs\":[]}"
        let approval = "{\"approved_at\":\"2026-12-25T16:30:00+08:00\",\"statement\":\"Yes.\",\"sections\":[\(copy)]}"
        let outline = Outline(sections: sections.joined(separator: "\n"), paragraphs: Self.paragraphs.joined(separator: "\n"),
                              approvals: approval, choices: Self.group())
        let lines = try OutlineStatus.lines(outline)
        #expect(lines[2] == "\"s-c\"\tstands as approved")
        #expect(lines.suffix(2) == ["groups that wait for a choice\t1\t[\"g-1\"]", "ok status"])
    }

    // spec-example: article-outline / sections that share a group are approved together
    @Test func `Sections that share a group are approved together`() throws {
        guard OutlineActionCommands.available else { return }
        for (choice, ids, recorded) in [(nil, ["s-a"], false), (nil, nil, true), (1, ["s-a"], true)] as [(Int?, [String]?, Bool)] {
            let box = try Box()
            let directory = try Self.write(([Self.group(choice)], []), to: box)
            let stage = box.url.appendingPathComponent("stage")
            try FileManager.default.createDirectory(at: stage, withIntermediateDirectories: true)
            let out = try OutlineActionCommands.approve(ids, statement: "I approve.", stage: stage, in: directory)
            #expect((out.last == "ok approval appended") == recorded, "\(out)")
            let outline = try Outline(directory: directory)
            #expect(outline.approvals?.count == (recorded ? 1 : nil))
            guard recorded else { continue }
            #expect(OutlineCheck.findings(outline).isEmpty)
            #expect(outline.approvals?[0].value?["choices"]?.array?.count == 1)
            #expect(try OutlineStatus.lines(outline)[0] == "\"s-a\"\tstands as approved")
        }
    }

    /// `outline check` and `status` on an outline without the fourth file are what they were.
    // spec-example: article-outline / an outline without choices
    @Test func `An outline without choices`() throws {
        let box = try Box()
        let directory = try Self.write(([], [Self.approval(["s-a", "s-b"], [], whole: true)]), to: box)
        let outline = try Outline(directory: directory)
        #expect(outline.choices == nil)
        #expect(OutlineCheck.findings(outline).isEmpty)
        #expect(try OutlineStatus.lines(outline).prefix(3) == ["\"s-a\"\tstands as approved", "\"s-b\"\tstands as approved", "order of sections\tstands as approved"])
        // A file that is there and cannot be read is not an outline without choices.
        try FileManager.default.createDirectory(at: directory.appendingPathComponent("outline-choices.jsonl"), withIntermediateDirectories: true)
        #expect(PropositionsCLI.run(["outline", "status", "o"], workingDirectory: box.url)
            == CommandResult(stderr: ["outline status: cannot read outline-choices.jsonl in o"], exitCode: 2))
    }

    // spec-example: article-outline / the number of paragraphs while a choice is open
    @Test func `The number of paragraphs while a choice is open`() throws {
        func rows(_ group: String) throws -> [String] {
            let outline = Self.outline([group])
            return OutlineLength.render(outline: outline, article: nil, words: [:], done: [:], counted: true, unplaced: 0).prefix(2).map { String($0) }
        }
        #expect(try rows(Self.group()) == ["\"s-a\"\tmain\ttarget -\twritten 0\t0 of 1 to 2 record(s)", "\"s-b\"\tmain\ttarget -\twritten 0\t0 of 1 to 2 record(s)"])
        #expect(try rows(Self.group(1)) == ["\"s-a\"\tmain\ttarget -\twritten 0\t0 of 2 record(s)", "\"s-b\"\tmain\ttarget -\twritten 0\t0 of 1 record(s)"])
        // Two versions of one paragraph in one section are one record either way.
        #expect(try rows(Self.group(nil, #"[["p-1"],["p-2"]]"#)) == ["\"s-a\"\tmain\ttarget -\twritten 0\t0 of 1 record(s)", "\"s-b\"\tmain\ttarget -\twritten 0\t0 of 2 record(s)"])
    }

    // spec-example: article-outline / a page with a group of choices
    @Test func `A page with a group of choices`() throws {
        let open = try OutlineShow.page(Self.outline([Self.group()]), ids: ["s-a"])
        #expect(open.text.contains("g-1: the author has not chosen yet\n  option 1: p-2\n  option 2: p-3"))
        #expect(open.text.contains("This record is in option 1 of 2 in the group ` g-1 `. The author has not chosen yet"))
        #expect(open.text.contains("These groups wait for a choice and have a paragraph in a section that is not on this page."))
        #expect(open.summary.contains("1 group(s) of paragraphs of which only some will stay, 1 waiting for a choice"))
        let chosen = try OutlineShow.page(Self.outline([Self.group(2)]), ids: nil)
        #expect(chosen.text.contains("This record is in option 1 of 2 in the group ` g-1 `, which was not chosen: it is not in the article."))
        #expect(!chosen.text.contains("These groups wait for a choice"))
        let changed = try OutlineShow.page(Self.outline([Self.group(2)], approvals: [Self.approval(["s-a", "s-b"], [Self.group(1)], whole: true)]), ids: nil)
        #expect(changed.text.contains("### The groups of paragraphs of which only some will stay were changed"))
        // The paragraphs a new or changed group names are printed, also when their records did not change.
        #expect(changed.text.contains("### Not changed, and in a group now: ` p-2 `"))
        #expect(changed.text.contains("This record is in option 1 of 2 in the group ` g-1 `, which was not chosen: it is not in the article."))
        #expect(!changed.text.contains("### Not changed, and in a group now: ` p-1 `"))
    }
}
