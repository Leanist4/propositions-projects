import Foundation
import Testing
@testable import PropositionsKit

/// The plugin `cite-check` (issue 220): what its skill, its agents and its format document say agrees
/// with the command, and the two plugins that touch citations say which does what.
struct CiteCheckPluginTests {
    static let root = "plugins/cite-check/"
    static func text(_ path: String) throws -> String {
        try String(contentsOf: repositoryRoot.appendingPathComponent(path), encoding: .utf8)
    }
    static func skill() throws -> String { try text(root + "skills/cite-check/SKILL.md") }
    static func flat(_ text: String) -> String { AuditCitations.collapsed(text) }

    @Test(arguments: ["source-reader", "verdict-challenger"])
    func `An agent has the name of its file and can only read`(name: String) throws {
        let lines = try Self.text(Self.root + "agents/\(name).md").components(separatedBy: "\n")
        let front = lines.dropFirst().prefix { $0 != "---" }
        #expect(front.contains("name: \(name)"))
        #expect(front.filter { $0.hasPrefix("tools:") } == ["tools: Read, Grep"])
        #expect(try Self.skill().contains("`cite-check:\(name)`"))
        #expect(try Self.text(Self.root + "README.md").contains("`\(name)`"))
    }

    /// The verdicts are written in five places; the command refuses any other word.
    @Test func `The documents and the command use the same words`() throws {
        let format = try Self.text(Self.root + "docs/RECORDS.md")
        for verdict in CiteCheck.verdicts { #expect(format.contains("| `\(verdict)` | "), "\(verdict)") }
        for word in CiteCheck.works + CiteCheck.notices + CiteCheck.access { #expect(format.contains("`\(word)`"), "\(word)") }
        for code in 1...6 { #expect(format.contains("| C\(code) | ")) }
        #expect(format.contains("at least \(CiteCheck.minimumQuote) characters"))
        for agent in ["source-reader", "verdict-challenger"] {
            let text = try Self.text(Self.root + "agents/\(agent).md")
            for verdict in CiteCheck.verdicts where verdict != "unconfirmed" { #expect(text.contains("`\(verdict)`"), "\(agent): \(verdict)") }
            #expect(!text.contains("`unconfirmed`"), "\(agent) reads a full text, so it does not give this verdict")
        }
    }

    @Test func `Every key of a printed record is in the format document`() throws {
        let format = try Self.text(Self.root + "docs/RECORDS.md")
        let box = try LedgerOrderTests.Box()
        _ = try box.write("\\cite{A}\n\\bibitem{A} One.\n", to: "main.tex")
        let printed = CiteCheckCLI.run(["list", "--tex", "main.tex", "--records"], workingDirectory: box.url).stdout
        #expect(printed.count == 2)
        let keys = try Set(printed.flatMap { try JSONValue.parse($0).members!.map(\.key) }).subtracting(["kind"])
        #expect(keys.count > 10)
        for key in keys { #expect(format.contains("`\(key)`"), "\(key)") }
    }

    /// Each command line of the skill, with a manuscript and a directory in place of what stands in `<…>`.
    @Test func `The commands of the skill run as they are written`() throws {
        let box = try LedgerOrderTests.Box()
        _ = try box.write("\\cite{A}\n\\bibitem{A} One.\n", to: "main.tex")
        _ = try box.write("", to: "cite-check.jsonl")
        _ = try box.write("One.\n", to: "work.txt")
        let blocks = SkillShellTests.blocks(try Self.skill()).map(\.code)
        let lines = blocks.flatMap { $0.split(separator: "\n") }.map { $0.trimmingCharacters(in: .whitespaces) }.filter { $0.hasPrefix("cite-check ") }
        #expect(lines.count == 4)
        for line in lines {
            let filled = line.replacingOccurrences(of: "<main file>", with: "main.tex").replacingOccurrences(of: "<directory>/", with: "")
                .replacingOccurrences(of: "<name>.<json or txt>", with: "work.txt").replacingOccurrences(of: "<name>", with: "work")
            let words = filled.components(separatedBy: " > ")[0].split(separator: " ").dropFirst().map { $0.trimmingCharacters(in: ["'"]) }
            #expect(!filled.contains("<"), "\(line)")
            #expect(CiteCheckCLI.run(words, workingDirectory: box.url).exitCode != 2, "\(line)")
        }
    }

    @Test func `The skill has the steps it says, and one task for each`() throws {
        let skill = try Self.skill()
        let steps = skill.matches(of: #/(?m)^## Step (\d+): /#).map { Int($0.output.1)! }
        #expect(steps == Array(1...8))
        #expect(Self.flat(skill).contains("make one task with `TaskCreate` for each of the eight steps below"))
        // The two lines another skill goes by are those the command prints.
        for word in ["CLEAR", "STOP"] { #expect(skill.contains("- `cite-check: \(word)`: ")) }
    }

    // spectra-scenario: umbrella-marketplace-layout / Checking citations against the works
    @Test func `The two skills that touch citations say which does what`() throws {
        let audit = Self.flat(try Self.text("plugins/propositions/skills/prop-audit/SKILL.md"))
        let own = Self.flat(try Self.skill())
        let end = try #require(audit.range(of: "allowed-tools:"))
        #expect(audit[..<end.lowerBound].contains("R2 compares keys and labels only") && audit[..<end.lowerBound].contains("/cite-check:cite-check"))
        #expect(audit[end.upperBound...].contains("R2 does not read the cited works."))
        #expect(own.contains("Not for comparing only keys and labels (propositions:prop-audit does that without reading the works)"))
        #expect(Self.flat(try Self.text(Self.root + "README.md")).contains("`propositions:prop-audit` compares the keys and labels of citations with the bibliography (rule R2) and does not read the cited works."))
    }

    @Test func `The plugin depends on no other and holds no program`() throws {
        let manifest = try JSONValue.parse(Self.text(Self.root + ".claude-plugin/plugin.json"))
        #expect(!manifest.has("dependencies"))
        let entries = try #require(JSONValue.parse(Self.text(".claude-plugin/marketplace.json"))["plugins"]?.array)
        let entry = try #require(entries.first { $0["name"]?.string == "cite-check" })
        #expect(entry["version"]?.string == manifest["version"]?.string)
        let files = MarketplaceNameTests.pluginFiles().filter { $0.hasPrefix(Self.root) }
        #expect(files.count == 6 && files.allSatisfy { $0.hasSuffix(".md") || $0.hasSuffix(".json") }, "\(files)")
    }
}
