import Foundation
import Testing
@testable import PropositionsKit

/// The outline skills use the tool for three checks where it is installed and new enough, and their
/// own commands elsewhere (issue 102): the two are run on the same outlines and compared.
struct OutlineToolTests {
    typealias Box = LedgerOrderTests.Box

    static let section = #"{"id":"s-a","heading":"A","says":"Section A says this."}"#
    static func paragraph(_ id: String, _ extra: String = "", basis: String = "") -> String {
        #"{"id":"\#(id)","section":"s-a","points":[{"id":"\#(id).1","text":"A point."\#(basis)}]\#(extra)}"#
    }

    static func write(_ sections: [String], _ paragraphs: [String], to box: Box) throws -> URL {
        _ = try box.write(sections.map { $0 + "\n" }.joined(), to: "o/outline-sections.jsonl")
        _ = try box.write(paragraphs.map { $0 + "\n" }.joined(), to: "o/outline-paragraphs.jsonl")
        return box.url.appendingPathComponent("o")
    }

    /// One break of each rule the skill's own check knows, each on line 2 of its file.
    static let broken: [(sections: [String], paragraphs: [String])] = {
        let good = paragraph("p-1")
        let second = [
            "[1]", "not JSON", #"{"id":"p-2","section":"s-a","points":[{"id":"p-2.1","text":"T."}],"n":01}"#,
            paragraph("p-2", #","note":"a\u0007b""#), paragraph("p-2", #","n":1e400"#),
            #"{"id":"p-2","section":"s-a","points":7}"#, #"{"section":"s-a","points":[{"id":"p-2.1","text":"T."}]}"#,
            #"{"id":"p-2","section":"s-a","points":[{"text":"T."}]}"#,
            paragraph("p-2", #","moved_to":"another paper""#), paragraph("p-2", #","edits":"the bound is sharper""#),
            paragraph("p-2", #","from":[{"file":"m.tex","label":"a"}],"replaces":[{"file":"m.tex","label":"a"}]"#),
            paragraph("p-2", #","opens":[{"id":"c-1","kind":"wish"}]"#), paragraph("p-2", #","discharges":[]"#),
            paragraph("p-2", #","dropped":"cut","opens":[{"id":"c-1","kind":"aim"}]"#),
            paragraph("p-2", #","enters_with":"""#), paragraph("p-2", #","hands_on":7"#), paragraph("p-2", #","order":"free""#),
        ].map { ([section], [good, $0]) }
        let heads = [
            #"{"id":"s-b","heading":"B","says":"S.","part":"online"}"#, #"{"id":"s-b","heading":"B","says":"S.","length":0}"#,
            #"{"id":"s-b","heading":"B","says":"S.","unread":[]}"#, #"{"heading":"B","says":"S."}"#,
        ].map { ([section, $0], [good]) }
        return second + heads
    }()

    // spec-example: article-outline / the skill's commands and the tool on the same outlines
    @Test func `The skill's check after a write and the tool agree`() throws {
        guard OutlineActionCommands.available else { return }
        let fine = try Box()
        let directory = try Self.write([Self.section], [Self.paragraph("p-1", #","from":[{"file":"m.tex","label":"a"}],"enters_with":"Why?""#)], to: fine)
        #expect(PropositionsCLI.run(["outline", "check", "o"], workingDirectory: fine.url).stdout == ["ok outline check"])
        for file in [Outline.sectionFile, Outline.paragraphFile] {
            #expect(try OutlineActionCommands.writeCheck(file, in: directory) == ["ok write check: 1 records"])
        }
        for (sections, paragraphs) in Self.broken {
            let box = try Box()
            let place = try Self.write(sections, paragraphs, to: box)
            let file = sections.count > 1 ? Outline.sectionFile : Outline.paragraphFile
            let line = sections.last! + " / " + paragraphs.last!
            #expect(try OutlineActionCommands.writeCheck(file, in: place).contains { $0.hasPrefix("line 2: ") }, "the skill's own check: \(line)")
            let found = PropositionsCLI.run(["outline", "check", "o"], workingDirectory: box.url)
            #expect(found.exitCode == 1 && found.stdout.contains { $0.hasPrefix("\(file) line 2: ") }, "the tool: \(line) → \(found)")
        }
        // An id used twice, which both report by the lines it is on.
        let twice = try Box()
        let place = try Self.write([Self.section], [Self.paragraph("p-1"), Self.paragraph("p-1")], to: twice)
        #expect(try OutlineActionCommands.writeCheck(Outline.paragraphFile, in: place).contains(#"id "p-1" is on lines 1, 2"#))
        #expect(PropositionsCLI.run(["outline", "check", "o"], workingDirectory: twice.url).stdout.contains(#"outline-paragraphs.jsonl: id "p-1" is on lines 1, 2"#))
    }

    /// What only the tool reports does not stop an approval: the skill's own commands decide.
    // spec-example: article-outline / what the tool reports and the skill's commands do not
    @Test func `What the tool reports and the skill's commands do not`() throws {
        guard OutlineActionCommands.available else { return }
        let box = try Box()
        let old = #"{"id":"s-a","role":"intro","heading":"A","says":"Section A says this."}"#
        let directory = try Self.write([Self.section], [Self.paragraph("p-1", #","uses":["p-9"]"#)], to: box)
        _ = try box.write(#"{"approved_at":"2026-11-13T16:30:00+08:00","statement":"Yes.","sections":[{"section":\#(old),"paragraphs":[\#(Self.paragraph("p-1"))]}]}"# + "\n",
                          to: "o/outline-approvals.jsonl")
        let found = PropositionsCLI.run(["outline", "check", "o"], workingDirectory: box.url)
        #expect(found.exitCode == 1)
        #expect(found.stdout.contains { $0.hasPrefix("outline-approvals.jsonl line 1: ") } && found.stdout.contains { $0.contains(#"uses names "p-9""#) }, "\(found)")
        for file in [Outline.sectionFile, Outline.paragraphFile] {
            #expect(try OutlineActionCommands.writeCheck(file, in: directory) == ["ok write check: 1 records"])
        }
        let own = try OutlineActionCommands.status(in: directory)
        #expect(own.last == "ok status")
        #expect(PropositionsCLI.run(["outline", "status", "o"], workingDirectory: box.url).stdout == own)
    }

    @Test func `The skill's count of the locators and the tool agree`() throws {
        guard OutlineActionCommands.available else { return }
        let box = try Box()
        _ = try box.write("\\section{A}\\label{sec:a}\nIt was  early.\nIt was late. It was late.\n", to: "paper/main.tex")
        _ = try box.write("Hidden words.\n", to: "paper/gen.tex")
        _ = try box.write("Other words.\n", to: "paper/other.tex")
        _ = try box.write("gen.tex\n", to: ".gitignore")
        #expect(OutlineActionCommands.run("git init -q .", in: box.url).status == 0)
        func from(_ locator: String, _ key: String = "from") -> String { #","\#(key)":[\#(locator)]"# }
        let main = #""file":"paper/main.tex""#
        let paragraphs = [
            Self.paragraph("p-1", from("{\(main),\"label\":\"sec:a\"}")),
            Self.paragraph("p-2", from("{\(main),\"starts\":\"It was early.\"}")),
            Self.paragraph("p-3", from("{\(main),\"starts\":\"It was late.\"}")),
            Self.paragraph("p-4", from(#"{"file":"paper/gen.tex","starts":"Hidden"}"#)),
            Self.paragraph("p-5", from("{\(main),\"label\":\"none\"}", "replaces")),
            Self.paragraph("p-6", basis: from(#"{"file":"paper/other.tex","starts":"Other words."}"#, "basis")),
            Self.paragraph("p-7", basis: from(#"{"file":"paper/other.tex","starts":"No such words."}"#, "basis")),
            Self.paragraph("p-8", #","from":[]"#),
            Self.paragraph("p-9", from(#"{"file":"paper/nowhere.tex","starts":"x"}"#)),
        ]
        let directory = try Self.write([Self.section], paragraphs, to: box)
        let stage = box.url.appendingPathComponent("stage")
        try FileManager.default.createDirectory(at: stage, withIntermediateDirectories: true)
        let own = try OutlineActionCommands.locators(in: directory, root: box.url, stage: stage)
        #expect(own.records == ["p-3", "p-4", "p-5", "p-7", "p-8", "p-9"], "\(own.records)")

        let list = stage.appendingPathComponent("checker-files.jsonl")
        let tool = PropositionsCLI.run(["outline", "locators", "--root=.", "--list=stage/checker-files.jsonl", "--", "o"], workingDirectory: box.url)
        #expect(tool.exitCode == 1)
        #expect(Set(tool.stdout.flatMap { $0.matches(of: /^"(p-[0-9]+)"/).map { String($0.output.1) } }) == own.records, "\(tool)")
        let read = OutlineCommitments.objects(try Data(contentsOf: list)).map { "\($0["file"]?.string ?? "") \($0["path"]?.string ?? "")" }
        #expect(read.count == 2)
        #expect(Set(read) == own.files)
    }

    // spec-example: article-outline / the copies kept for an approval
    @Test func `The copies kept for an approval`() throws {
        let box = try Box()
        _ = try box.write("Some words.\n", to: "main.tex")
        #expect(OutlineActionCommands.run("git init -q .", in: box.url).status == 0)
        let good = Self.paragraph("p-1", #","from":[{"file":"main.tex","starts":"Some words."}]"#)
        _ = try Self.write([Self.section], [good.replacingOccurrences(of: "Some words.", with: "Gone."), "[1]"], to: box)
        _ = try box.write(Self.section + "\n", to: "stage/shown-sections.jsonl")
        _ = try box.write(good + "\n", to: "stage/shown-paragraphs.jsonl")
        _ = try box.write("", to: "stage/shown-choices.jsonl")
        func run(_ arguments: [String]) -> CommandResult { PropositionsCLI.run(["outline"] + arguments, workingDirectory: box.url) }
        #expect(run(["check", "o"]).exitCode == 1)
        #expect(run(["check", "--copies=stage", "--", "o"]) == CommandResult(stdout: ["ok outline check"], exitCode: 0))
        #expect(run(["locators", "--root=.", "--", "o"]).exitCode == 1)
        #expect(run(["locators", "--root=.", "--copies=stage", "--list=stage/list.jsonl", "--", "o"]) == CommandResult(stdout: ["ok locators"], exitCode: 0))
        let list = box.url.appendingPathComponent("stage/list.jsonl")
        #expect(try String(contentsOf: list, encoding: .utf8).hasPrefix(#"{"file": "main.tex", "path": "/"#))
        // The list it made is written over; a file of anything else is not.
        #expect(run(["locators", "--root=.", "--copies=stage", "--list=stage/list.jsonl", "--", "o"]).exitCode == 0)
        let refused = run(["locators", "--root=.", "--list=main.tex", "--", "o"])
        #expect(refused == CommandResult(stderr: ["outline locators: main.tex is there and is not a list this command made"], exitCode: 2))
        #expect(try String(contentsOf: box.url.appendingPathComponent("main.tex"), encoding: .utf8) == "Some words.\n")
    }

    // spec-example: article-outline / the tool that is too old or not there
    @Test func `The tool that is too old or not there`() throws {
        guard OutlineActionCommands.available else { return }
        let text = try LedgerSkill.section(try OutlineSkill.sharedText(), from: "\n### The plugin's tool\n", to: "\n## ")
        let block = try #require(SkillShellTests.blocks(text).first?.code)
        let box = try Box()
        for (launcher, used) in [("echo 0.8.1", false), ("echo 0.9.0", true), ("echo 0.10.2", true), ("echo 1.0.0", true),
                                 ("echo 'propositions: NOT RUN (not installed)'; exit 3", false), ("echo 'propositions: NOT RUN (v0.9.0)'", false), ("exit 0", false)] {
            _ = try box.write(launcher + "\n", to: "launcher.sh")
            let out = OutlineActionCommands.run("CLI=(bash launcher.sh)\n" + block, in: box.url).out
            #expect((out == ["ok the tool is used"]) == used && out.count == 1, "\(launcher) → \(out)")
        }
        #expect(OutlineActionCommands.run(block, in: box.url).out.first?.hasPrefix("the tool is not used") == true)
    }

    /// Every reader of the shared file sets the call of the launcher in its own text, and the blocks
    /// that call the tool name commands and options the tool has.
    @Test func `The readers set the launcher, and the tool knows what the blocks call`() throws {
        for skill in OutlineSkill.readers {
            let blocks = SkillShellTests.blocks(try LedgerSkill.text(skill)).map(\.code)
            #expect(blocks.contains { $0.contains(#"CLI=(bash "$PLUGIN_ROOT/hooks/run-cli.sh" "${CLAUDE_PLUGIN_DATA}")"#) && $0.contains(#"PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}""#) }, "\(skill)")
        }
        let calls = SkillShellTests.blocks(try OutlineSkill.sharedText()).flatMap { $0.code.split(separator: "\n") }
            .filter { $0.trimmingCharacters(in: .whitespaces).hasPrefix("\"${CLI[@]}\" outline") && !$0.contains("outline edit") && !$0.contains("outline confirm") }
        #expect(calls.count == 3)
        let box = try Box()
        _ = try Self.write([Self.section], [Self.paragraph("p-1")], to: box)
        #expect(OutlineActionCommands.run("git init -q .", in: box.url).status == 0)
        for call in calls {
            let arguments = call.trimmingCharacters(in: .whitespaces).split(separator: " ").dropFirst().map {
                $0.replacingOccurrences(of: "\"", with: "").replacingOccurrences(of: "$STAGE/", with: "").replacingOccurrences(of: "$O", with: "o").replacingOccurrences(of: "$R", with: ".")
            }
            #expect(PropositionsCLI.run(arguments, workingDirectory: box.url).exitCode == 0, "\(call)")
        }
    }
}
