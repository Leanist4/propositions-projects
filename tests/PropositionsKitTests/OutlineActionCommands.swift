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
        // The first line names the file; the text says to change its value.
        guard let block = try blocks(under: "The write check").first(where: { $0.hasPrefix("F=\"$SEC\"\n") })?
            .split(separator: "\n", omittingEmptySubsequences: false) else { return ["no block begins with the line that names the file"] }
        return run("F='\(directory.appendingPathComponent(file).path)'\n" + block.dropFirst().joined(separator: "\n"), in: directory).out
    }

    /// The names that the lines that begin every call give the files of an outline.
    static func names(_ directory: URL) -> String {
        let files = [("SEC", Outline.sectionFile), ("PAR", Outline.paragraphFile), ("APP", Outline.approvalFile), ("CHO", Outline.choiceFile)]
        return "O='\(directory.path)'; " + files.map { "\($0.0)='\(directory.appendingPathComponent($0.1).path)'" }.joined(separator: "; ") + "\n"
    }

    /// The check of the choices, on the files of an outline directory.
    static func choiceCheck(in directory: URL) throws -> [String] {
        guard let block = try blocks(under: "The write check").first(where: { $0.hasPrefix("C=\"$CHO\"\nP=\"$PAR\"\n") }) else { return ["no such block"] }
        return run(names(directory) + block, in: directory).out
    }

    /// The commands of status that are the skill's own, not the tool's.
    private static func ownStatus() throws -> [String] { try blocks(under: "status").filter { $0.hasPrefix("jq ") } }

    /// The first command of status, which says what stands as approved.
    static func status(in directory: URL) throws -> [String] {
        run(names(directory) + (try ownStatus()[0]), in: directory).out
    }

    /// The commands that count the locators: the lines that name a record, and the list of the files
    /// read, one line each. `root` is the repository.
    static func locators(in directory: URL, root: URL, stage: URL) throws -> (records: Set<String>, files: Set<String>) {
        let commands = try blocks(under: "Locators: do they resolve").filter { $0.hasPrefix("P=\"$PAR\"\n") }
        let begin = names(directory) + "R=\"$(cd '\(root.path)' && pwd -P)\"; STAGE='\(stage.path)'\n"
        var lines = run(begin + commands[0], in: root).out
        let names = try String(contentsOf: stage.appendingPathComponent("locator-files.txt"), encoding: .utf8).split(separator: "\n")
        for number in names.indices {
            let out = run(begin + commands[1].replacingOccurrences(of: "\nN=1\n", with: "\nN=\(number + 1)\n"), in: root).out
            // Nothing printed: no locator that names the file resolves; the first command says which records do.
            lines += out.isEmpty ? lines.filter { $0.hasPrefix("\"\(names[number])\" is named by ") } : out
        }
        let records = lines.filter { !$0.hasPrefix("ok ") && $0.first?.isNumber == false && !($0.contains(" is named by ") && !missing($0, lines)) }
            .flatMap { line in line.matches(of: /"(p-[0-9]+)"/).map { String($0.output.1) } }
        let list = try String(contentsOf: stage.appendingPathComponent("checker-files.jsonl"), encoding: .utf8)
        return (Set(records), Set(OutlineCommitments.objects(Data(list.utf8)).map { "\($0["file"]?.string ?? "") \($0["path"]?.string ?? "")" }))
    }

    /// Whether the line that says which records name a file is there twice: once in the list, once
    /// because the file was not read.
    private static func missing(_ line: String, _ lines: [String]) -> Bool { lines.filter { $0 == line }.count > 1 }

    /// The second command of status, which says what differs.
    static func differences(in directory: URL) throws -> [String] {
        run(names(directory) + (try ownStatus()[1]), in: directory).out
    }

    /// The commands of approve: the copies, the ids of the sections shown, and the record, for the
    /// sections `ids` (every section when nil).
    static func approve(_ ids: [String]?, statement: String, stage: URL, in directory: URL) throws -> [String] {
        let commands = try blocks(under: "approve").filter { !$0.isEmpty }
        let begin = names(directory) + "STAGE='\(stage.path)'\n"
        var out = run(begin + commands[0], in: directory).out + run(begin + commands[1], in: directory).out
        if let ids { try JSONEncoder().encode(ids).write(to: stage.appendingPathComponent("shown-ids.json")) }
        try Data("\"all-shown\"\n\(statement)\n".utf8).write(to: stage.appendingPathComponent("approval-input.txt"))
        out += run(begin + commands[2], in: directory).out
        return out
    }
}
