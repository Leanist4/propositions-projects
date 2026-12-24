import Foundation
import Testing
@testable import PropositionsKit

/// A `replaced_by` item that names a proposition of another ledger (issue 133, schema v1.9).
struct ReviseOtherLedgerTests {
    typealias Box = LedgerOrderTests.Box
    typealias Rows = ReviseLedgerTests

    func run(_ arguments: [String], in box: Box) -> CommandResult {
        PropositionsCLI.run(["revise"] + arguments, workingDirectory: box.url)
    }

    /// The main ledger of `ReviseLedgerTests`, and a supplement ledger with `s1` live and `s2` retired.
    func ledgers() throws -> (Box, URL) {
        let box = try Box()
        _ = try box.write(Rows.main, to: "main.tex")
        let main = try box.write(Rows.rows.map { $0 + "\n" }.joined(), to: "main.jsonl")
        _ = try box.write(Rows.row("s1", "supp.tex:L1", "Moved.") + "\n"
            + #"{"id": "s2", "text": "Old.", "location": "supp.tex:L2", "retired": {"since": "2026-11-20", "mechanism": "removed", "match": "exact", "reason": "x"}}"#
            + "\n", to: "supp/supp.jsonl")
        return (box, main)
    }

    static func retire(_ replacement: String) -> [String] {
        ["retire", "--jsonl", "main.jsonl", "--retire", replacement, "--since", "2026-11-23", "--reason", "moved"]
    }

