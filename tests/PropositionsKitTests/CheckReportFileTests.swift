import Foundation
import Testing
@testable import PropositionsKit

/// Writing the file of a report, and what the commands that give one share (issue 68).
struct CheckReportFileTests {
    typealias Box = LedgerOrderTests.Box

    private var small: CheckReport { CheckReport(command: "x") }

    @Test func `A report is written with a final newline and takes the place of an earlier one`() throws {
        let box = try Box()
        #expect(small.write(to: "r.json", workingDirectory: box.url) == nil)
        #expect(CheckReport(command: "y").write(to: box.url.path + "/r.json", workingDirectory: box.url) == nil)
        let text = try String(contentsOf: box.url.appendingPathComponent("r.json"), encoding: .utf8)
        #expect(text == CheckReport(command: "y").json.joined(separator: "\n") + "\n")
    }

    @Test func `A report is not written over anything that is not a report`() throws {
        let box = try Box()
        let input = try box.write("", to: "main.tex")
        _ = try box.write("{}\n", to: "other.json")
        try FileManager.default.createSymbolicLink(at: box.url.appendingPathComponent("link.tex"), withDestinationURL: input)
        try FileManager.default.linkItem(at: input, to: box.url.appendingPathComponent("hard.tex"))
        func write(_ path: String) -> String? { small.write(to: path, workingDirectory: box.url, inputs: [input]) }
        for path in ["main.tex", "./main.tex", "link.tex", "hard.tex"] {
            #expect(write(path) == "the report \(path) would be written over a file that the command reads")
        }
        #expect(write("other.json") == "the report other.json is there and is not a report")
        #expect(write(".") == "the report . is there and is not a regular file")
        #expect(write("no/r.json") == "the report no/r.json cannot be written")
        #expect(write("") == "--report names no file")
        #expect(try String(contentsOf: box.url.appendingPathComponent("other.json"), encoding: .utf8) == "{}\n")
        #expect(try Data(contentsOf: input).isEmpty)
        _ = try box.write("", to: "empty.json")
        #expect(write("empty.json") == nil)
    }

    @Test func `A proposition is named by its id, and by its line where the id does not single it out`() {
        #expect(CheckReport.names(of: [(1, "a", false), (2, "b", false), (3, "b", false), (4, nil, false), (5, "", false),
                                       (6, "a", true), (7, "c", true), (9, "d", true), (10, "d", true), (11, "line 7", false)])
            == ["a", "line 2", "line 3", "line 4", "line 5", "line 6", "c", "line 9", "line 10", "line 11"])
    }

    @Test func `A file is read once, and as the tools read it`() throws {
        let box = try Box()
        let url = try box.write("\u{FEFF}one\n", to: "a.tex")
        let files = FilesRead()
        #expect(files.textWithoutMark(url) == (try String(contentsOf: url, encoding: .utf8)))
        #expect(files.text(url) == "\u{FEFF}one\n")
        _ = try box.write("two\n", to: "a.tex")
        #expect(files.text(url) == "\u{FEFF}one\n")
        #expect(files.inputs([("a.tex", url)]) == [.init(path: "a.tex", bytes: Data("\u{FEFF}one\n".utf8))])
        try Data([0x61, 0xFF]).write(to: box.url.appendingPathComponent("b.tex"))
        #expect(files.text(box.url.appendingPathComponent("b.tex")) == nil)
    }
}
