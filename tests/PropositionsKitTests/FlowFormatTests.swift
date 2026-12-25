import Foundation
import Testing
@testable import PropositionsKit

/// How the `propositions flow` commands read `FLOW.md` and `SOURCES.md`: what they take as a line
/// of the format, and what they refuse with its file and line number.
struct FlowFormatTests {
    static let goodLine = "- K3.1 | claim | The ferry was withdrawn."

    /// Line 5 of a flow whose lines 1 to 4 are `FlowCase.head`, or a replacement of line 3 or 4,
    /// with the one message the command prints. No message: the file is read.
    static let lineCases: [(name: String, replaces: Int, line: String, message: String?)] = [
        ("a position line", 5, goodLine, nil),
        ("a third level heading", 5, "### K3.1", "flow renumber: FLOW.md:5: not a line of the format"),
        ("a source after two bars", 5, "- K3.1 | claim | The ferry was withdrawn. || ledger: 0198f3a2",
         "flow renumber: FLOW.md:5: a source is written after || on the position line; sources are kept in SOURCES.md"),
        ("a position id with a lower-case letter", 5, "- K3b.1 | claim | The ferry was withdrawn.",
         "flow renumber: FLOW.md:5: K3b.1 is not a position id"),
        ("a tenth role", 5, "- K3.1 | remark | The ferry was withdrawn.",
         "flow renumber: FLOW.md:5: remark is not one of the nine roles"),
        ("a position line without content", 5, "- K3.1 | claim", "flow renumber: FLOW.md:5: not a line of the format"),
        ("an idea id that begins lower-case", 3, "## k3 Why the timetable changed",
         "flow renumber: FLOW.md:3: k3 is not an idea id"),
        ("a blank line after the idea line", 4, "", "flow renumber: FLOW.md:3: the idea K3 has no point"),
        ("a third function point", 4, "> point: — (function: summary)",
         "flow renumber: FLOW.md:4: — (function: summary) is not one of the two function points"),
    ]

    // spec-example: flow-renumber / lines of FLOW.md and the problem each is reported with
    @Test(arguments: lineCases.map(\.name))
    func `A line of FLOW.md is read or refused with its line number`(name: String) throws {
        let row = try #require(Self.lineCases.first { $0.name == name })
        var lines = FlowCase.head + [Self.goodLine]
        lines[row.replaces - 1] = row.line
        let box = try FlowBox()
        if row.message == nil {
            try box.lay(FlowCase.text(lines), version: 1)
        } else {
            // A sources file that is in the format by itself, so that only FLOW.md is reported.
            try box.write(FlowCase.text(lines), to: "FLOW.md")
            try box.write("> version: 1\n# Section 1. Setting\n", to: "SOURCES.md")
        }
        let before = try box.snapshot()
        let result = box.run(["renumber", "."])
        if let message = row.message {
            #expect(result.stderr == [message])
            #expect(result.stdout.isEmpty)
            #expect(result.exitCode == 2)
        } else {
            #expect(result.stderr.isEmpty)
            #expect(result.stdout == ["flow renumber: version 1, 1 positions, every id is in order"])
            #expect(result.exitCode == 0)
        }
        #expect(try box.snapshot() == before)
    }

