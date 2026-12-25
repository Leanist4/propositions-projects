import Foundation
import Testing
@testable import PropositionsKit

/// What the three `propositions flow` commands share: exit codes, wrong arguments, files that
/// cannot be read, and help.
struct FlowCommandTests {
    static let exitCases = [
        "no SOURCES.md", "FLOW.md is a symbolic link", "no directory", "an unknown option", "APPROVALS.md is a symbolic link",
        "check without APPROVALS.md", "id without an id", "id with a malformed id", "help of renumber", "help of id",
    ]

    // spec-example: flow-renumber / exit codes of the three commands
    @Test(arguments: exitCases)
    func `The flow commands use the exit codes of the other commands`(name: String) throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: 3)
        let result: CommandResult
        switch name {
        case "no SOURCES.md":
            try FileManager.default.removeItem(at: box.url.appendingPathComponent("SOURCES.md"))
            result = box.run(["renumber", "."])
            #expect(result.stderr == ["flow renumber: cannot read SOURCES.md"])
        case "FLOW.md is a symbolic link":
            let real = box.url.appendingPathComponent("real.md")
            try FileManager.default.moveItem(at: box.url.appendingPathComponent("FLOW.md"), to: real)
            try FileManager.default.createSymbolicLink(at: box.url.appendingPathComponent("FLOW.md"), withDestinationURL: real)
            result = box.run(["renumber", "."])
            #expect(result.stderr == ["flow renumber: cannot read FLOW.md"])
        case "no directory": result = box.run(["renumber"])
        case "an unknown option": result = box.run(["renumber", ".", "--bogus"])
        case "APPROVALS.md is a symbolic link":
            // An id would change, so the command reads the approval record.
            let real = try box.write("", to: "real-approvals.md")
            try FileManager.default.createSymbolicLink(at: box.url.appendingPathComponent("APPROVALS.md"), withDestinationURL: real)
            result = box.run(["renumber", "."])
            #expect(result.stderr == ["flow renumber: cannot read APPROVALS.md"])
        case "check without APPROVALS.md":
            try box.write("K3.1\tK3.1\nK3.9\tK3.9\nK3.6\tK3.6\n", to: "RENUMBER_v3.tsv")
            result = box.run(["renumber-check", "."])
            #expect(result.stderr == ["flow renumber-check: cannot read APPROVALS.md"])
        case "id without an id": result = box.run(["id", "."])
        case "id with a malformed id":
            let plain = box.run(["id", ".", "k3.1"])
            #expect(plain.stderr == ["flow id: k3.1 is not a position id"])
            #expect(plain.exitCode == 2)
            // The id is looked at before the directory: a file left by a write does not come first.
            try box.write("left\n", to: ".FLOW.md.renumber-1A2B")
            result = box.run(["id", ".", "k3.1"])
            #expect(result.stderr == ["flow id: k3.1 is not a position id"])
        case "help of renumber": result = box.run(["renumber", "--help"])
        default: result = box.run(["id", "--help"])
        }
        #expect(result.exitCode == (name.hasPrefix("help") ? 0 : 2))
        if !name.hasPrefix("help") { #expect(result.stdout.isEmpty) }
    }

    // spec-example: flow-check / what flow check prints
    @Test func `flow check reports the format problems and writes nothing`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: 3)
        let clean = box.run(["check", "."])
        #expect(clean.exitCode == 0 && clean.stderr.isEmpty)
        #expect(clean.stdout == ["flow check: version 3, 3 positions, no problem in the format of FLOW.md and SOURCES.md"])

        let flow = box.url.appendingPathComponent("FLOW.md"), sources = box.url.appendingPathComponent("SOURCES.md")
        let good = try String(contentsOf: flow, encoding: .utf8)
        try box.write(good + "### K9\n- K3b.1 | claim | A ferry.\n- K3.99 | remark | A ferry.\n", to: "FLOW.md")
        let before = try [Data(contentsOf: flow), Data(contentsOf: sources)]
        let names = try FileManager.default.contentsOfDirectory(atPath: box.url.path).sorted()
        let bad = box.run(["check", "."])
        let next = good.components(separatedBy: "\n").count
        #expect(bad == CommandResult(stdout: [
            "FLOW.md:\(next): not a line of the format",
            "FLOW.md:\(next + 1): K3b.1 is not a position id",
            "FLOW.md:\(next + 2): remark is not one of the nine roles",
            "flow check: 3 problem(s) in the format",
        ], exitCode: 1))
        #expect(try [Data(contentsOf: flow), Data(contentsOf: sources)] == before)
        #expect(try FileManager.default.contentsOfDirectory(atPath: box.url.path).sorted() == names)
        // The commands that need a flow in the format still refuse the same lines, on standard error.
        #expect(box.run(["renumber", "."]).stderr == bad.stdout.dropLast().map { "flow renumber: \($0)" })
    }

    // spec-example: flow-check / a directory flow check cannot read
    @Test func `flow check exits with 2 when a file cannot be read`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: 3)
        try FileManager.default.removeItem(at: box.url.appendingPathComponent("SOURCES.md"))
        #expect(box.run(["check", "."]) == CommandResult(stderr: ["flow check: cannot read SOURCES.md"], exitCode: 2))
        #expect(box.run(["check"]).exitCode == 2)
        let help = box.run(["check", "--help"])
        #expect(help.exitCode == 0 && help.stdout.joined().contains("REMOVED.md"))
    }

    // spec-example: flow-check / problems of SOURCES.md
    @Test func `flow check reports each problem of SOURCES.md on standard output`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: 3)
        try box.write(FlowCase.text(["> version: 3", "# Section 1. Setting", "- K3 | new", "a stray line", "- K3.6 | new"]), to: "SOURCES.md")
        let before = try box.snapshot()
        #expect(box.run(["check", "."]) == CommandResult(stdout: [
            "SOURCES.md:3: K3 is not a position id",
            "SOURCES.md:4: not a line of the format",
            "flow check: 2 problem(s) in the format",
        ], exitCode: 1))
        try box.write(FlowCase.text(["> version: 3", "# Section 1. Setting", "- K3.1 | new", "- K3.1 | new", "- K9.9 | new"]), to: "SOURCES.md")
        #expect(box.run(["check", "."]) == CommandResult(stdout: [
            "SOURCES.md:4: K3.1 has more than one source line",
            "SOURCES.md:5: a source line for K9.9, which FLOW.md lacks",
            "SOURCES.md: no source line for K3.9",
            "SOURCES.md: no source line for K3.6",
            "flow check: 4 problem(s) in the format",
        ], exitCode: 1))
        try box.write(before["SOURCES.md"]!, to: "SOURCES.md")
        #expect(try box.snapshot() == before)
    }

    // spec-example: flow-check / a file a renumbering left behind
    @Test func `flow check names a file a renumbering left behind and reads nothing else`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: 3)
        try box.write("### K9\n", to: "FLOW.md")
        try box.write("left\n", to: ".SOURCES.md.renumber-1A2B.kept")
        #expect(box.run(["check", "."]) == CommandResult(
            stderr: ["flow check: .SOURCES.md.renumber-1A2B.kept is left by a flow renumber --write that did not finish"], exitCode: 2))
    }

    // spec-example: flow-renumber / exit codes of the three commands
    @Test(arguments: ["check", "renumber", "renumber-check", "id"])
    func `An empty directory argument is a wrong argument, not the working directory`(command: String) throws {
        // The working directory holds a flow that each command could read.
        let box = try FlowBox.approvedThree()
        #expect(box.run(["renumber", ".", "--write"]).exitCode == 0)
        let before = try box.snapshot()
        for arguments in [[command, ""], [command, "", "--write"]] where arguments.count == 2 || command == "renumber" {
            let result = box.run(command == "id" ? ["id", "", "K3.1"] : arguments)
            #expect(result == CommandResult(stderr: ["flow \(command): the directory argument is empty"], exitCode: 2))
        }
        #expect(try box.snapshot() == before)
        #expect(box.run(command == "id" ? ["id", ".", "K3.1"] : [command, "."]).exitCode == 0)
    }

    @Test func `A directory without FLOW.md is a file that cannot be read`() throws {
        let box = try FlowBox()
        for command in ["renumber", "renumber-check", "id"] {
            let result = box.run(command == "id" ? ["id", ".", "K3.1"] : [command, "."])
            #expect(result.stderr == ["flow \(command): cannot read FLOW.md"])
            #expect(result.exitCode == 2)
        }
        let absent = box.run(["renumber", "no-such-directory"])
        #expect(absent.stderr == ["flow renumber: cannot read FLOW.md"])
        #expect(absent.exitCode == 2)
    }

    @Test func `APPROVALS.md under a symbolic link is a file that cannot be read`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: 3)
        let real = try box.write("", to: "real-approvals.md")
        try FileManager.default.createSymbolicLink(at: box.url.appendingPathComponent("APPROVALS.md"), withDestinationURL: real)
        let result = box.run(["renumber", "."])
        #expect(result.stderr == ["flow renumber: cannot read APPROVALS.md"])
        #expect(result.exitCode == 2)
    }

    @Test func `Help names the three commands and each states its exit codes`() throws {
        let box = try FlowBox()
        let group = box.run(["--help"])
        #expect(group.exitCode == 0)
        let listed = group.stdout.joined(separator: "\n")
        for command in ["renumber", "renumber-check", "id"] { #expect(listed.contains(command)) }
        for command in ["renumber", "renumber-check", "id"] {
            let help = box.run([command, "--help"])
            #expect(help.exitCode == 0)
            #expect(help.stdout.joined(separator: "\n").contains("Exit codes: 0 "))
            // Among the cases of 2: a directory that holds a file under a name of a write.
            let words = help.stdout.joined(separator: " ").split(whereSeparator: { $0 == " " || $0 == "\n" }).joined(separator: " ")
            #expect(words.contains("holds a file under a name that begins with a period and has .renumber- in it"), "\(command)")
            if command == "renumber" {
                // Every refusal of --write is named.
                for refusal in [
                    "the last entry of APPROVALS.md is of the version of SOURCES.md and records the two files",
                    "the version has no next version", "a mapping file of a later version is there", "is read-only",
                    "the new files would not go back to the files that were read",
                    "When no id would change nothing is written, with or without --write, and the approval record is not read",
                ] {
                    #expect(words.contains(refusal), "\(refusal)")
                }
                #expect(words.contains("when ids would change, whether the flow stands as approved"))
                // The sentence on what a write leaves names the names, not every file that is left.
                #expect(!words.contains("holds such a file"))
            }
            let named = PropositionsCLI.run(["help", "flow", command], workingDirectory: box.url)
            #expect(named.stdout == help.stdout)
        }
        #expect(PropositionsCLI.run(["--help"], workingDirectory: box.url).stdout.joined(separator: "\n").contains("flow"))
    }

    @Test func `Text taken from a file is printed with its control characters escaped`() throws {
        let box = try FlowBox()
        var lines = FlowCase.three
        lines[2] = "## K3 Why the \u{1B}[31mtimetable changed"
        try box.lay(FlowCase.text(lines), version: 3)
        let result = box.run(["renumber", "."])
        #expect(result.exitCode == 1)
        #expect(!result.stdout.joined().contains("\u{1B}"))
        #expect(result.stdout[1].hasPrefix("K3 Why the "))
    }
}
