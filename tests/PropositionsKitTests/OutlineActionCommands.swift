import Foundation
@testable import PropositionsKit

/// Runs the command blocks of the shared file of the outline actions as they are written there, so
/// that what the skills run and what the commands of the tool print can be compared.
enum OutlineActionCommands {
    /// Nil when this machine has no `jq` that the blocks accept (1.7 or later).
    static let available: Bool = {
        run(#"printf '[9007199254740993,9007199254740992]' | jq -e '.[0] != .[1]'"#, in: FileManager.default.temporaryDirectory).status == 0
    }()

    /// The `bash` blocks under a heading of the shared file, up to the next heading of that level.
    static func blocks(under heading: String) throws -> [String] {
        let section = try LedgerSkill.section(try OutlineSkill.sharedText(), from: "\n## \(heading)", to: "\n## ")
        return SkillShellTests.blocks(section).map(\.code)
    }

    static func run(_ script: String, in directory: URL) -> (status: Int32, out: [String]) {
        let process = Process(), pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = ["-c", script]
        process.currentDirectoryURL = directory
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return (-1, []) }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self).split(separator: "\n").map(String.init))
    }

    /// The write check of the shared file on `file` of an outline directory.
    static func writeCheck(_ file: String, in directory: URL) throws -> [String] {
        let block = try blocks(under: "The write check")[0].split(separator: "\n", omittingEmptySubsequences: false)
        // The first line names the file; the text says to change its value.
        guard block.first == "F=\"$SEC\"" else { return ["the block no longer begins with the line that names the file"] }
        return run("F='\(directory.appendingPathComponent(file).path)'\n" + block.dropFirst().joined(separator: "\n"), in: directory).out
    }

    /// The first command of status, which says what stands as approved.
    static func status(in directory: URL) throws -> [String] {
        let files = [("SEC", Outline.sectionFile), ("PAR", Outline.paragraphFile), ("APP", Outline.approvalFile)]
        let names = files.map { "\($0.0)='\(directory.appendingPathComponent($0.1).path)'" }.joined(separator: "; ")
        return run(names + "\n" + (try blocks(under: "status")[0]), in: directory).out
    }
}
