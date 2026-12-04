import Foundation
import Testing
@testable import PropositionsKit

/// How the flow commands read the bytes of `FLOW.md` and `SOURCES.md`: versions, a byte order mark,
/// parts that hold nothing, section lines, and names that are not regular files.
struct FlowReadTests {
    static let bom = "\u{FEFF}"
    static let head = FlowCase.head
    static let good = "- K3.1 | claim | The ferry was withdrawn."
    static let inOrder = "flow renumber: version 3, 1 positions, every id is in order"
    static let notVersion = "flow renumber: SOURCES.md:1: the first line is not the version line"
    static let noMapping = "flow renumber-check: no RENUMBER_v<integer>.tsv in the directory"

    static let versionCases: [(text: String, stdout: [String], stderr: [String], exit: Int32)] = [
        ("> version: 3", [inOrder], [], 0),
        ("> version: 999999999999999999", ["flow renumber: version 999999999999999999, 1 positions, every id is in order"], [], 0),
        ("> version: 03", [], [notVersion], 2),
        ("> version: 0", [], [notVersion], 2),
        ("> version: 1000000000000000000", [], [notVersion], 2),
        ("RENUMBER_v04.tsv", [], [noMapping], 2),
        ("RENUMBER_v1.tsv", [], [noMapping], 2),
        ("RENUMBER_v0.tsv", [], [noMapping], 2),
    ]

    // spec-example: flow-renumber / versions as they are and are not written
    @Test(arguments: versionCases.map(\.text))
    func `A version is written in one way`(text: String) throws {
        let row = try #require(Self.versionCases.first { $0.text == text })
        let box = try FlowBox()
        try box.write(FlowCase.text(Self.head + [Self.good]), to: "FLOW.md")
        let result: CommandResult
        if text.hasPrefix("RENUMBER_") {
            try box.write(FlowCase.text(["> version: 3", "# Section 1. Setting", "- K3.1 | new"]), to: "SOURCES.md")
            try box.approve(version: 2)
            try box.write("K3.1\tK3.1\n", to: text)
            result = box.run(["renumber-check", "."])
        } else {
            try box.write(FlowCase.text([text, "# Section 1. Setting", "- K3.1 | new"]), to: "SOURCES.md")
            result = box.run(["renumber", "."])
        }
        #expect(result.stdout == row.stdout)
        #expect(result.stderr == row.stderr)
        #expect(result.exitCode == row.exit)
    }

    @Test func `A version written with a leading zero stops each of the three commands`() throws {
        let box = try FlowBox()
        try box.write(FlowCase.text(Self.head + [Self.good]), to: "FLOW.md")
        try box.write(FlowCase.text(["> version: 03", "# Section 1. Setting", "- K3.1 | new"]), to: "SOURCES.md")
        for command in Self.commands {
            let result = box.run(Self.arguments(command))
            #expect(result.stderr == ["flow \(command): SOURCES.md:1: the first line is not the version line"])
            #expect(result.exitCode == 2)
        }
    }

    static let flowCases: [(name: String, lines: [String], message: String?)] = [
        ("a byte order mark before the title line", [bom + head[0], head[1], head[2], head[3], good],
         "flow renumber: FLOW.md:1: the first line is not the title line"),
        ("a byte order mark before a position line", head + [bom + good], "flow renumber: FLOW.md:5: not a line of the format"),
        ("a content of nothing", head + ["- K3.1 | claim | "], "flow renumber: FLOW.md:5: not a line of the format"),
        ("a content of spaces and a tab", head + ["- K3.1 | claim |   \t"], "flow renumber: FLOW.md:5: not a line of the format"),
        ("a continuation line after a section line", head + [good, "# Section 2. Result", "  the early crossing."],
         "flow renumber: FLOW.md:7: a continuation line that follows no position"),
        ("a continuation line after a blank line", head + [good, "", "  the early crossing."], nil),
        ("a line of three spaces after a section line", head + [good, "# Section 2. Result", "   "], nil),
        ("two continuation lines after a section line", head + [good, "# Section 2. Result", "  the early crossing.", "  the evening crossing."],
         "flow renumber: FLOW.md:7: a continuation line that follows no position"),
        ("a content that begins with a combining character", head + ["- K3.1 | claim | \u{0301}The ferry was withdrawn."], nil),
        ("a source after || and a combining character", head + ["- K3.1 | claim | The ferry was withdrawn. || \u{0301}ledger: 0198f3a2"],
         "flow renumber: FLOW.md:5: a source is written after || on the position line; sources are kept in SOURCES.md"),
    ]

