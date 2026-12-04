import Foundation
import Testing
@testable import PropositionsKit

/// `propositions flow id`: an id of an earlier version found through the mapping files, and the
/// earlier ids of a position.
struct FlowIDTests {
    /// A flow at `version` with the given positions under idea K3 or K4, and the two mapping files
    /// of the example "ids through two renumberings".
    static func twiceRenumbered(version: Int, positions: [String]) throws -> FlowBox {
        let box = try FlowBox()
        var lines = ["# A ferry study: the flow", "# Section 1. Setting"]
        for idea in ["K3", "K4"] {
            let own = positions.filter { $0.hasPrefix(idea + ".") }
            guard !own.isEmpty else { continue }
            lines += ["## \(idea) An idea", "> point: A point."]
            lines += own.map { "- \($0) | claim | A claim." }
        }
        try box.lay(FlowCase.text(lines), version: version)
        try box.write("K3.9\tK3.2\nK3.6\tK3.3\n", to: "RENUMBER_v4.tsv")
        try box.write("K3.2\tK3.1\nK3.3\tK4.1\n", to: "RENUMBER_v7.tsv")
        return box
    }

    static let forwardCases: [(arguments: [String], output: [String], exit: Int32)] = [
        (["K3.6", "--from-version", "2"], ["K3.6 of version 2 is K4.1"], 0),
        (["K3.6", "--from-version", "3"], ["K3.6 of version 3 is K4.1"], 0),
        (["K3.3", "--from-version", "4"], ["K3.3 of version 4 is K4.1"], 0),
        (["K3.2", "--from-version", "6"], ["K3.2 of version 6 is K3.1"], 0),
        (["K4.1", "--from-version", "7"], ["K4.1 of version 7 is K4.1"], 0),
        (["K3.5", "--from-version", "2"], ["K3.5 of version 2 left the flow before version 4"], 1),
        (["K3.9", "--from-version", "5"], ["K3.9 of version 5 left the flow before version 7"], 1),
        (["K9.9", "--from-version", "7"], ["K9.9 of version 7 is K9.9, which FLOW.md does not hold"], 1),
        (["K3.6", "--from-version", "8"], [], 2),
    ]

    // spec-example: flow-renumber / ids through two renumberings
    @Test(arguments: forwardCases.indices)
    func `An id of an earlier version is found through the mapping files`(index: Int) throws {
        let row = Self.forwardCases[index]
        let box = try Self.twiceRenumbered(version: 7, positions: ["K3.1", "K4.1"])
        let before = try box.snapshot()
        let result = box.run(["id", "."] + row.arguments)
        #expect(result.stdout == row.output)
        #expect(result.exitCode == row.exit)
        if row.exit == 2 {
            #expect(result.stderr == ["flow id: the flow is at version 7"])
        } else {
            #expect(result.stderr.isEmpty)
        }
        #expect(try box.snapshot() == before)
    }

    @Test func `A version below 1 and a version that is not a number are refused`() throws {
        let box = try Self.twiceRenumbered(version: 7, positions: ["K3.1", "K4.1"])
        let zero = box.run(["id", ".", "K3.6", "--from-version", "0"])
        #expect(zero.stderr == ["flow id: --from-version is an integer from 1 to 7"])
        #expect(zero.exitCode == 2)
        #expect(box.run(["id", ".", "K3.6", "--from-version", "two"]).exitCode == 2)
        // The option is an argument read as an integer, not a version written in a file.
        let padded = box.run(["id", ".", "K3.6", "--from-version", "03"])
        #expect(padded.stdout == ["K3.6 of version 3 is K4.1"])
        #expect(padded.exitCode == 0)
    }

    static let historyCases: [(id: String, output: [String], exit: Int32)] = [
        ("K4.1", ["K4.1 from version 7", "K3.3 from version 4 to version 6", "K3.6 to version 3"], 0),
        ("K3.1", ["K3.1 from version 7", "K3.2 from version 4 to version 6", "K3.9 to version 3"], 0),
        ("K4.2", ["K4.2, not in the flow when version 7 was made"], 0),
        ("K7.7", ["K7.7 is not a position of FLOW.md"], 1),
    ]

