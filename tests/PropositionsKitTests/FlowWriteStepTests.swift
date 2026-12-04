import Foundation
import Testing
@testable import PropositionsKit

/// The steps of `propositions flow renumber --write`: what the directory holds when one of them
/// cannot be done, and the files a write leaves when it is stopped. A test makes a step fail by
/// replacing one operation on files and leaving the others as they are.
struct FlowWriteStepTests {
    static let newFlow = FlowCase.text(FlowCase.three)
        .replacingOccurrences(of: "- K3.9 |", with: "- K3.2 |")
        .replacingOccurrences(of: "- K3.6 |", with: "- K3.3 |")

    static func newSources() -> String {
        FlowCase.sources(for: newFlow, version: 4)
    }

    static let rows = [
        "none", "a new file cannot be created", "a new file is created and not written whole", "the name of a new file is taken",
        "SOURCES.md is replaced while the new files are created", "the second name is removed by another program", "the second name", "FLOW.md is changed",
        "SOURCES.md is replaced by a file with the same bytes", "the permission bits of FLOW.md are changed",
        "the mapping file has appeared", "the mapping file for another reason", "the name the mapping file was created under",
        "SOURCES.md", "FLOW.md", "SOURCES.md and the removal of the mapping file", "FLOW.md and the removal of the mapping file",
        "FLOW.md and the rename back", "the removal of the second name",
    ]