    // spec-example: flow-renumber / a byte order mark, a content that holds nothing and a continuation line after a section line
    @Test(arguments: flowCases.map(\.name))
    func `A byte order mark counts, a content holds something, and a continuation line follows a position`(name: String) throws {
        let row = try #require(Self.flowCases.first { $0.name == name })
        let box = try FlowBox()
        try box.write(FlowCase.text(row.lines), to: "FLOW.md")
        // The sources file of the flow without the change the row makes, and the section line a row adds.
        var sources = ["> version: 3", "# Section 1. Setting", "- K3.1 | new"]
        if row.lines.contains("# Section 2. Result") { sources.append("# Section 2. Result") }
        try box.write(FlowCase.text(sources), to: "SOURCES.md")
        let result = box.run(["renumber", "."])
        if let message = row.message {
            #expect(result.stderr == [message])
            #expect(result.stdout.isEmpty)
            #expect(result.exitCode == 2)
        } else {
            #expect(result.stderr.isEmpty)
            #expect(result.stdout == [Self.inOrder])
            #expect(result.exitCode == 0)
        }
    }

    @Test func `A title, a name and a point that hold only spaces are not lines of the format`() throws {
        for (line, replaced) in [(2, "# Section 1.  "), (3, "## K3  \t"), (4, "> point:  ")] {
            var lines = Self.head + [Self.good]
            lines[line - 1] = replaced
            let box = try FlowBox()
            try box.write(FlowCase.text(lines), to: "FLOW.md")
            try box.write(FlowCase.text(["> version: 3", "# Section 1. Setting", "- K3.1 | new"]), to: "SOURCES.md")
            let result = box.run(["renumber", "."])
            #expect(result.stderr.contains("flow renumber: FLOW.md:\(line): not a line of the format"), "\(replaced)")
            #expect(result.exitCode == 2)
        }
        let box = try FlowBox()
        try box.write(FlowCase.text(["#  : the flow"] + Self.head.dropFirst() + [Self.good]), to: "FLOW.md")
        try box.write(FlowCase.text(["> version: 3", "# Section 1. Setting", "- K3.1 | new"]), to: "SOURCES.md")
        #expect(box.run(["renumber", "."]).stderr == ["flow renumber: FLOW.md:1: the first line is not the title line"])
    }