    // spec-example: flow-renumber / the history of three positions
    @Test(arguments: historyCases.map(\.id))
    func `The earlier ids of a position are listed, newest first`(id: String) throws {
        let row = try #require(Self.historyCases.first { $0.id == id })
        let box = try Self.twiceRenumbered(version: 8, positions: ["K3.1", "K4.1", "K4.2"])
        let before = try box.snapshot()
        let result = box.run(["id", ".", id])
        #expect(result.stdout == row.output)
        #expect(result.stderr.isEmpty)
        #expect(result.exitCode == row.exit)
        #expect(try box.snapshot() == before)
    }

    // spec-example: flow-renumber / a position added between two renumberings
    @Test func `A position added between two renumberings ends its history at the earlier one`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.head + ["- K3.1 | claim | One.", "- K3.2 | claim | Two."]), version: 7)
        try box.write("K3.9\tK3.1\n", to: "RENUMBER_v4.tsv")
        try box.write("K3.1\tK3.1\nK3.5\tK3.2\n", to: "RENUMBER_v7.tsv")
        let result = box.run(["id", ".", "K3.2"])
        #expect(result.stdout == ["K3.2 from version 7", "K3.5 to version 6, not in the flow when version 4 was made"])
        #expect(result.exitCode == 0)
    }

    @Test func `A flow that was never renumbered has one id in every version`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: 3)
        let history = box.run(["id", ".", "K3.9"])
        #expect(history.stdout == ["K3.9 in every version"])
        #expect(history.exitCode == 0)
        let forward = box.run(["id", ".", "K3.9", "--from-version", "1"])
        #expect(forward.stdout == ["K3.9 of version 1 is K3.9"])
        #expect(forward.exitCode == 0)
    }

    @Test func `A mapping file that cannot be read as one stops the command`() throws {
        let box = try Self.twiceRenumbered(version: 7, positions: ["K3.1", "K4.1"])
        try box.write("K3.2\tK3.1\nK3.3 K4.1\n", to: "RENUMBER_v7.tsv")
        let result = box.run(["id", ".", "K3.6", "--from-version", "2"])
        #expect(result.stderr == ["flow id: RENUMBER_v7.tsv:2: not two position ids with a tab between them"])
        #expect(result.stdout.isEmpty)
        #expect(result.exitCode == 2)
    }

    static let lookupCases: [(arguments: [String], later: Bool, stdout: [String], stderr: [String], exit: Int32)] = [
        (["K4.1", "--from-version", "7"], false, ["K4.1 of version 7 is K4.1"], [], 0),
        (["K3.5", "--from-version", "2"], false, ["K3.5 of version 2 left the flow before version 4"], [], 1),
        (["K3.6", "--from-version", "2"], false, [], ["flow id: RENUMBER_v7.tsv:1: not two position ids with a tab between them"], 2),
        (["K4.1", "--from-version", "8"], true, [], ["flow id: RENUMBER_v9.tsv is of version 9; the flow is at version 8"], 2),
    ]

    // spec-example: flow-renumber / a mapping file the lookup does not come to
    @Test(arguments: lookupCases.indices)
    func `The lookup reads a mapping file only when it comes to it, and none of a later version`(index: Int) throws {
        let row = Self.lookupCases[index]
        let box = try Self.twiceRenumbered(version: 8, positions: ["K3.1", "K4.1"])
        try box.write("K3.2 K3.1\n", to: "RENUMBER_v7.tsv")
        // A file of a later version is refused by its name: it is a directory here, and is not opened.
        if row.later { try FileManager.default.createDirectory(atPath: box.path("RENUMBER_v9.tsv"), withIntermediateDirectories: false) }
        let result = box.run(["id", "."] + row.arguments)
        #expect(result.stdout == row.stdout)
        #expect(result.stderr == row.stderr)
        #expect(result.exitCode == row.exit)
    }

    static let reachCases: [(id: String, stdout: [String], stderr: [String], exit: Int32)] = [
        ("K3.3", ["K3.3, not in the flow when version 7 was made"], [], 0),
        ("K7.7", ["K7.7 is not a position of FLOW.md"], [], 1),
        ("K3.2", [], ["flow id: RENUMBER_v4.tsv:1: not two position ids with a tab between them"], 2),
    ]

    // spec-example: flow-renumber / a mapping file the history does not come to
    @Test(arguments: reachCases.map(\.id))
    func `The history reads a mapping file only when it comes to it`(id: String) throws {
        let row = try #require(Self.reachCases.first { $0.id == id })
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.head + ["- K3.1 | claim | One.", "- K3.2 | claim | Two.", "- K3.3 | claim | Three."]), version: 8)
        try box.write("K3.9 K3.1\n", to: "RENUMBER_v4.tsv")
        try box.write("K3.1\tK3.1\nK3.5\tK3.2\n", to: "RENUMBER_v7.tsv")
        let result = box.run(["id", ".", id])
        #expect(result.stdout == row.stdout)
        #expect(result.stderr == row.stderr)
        #expect(result.exitCode == row.exit)
    }

    @Test func `A mapping file of a later version stops the history too`() throws {
        let box = try Self.twiceRenumbered(version: 6, positions: ["K3.1", "K4.1"])
        let result = box.run(["id", ".", "K3.1"])
        #expect(result.stderr == ["flow id: RENUMBER_v7.tsv is of version 7; the flow is at version 6"])
        #expect(result.stdout.isEmpty)
        #expect(result.exitCode == 2)
    }

    @Test func `A mapping file whose last line no line feed ends stops the lookup that comes to it`() throws {
        let box = try Self.twiceRenumbered(version: 7, positions: ["K3.1", "K4.1"])
        try box.write("K3.2\tK3.1\nK3.3\tK4.1", to: "RENUMBER_v7.tsv")
        let result = box.run(["id", ".", "K3.6", "--from-version", "2"])
        #expect(result.stderr == ["flow id: RENUMBER_v7.tsv:2: the line does not end with a line feed"])
        #expect(result.stdout.isEmpty)
        #expect(result.exitCode == 2)
    }

    // spec-example: flow-renumber / a mapping file the history does not come to
    @Test func `An id that FLOW.md lacks is said so before a mapping file of a later version is looked for`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.head + ["- K3.1 | claim | One.", "- K3.2 | claim | Two.", "- K3.3 | claim | Three."]), version: 8)
        try box.write("K3.9 K3.1\n", to: "RENUMBER_v4.tsv")
        try box.write("K3.1\tK3.1\nK3.5\tK3.2\n", to: "RENUMBER_v7.tsv")
        try box.write("K3.1\tK3.1\n", to: "RENUMBER_v9.tsv")
        let absent = box.run(["id", ".", "K7.7"])
        #expect(absent.stdout == ["K7.7 is not a position of FLOW.md"])
        #expect(absent.stderr.isEmpty)
        #expect(absent.exitCode == 1)
        // A position of FLOW.md comes to the mapping file of a later version, which is refused.
        let present = box.run(["id", ".", "K3.1"])
        #expect(present.stderr == ["flow id: RENUMBER_v9.tsv is of version 9; the flow is at version 8"])
        #expect(present.exitCode == 2)
    }

    @Test func `An id that is not a position id is said so before the directory is read`() throws {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: 3)
        try box.write("left\n", to: ".FLOW.md.renumber-1A2B")
        let result = box.run(["id", ".", "k3.1"])
        #expect(result.stderr == ["flow id: k3.1 is not a position id"])
        #expect(result.exitCode == 2)
        // With a position id, the same directory is refused for the file a write left.
        #expect(box.run(["id", ".", "K3.1"]).stderr == ["flow id: .FLOW.md.renumber-1A2B is left by a flow renumber --write that did not finish"])
    }
}
