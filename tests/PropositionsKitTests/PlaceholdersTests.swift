import Foundation
import Testing
@testable import PropositionsKit

/// `propositions placeholders` (issue 81): every `{PENDING: …}` left in a manuscript.
struct PlaceholdersTests {
    static func run(_ files: [String: String], _ arguments: [String] = ["--tex", "main.tex"]) throws -> CommandResult {
        let box = try LedgerOrderTests.Box()
        for (name, text) in files { _ = try box.write(text, to: name) }
        return PropositionsCLI.run(["placeholders"] + arguments, workingDirectory: box.url)
    }

    // spec-example: placeholders / a placeholder in the main file and one in an included file
    @Test func `Each placeholder is listed with its file, its line and what is to be supplied`() throws {
        let result = try Self.run([
            "main.tex": "\\begin{document}\nWe tested {PENDING: the number of participants} people.\n\\input{sections/results}\n\\end{document}\n",
            "sections/results.tex": "One.\n\nThe effect was {PENDING: the estimate\n  and its {95\\%} interval}.\n",
        ])
        #expect(result.stdout == [
            "main.tex:L2: to be supplied: the number of participants",
            "sections/results.tex:L3: to be supplied: the estimate and its {95\\%} interval",
            "2 placeholder(s) in 2 file(s)",
        ])
        #expect(result.stderr.isEmpty)
        #expect(result.exitCode == 1)
    }

    // spectra-scenario: placeholders / A manuscript without a placeholder
    @Test func `A manuscript without a placeholder reports zero`() throws {
        let result = try Self.run(["main.tex": "PENDING: x. The {pending: y} case.\n"])
        #expect(result == CommandResult(stdout: ["0 placeholder(s) in 1 file(s)"], exitCode: 0))
    }

    // spec-example: placeholders / what counts
    @Test(arguments: [
        ("% {PENDING: a}\nx", []),
        ("x % {PENDING: a}", []),
        ("\\begin{comment}\n{PENDING: a}\n\\end{comment}\n", []),
        ("5\\% {PENDING: a}", ["L1: to be supplied: a"]),
        ("{PENDING: a % not this }\nb}", ["L1: to be supplied: a b"]),
        ("\\begin{verbatim}\n% {PENDING: a}\n\\end{verbatim}", ["L2: to be supplied: a"]),
        ("\\url{https://x.org/%20{PENDING: id}}", ["L1: to be supplied: id"]),
        ("\\cite{{PENDING: key}} {PENDING: b}", ["L1: to be supplied: key", "L1: to be supplied: b"]),
        ("{PENDING: a\n\nb}", ["L1: a placeholder without a closing brace before the next empty line"]),
        ("{PENDING: a", ["L1: a placeholder without a closing brace before the next empty line"]),
        ("{PENDING: }", ["L1: a placeholder that does not say what is to be supplied"]),
    ] as [(String, [String])])
    func `What counts as a placeholder`(text: String, lines: [String]) throws {
        let result = try Self.run(["main.tex": text])
        #expect(result.stdout.dropLast() == ArraySlice(lines.map { "main.tex:" + $0 }), "\(text)")
        #expect(result.exitCode == (lines.isEmpty ? 0 : 1))
    }

    // spectra-scenario: placeholders / A file that is not read
    @Test func `A file that is not read is not passed over`() throws {
        let skipped = try Self.run(["main.tex": "x\n\\subimport{a/}{b}\n"])
        #expect(skipped.exitCode == 1)
        #expect(skipped.stdout.first?.hasPrefix("not read: ") == true)
        #expect(skipped.stdout.last == "0 placeholder(s) in 1 file(s), 1 import(s) not read")
        #expect(try Self.run([:]).exitCode == 2)
        #expect(try Self.run(["main.tex": "\\input{gone}\n"]).exitCode == 2)
    }

    @Test func `The command has a help page of its own`() {
        let help = PropositionsCLI.run(["placeholders", "--help"], workingDirectory: repositoryRoot)
        #expect(help.exitCode == 0)
        #expect(help.stdout.joined(separator: "\n").contains("USAGE: propositions placeholders") || help.stdout.joined().contains("USAGE: placeholders"))
    }

    /// The form is the one `write check` counts.
    @Test func `The form is the one of write check`() {
        #expect(WriteParagraph.placeholder == "{PENDING:")
    }
}