    // spec-example: flow-renumber / a position line with two problems
    @Test func `A position line with an id that is not well formed and no idea before it is reported for both`() throws {
        let box = try FlowBox()
        try box.write(FlowCase.text([
            "# A ferry study: the flow", "# Section 1. Setting", "- K3b.1 | claim | Early.", "## K3 Why", "> point: P.", "- K3.1 | claim | One.",
        ]), to: "FLOW.md")
        try box.write(FlowCase.text(["> version: 3", "# Section 1. Setting", "- K3.1 | new"]), to: "SOURCES.md")
        let result = box.run(["renumber", "."])
        #expect(result.stderr == [
            "flow renumber: FLOW.md:3: K3b.1 is not a position id",
            "flow renumber: FLOW.md:3: the position K3b.1 stands under no idea",
        ])
        #expect(result.exitCode == 2)
    }

    // spec-example: flow-renumber / an id FLOW.md lacks, written twice
    @Test func `A second source line is reported also for an id FLOW.md lacks`() throws {
        let box = try FlowBox()
        try box.write(FlowCase.text(Self.head + [Self.good]), to: "FLOW.md")
        try box.write(FlowCase.text(["> version: 3", "# Section 1. Setting", "- K3.1 | new", "- K9.9 | new", "- K9.9 | new"]), to: "SOURCES.md")
        let result = box.run(["renumber", "."])
        #expect(result.stderr == [
            "flow renumber: SOURCES.md:4: a source line for K9.9, which FLOW.md lacks",
            "flow renumber: SOURCES.md:5: a source line for K9.9, which FLOW.md lacks",
            "flow renumber: SOURCES.md:5: K9.9 has more than one source line",
        ])
        #expect(result.exitCode == 2)
    }

    static let sourcesBase = ["> version: 3", "# Section 1. Setting", "> note: The harbour record is cited here.", "- K3.1 | new"]
    static let sourcesCases: [(name: String, line: Int, text: String, message: String)] = [
        ("a note of nothing", 3, "> note: ", "flow renumber: SOURCES.md:3: not a line of the format"),
        ("a source line of nothing", 4, "- K3.1 | ", "flow renumber: SOURCES.md:4: not a line of the format"),
        ("a byte order mark before the version line", 1, bom + "> version: 3", notVersion),
    ]

    // spec-example: flow-renumber / a note and a source line that hold nothing, and a byte order mark
    @Test(arguments: sourcesCases.map(\.name))
    func `A note and a source line hold something, and a byte order mark counts in SOURCES.md`(name: String) throws {
        let row = try #require(Self.sourcesCases.first { $0.name == name })
        let box = try FlowBox()
        try box.write(FlowCase.text(Self.head + [Self.good]), to: "FLOW.md")
        var lines = Self.sourcesBase
        lines[row.line - 1] = row.text
        try box.write(FlowCase.text(lines), to: "SOURCES.md")
        let result = box.run(["renumber", "."])
        #expect(result.stderr == [row.message])
        #expect(result.stdout.isEmpty)
        #expect(result.exitCode == 2)
    }

    // spec-example: flow-renumber / the problems of the lines come before the two files are set against each other
    @Test func `The problems of the lines are reported before the two files are set against each other`() throws {
        let box = try FlowBox()
        try box.write(FlowCase.text(Self.head + ["- K3.1 | remark | One.", "- K3.2 | claim | Two."]), to: "FLOW.md")
        try box.write(FlowCase.text(["> version: 3", "# Section 1. Setting", "stray", "- K3.2 | new"]), to: "SOURCES.md")
        let first = box.run(["renumber", "."])
        #expect(first.stderr == [
            "flow renumber: FLOW.md:5: remark is not one of the nine roles",
            "flow renumber: SOURCES.md:3: not a line of the format",
        ])
        #expect(first.exitCode == 2)

        try box.write(FlowCase.text(Self.head + ["- K3.1 | claim | One.", "- K3.2 | claim | Two."]), to: "FLOW.md")
        try box.write(FlowCase.text(["> version: 3", "# Section 1. Setting", "- K3.2 | new"]), to: "SOURCES.md")
        let second = box.run(["renumber", "."])
        #expect(second.stderr == ["flow renumber: SOURCES.md: no source line for K3.1"])
        #expect(second.exitCode == 2)

        try box.write(FlowCase.text(["> version: 3", "# Section 1. Setting", "- K3.2 | new", "- K3.1 | new", "- K9.9 | new"]), to: "SOURCES.md")
        let third = box.run(["renumber", "."])
        #expect(third.stderr == ["flow renumber: SOURCES.md:5: a source line for K9.9, which FLOW.md lacks"])
        #expect(third.exitCode == 2)
    }

    // spec-example: flow-renumber / two section lines that look alike
    @Test func `Two section lines that look alike and differ in their bytes are two lines`() throws {
        let box = try FlowBox()
        var lines = Self.head + [Self.good]
        lines[1] = "# Section 1. Caf\u{00E9}"
        try box.write(FlowCase.text(lines), to: "FLOW.md")
        try box.write(FlowCase.text(["> version: 3", "# Section 1. Cafe\u{0301}", "- K3.1 | new"]), to: "SOURCES.md")
        let result = box.run(["renumber", "."])
        #expect(result.stderr == ["flow renumber: SOURCES.md:2: not the section line FLOW.md has here"])
        #expect(result.exitCode == 2)
        // The same bytes in both files are read.
        try box.write(FlowCase.text(["> version: 3", "# Section 1. Caf\u{00E9}", "- K3.1 | new"]), to: "SOURCES.md")
        #expect(box.run(["renumber", "."]).exitCode == 0)
    }

    static let commands = ["renumber", "renumber-check", "id"]
    static func arguments(_ command: String, _ directory: String = ".") -> [String] {
        command == "id" ? ["id", directory, "K3.1"] : [command, directory]
    }

    static let nameCases = ["a named pipe", "a directory", "through a symbolic link"]

    // spec-example: flow-renumber / names that are not regular files, and a directory that cannot be listed
    @Test(arguments: nameCases)
    func `Only regular files are read, without waiting, and a directory that cannot be listed is not read`(name: String) throws {
        let box = try FlowBox()
        try box.write(FlowCase.text(Self.head + [Self.good]), to: "FLOW.md")
        try box.write(FlowCase.text(["> version: 3", "# Section 1. Setting", "- K3.1 | new"]), to: "SOURCES.md")
        switch name {
        case "a named pipe":
            try FileManager.default.removeItem(atPath: box.path("FLOW.md"))
            try #require(mkfifo(box.path("FLOW.md"), 0o644) == 0)
            for command in Self.commands {
                // No program has opened the pipe: a command that waited on it would not return.
                let result = box.run(Self.arguments(command))
                #expect(result.stderr == ["flow \(command): cannot read FLOW.md"])
                #expect(result.exitCode == 2)
            }
        case "a directory":
            try FileManager.default.removeItem(atPath: box.path("SOURCES.md"))
            try FileManager.default.createDirectory(atPath: box.path("SOURCES.md"), withIntermediateDirectories: false)
            for command in Self.commands {
                let result = box.run(Self.arguments(command))
                #expect(result.stderr == ["flow \(command): cannot read SOURCES.md"])
                #expect(result.exitCode == 2)
            }
        default:
            let link = box.url.appendingPathComponent("link-to-here")
            try FileManager.default.createSymbolicLink(at: link, withDestinationURL: box.url)
            let renumber = box.run(Self.arguments("renumber", "link-to-here"))
            #expect(renumber.stdout == [Self.inOrder])
            #expect(renumber.exitCode == 0)
            let id = box.run(Self.arguments("id", "link-to-here"))
            #expect(id.stdout == ["K3.1 in every version"])
            #expect(id.exitCode == 0)
        }
    }

    // The row of the directory whose names cannot be listed. The permission bits of a directory do
    // not bind every process: where they do not, the test is reported as skipped, not as passed.
    // spec-example: flow-renumber / names that are not regular files, and a directory that cannot be listed
    @Test(.enabled(if: geteuid() != 0, "the permission bits of a directory do not bind this process"))
    func `A directory whose names cannot be listed stops each of the three commands`() throws {
        let box = try FlowBox()
        try box.write(FlowCase.text(Self.head + [Self.good]), to: "FLOW.md")
        try box.write(FlowCase.text(["> version: 3", "# Section 1. Setting", "- K3.1 | new"]), to: "SOURCES.md")
        try FileManager.default.setAttributes([.posixPermissions: 0o300], ofItemAtPath: box.url.path)
        for command in Self.commands {
            let result = box.run(Self.arguments(command))
            #expect(result.stderr == ["flow \(command): cannot list the directory"])
            #expect(result.stdout.isEmpty)
            #expect(result.exitCode == 2)
        }
    }

    @Test func `A directory that cannot be listed is not taken for one without mapping files, whatever the process`() throws {
        // The listing is given by the test, so this runs the same for every process.
        let box = try FlowBox()
        try box.write(FlowCase.text(Self.head + [Self.good]), to: "FLOW.md")
        try box.write(FlowCase.text(["> version: 3", "# Section 1. Setting", "- K3.1 | new"]), to: "SOURCES.md")
        switch FlowDirectory.read(box.url, list: { _ in nil }) {
        case .success: Issue.record("a directory whose names cannot be listed was read")
        case let .failure(failure): #expect(failure.messages == ["cannot list the directory"])
        }
    }
}
