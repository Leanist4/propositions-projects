import ArgumentParser
import Foundation
import Testing
@testable import PropositionsKit

/// Every command of `propositions` prints its own help (issue 230). The commands are taken from the
/// tree the parser reads, so that a new one is tested without being named here.
struct HelpTests {
    /// Each command below `parent`, groups included, with the words that name it.
    static func commands(
        below parent: any ParsableCommand.Type = Root.self, path: [String] = []
    ) throws -> [(path: [String], type: any ParsableCommand.Type)] {
        try parent.configuration.subcommands.flatMap { type in
            let name = try #require(type.configuration.commandName, "\(type) has no command name")
            return [(path + [name], type)] + (try commands(below: type, path: path + [name]))
        }
    }

    // spec-example: citation-order / the help of every command
    @Test func `Every command prints its own help`() throws {
        let commands = try Self.commands()
        #expect(commands.contains { $0.path == ["outline", "length"] }, "the walk does not go below a group")
        for (path, type) in commands {
            let name = path.joined(separator: " ")
            for arguments in [path + ["--help"], path + ["-h"], ["help"] + path] {
                let result = PropositionsCLI.run(arguments, workingDirectory: repositoryRoot)
                #expect(result.exitCode == 0 && result.stderr.isEmpty, "\(arguments)")
                // The parser breaks a long abstract into lines.
                #expect(result.stdout.joined(separator: " ").hasPrefix("OVERVIEW: \(type.configuration.abstract)"), "\(arguments)")
                #expect(result.stdout.contains { "\($0) ".hasPrefix("USAGE: propositions \(name) ") }, "\(arguments)")
            }
        }
    }

    // spec-example: citation-order / the help of every command
    @Test(arguments: [([String](), "propositions <subcommand>"), (["bogus"], "propositions <subcommand>"),
                      (["outline", "bogus"], "propositions outline <subcommand>"),
                      (["outline", "check", "status"], "propositions outline check <directory> [--copies <copies>]")])
    func `A word that names no command changes no help`(words: [String], usage: String) {
        let result = PropositionsCLI.run(words + ["--help"], workingDirectory: repositoryRoot)
        #expect(result.exitCode == 0)
        #expect(result.stdout.contains("USAGE: \(usage)"))
    }
}
