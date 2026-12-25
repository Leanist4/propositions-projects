import Foundation
import Testing
@testable import PropositionsKit

/// `propositions revise relocate` (issue 56), and the way it writes a ledger line again.
struct RelocateTests {
    typealias Box = LedgerOrderTests.Box

    static func line(_ id: String, _ location: String, _ text: String) -> String {
        "{\"id\": \"\(id)\", \"text\": \(Revise.quoted(text)), \"location\": \"\(location)\", \"claim_type\": \"claim\"}"
    }

    static let main = "Kept sentence.\n\\input{sections/a}\nNew opening.\nMoved sentence here.\nAlpha beta\n  gamma delta.\nTwice in b? no.\n"
    static let sectionA = "Moved to a.\nTwin.\nTwin.\n"

    func manuscript(_ rows: [String]) throws -> (Box, URL) {
        let box = try Box()
        _ = try box.write(Self.main, to: "main.tex")
        _ = try box.write(Self.sectionA, to: "sections/a.tex")
        return (box, try box.write(rows.map { $0 + "\n" }.joined(), to: "main.jsonl"))
    }

    func run(_ arguments: [String], in box: Box) -> CommandResult {
        PropositionsCLI.run(["revise", "relocate", "--jsonl", "main.jsonl", "--tex", "main.tex"] + arguments, workingDirectory: box.url)
    }

    static let rows = [
        line("k", "main.tex:L1", "Kept sentence."),
        line("b", "L1", "Kept sentence."),
        line("m", "main.tex:L2", "Moved sentence here."),
        line("f", "main.tex:L9", "Moved to a."),
        line("w", "main.tex:L5", "Alpha beta gamma delta."),
        line("t", "main.tex:L3", "Twin."),
        line("x", "main.tex:L7", "Gone from the paper."),
        #"{"id": "r", "text": "Retired.", "location": "L8", "retired": {"since": "2026-01-01", "mechanism": "removed", "match": "absent", "reason": "x"}}"#,
        "// a comment line",
    ]