    // spec-example: flow-renumber / an id that is not well formed and is carried twice
    @Test func `An id that is not well formed and is carried twice is reported as both`() throws {
        let box = try FlowBox()
        try box.write(FlowCase.text([
            "# A ferry study: the flow",
            "# Section 1. Setting",
            "## K3 Why",
            "> point: P.",
            "- K3b.1 | claim | One.",
            "- K3b.1 | support | Two.",
        ]), to: "FLOW.md")
        try box.write("> version: 1\n# Section 1. Setting\n", to: "SOURCES.md")
        let result = box.run(["renumber", "."])
        #expect(result.stderr == [
            "flow renumber: FLOW.md:5: K3b.1 is not a position id",
            "flow renumber: FLOW.md:6: K3b.1 is not a position id",
            "flow renumber: FLOW.md:6: the position id K3b.1 is already on line 5",
        ])
        #expect(result.exitCode == 2)

        // The same for an idea id.
        try box.write(FlowCase.text([
            "# A ferry study: the flow",
            "# Section 1. Setting",
            "## k3 Why",
            "> point: P.",
            "## k3 Why again",
            "> point: Q.",
        ]), to: "FLOW.md")
        #expect(box.run(["renumber", "."]).stderr == [
            "flow renumber: FLOW.md:3: k3 is not an idea id",
            "flow renumber: FLOW.md:5: k3 is not an idea id",
            "flow renumber: FLOW.md:5: the idea id k3 is already on line 3",
        ])
    }

    // spec-example: flow-renumber / an id carried twice and a position under no idea
    @Test func `An id carried twice and a position under no idea are both reported`() throws {
        let box = try FlowBox()
        try box.write(FlowCase.text([
            "# A ferry study: the flow",
            "# Section 1. Setting",
            "- K3.1 | claim | Early.",
            "## K3 Why",
            "> point: P.",
            "- K3.2 | claim | One.",
            "- K3.2 | support | Two.",
        ]), to: "FLOW.md")
        try box.write("> version: 1\n# Section 1. Setting\n", to: "SOURCES.md")
        let result = box.run(["renumber", "."])
        #expect(result.stderr == [
            "flow renumber: FLOW.md:3: the position K3.1 stands under no idea",
            "flow renumber: FLOW.md:7: the position id K3.2 is already on line 6",
        ])
        #expect(result.stdout.isEmpty)
        #expect(result.exitCode == 2)
    }

    @Test func `An idea id carried twice, a stray point line and a stray continuation line are reported`() throws {
        let box = try FlowBox()
        try box.write(FlowCase.text([
            "# A ferry study: the flow",
            "## K3 Why",
            "> point: P.",
            "  a line that continues nothing",
            "- K3.1 | claim | One.",
            "> point: Q.",
            "## K3 Again",
            "> point: R.",
        ]), to: "FLOW.md")
        try box.write("> version: 1\n- K3.1 | new\n", to: "SOURCES.md")
        let result = box.run(["renumber", "."])
        #expect(result.stderr == [
            "flow renumber: FLOW.md:4: a continuation line that follows no position",
            "flow renumber: FLOW.md:6: a point line that follows no idea line",
            "flow renumber: FLOW.md:7: the idea id K3 is already on line 2",
        ])
        #expect(result.exitCode == 2)
    }

    @Test func `A first line that is not the title line is reported`() throws {
        let box = try FlowBox()
        try box.write("# Section 1. Setting\n", to: "FLOW.md")
        try box.write("> version: 1\n# Section 1. Setting\n", to: "SOURCES.md")
        let result = box.run(["renumber", "."])
        #expect(result.stderr == ["flow renumber: FLOW.md:1: the first line is not the title line"])
        #expect(result.exitCode == 2)
    }

    @Test func `A blank first line is not the title line, and not the version line`() throws {
        let box = try FlowBox()
        try box.write("\n# A ferry study: the flow\n", to: "FLOW.md")
        try box.write("\n> version: 1\n", to: "SOURCES.md")
        let result = box.run(["renumber", "."])
        #expect(result.stderr == [
            "flow renumber: FLOW.md:1: the first line is not the title line",
            "flow renumber: FLOW.md:2: not a line of the format",
            "flow renumber: SOURCES.md:1: the first line is not the version line",
            "flow renumber: SOURCES.md:2: not a line of the format",
        ])
        #expect(result.exitCode == 2)
        try box.write("", to: "FLOW.md")
        try box.write("", to: "SOURCES.md")
        let empty = box.run(["renumber", "."])
        #expect(empty.stderr == [
            "flow renumber: FLOW.md:1: the first line is not the title line",
            "flow renumber: SOURCES.md:1: the first line is not the version line",
        ])
        #expect(empty.exitCode == 2)
    }

    // spec-example: flow-renumber / carriage returns and continuation lines are read
    @Test func `Carriage returns and a continuation line after a blank line are read`() throws {
        let lines = FlowCase.head + [
            "- K3.1 | support | The withdrawal left two crossings a day:",
            "",
            "  the early crossing and the evening crossing.",
            " \t",
            "- K3.2 | claim | The ferry was withdrawn.",
        ]
        let flow = lines.map { $0 + "\r\n" }.joined()
        let box = try FlowBox()
        try box.write(flow, to: "FLOW.md")
        try box.write(FlowCase.sources(for: flow, version: 2, ending: "\r\n"), to: "SOURCES.md")
        let result = box.run(["renumber", "."])
        #expect(result.stderr.isEmpty)
        #expect(result.stdout == ["flow renumber: version 2, 2 positions, every id is in order"])
        #expect(result.exitCode == 0)
    }

    /// The lines of `SOURCES.md` after its first line, against a flow whose positions are K3.1 and
    /// K3.2 under Section 1 and K4.1 under Section 2.
    static let sourceCases: [(name: String, first: String, rest: [String], message: String?)] = [
        ("every source line in its place", "> version: 3",
         ["# Section 1. Setting", "- K3.1 | new", "- K3.2 | new", "# Section 2. Result", "- K4.1 | new"], nil),
        ("a position without a source line", "> version: 3",
         ["# Section 1. Setting", "- K3.1 | new", "# Section 2. Result", "- K4.1 | new"],
         "flow renumber: SOURCES.md: no source line for K3.2"),
        ("two source lines exchanged", "> version: 3",
         ["# Section 1. Setting", "- K3.2 | new", "- K3.1 | new", "# Section 2. Result", "- K4.1 | new"],
         "flow renumber: SOURCES.md:3: the source line of K3.2 is not where FLOW.md has the position"),
        ("a source line under the wrong section", "> version: 3",
         ["# Section 1. Setting", "- K3.1 | new", "- K3.2 | new", "- K4.1 | new", "# Section 2. Result"],
         "flow renumber: SOURCES.md:5: the source line of K4.1 is not where FLOW.md has the position"),
        ("a source line for an id the flow lacks", "> version: 3",
         ["# Section 1. Setting", "- K3.1 | new", "- K3.2 | new", "- K9.9 | new", "# Section 2. Result", "- K4.1 | new"],
         "flow renumber: SOURCES.md:5: a source line for K9.9, which FLOW.md lacks"),
        ("a section line written otherwise", "> version: 3",
         ["# Section 1. The setting", "- K3.1 | new", "- K3.2 | new", "# Section 2. Result", "- K4.1 | new"],
         "flow renumber: SOURCES.md:2: not the section line FLOW.md has here"),
        ("a version that is not digits", "> version: three",
         ["# Section 1. Setting", "- K3.1 | new", "- K3.2 | new", "# Section 2. Result", "- K4.1 | new"],
         "flow renumber: SOURCES.md:1: the first line is not the version line"),
    ]

    static let twoSections = FlowCase.text([
        "# A ferry study: the flow",
        "# Section 1. Setting",
        "## K3 Why the timetable changed",
        "> point: The second ferry was withdrawn.",
        "- K3.1 | question | Why did it change?",
        "- K3.2 | claim | The ferry was withdrawn.",
        "# Section 2. Result",
        "## K4 What replaced it",
        "> point: A bus replaced it.",
        "- K4.1 | claim | A bus replaced it.",
    ])

    // spec-example: flow-renumber / source lines against the positions K3.1, K3.2 under Section 1 and K4.1 under Section 2
    @Test(arguments: sourceCases.map(\.name))
    func `SOURCES.md is read against the positions and section lines of FLOW.md`(name: String) throws {
        let row = try #require(Self.sourceCases.first { $0.name == name })
        let box = try FlowBox()
        try box.write(Self.twoSections, to: "FLOW.md")
        try box.write(FlowCase.text([row.first] + row.rest), to: "SOURCES.md")
        let result = box.run(["renumber", "."])
        if let message = row.message {
            #expect(result.stderr == [message])
            #expect(result.stdout.isEmpty)
            #expect(result.exitCode == 2)
        } else {
            #expect(result.stderr.isEmpty)
            #expect(result.exitCode == 0)
        }
    }

    @Test func `A second source line, a stray note and a line outside the format are reported`() throws {
        let box = try FlowBox()
        try box.write(Self.twoSections, to: "FLOW.md")
        try box.write(FlowCase.text([
            "> version: 3", "> note: before any section", "# Section 1. Setting", "> enters with: nothing",
            "- K3.1 | new", "> hands on: too late", "- K3.2 | new", "sources of K4", "# Section 2. Result", "- K4.1 | new",
        ]), to: "SOURCES.md")
        let own = box.run(["renumber", "."])
        #expect(own.stderr == [
            "flow renumber: SOURCES.md:2: the section note is not directly under a section line",
            "flow renumber: SOURCES.md:6: the section note is not directly under a section line",
            "flow renumber: SOURCES.md:8: not a line of the format",
        ])
        #expect(own.exitCode == 2)

        try box.write(FlowCase.text([
            "> version: 3", "# Section 1. Setting", "- K3.1 | new", "- K3.2 | new", "- K3.1 | manuscript: Section 1",
            "# Section 2. Result", "- K4.1 | new",
        ]), to: "SOURCES.md")
        let twice = box.run(["renumber", "."])
        #expect(twice.stderr == ["flow renumber: SOURCES.md:5: K3.1 has more than one source line"])
        #expect(twice.exitCode == 2)
    }

    /// The lines of `SOURCES.md` after its version line, against the flow `twoSections`, in which
    /// more than one line is out of place, or a section line is missing.
    static let orderCases: [(name: String, rest: [String], messages: [String])] = [
        ("one line far from its place", ["# Section 1. Setting", "# Section 2. Result", "- K3.1 | new", "- K3.2 | new", "- K4.1 | new"],
         ["SOURCES.md:3: not the section line FLOW.md has here"]),
        ("two lines out of place", ["# Section 1. Setting", "- K4.1 | new", "- K3.2 | new", "- K3.1 | new", "# Section 2. Result"],
         ["SOURCES.md:3: the source line of K4.1 is not where FLOW.md has the position",
          "SOURCES.md:4: the source line of K3.2 is not where FLOW.md has the position"]),
        ("the two sections exchanged", ["# Section 2. Result", "- K4.1 | new", "# Section 1. Setting", "- K3.1 | new", "- K3.2 | new"],
         ["SOURCES.md:2: not the section line FLOW.md has here",
          "SOURCES.md:3: the source line of K4.1 is not where FLOW.md has the position"]),
        ("two section lines written otherwise", ["# Section 1. The setting", "- K3.1 | new", "- K3.2 | new", "# Section 2. Results", "- K4.1 | new"],
         ["SOURCES.md:2: not the section line FLOW.md has here", "SOURCES.md:5: not the section line FLOW.md has here"]),
        ("a section line that is missing in the middle", ["# Section 1. Setting", "- K3.1 | new", "- K3.2 | new", "- K4.1 | new"],
         ["SOURCES.md: the section line # Section 2. Result of FLOW.md is missing"]),
        ("a section line written twice, and one missing", ["# Section 2. Result", "- K3.1 | new", "- K3.2 | new", "# Section 2. Result", "- K4.1 | new"],
         ["SOURCES.md:2: not the section line FLOW.md has here"]),
        ("two source lines exchanged, and a section line missing", ["# Section 1. Setting", "- K3.2 | new", "- K3.1 | new", "- K4.1 | new"],
         ["SOURCES.md:3: the source line of K3.2 is not where FLOW.md has the position",
          "SOURCES.md: the section line # Section 2. Result of FLOW.md is missing"]),
    ]

    // spec-example: flow-renumber / lines of SOURCES.md out of place
    @Test(arguments: orderCases.map(\.name))
    func `The fewest lines that have to move are reported, each of them`(name: String) throws {
        let row = try #require(Self.orderCases.first { $0.name == name })
        let box = try FlowBox()
        try box.write(Self.twoSections, to: "FLOW.md")
        try box.write(FlowCase.text(["> version: 3"] + row.rest), to: "SOURCES.md")
        let renumber = box.run(["renumber", "."])
        #expect(renumber == CommandResult(stderr: row.messages.map { "flow renumber: \($0)" }, exitCode: 2))
        let check = box.run(["check", "."])
        #expect(check == CommandResult(stdout: row.messages + ["flow check: \(row.messages.count) problem(s) in the format"], exitCode: 1))
    }

    @Test func `Mending the lines reported leaves the files in the format, and one line moved is one line reported`() throws {
        // Forty source lines; the numbers are places in the flow, the last line first and two more exchanged.
        let ids = (1...40).map { "K3.\($0)" }
        let flow = FlowCase.text(FlowCase.head + ids.map { "- \($0) | claim | The ferry was withdrawn." })
        var order = [40] + Array(1...39)
        order.swapAt(10, 20)
        let box = try FlowBox()
        try box.write(flow, to: "FLOW.md")
        try box.write(FlowCase.text(["> version: 3", "# Section 1. Setting"] + order.map { "- K3.\($0) | new" }), to: "SOURCES.md")
        let result = box.run(["check", "."])
        #expect(result.stdout == [
            "SOURCES.md:3: the source line of K3.40 is not where FLOW.md has the position",
            "SOURCES.md:13: the source line of K3.20 is not where FLOW.md has the position",
            "SOURCES.md:23: the source line of K3.10 is not where FLOW.md has the position",
            "flow check: 3 problem(s) in the format",
        ])
        #expect(result.exitCode == 1)
    }

    @Test func `A flow of many positions in reverse order is read in a short time`() throws {
        let count = 6000
        let flow = FlowCase.text(FlowCase.head + (1...count).map { "- K3.\($0) | claim | A ferry." })
        let box = try FlowBox()
        try box.write(flow, to: "FLOW.md")
        try box.write(FlowCase.text(["> version: 3", "# Section 1. Setting"] + (1...count).reversed().map { "- K3.\($0) | new" }), to: "SOURCES.md")
        let clock = ContinuousClock()
        var result: CommandResult?
        let taken = clock.measure { result = box.run(["check", "."]) }
        // One line stays, the last of the file; the others are out of place.
        #expect(result?.stdout.last == "flow check: \(count - 1) problem(s) in the format")
        #expect(taken < .seconds(30))
    }

    @Test func `A section line the flow repeats is tried at each of its places`() throws {
        let box = try FlowBox()
        try box.write(FlowCase.text(FlowCase.head + ["- K3.1 | claim | One.", "# Section 1. Setting", "## K4 What", "> point: Q.", "- K4.1 | claim | Two."]), to: "FLOW.md")
        try box.write(FlowCase.text(["> version: 3", "- K3.1 | new", "# Section 1. Setting", "- K4.1 | new"]), to: "SOURCES.md")
        #expect(box.run(["check", "."]).stdout == [
            "SOURCES.md: the section line # Section 1. Setting of FLOW.md is missing", "flow check: 1 problem(s) in the format",
        ])
    }

    static let pointCases: [(point: String, other: Bool)] = [
        ("— (function: road map)", false),
        ("— (function: data availability)", false),
        ("The function of the second ferry was to serve the evening.", false),
        ("The timetable is a road map (function: the order of the crossings).", false),
        ("— (function: summary)", true),
        ("— (function: road map) and more", true),
        ("— (function: road map) ", true),
        ("—", true),
        ("- (function: road map)", true),
        ("(function: road map)", true),
    ]

    // spec-example: flow-renumber / points that are and are not one of the two function points
    @Test(arguments: pointCases.map(\.point))
    func `A function point is one of the two of the format document, in every flow command`(point: String) throws {
        let row = try #require(Self.pointCases.first { $0.point == point })
        var lines = FlowCase.head + [Self.goodLine]
        lines[3] = "> point: \(point)"
        let box = try FlowBox()
        try box.lay(FlowCase.text(lines), version: 1)
        let message = "FLOW.md:4: \(point) is not one of the two function points"
        let check = box.run(["check", "."])
        #expect(check.exitCode == (row.other ? 1 : 0))
        #expect(check.stdout.contains(message) == row.other)
        for command in ["renumber", "renumber-check", "id"] {
            let result = box.run(command == "id" ? ["id", ".", "K3.1"] : [command, "."])
            #expect(result.stderr.contains("flow \(command): \(message)") == row.other, "\(command)")
            if row.other { #expect(result.exitCode == 2) }
        }
    }

    @Test func `The other two commands refuse the same file under their own names`() throws {
        var lines = FlowCase.head + [Self.goodLine]
        lines[4] = "### K3.1"
        let box = try FlowBox()
        try box.lay(FlowCase.text(lines), version: 1)
        try box.write("K3.1\tK3.1\n", to: "RENUMBER_v1.tsv")
        try box.write("", to: "APPROVALS.md")
        let check = box.run(["renumber-check", "."])
        #expect(check.stderr == ["flow renumber-check: FLOW.md:5: not a line of the format"])
        #expect(check.exitCode == 2)
        let id = box.run(["id", ".", "K3.1"])
        #expect(id.stderr == ["flow id: FLOW.md:5: not a line of the format"])
        #expect(id.exitCode == 2)
    }
}