    // spec-example: revise / a retirement names a proposition of another ledger
    @Test func `Retiring a proposition moved to another document records the ledger and the id`() throws {
        let (box, file) = try ledgers()
        let written = run(Self.retire("old=b,supp/supp.jsonl#s1") + ["--write"], in: box)
        #expect(written.stdout.first == "retire old: replaced by b, supp/supp.jsonl#s1")
        #expect(written.exitCode == 0)
        let line = String(decoding: try Data(contentsOf: file), as: UTF8.self).components(separatedBy: "\n")[1]
        #expect(line.hasSuffix(#""replaced_by": ["b", {"ledger": "supp/supp.jsonl", "id": "s1"}]}}"#))
        #expect(run(["check", "--jsonl", "main.jsonl"], in: box)
            == CommandResult(stdout: ["1 replaced, 0 deleted, 0 without replaced_by, 0 problem(s)"], exitCode: 0))
    }

    @Test func `A proposition of another ledger has to be one live line of it`() throws {
        let (box, file) = try ledgers()
        let before = try Data(contentsOf: file)
        for (argument, why) in [("old=supp/supp.jsonl#s2", "is retired"), ("old=supp/supp.jsonl#zz", "is no proposition of that ledger"),
                                ("old=supp/none.jsonl#s1", "is in a ledger that is not there, is no regular file or cannot be opened"),
                                ("old=main.jsonl#b", "names this ledger: write the id alone")] {
            let result = run(Self.retire(argument) + ["--write"], in: box)
            #expect(result.exitCode == 2)
            #expect(result.stderr.first?.contains(why) == true, "\(argument): \(result.stderr)")
        }
        #expect(run(Self.retire("old=/abs/supp.jsonl#s1"), in: box).exitCode == 2)
        #expect(run(Self.retire("old=#s1"), in: box).exitCode == 2)
        #expect(try Data(contentsOf: file) == before)
    }

    // spec-example: revise / why another ledger could not be used
    @Test func `The message says whether the other ledger is missing or cannot be parsed`() throws {
        let (box, _) = try ledgers()
        _ = try box.write("// a comment\n{oops\n", to: "supp/broken.jsonl")
        try Data([0x7B, 0xFF, 0x7D, 0x0A]).write(to: box.url.appendingPathComponent("supp/bytes.jsonl"))
        let locked = try box.write("{}\n", to: "supp/locked.jsonl")
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: locked.path)
        for (ledger, why) in [("supp/none.jsonl", "is in a ledger that is not there, is no regular file or cannot be opened"),
                              ("supp", "is in a ledger that is not there, is no regular file or cannot be opened"),
                              ("supp/locked.jsonl", "is in a ledger that is not there, is no regular file or cannot be opened"),
                              ("supp/broken.jsonl", "is in a ledger that cannot be parsed (invalid JSON on line 2 of that ledger)"),
                              ("supp/bytes.jsonl", "is in a ledger that cannot be parsed (line 1 of that ledger is not UTF-8)")] {
            let result = run(Self.retire("old=\(ledger)#s1"), in: box)
            #expect(result.exitCode == 2)
            #expect(result.stderr.first?.hasSuffix(why) == true, "\(result.stderr)")
        }
    }

    @Test func `Check reads the other ledger, from the original's directory when given a copy`() throws {
        let (box, _) = try ledgers()
        #expect(run(Self.retire("old=supp/supp.jsonl#s1") + ["--write"], in: box).exitCode == 0)
        // The supplement's proposition retired afterwards: the replacement no longer names a live one.
        let supp = box.url.appendingPathComponent("supp/supp.jsonl")
        let text = try String(contentsOf: supp, encoding: .utf8)
        try text.replacingOccurrences(of: #""cites": []}"#, with: #""cites": [], "retired": {"since": "2026-11-23", "mechanism": "removed", "match": "exact", "reason": "y"}}"#)
            .write(to: supp, atomically: true, encoding: .utf8)
        let result = run(["check", "--jsonl", "main.jsonl"], in: box)
        #expect(result.exitCode == 1)
        #expect(result.stdout.first == "line 2: old is replaced by supp/supp.jsonl#s1, which is retired")
        // A copy elsewhere resolves the path from --ledger-dir.
        try text.write(to: supp, atomically: true, encoding: .utf8)
        _ = try box.write(try String(contentsOf: box.url.appendingPathComponent("main.jsonl"), encoding: .utf8), to: "stage/ledger/main.jsonl")
        #expect(run(["check", "--jsonl", "stage/ledger/main.jsonl"], in: box).exitCode == 1)
        #expect(run(["check", "--jsonl", "stage/ledger/main.jsonl", "--ledger-dir", "."], in: box).exitCode == 0)
    }

    @Test func `A hard link of this ledger counts as this ledger, and redirect checks the other ledger`() throws {
        let (box, _) = try ledgers()
        try FileManager.default.linkItem(at: box.url.appendingPathComponent("main.jsonl"), to: box.url.appendingPathComponent("supp/link.jsonl"))
        let linked = run(Self.retire("old=supp/link.jsonl#b"), in: box)
        #expect(linked.exitCode == 2)
        #expect(linked.stderr.first?.contains("names this ledger") == true)
        #expect(run(Self.retire("old=supp/supp.jsonl#s1") + ["--write"], in: box).exitCode == 0)
        try FileManager.default.removeItem(at: box.url.appendingPathComponent("supp/supp.jsonl"))
        let result = run(["redirect", "--jsonl", "main.jsonl", "--tex", "main.tex"], in: box)
        #expect(result.exitCode == 2)
        #expect(result.stderr.first?.contains("run revise check") == true)
    }

    @Test func `Redirect on a staged copy resolves the other ledger from --ledger-dir`() throws {
        let (box, _) = try ledgers()
        #expect(run(Self.retire("old=supp/supp.jsonl#s1") + ["--write"], in: box).exitCode == 0)
        _ = try box.write(try String(contentsOf: box.url.appendingPathComponent("main.jsonl"), encoding: .utf8), to: "stage/ledger/main.jsonl")
        _ = try box.write(Rows.main, to: "stage/main.tex")
        let arguments = ["redirect", "--jsonl", "stage/ledger/main.jsonl", "--tex", "stage/main.tex"]
        #expect(run(arguments, in: box).exitCode == 2)
        let result = run(arguments + ["--ledger-dir", "."], in: box)
        #expect(result.exitCode == 1)
        #expect(result.stdout.contains("drop c: old is replaced only in another ledger (supp/supp.jsonl#s1), which a citation cannot cross"))
    }

    @Test func `Redirect does not judge a retirement nothing cites`() throws {
        let (box, _) = try ledgers()
        // gone2 is cited by d; retire b, which nothing cites, with a replacement in a ledger that is missing.
        _ = try box.write(Rows.rows.map { $0 + "\n" }.joined().replacingOccurrences(of: #""text": "Second.", "location": "main.tex:L2", "cites": []}"#,
            with: #""text": "Second.", "location": "main.tex:L2", "cites": [], "retired": {"since": "2026-11-23", "mechanism": "removed", "match": "exact", "reason": "x", "replaced_by": [{"ledger": "none/none.jsonl", "id": "z"}]}}"#), to: "main.jsonl")
        #expect(run(["redirect", "--jsonl", "main.jsonl", "--tex", "main.tex"], in: box).exitCode != 2)
    }

    @Test func `A symlink to a hard link of this ledger counts as this ledger`() throws {
        let (box, _) = try ledgers()
        let fm = FileManager.default
        try fm.createDirectory(at: box.url.appendingPathComponent("e"), withIntermediateDirectories: true)
        try fm.linkItem(at: box.url.appendingPathComponent("main.jsonl"), to: box.url.appendingPathComponent("e/hl.jsonl"))
        try fm.createSymbolicLink(atPath: box.url.appendingPathComponent("supp/x.jsonl").path, withDestinationPath: "../e/hl.jsonl")
        let result = run(Self.retire("old=supp/x.jsonl#b"), in: box)
        #expect(result.exitCode == 2)
        #expect(result.stderr.first?.contains("names this ledger") == true)
    }

    @Test func `A malformed item is a problem, not an id`() throws {
        let (box, _) = try ledgers()
        _ = try box.write(Rows.row("a", "main.tex:L1", "First.") + "\n"
            + #"{"id": "old", "text": "Gone.", "location": "main.tex:L2", "retired": {"since": "2026-11-23", "mechanism": "removed", "match": "exact", "reason": "x", "replaced_by": [{"ledger": "supp/supp.jsonl", "id": "s1", "extra": 1}]}}"#
            + "\n", to: "main.jsonl")
        let result = run(["check", "--jsonl", "main.jsonl"], in: box)
        #expect(result.exitCode == 1)
        #expect(result.stdout.first?.contains("neither an id nor") == true)
    }

    // spec-example: revise / a stale replacement is repaired
    @Test func `A stale replacement is repaired, and nothing else of the retirement changes`() throws {
        let (box, file) = try ledgers()
        #expect(run(Self.retire("old=supp/supp.jsonl#s1") + ["--write"], in: box).exitCode == 0)
        // The supplement retires s1 later, and holds s3 instead.
        _ = try box.write(#"{"id": "s1", "text": "Moved.", "location": "supp.tex:L1", "retired": {"since": "2026-11-24", "mechanism": "removed", "match": "exact", "reason": "y"}}"#
            + "\n" + Rows.row("s3", "supp.tex:L1", "Moved again.") + "\n", to: "supp/supp.jsonl")
        #expect(run(["check", "--jsonl", "main.jsonl"], in: box).exitCode == 1)
        let before = try String(contentsOf: file, encoding: .utf8)
        let repoint = ["repoint", "--jsonl", "main.jsonl", "--repoint", "old=supp/supp.jsonl#s3"]
        let dry = run(repoint, in: box)
        #expect(dry == CommandResult(stdout: ["repoint old: supp/supp.jsonl#s1 -> supp/supp.jsonl#s3"], exitCode: 1))
        #expect(try String(contentsOf: file, encoding: .utf8) == before)
        #expect(run(repoint + ["--write"], in: box)
            == CommandResult(stdout: ["repoint old: supp/supp.jsonl#s1 -> supp/supp.jsonl#s3", "written: main.jsonl"], exitCode: 0))
        #expect(try String(contentsOf: file, encoding: .utf8) == before.replacingOccurrences(of: #""id": "s1"}]}}"#, with: #""id": "s3"}]}}"#))
        #expect(run(["check", "--jsonl", "main.jsonl"], in: box).exitCode == 0)
        #expect(run(repoint, in: box) == CommandResult(stdout: ["nothing to change"], exitCode: 0))
    }

    @Test func `Repoint reads the other ledger from the directory of the original when given a copy`() throws {
        let (box, _) = try ledgers()
        #expect(run(Self.retire("old=b") + ["--write"], in: box).exitCode == 0)
        _ = try box.write(try String(contentsOf: box.url.appendingPathComponent("main.jsonl"), encoding: .utf8), to: "stage/main.jsonl")
        let repoint = ["repoint", "--jsonl", "stage/main.jsonl", "--repoint", "old=supp/supp.jsonl#s1"]
        #expect(run(repoint, in: box).exitCode == 2)
        #expect(run(repoint + ["--ledger-dir", "."], in: box).exitCode == 1)
    }

    // spec-example: revise / a proposition that replaces another is retired in two steps
    @Test func `A proposition that replaces another is retired in two steps`() throws {
        let (box, file) = try ledgers()
        #expect(run(Self.retire("old=b") + ["--write"], in: box).exitCode == 0)
        let before = try Data(contentsOf: file)
        let refused = run(Self.retire("b=c") + ["--write"], in: box)
        #expect(refused.exitCode == 2 && refused.stderr.first?.hasSuffix("change what replaces it with revise repoint first") == true, "\(refused)")
        #expect(try Data(contentsOf: file) == before)
        #expect(run(["repoint", "--jsonl", "main.jsonl", "--repoint", "old=c", "--write"], in: box).exitCode == 0)
        #expect(run(Self.retire("b=c") + ["--write"], in: box).exitCode == 0)
        #expect(run(["check", "--jsonl", "main.jsonl"], in: box).exitCode == 0)
    }

    // spec-example: revise / what repoint refuses
    @Test(arguments: [
        ("b=a", "b is not retired; use revise retire"),
        ("zz=a", "no proposition zz"),
        ("old=supp/supp.jsonl#s2", "supp/supp.jsonl#s2, named to replace old, is retired"),
        ("old=old", "old cannot replace itself"),
        ("old=gone2", "gone2, named to replace old, is retired"),
        ("list=a", "the retired block of list is not an object; correct it by hand"),
        ("old=", "--repoint old= has an empty id after `=`; write the bare id for a deletion"),
    ])
    func `What repoint refuses`(argument: String, message: String) throws {
        let (box, file) = try ledgers()
        #expect(run(Self.retire("old=b") + ["--retire", "gone2", "--write"], in: box).exitCode == 0)
        try (try Data(contentsOf: file) + Data((#"{"id": "list", "text": "x", "location": "main.tex:L2", "retired": [1]}"# + "\n").utf8)).write(to: file)
        let before = try Data(contentsOf: file)
        let result = run(["repoint", "--jsonl", "main.jsonl", "--repoint", argument, "--write"], in: box)
        #expect(result == CommandResult(stderr: ["error: \(message)"], exitCode: 2))
        #expect(try Data(contentsOf: file) == before)
    }

    @Test func `Repoint writes a list where there was none, or no list, and takes a deletion back`() throws {
        let (box, file) = try ledgers()
        let retired = { (list: String) in
            #"{"id": "old", "text": "Gone.", "location": "main.tex:L2", "retired": {"since": "2026-11-23", "mechanism": "removed", "match": "exact", "reason": "x"\#(list), "ref": "r"}, "note": 1}"# + "\n"
        }
        for (list, shown) in [("", "not recorded"), (#", "replaced_by": "b""#, "not a list"), (#", "replaced_by": []"#, "deleted"),
                              (#", "replaced_by": ["b", 7]"#, "b, not an item")] {
            _ = try box.write(Rows.row("b", "main.tex:L2", "Second.") + "\n" + retired(list), to: "main.jsonl")
            let result = run(["repoint", "--jsonl", "main.jsonl", "--repoint", "old=b", "--write"], in: box)
            #expect(result.exitCode == 0)
            #expect(result.stdout.first == "repoint old: \(shown) -> b")
            let value = try JSONValue.parse(String(contentsOf: file, encoding: .utf8).components(separatedBy: "\n")[1])
            #expect(value["retired"]?["replaced_by"] == .array([.string("b")]) && value["note"] != nil && value["retired"]?["ref"]?.string == "r")
        }
        let deleted = run(["repoint", "--jsonl", "main.jsonl", "--repoint", "old"], in: box)
        #expect(deleted.stdout == ["repoint old: b -> deleted"])
        #expect(run(["repoint", "--jsonl", "main.jsonl"], in: box).stderr == ["error: name at least one retired proposition with --repoint"])
    }

    // spec-example: revise / another ledger that is too large
    @Test func `Another ledger past the size limit is not read`() throws {
        let (box, _) = try ledgers()
        let large = box.url.appendingPathComponent("supp/large.jsonl")
        #expect(FileManager.default.createFile(atPath: large.path, contents: nil))
        let handle = try FileHandle(forWritingTo: large)
        try handle.truncate(atOffset: UInt64(ReviseLedger.OtherLedgers.maximumBytes) + 1)  // a sparse file
        try handle.close()
        let result = run(Self.retire("old=supp/large.jsonl#s1"), in: box)
        #expect(result.exitCode == 2)
        #expect(result.stderr.first?.hasSuffix("is in a ledger larger than 64 MiB, which is not read") == true, "\(result.stderr)")
    }

    // spec-example: revise / a citation is not carried into another ledger
    @Test func `Redirect drops a citation whose replacements are all in another ledger and names them`() throws {
        let (box, _) = try ledgers()
        #expect(run(Self.retire("old=supp/supp.jsonl#s1") + ["--retire", "gone2", "--write"], in: box).exitCode == 0)
        let result = run(["redirect", "--jsonl", "main.jsonl", "--tex", "main.tex"], in: box)
        #expect(result.exitCode == 1)
        #expect(result.stdout.contains("drop c: old is replaced only in another ledger (supp/supp.jsonl#s1), which a citation cannot cross"))
        #expect(result.stdout.contains("drop d: gone2 is retired and has no replacement"))
    }

    @Test func `Redirect keeps the replacements of this ledger and notes the others`() throws {
        let (box, _) = try ledgers()
        #expect(run(Self.retire("old=a,supp/supp.jsonl#s1") + ["--write"], in: box).exitCode == 0)
        let result = run(["redirect", "--jsonl", "main.jsonl", "--tex", "main.tex"], in: box)
        #expect(result.stdout.contains("note d: old is also replaced in another ledger (supp/supp.jsonl#s1), which a citation cannot cross"))
        #expect(result.stdout.contains("redirect d: old -> a"))
    }
}