    // spec-example: revise / each proposition is found in place, moved, rewrapped, ambiguous or missing
    @Test func `A dry run reports where each text now stands and changes nothing`() throws {
        let (box, ledger) = try manuscript(Self.rows)
        let before = try Data(contentsOf: ledger)
        let result = run([], in: box)
        #expect(result.exitCode == 1)
        #expect(result.stdout == [
            "moved m: main.tex:L2 -> main.tex:L4",
            "moved f: main.tex:L9 -> sections/a.tex:L1",
            "rewrapped w: main.tex:L5 -> main.tex:L5-L6",
            "ambiguous t: main.tex:L3; its text stands at sections/a.tex:L2, sections/a.tex:L3",
            "missing x: main.tex:L7",
            "2 in place, 2 moved, 1 rewrapped, 1 ambiguous, 1 missing",
        ])
        #expect(try Data(contentsOf: ledger) == before)
    }

    // spec-example: revise / only the moved and rewrapped lines are written again
    @Test func `Writing changes only the moved and rewrapped lines`() throws {
        let (box, ledger) = try manuscript(Self.rows)
        let result = run(["--write"], in: box)
        #expect(result.exitCode == 1)
        #expect(result.stdout.last == "written: main.jsonl")
        let lines = String(decoding: try Data(contentsOf: ledger), as: UTF8.self).components(separatedBy: "\n")
        var expected = Self.rows
        expected[2] = Self.line("m", "main.tex:L4", "Moved sentence here.")
        expected[3] = Self.line("f", "sections/a.tex:L1", "Moved to a.")
        expected[4] = Self.line("w", "main.tex:L5-L6", "Alpha beta\n  gamma delta.")
        #expect(lines == expected + [""])
        let again = run([], in: box)
        #expect(again.stdout.last == "5 in place, 0 moved, 0 rewrapped, 1 ambiguous, 1 missing")
    }

    @Test func `A ledger whose propositions all stand in place exits with 0`() throws {
        let (box, _) = try manuscript([Self.rows[0], Self.rows[1]])
        #expect(run(["--write"], in: box) == CommandResult(stdout: ["2 in place, 0 moved, 0 rewrapped, 0 ambiguous, 0 missing"], exitCode: 0))
    }

    @Test func `A location in another file is found there first, nearest its line`() throws {
        let (box, _) = try manuscript([Self.line("t", "sections/a.tex:L3", "Twin."), Self.line("u", "sections/a.tex:L1", "Twin.")])
        #expect(run([], in: box).stdout == ["moved u: sections/a.tex:L1 -> sections/a.tex:L2",
                                           "1 in place, 1 moved, 0 rewrapped, 0 ambiguous, 0 missing"])
    }

    @Test(arguments: [
        ([#"{"id": "n", "location": "L1"}"#], "has no text"),
        (["{oops"], "invalid JSON"),
    ])
    func `Refuses a ledger it cannot read`(rows: [String], message: String) throws {
        let (box, ledger) = try manuscript(rows)
        let before = try Data(contentsOf: ledger)
        let result = run(["--write"], in: box)
        #expect(result.exitCode == 2)
        #expect(result.stderr.last?.contains(message) == true)
        #expect(try Data(contentsOf: ledger) == before)
    }

    // spec-example: revise / a line is written again as the Python tools write it
    @Test(.enabled(if: ParityTests.interpreter != nil), arguments: [
        #"{"id":"a","text":"q\"\\\t\u0001é \u007f — “x”","n":[1,-2,1.5,1e-05,true,null],"o":{"k":"v"}}"#,
        #"{"id": "b", "id": "c", "location": "L1", "text": "x"}"#,
        #"{"text":"line\nbreak\r\u000b\f\b"}"#,
        "{}",
    ])
    func `A line is written again as json.dumps writes it`(line: String) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: try #require(ParityTests.interpreter))
        process.arguments = ["-c", "import json,sys; sys.stdout.write(json.dumps(json.loads(sys.stdin.read()), ensure_ascii=False))"]
        let input = Pipe(), output = Pipe()
        process.standardInput = input
        process.standardOutput = output
        try process.run()
        input.fileHandleForWriting.write(Data(line.utf8))
        input.fileHandleForWriting.closeFile()
        let python = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        #expect(Data(Revise.dumps(try JSONValue.parse(line)).utf8) == python)
    }

    // MARK: the first review

    @Test func `Only a whole text outside comments counts, compared as it is written, and a tie is ambiguous`() throws {
        let box = try Box()
        _ = try box.write("A is primeval.\n% A is prime.\nTie.\nX\nTie.\ncafe\u{301} au lait.\n", to: "main.tex")
        let rows = [Self.line("p", "main.tex:L1", "A is prime"), Self.line("t", "main.tex:L4", "Tie."),
                    Self.line("c", "main.tex:L6", "caf\u{E9} au lait.")]
        _ = try box.write(rows.map { $0 + "\n" }.joined(), to: "main.jsonl")
        #expect(run([], in: box).stdout == [
            "missing p: main.tex:L1",
            "ambiguous t: main.tex:L4; its text stands at main.tex:L3, main.tex:L5",
            "missing c: main.tex:L6",
            "0 in place, 0 moved, 0 rewrapped, 1 ambiguous, 2 missing",
        ])
    }

    @Test func `A number keeps the way it was written`() throws {
        #expect(Revise.dumps(try JSONValue.parse(#"{"a": 1.00, "b": -0, "c": 1E2}"#)) == #"{"a": 1.00, "b": -0, "c": 1E2}"#)
    }

    // MARK: a comment line inside a sentence (issue 196)

    static func found(_ manuscript: String, _ rows: [String], write: Bool = false) throws -> (lines: [String], ledger: [String]) {
        let box = try Box()
        _ = try box.write(manuscript, to: "main.tex")
        let ledger = try box.write(rows.map { $0 + "\n" }.joined(), to: "main.jsonl")
        let result = PropositionsCLI.run(["revise", "relocate", "--jsonl", "main.jsonl", "--tex", "main.tex"] + (write ? ["--write"] : []),
                                         workingDirectory: box.url)
        #expect(result.stderr.isEmpty, "\(result.stderr)")
        return (result.stdout, String(decoding: try Data(contentsOf: ledger), as: UTF8.self).components(separatedBy: "\n").dropLast())
    }

    static let commented = "Before it.\nThe sample was large,\n% check the number\nand the effect was small.\nAfter it.\n"

    // spec-example: revise / a comment line between two lines of a sentence
    @Test(arguments: [
        (commented, "main.tex:L2-L4"),
        ("The sample was large,\n% one\n  %% two\n\t%\nand the effect was small.\n", "main.tex:L1-L5"),
        (commented.replacingOccurrences(of: "\n", with: "\r\n"), "main.tex:L2-L4"),
        ("The sample was large,\n% \\% it ends with a backslash \\\nand the effect was small.", "main.tex:L1-L3"),
    ])
    func `A sentence is found across lines that are all comment`(manuscript: String, place: String) throws {
        let here = Self.line("a", place, "The sample was large,\nand the effect was small.")
        #expect(try Self.found(manuscript, [here]).lines == ["1 in place, 0 moved, 0 rewrapped, 0 ambiguous, 0 missing"])
        let rows = [Self.line("a", "main.tex:L9", "The sample was large,\nand the effect was small."),
                    Self.line("b", "main.tex:L9", "The sample was large, and the effect was small.")]
        let (lines, ledger) = try Self.found(manuscript, rows, write: true)
        #expect(lines.prefix(2) == ["moved a: main.tex:L9 -> \(place)", "rewrapped b: main.tex:L9 -> \(place)"])
        #expect(ledger == [here, Self.line("b", place, "The sample was large,\nand the effect was small.")])
    }

    // spec-example: revise / a row that holds the comment line
    @Test func `A text that holds the comment line is found, and kept where the same line stands`() throws {
        let old = "The sample was large,\n% check the number\nand the effect was small."
        for (manuscript, place) in [(Self.commented, "main.tex:L2-L4"), (Self.commented.replacingOccurrences(of: "\n", with: "\r\n"), "main.tex:L2-L4")] {
            #expect(try Self.found(manuscript, [Self.line("a", place, old)]).lines == ["1 in place, 0 moved, 0 rewrapped, 0 ambiguous, 0 missing"])
            #expect(try Self.found(manuscript, [Self.line("a", "L1", old)], write: true).ledger == [Self.line("a", place, old)])
        }
        // The comment was changed or taken out, or the text holds other line ends: the new text has no comment line.
        let plain = "The sample was large,\nand the effect was small."
        for (manuscript, text, place) in [
            (Self.commented.replacingOccurrences(of: "check the", with: "checked the"), old, "main.tex:L2-L4"),
            (Self.commented.replacingOccurrences(of: "% check the number\n", with: ""), old, "main.tex:L2-L3"),
            (Self.commented, old.replacingOccurrences(of: "\n", with: "\r\n"), "main.tex:L2-L4"),
        ] {
            let (lines, ledger) = try Self.found(manuscript, [Self.line("a", "main.tex:L2-L4", text)], write: true)
            #expect(lines.first == "rewrapped a: main.tex:L2-L4 -> \(place)")
            #expect(ledger == [Self.line("a", place, plain)])
        }
    }

    // spec-example: revise / a sentence that stands twice, once with a comment line
    @Test func `Of two places the nearest counts, with a comment line or without`() throws {
        let manuscript = "Now it\nholds.\nx\nx\nNow it\n% why\nholds.\n"
        let text = "Now it\nholds."
        let rows = [Self.line("a", "main.tex:L1-L2", text), Self.line("b", "main.tex:L5-L7", text), Self.line("c", "main.tex:L6", text),
                    Self.line("d", "main.tex:L3", text), Self.line("e", "main.tex:L1", "Now it\n% why\nholds.")]
        #expect(try Self.found(manuscript, rows).lines == [
            "moved c: main.tex:L6 -> main.tex:L5-L7", "ambiguous d: main.tex:L3; its text stands at main.tex:L1-L2, main.tex:L5-L7",
            "moved e: main.tex:L1 -> main.tex:L5-L7", "2 in place, 2 moved, 0 rewrapped, 1 ambiguous, 0 missing"])
    }

    // spec-example: revise / comments the rule does not cover
    @Test func `A comment at the end of a line, a percent sign and a text in a comment are read as before`() throws {
        let manuscript = "It is 5\\% % note\nof all.\n\\% of them\nstay.\n% It is gone.\n% It is\n% gone too.\n"
        let rows = [Self.line("a", "main.tex:L1-L2", "It is 5\\%\nof all."), Self.line("b", "main.tex:L1-L2", "It is 5\\% % note\nof all."),
                    Self.line("c", "main.tex:L3-L4", "\\% of them\nstay."), Self.line("d", "main.tex:L5", "It is gone."),
                    Self.line("e", "main.tex:L6-L7", "It is\n% gone too."), Self.line("f", "main.tex:L5", "% It is gone."),
                    Self.line("g", "main.tex:L4-L5", "stay.\n% It is gone.")]
        #expect(try Self.found(manuscript, rows).lines.last == "1 in place, 0 moved, 0 rewrapped, 0 ambiguous, 6 missing")
    }

    @Test func `The command states its interface`() throws {
        let help = PropositionsCLI.run(["revise", "relocate", "--help"], workingDirectory: repositoryRoot)
        #expect(help.exitCode == 0)
        for word in ["--jsonl", "--tex", "--write", "Exit codes"] { #expect(help.stdout.joined(separator: "\n").contains(word)) }
        #expect(PropositionsCLI.run(["--help"], workingDirectory: repositoryRoot).stdout.joined().contains("revise"))
    }
}
