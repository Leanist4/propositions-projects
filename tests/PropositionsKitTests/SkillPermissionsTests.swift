import Foundation
import Testing

/// What a skill lets Claude Code run without asking the author (#85).
///
/// `allowed-tools` restricts nothing, so these tests hold what a skill asks for in advance and not
/// what it can do.
struct SkillPermissionsTests {
    /// The tools that no skill lists: those that write a file directly or start an agent. `Task` is
    /// the former name of `Agent`.
    static let asked: Set<String> = ["Write", "Edit", "NotebookEdit", "MultiEdit", "Agent", "Task"]

    /// The tools of `asked` that the `allowed-tools` of `text` name, also with a pattern in
    /// parentheses. Claude Code reads a YAML list or one line, separated by spaces or commas.
    static func problems(_ text: String) -> [String] {
        let list = (SkillDivision.frontmatter(text)["allowed-tools"] ?? "").replacing(/\([^)]*\)/, with: " ")
        return list.split { !$0.isLetter }.map(String.init).filter(asked.contains)
    }

    // spec-example: skill-division / lists of tools
    // spectra-scenario: skill-division / A skill lists a tool that writes files / lists of tools
    @Test(arguments: [
        ("allowed-tools:\n  - Read\n  - Bash", []),
        ("allowed-tools:\n  - Read\n  - Write\n  - Agent", ["Write", "Agent"]),
        ("allowed-tools:\n  - \"Edit(/notes/**)\"", ["Edit"]),
        ("allowed-tools: Read, Edit", ["Edit"]),
        ("allowed-tools: Read Write", ["Write"]),
        ("allowed-tools: [Read, Agent]", ["Agent"]),
        ("allowed-tools: NotebookEdit, MultiEdit, Task", ["NotebookEdit", "MultiEdit", "Task"]),
        ("allowed-tools:\n  - Bash(git log -- Write)\n  - TaskCreate", []),
        ("description: uses Write", []),
    ])
    func `A listed tool is found in every form of the list`(lines: String, expected: [String]) {
        #expect(Self.problems("---\nname: x\n\(lines)\n---\n\nIt writes with Write.\n") == expected)
    }

    // spectra-scenario: skill-division / A skill lists a tool that writes files
    @Test func `No skill of any plugin lists a tool that writes files or starts an agent`() throws {
        let skills = MarketplaceNameTests.pluginFiles().filter { $0.hasSuffix("/SKILL.md") }
        #expect(Set(skills.map { $0.split(separator: "/")[1] }).isSuperset(of: ["propositions", "flow", "tschema-check", "cite-check"]))
        for skill in skills {
            let found = Self.problems(try MarketplaceNameTests.text(skill))
            #expect(found.isEmpty, "\(skill) lists \(found)")
        }
    }
}