    /// The operations of a write with the one the row names made to fail.
    static func steps(_ name: String, in directory: URL) -> FlowWriteSteps {
        let system = FlowWriteSteps.system
        var steps = system
        let failsSources: @Sendable (String, String) -> Bool = { from, to in
            to.hasSuffix("/SOURCES.md") && !from.hasSuffix(".kept") ? false : system.rename(from, to)
        }
        switch name {
        case "a new file cannot be created":
            steps.create = { path, data, mode in path.contains("/.SOURCES.md.renumber-") ? .notCreated : system.create(path, data, mode) }
        case "a new file is created and not written whole":
            steps.create = { path, data, mode in
                let created = system.create(path, data, mode)
                return path.contains("/.FLOW.md.renumber-") ? .unfinished : created
            }
        case "SOURCES.md is replaced while the new files are created":
            // Before the second step: the file that gets the second name is then the other program's.
            steps.create = { path, data, mode in
                if path.contains("/.FLOW.md.renumber-") {
                    let file = directory.appendingPathComponent("SOURCES.md"), copy = directory.appendingPathComponent("sources-copy")
                    try? ((try? Data(contentsOf: file)) ?? Data()).write(to: copy)
                    _ = rename(copy.path, file.path)
                }
                return system.create(path, data, mode)
            }
        case "the second name is removed by another program":
            steps.prepared = {
                for name in (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? [] where name.hasSuffix(".kept") {
                    unlink(directory.appendingPathComponent(name).path)
                }
            }
        case "the name of a new file is taken":
            // Another program puts a file under the name the write is about to create.
            steps.create = { path, data, mode in
                if path.contains("/.FLOW.md.renumber-") { try? Data("put here by another program\n".utf8).write(to: URL(fileURLWithPath: path)) }
                return system.create(path, data, mode)
            }
        case "SOURCES.md is replaced by a file with the same bytes":
            steps.prepared = {
                let file = directory.appendingPathComponent("SOURCES.md"), copy = directory.appendingPathComponent("sources-copy")
                try? ((try? Data(contentsOf: file)) ?? Data()).write(to: copy)
                _ = rename(copy.path, file.path)
            }
        case "the permission bits of FLOW.md are changed":
            steps.prepared = {
                try? FileManager.default.setAttributes([.posixPermissions: 0o444], ofItemAtPath: directory.appendingPathComponent("FLOW.md").path)
            }
        case "the name the mapping file was created under":
            steps.remove = { path in path.contains("/.RENUMBER_v4.tsv.renumber-") ? false : system.remove(path) }
        case "the second name":
            steps.link = { from, to in to.hasSuffix(".kept") ? ENOTSUP : system.link(from, to) }
        case "FLOW.md is changed":
            steps.prepared = {
                let file = directory.appendingPathComponent("FLOW.md")
                let text = String(decoding: (try? Data(contentsOf: file)) ?? Data(), as: UTF8.self)
                try? Data(text.replacingOccurrences(of: "harbour record", with: "harbour log").utf8).write(to: file)
            }
        case "the mapping file has appeared":
            steps.prepared = { try? Data("left by another program\n".utf8).write(to: directory.appendingPathComponent("RENUMBER_v4.tsv")) }
        case "the mapping file for another reason":
            steps.link = { from, to in to.hasSuffix("/RENUMBER_v4.tsv") ? EACCES : system.link(from, to) }
        case "SOURCES.md":
            steps.rename = failsSources
        case "FLOW.md":
            steps.rename = { from, to in to.hasSuffix("/FLOW.md") ? false : system.rename(from, to) }
        case "FLOW.md and the removal of the mapping file":
            steps.rename = { from, to in to.hasSuffix("/FLOW.md") ? false : system.rename(from, to) }
            steps.remove = { path in path.hasSuffix("/RENUMBER_v4.tsv") ? false : system.remove(path) }
        case "SOURCES.md and the removal of the mapping file":
            steps.rename = failsSources
            steps.remove = { path in path.hasSuffix("/RENUMBER_v4.tsv") ? false : system.remove(path) }
        case "FLOW.md and the rename back":
            steps.rename = { from, to in to.hasSuffix("/FLOW.md") || from.hasSuffix(".kept") ? false : system.rename(from, to) }
        case "the removal of the second name":
            steps.remove = { path in path.hasSuffix(".kept") ? false : system.remove(path) }
        default: break
        }
        return steps
    }

    // spec-example: flow-renumber / the step of a write that cannot be done
    @Test(arguments: rows)
    func `A step that cannot be done is undone, or what is left is named`(name: String) throws {
        let box = try FlowBox.approvedThree()
        let before = try box.snapshot()
        let oldFlow = try box.data("FLOW.md"), oldSources = try box.data("SOURCES.md")
        let inode = try box.inode("SOURCES.md")
        let result = box.write(steps: Self.steps(name, in: box.url))
        let others = try box.names().filter { !["APPROVALS.md", "FLOW.md", "SOURCES.md"].contains($0) }
        let left = try box.left()
        let report = ["flow renumber: version 3, 3 positions, 2 would change", "approval: version 3 as approved on 2026-12-02 15:40 +08:00"]

        if name == "none" {
            #expect(result.stderr.isEmpty)
            #expect(result.exitCode == 0)
            #expect(result.stdout.last == "written: FLOW.md, SOURCES.md (version 4), RENUMBER_v4.tsv")
            #expect(try box.text("FLOW.md") == Self.newFlow)
            #expect(try box.text("SOURCES.md") == Self.newSources())
            #expect(others == ["RENUMBER_v4.tsv"])
            return
        }
        #expect(result.exitCode == 2)
        // The report is printed without its last line: no line says that the files were written.
        #expect(result.stdout.first == report[0])
        #expect(result.stdout.last == report[1])

        switch name {
        case "a new file cannot be created":
            #expect(result.stderr == ["flow renumber: not written: the directory cannot be written to"])
            #expect(try box.snapshot() == before)
        case "a new file is created and not written whole":
            // The file that was created is removed with the others.
            #expect(result.stderr == ["flow renumber: not written: the directory cannot be written to"])
            #expect(try box.snapshot() == before)
        case "SOURCES.md is replaced while the new files are created":
            #expect(result.stderr == ["flow renumber: not written: SOURCES.md changed while the command ran"])
            #expect(try box.data("FLOW.md") == oldFlow)
            #expect(try box.data("SOURCES.md") == oldSources)
            #expect(try box.inode("SOURCES.md") != inode)
            #expect(others.isEmpty)
        case "the second name is removed by another program":
            // A name that is no longer there counts as removed: nothing is named as left.
            #expect(result.stderr == ["flow renumber: not written: SOURCES.md changed while the command ran"])
            #expect(try box.snapshot() == before)
        case "the name of a new file is taken":
            #expect(result.stderr == ["flow renumber: not written: the directory cannot be written to"])
            #expect(try box.data("FLOW.md") == oldFlow)
            #expect(try box.data("SOURCES.md") == oldSources)
            // The file of the other program is not the write's to remove.
            try #require(left.count == 1)
            #expect(left[0].hasPrefix(".FLOW.md.renumber-"))
            #expect(try box.text(left[0]) == "put here by another program\n")
            #expect(others == left)
        case "SOURCES.md is replaced by a file with the same bytes":
            #expect(result.stderr == ["flow renumber: not written: SOURCES.md changed while the command ran"])
            #expect(try box.data("FLOW.md") == oldFlow)
            #expect(try box.data("SOURCES.md") == oldSources)
            #expect(try box.inode("SOURCES.md") != inode)
            #expect(others.isEmpty)
        case "the permission bits of FLOW.md are changed":
            #expect(result.stderr == ["flow renumber: not written: FLOW.md changed while the command ran"])
            #expect(try box.snapshot() == before)
            #expect(try box.mode("FLOW.md") == 0o444)
        case "the name the mapping file was created under":
            try #require(left.count == 1)
            #expect(left[0].hasPrefix(".RENUMBER_v4.tsv.renumber-"))
            #expect(result.stderr == ["flow renumber: left unfinished: RENUMBER_v4.tsv cannot be written; left in the directory: \(left[0])"])
            #expect(try box.data("FLOW.md") == oldFlow)
            #expect(try box.data("SOURCES.md") == oldSources)
            #expect(others == left)
        case "the second name":
            #expect(result.stderr == ["flow renumber: not written: SOURCES.md cannot be kept under a second name in the directory"])
            #expect(try box.snapshot() == before)
        case "FLOW.md is changed":
            #expect(result.stderr == ["flow renumber: not written: FLOW.md changed while the command ran"])
            #expect(try box.text("FLOW.md") == FlowCase.text(FlowCase.three).replacingOccurrences(of: "harbour record", with: "harbour log"))
            #expect(try box.data("SOURCES.md") == oldSources)
            #expect(others.isEmpty)
        case "the mapping file has appeared":
            #expect(result.stderr == ["flow renumber: not written: RENUMBER_v4.tsv is already there"])
            #expect(try box.data("FLOW.md") == oldFlow)
            #expect(try box.data("SOURCES.md") == oldSources)
            #expect(others == ["RENUMBER_v4.tsv"])
            #expect(try box.text("RENUMBER_v4.tsv") == "left by another program\n")
        case "the mapping file for another reason":
            #expect(result.stderr == ["flow renumber: not written: RENUMBER_v4.tsv cannot be written"])
            #expect(try box.snapshot() == before)
        case "SOURCES.md":
            #expect(result.stderr == ["flow renumber: not written: SOURCES.md cannot be written"])
            #expect(try box.snapshot() == before)
        case "FLOW.md and the removal of the mapping file":
            #expect(result.stderr == [
                "flow renumber: left unfinished: FLOW.md cannot be written; SOURCES.md was put back; left in the directory: RENUMBER_v4.tsv",
            ])
            #expect(try box.data("FLOW.md") == oldFlow)
            #expect(try box.data("SOURCES.md") == oldSources)
            #expect(try box.inode("SOURCES.md") == inode)
            #expect(others == ["RENUMBER_v4.tsv"])
        case "FLOW.md":
            #expect(result.stderr == ["flow renumber: not written: FLOW.md cannot be written; SOURCES.md was put back"])
            #expect(try box.snapshot() == before)
            // The file that was there, under its name again: not a copy of it.
            #expect(try box.inode("SOURCES.md") == inode)
        case "SOURCES.md and the removal of the mapping file":
            #expect(result.stderr == ["flow renumber: left unfinished: SOURCES.md cannot be written; left in the directory: RENUMBER_v4.tsv"])
            #expect(try box.data("FLOW.md") == oldFlow)
            #expect(try box.data("SOURCES.md") == oldSources)
            #expect(others == ["RENUMBER_v4.tsv"])
        case "FLOW.md and the rename back":
            try #require(left.count == 2)
            #expect(left[0].hasPrefix(".FLOW.md.renumber-"))
            #expect(left[1].hasPrefix(".SOURCES.md.renumber-") && left[1].hasSuffix(".kept"))
            #expect(result.stderr == [
                "flow renumber: left unfinished: FLOW.md cannot be written and SOURCES.md could not be put back; "
                    + "left in the directory: RENUMBER_v4.tsv, \(left[0]), \(left[1])",
            ])
            #expect(try box.data("FLOW.md") == oldFlow)
            #expect(try box.text("SOURCES.md") == Self.newSources())
            #expect(others.sorted() == (["RENUMBER_v4.tsv"] + left).sorted())
            // What is left is enough to finish the write by hand, or to undo it.
            #expect(try box.text(left[0]) == Self.newFlow)
            #expect(try box.data(left[1]) == oldSources)
            #expect(try box.inode(left[1]) == inode)
        default:
            try #require(left.count == 1)
            #expect(left[0].hasPrefix(".SOURCES.md.renumber-") && left[0].hasSuffix(".kept"))
            #expect(result.stderr == ["flow renumber: left unfinished: the three files are written; left in the directory: \(left[0])"])
            #expect(try box.text("FLOW.md") == Self.newFlow)
            #expect(try box.text("SOURCES.md") == Self.newSources())
            #expect(others.sorted() == (["RENUMBER_v4.tsv"] + left).sorted())
        }
    }

    // spec-example: flow-renumber / permissions and names of the files of a write
    @Test func `The files of a write never carry more permission than the files they replace`() throws {
        let box = try FlowBox.approvedThree()
        try box.setMode(0o600, of: "FLOW.md")
        try box.setMode(0o640, of: "SOURCES.md")
        try #require(link(box.path("SOURCES.md"), box.path("sources-link")) == 0)
        let oldSources = try box.data("SOURCES.md")
        let seen = FlowSeen()
        let directory = box.url
        var steps = FlowWriteSteps.system
        steps.prepared = {
            for name in (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? [] where name.contains(".renumber-") {
                var info = stat()
                if lstat(directory.appendingPathComponent(name).path, &info) == 0 { seen.modes[name] = Int(info.st_mode & 0o7777) }
            }
        }
        let result = box.write(steps: steps)
        #expect(result.stderr.isEmpty)
        #expect(result.exitCode == 0)
        // Before the mapping file is put in place: the two new files, the new mapping file and the second name.
        #expect(seen.modes.count == 4)
        #expect(seen.modes.filter { $0.key.hasPrefix(".FLOW.md.renumber-") }.map(\.value) == [0o600])
        #expect(seen.modes.filter { $0.key.hasPrefix(".SOURCES.md.renumber-") }.map(\.value).sorted() == [0o640, 0o640])
        // The mapping file takes the permission bits of SOURCES.md.
        #expect(seen.modes.filter { $0.key.hasPrefix(".RENUMBER_v4.tsv.renumber-") }.map(\.value) == [0o640])
        #expect(try box.mode("FLOW.md") == 0o600)
        #expect(try box.mode("SOURCES.md") == 0o640)
        #expect(try box.mode("RENUMBER_v4.tsv") == 0o640)
        #expect(try box.data("sources-link") == oldSources)
        #expect(try box.left().isEmpty)
        #expect(try box.names() == ["APPROVALS.md", "FLOW.md", "RENUMBER_v4.tsv", "SOURCES.md", "sources-link"])
    }

    @Test func `A change made while the command runs is not overwritten, in either file`() throws {
        let box = try FlowBox.approvedThree()
        let directory = box.url
        var steps = FlowWriteSteps.system
        steps.prepared = {
            let file = directory.appendingPathComponent("SOURCES.md")
            var data = (try? Data(contentsOf: file)) ?? Data()
            data.append(Data("\n".utf8))
            try? data.write(to: file)
        }
        let flow = try box.data("FLOW.md")
        let result = box.write(steps: steps)
        #expect(result.stderr == ["flow renumber: not written: SOURCES.md changed while the command ran"])
        #expect(result.exitCode == 2)
        #expect(try box.data("FLOW.md") == flow)
        #expect(try box.text("SOURCES.md") == FlowCase.sources(for: FlowCase.text(FlowCase.three), version: 3) + "\n")
        #expect(try box.names() == ["APPROVALS.md", "FLOW.md", "SOURCES.md"])
    }

    @Test func `A new file that cannot be removed after a refusal is named`() throws {
        // The second name cannot be made, and one of the new files cannot be removed afterwards.
        let box = try FlowBox.approvedThree()
        let system = FlowWriteSteps.system
        var steps = system
        steps.link = { from, to in to.hasSuffix(".kept") ? ENOTSUP : system.link(from, to) }
        steps.remove = { path in path.contains("/.FLOW.md.renumber-") ? false : system.remove(path) }
        let result = box.write(steps: steps)
        let left = try box.left()
        try #require(left.count == 1)
        #expect(result.stderr == [
            "flow renumber: left unfinished: SOURCES.md cannot be kept under a second name in the directory; left in the directory: \(left[0])",
        ])
        #expect(result.exitCode == 2)
    }

    static let commands = ["renumber", "renumber-check", "id"]

    // spec-example: flow-renumber / a directory with a file left by a write
    @Test func `A file left by a write stops every command`() throws {
        let box = try FlowBox.approvedThree()
        try box.write("as it was read\n", to: ".SOURCES.md.renumber-1A2B.kept")
        try box.write("the new file\n", to: ".FLOW.md.renumber-1A2B")
        let before = try box.snapshot()
        for command in Self.commands {
            let result = box.run(command == "id" ? ["id", ".", "K3.1"] : [command, "."])
            #expect(result.stderr == [
                "flow \(command): .FLOW.md.renumber-1A2B is left by a flow renumber --write that did not finish",
                "flow \(command): .SOURCES.md.renumber-1A2B.kept is left by a flow renumber --write that did not finish",
            ])
            #expect(result.stdout.isEmpty)
            #expect(result.exitCode == 2)
        }
        #expect(box.run(["renumber", ".", "--write"]).exitCode == 2)
        #expect(try box.snapshot() == before)
    }

    @Test func `A write that was stopped is named, and its other problems are not`() throws {
        // The new SOURCES.md is in place and FLOW.md is not: the source lines no longer match.
        let box = try FlowBox.approvedThree()
        _ = box.write(steps: Self.steps("FLOW.md and the rename back", in: box.url))
        let left = try box.left()
        try #require(left.count == 2)
        let result = box.run(["renumber-check", "."])
        #expect(result.stderr == left.map { "flow renumber-check: \($0) is left by a flow renumber --write that did not finish" })
        #expect(result.exitCode == 2)
    }

    @Test func `A write that ends leaves none of its own names in the directory`() throws {
        let box = try FlowBox.approvedThree()
        #expect(box.run(["renumber", ".", "--write"]).exitCode == 0)
        #expect(try box.left().isEmpty)
        // The directory is read by the next command.
        #expect(box.run(["renumber-check", "."]).exitCode == 0)
    }
}