/// Refusals and readings the examples of the specification do not name one by one.
struct FlowFormatEdgeTests {
    // spec-example: flow-renumber / a section line with no position after it
    @Test func `A last section line that SOURCES.md ends without is reported`() throws {
        let flow = FlowCase.text(FlowCase.head + ["- K3.1 | claim | The ferry was withdrawn.", "# Appendix A. Proofs"])
        let box = try FlowBox()
        try box.write(flow, to: "FLOW.md")
        try box.write("> version: 1\n# Section 1. Setting\n- K3.1 | new\n", to: "SOURCES.md")
        let result = box.run(["renumber", "."])
        #expect(result.stderr == ["flow renumber: SOURCES.md: the section line # Appendix A. Proofs of FLOW.md is missing"])
        #expect(result.exitCode == 2)
        try box.write("> version: 1\n# Section 1. Setting\n- K3.1 | new\n# Appendix A. Proofs\n", to: "SOURCES.md")
        let read = box.run(["renumber", "."])
        #expect(read.stdout == ["flow renumber: version 1, 1 positions, every id is in order"])
        #expect(read.exitCode == 0)
    }

    @Test func `An appendix line is a section line, and a section line written otherwise is not`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text([
            "# A ferry study: the flow", "# Appendix B. Proofs", "## B2 The derivation", "> point: The sign changes once.",
            "- B2.1 | claim | The sign changes once.",
        ]), version: 1)
        #expect(box.run(["renumber", "."]).exitCode == 0)
        for line in ["# Appendix b. Proofs", "# Appendix B Proofs", "# Section two. Setting", "# Section 2.", "# Notes"] {
            try box.write(FlowCase.text(["# A ferry study: the flow", line]), to: "FLOW.md")
            try box.write("> version: 1\n", to: "SOURCES.md")
            let result = box.run(["renumber", "."])
            #expect(result.stderr == ["flow renumber: FLOW.md:2: not a line of the format"], "\(line)")
        }
    }

    @Test func `A line that is not UTF-8 is a line outside the format, in either file`() throws {
        let box = try FlowBox()
        var flow = Data(FlowCase.text(FlowCase.head).utf8)
        flow.append(contentsOf: [0x2D, 0x20, 0xFF, 0xFE, 0x0A])
        try box.write(flow, to: "FLOW.md")
        var sources = Data("> version: 1\n# Section 1. Setting\n".utf8)
        sources.append(contentsOf: [0xC3, 0x28, 0x0A])
        try box.write(sources, to: "SOURCES.md")
        let result = box.run(["renumber", "."])
        #expect(result.stderr == [
            "flow renumber: FLOW.md:5: not a line of the format",
            "flow renumber: SOURCES.md:3: not a line of the format",
        ])
        #expect(result.exitCode == 2)
    }

    // spec-example: flow-renumber / a source line whose id is not a position id
    @Test func `A source line whose id is not a position id is reported`() throws {
        let box = try FlowBox()
        try box.write(FlowCase.text(FlowCase.head + ["- K3.1 | claim | The ferry was withdrawn."]), to: "FLOW.md")
        try box.write("> version: 1\n# Section 1. Setting\n- K3 | new\n", to: "SOURCES.md")
        let result = box.run(["renumber", "."])
        #expect(result.stderr == ["flow renumber: SOURCES.md:3: K3 is not a position id"])
        #expect(result.exitCode == 2)
    }

    @Test func `A continuation line keeps its line number and its text through a renumbering`() throws {
        // The line after the blank line belongs to the position before it: it is read, an id it
        // names is reported with its own line number, and --write leaves it as written.
        let lines = FlowCase.head + [
            "- K3.4 | support | The withdrawal left two crossings a day:",
            "",
            "  the early crossing, which K3.9 describes.",
            "- K3.9 | claim | The early crossing stayed.",
        ]
        let box = try FlowBox()
        try box.lay(FlowCase.text(lines), version: 1)
        try box.approve(version: 1)
        let result = box.run(["renumber", ".", "--write"])
        #expect(result.exitCode == 0)
        #expect(result.stdout.contains("  FLOW.md:7 names K3.9, which becomes K3.2"))
        #expect(try box.text("FLOW.md") == FlowCase.text(FlowCase.head + [
            "- K3.1 | support | The withdrawal left two crossings a day:",
            "",
            "  the early crossing, which K3.9 describes.",
            "- K3.2 | claim | The early crossing stayed.",
        ]))
    }

    // spec-example: flow-renumber / an empty file
    @Test func `An empty file has no first line of its kind`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: 3)
        let flow = try box.data("FLOW.md")
        try box.write(Data(), to: "FLOW.md")
        #expect(box.run(["renumber", "."]).stderr == ["flow renumber: FLOW.md:1: the first line is not the title line"])
        try box.write(flow, to: "FLOW.md")
        try box.write(Data(), to: "SOURCES.md")
        let result = box.run(["renumber", "."])
        #expect(result.stderr == ["flow renumber: SOURCES.md:1: the first line is not the version line"])
        #expect(result.exitCode == 2)
        #expect(result.stdout.isEmpty)
    }

    // spec-example: flow-renumber / two ids that look alike
    @Test func `Two ids that look alike and have other bytes are not one id`() throws {
        let box = try FlowBox()
        try box.write(FlowCase.text([
            "# A ferry study: the flow", "# Section 1. Setting", "## K3 Why", "> point: P.",
            "- K\u{E9}.1 | claim | One.", "- Ke\u{301}.1 | support | Two.",
        ]), to: "FLOW.md")
        try box.write(FlowCase.text(["> version: 3", "# Section 1. Setting"]), to: "SOURCES.md")
        let result = box.run(["renumber", "."])
        #expect(result.stderr.count == 2)
        #expect(result.stderr.allSatisfy { $0.hasSuffix("is not a position id") }, "\(result.stderr)")
    }
}
