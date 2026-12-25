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
        ("% {PENDING: a}\nx", ["in a comment, not counted: main.tex:L1"]),
        ("\nx % {PENDING: a}", ["in a comment, not counted: main.tex:L2"]),
        ("\\begin{comment}\n{PENDING: a}\n\\end{comment}\n", ["in a comment, not counted: main.tex:L2"]),
        ("\\begin{filecontents}{a.txt}\n{PENDING: a}\n\\end{filecontents}\n", ["in a comment, not counted: main.tex:L2"]),
        ("\\begin{comment} old \\end{comment} {PENDING: a}\n", ["L1: to be supplied: a"]),
        ("\\begin{comment}\nold \\end{comment}\n{PENDING: a}\n", ["L3: to be supplied: a"]),
        ("\\newcommand{\\bc}{\\begin{comment}}\n{PENDING: a}\n", ["L2: to be supplied: a"]),
        ("\\begin{lstlisting}[caption={Fit, {PENDING: a}}]\nx\n\\end{lstlisting}", ["L1: to be supplied: a"]),
        ("\\Verb|100%| {PENDING: a}", ["L1: to be supplied: a"]),
        ("\\verb|%| {PENDING: a}", ["L1: to be supplied: a"]),
        ("\\mintinline{python}{a % b} {PENDING: a}", ["L1: to be supplied: a"]),
        ("\\url|https://x.org/%20| {PENDING: a}", ["L1: to be supplied: a"]),
        ("\\begin{alltt}\n100% {PENDING: a}\n\\end{alltt}", ["L2: to be supplied: a"]),
        ("\\end{document}\n{PENDING: a}", ["L2: to be supplied: a"]),
        ("\\iffalse\n{PENDING: a}\n\\fi", ["L2: to be supplied: a"]),
        ("{PENDING: a \\verb|}| b}", ["L1: to be supplied: a \\verb|}| b"]),
        ("{PENDING: a\n\\begin{comment}\nx\n\n\\end{comment}\nb}", ["L1: to be supplied: a b"]),
        ("{PENDING: a % x\n% y\nb}", ["L1: to be supplied: a b"]),
        ("{PENDING: a % x\n\nb}", ["L1: a placeholder without a closing brace before the next empty line"]),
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
        #expect(result.stdout.dropLast() == ArraySlice(lines.map { $0.hasPrefix("L") ? "main.tex:" + $0 : $0 }), "\(text)")
        #expect(result.exitCode == (lines.contains { $0.hasPrefix("L") } ? 1 : 0))
    }

    // spec-example: placeholders / files that are not read
    @Test(arguments: [
        ("\\subimport{a/}{b}\\import{c/}{d}", [#"L1: \subimport{a/}{b}"#, #"L1: \import{c/}{d}"#]),
        ("\\input part\n", [#"L1: \input{part}"#]),
        ("\\input\n{part}\n", [#"L1: \input{part}"#]),
        ("\\InputIfFileExists{part}{}{}", [#"L1: \InputIfFileExists{part}"#]),
        ("\\subfile{part}", [#"L1: \subfile{part}"#]),
        ("% \\subfile{part}\n\\verb|\\input part|", []),
        ("\\input{part}\n\\input part\n", []),
        ("\\let\\read=\\input{part}", []),
        ("\\let\\oldinput\\input\n\\section{A}", []),
        ("\\let\\read=\\input\n\\read{part}\\read part", [#"L2: \read{part}"#, #"L2: \read{part}"#]),
    ] as [(String, [String])])
    func `A file that is not read is not passed over`(text: String, lines: [String]) throws {
        let result = try Self.run(["main.tex": text, "part.tex": "{PENDING: a}"])
        #expect(result.stdout.filter { $0.hasPrefix("not read: ") } == lines.map { "not read: main.tex:" + $0 }, "\(text)")
        if !lines.isEmpty {
            #expect(result.stdout.last == "0 placeholder(s) in 1 file(s), \(lines.count) file(s) not read")
            #expect(result.exitCode == 1)
        }
    }

    // spectra-scenario: placeholders / The input tree cannot be read
    @Test func `An input tree that cannot be read is refused`() throws {
        #expect(try Self.run([:]).exitCode == 2)
        for (text, message) in [("\\input{gone}", "gone.tex"), ("\\input{main}", "cyclic"), ("\\input{/etc/hosts}", "absolute")] {
            let result = try Self.run(["main.tex": text])
            #expect(result.exitCode == 2 && result.stdout.isEmpty)
            #expect(result.stderr.first?.contains(message) == true, "\(text): \(result.stderr)")
        }
        let box = try LedgerOrderTests.Box()
        try Data([0x7B, 0xFF]).write(to: box.url.appendingPathComponent("main.tex"))
        #expect(PropositionsCLI.run(["placeholders", "--tex", "main.tex"], workingDirectory: box.url).exitCode == 2)
    }

    @Test func `A file is named from the directory of the main file, also through a symbolic link`() throws {
        let box = try LedgerOrderTests.Box()
        _ = try box.write("\\input{sec/a}\n", to: "real/main.tex")
        _ = try box.write("{PENDING: a}\n", to: "real/sec/a.tex")
        try FileManager.default.createSymbolicLink(at: box.url.appendingPathComponent("link"), withDestinationURL: box.url.appendingPathComponent("real"))
        let result = PropositionsCLI.run(["placeholders", "--tex", "link/main.tex"], workingDirectory: box.url)
        #expect(result.stdout.first == "sec/a.tex:L1: to be supplied: a")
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
