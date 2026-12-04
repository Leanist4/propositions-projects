import CryptoKit
import Foundation
import Testing
@testable import PropositionsKit

/// An invented flow directory for the tests of `propositions flow renumber`, `renumber-check` and
/// `id`. Every text in these fixtures is made up; none comes from a manuscript.
final class FlowBox {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory.appendingPathComponent("flow-renumber-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit {
        // A test can leave the directory read-only, or a file marked immutable.
        try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: url.path)
        for name in (try? FileManager.default.contentsOfDirectory(atPath: url.path)) ?? [] {
            try? FileManager.default.setAttributes([.immutable: false], ofItemAtPath: url.appendingPathComponent(name).path)
        }
        try? FileManager.default.removeItem(at: url)
    }

    @discardableResult
    func write(_ text: String, to name: String) throws -> URL {
        try write(Data(text.utf8), to: name)
    }

    @discardableResult
    func write(_ data: Data, to name: String) throws -> URL {
        let file = url.appendingPathComponent(name)
        try data.write(to: file)
        return file
    }

    func data(_ name: String) throws -> Data {
        try Data(contentsOf: url.appendingPathComponent(name))
    }

    func text(_ name: String) throws -> String {
        String(decoding: try data(name), as: UTF8.self)
    }

    /// The names in the directory, sorted.
    func names() throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: url.path).sorted()
    }

    /// Every file of the directory with its bytes, to see that a command changed nothing.
    func snapshot() throws -> [String: Data] {
        var files: [String: Data] = [:]
        for name in try names() { files[name] = try data(name) }
        return files
    }

    /// The SHA-256 of a file as `shasum -a 256` prints it, computed here from the bytes on disk.
    func sha(_ name: String) throws -> String {
        SHA256.hash(data: try data(name)).map { String(format: "%02x", $0) }.joined()
    }

    /// Appends an approval entry of `version` that records the two files as they are now.
    func approve(version: Int, at time: String = "2026-12-02 15:40 +08:00") throws {
        let entry = FlowCase.approval(version: version, flow: try sha("FLOW.md"), sources: try sha("SOURCES.md"), at: time)
        let earlier = (try? text("APPROVALS.md")) ?? ""
        try write(earlier + entry, to: "APPROVALS.md")
    }

    /// Writes `FLOW.md` and the `SOURCES.md` that matches it, one source line `new` for each position.
    func lay(_ flow: String, version: Int) throws {
        try write(flow, to: "FLOW.md")
        try write(FlowCase.sources(for: flow, version: version), to: "SOURCES.md")
    }

    /// Runs `propositions flow <arguments>` with the directory as the working directory, so that
    /// a test names the flow directory as `.`.
    func run(_ arguments: [String]) -> CommandResult {
        PropositionsCLI.run(["flow"] + arguments, workingDirectory: url)
    }

    /// Runs `propositions flow renumber . --write` with the operations on files a test gives, so
    /// that the test can make one step of the write fail.
    func write(steps: FlowWriteSteps) -> CommandResult {
        FlowRun.renumber(directory: ".", write: true, all: false, workingDirectory: url, steps: steps)
    }

    func path(_ name: String) -> String { url.appendingPathComponent(name).path }

    /// The number the file system gives the file under a name: two names of one file share it.
    func inode(_ name: String) throws -> UInt64 {
        var info = stat()
        try #require(lstat(path(name), &info) == 0)
        return UInt64(info.st_ino)
    }

    /// The permission bits of a file.
    func mode(_ name: String) throws -> Int {
        var info = stat()
        try #require(lstat(path(name), &info) == 0)
        return Int(info.st_mode & 0o7777)
    }

    func setMode(_ mode: Int, of name: String) throws {
        try FileManager.default.setAttributes([.posixPermissions: mode], ofItemAtPath: path(name))
    }

    /// The names a write creates beside the files and removes when it ends.
    func left() throws -> [String] { try names().filter { $0.contains(".renumber-") } }

    /// An approved flow of three positions at version 3 in which two ids would change.
    static func approvedThree() throws -> FlowBox {
        let box = try FlowBox()
        try box.lay(FlowCase.text(FlowCase.three), version: 3)
        try box.approve(version: 3)
        return box
    }
}

/// What a test reads back from inside a write. The write runs on the thread of the test.
final class FlowSeen: @unchecked Sendable {
    var modes: [String: Int] = [:]
    var calls = 0
}

enum FlowCase {
    static func approval(version: Int, flow: String, sources: String, at time: String) -> String {
        """
        ## approval \(time)

        - version: \(version)
        - FLOW.md: \(flow)
        - SOURCES.md: \(sources)
        - Author's statement:
          > I approve this flow.


        """
    }

    /// The lines joined with line feeds, the last one ended too.
    static func text(_ lines: [String]) -> String {
        lines.map { $0 + "\n" }.joined()
    }

    /// The sources file that matches a flow file: its section lines repeated, and `- <id> | new`
    /// for each position line. It reads the fixture by the first characters of a line only.
    static func sources(for flow: String, version: Int, ending: String = "\n") -> String {
        var lines = ["> version: \(version)"]
        // Split at the bytes: a carriage return and a line feed are one Character to String.
        let flowLines = flow.utf8.split(separator: UInt8(ascii: "\n"), omittingEmptySubsequences: false).map { bytes -> String in
            String(decoding: bytes.last == UInt8(ascii: "\r") ? bytes.dropLast() : bytes, as: UTF8.self)
        }
        for line in flowLines {
            if line.hasPrefix("# Section ") || line.hasPrefix("# Appendix ") { lines.append(line) }
            if line.hasPrefix("- "), let bar = line.range(of: " | ") {
                lines.append("- \(line[line.index(line.startIndex, offsetBy: 2)..<bar.lowerBound]) | new")
            }
        }
        return lines.map { $0 + ending }.joined()
    }

    /// Lines 1 to 4 of the small flow the format examples use.
    static let head = [
        "# A ferry study: the flow",
        "# Section 1. Setting",
        "## K3 Why the timetable changed",
        "> point: The second ferry was withdrawn.",
    ]

    /// The flow of the example "new ids of a flow whose positions were moved and removed": seven
    /// positions under three ideas, the last position on line 15.
    static let seven = [
        "# A ferry study: the flow",
        "# Section 1. Setting",
        "## K3 Why the timetable changed",
        "> point: The second ferry was withdrawn.",
        "- K3.1 | question | Why did the timetable change?",
        "- K3.9 | claim | The second ferry was withdrawn.",
        "- K3.6 | support | The harbour record gives the date.",
        "- K2.4 | context | Two ferries served the island.",
        "## K3b The winter exception",
        "> point: In winter one crossing stayed.",
        "- K3.12 | claim | One winter crossing stayed.",
        "## K4 What replaced it",
        "> point: A bus replaced the evening crossing.",
        "- K3.2 | claim | A bus replaced the evening crossing.",
        "- K4.03 | support | The bus met the early ferry.",
    ]

    /// A flow of one idea whose three positions become K3.1, K3.2 and K3.3: two ids change.
    static let three = [
        "# A ferry study: the flow",
        "# Section 1. Setting",
        "## K3 Why the timetable changed",
        "> point: The second ferry was withdrawn.",
        "- K3.1 | question | Why did it change?",
        "- K3.9 | claim | The ferry was withdrawn.",
        "- K3.6 | support | The harbour record gives the date.",
    ]
}
