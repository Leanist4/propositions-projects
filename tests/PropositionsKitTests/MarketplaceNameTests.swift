import Foundation
import Testing

/// Issue 216: the repository and the marketplace are called `manuscript-tools`, and nothing a
/// skill runs depends on that name.
///
/// Claude Code replaces `${CLAUDE_PLUGIN_ROOT}` in the text of a SKILL.md, but not the form with a
/// default value, `${CLAUDE_PLUGIN_ROOT:-…}`, and the shell that runs the line has no such
/// variable. The skills used to write that form with a path that named the marketplace, so the
/// default always ran and an install under any other marketplace name would have found no plugin.
struct MarketplaceNameTests {
    static let name = "manuscript-tools"
    static let formerName = "propositions-projects"
    static let rootLine = #"PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}""#

    static func text(_ rel: String) throws -> String {
        try FlowPlugin.read(repositoryRoot.appendingPathComponent(rel))
    }

    /// What is wrong with the way `skill` finds the root of its plugin.
    static func rootProblems(_ skill: String) -> [String] {
        var problems: [String] = []
        for (number, line) in skill.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("PLUGIN_ROOT="), trimmed != rootLine {
                problems.append("line \(number + 1) sets the root another way: \(trimmed)")
            }
            if line.contains("${CLAUDE_PLUGIN_ROOT:") {
                problems.append("line \(number + 1) gives the variable a default value, which Claude Code does not replace")
            }
            if line.contains("plugins/cache") {
                problems.append("line \(number + 1) names the plugin cache, whose path holds the marketplace name")
            }
        }
        return problems
    }

    /// The files under `plugins/` that git tracks or would track.
    static func pluginFiles() -> [String] {
        let base = repositoryRoot.appendingPathComponent("plugins")
        guard let walker = FileManager.default.enumerator(at: base, includingPropertiesForKeys: [.isRegularFileKey]) else { return [] }
        return walker.compactMap { $0 as? URL }
            .filter { (try? $0.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true }
            .filter { !$0.path.contains("__pycache__") }
            .map { "plugins/" + $0.path.dropFirst(base.path.count + 1) }
            .sorted()
    }

    // spec-example: umbrella-marketplace-layout / lines that set the plugin root
    // spectra-scenario: umbrella-marketplace-layout / An install under another marketplace name runs the skills / lines that set the plugin root
    @Test(arguments: [
        (#"PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT}""#, true),
        (#"PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT:-$HOME/plugin}""#, false),
        (#"PLUGIN_ROOT="$(ls -d "$HOME"/.claude/plugins/cache/manuscript-tools/propositions/*/ | tail -1)""#, false),
    ])
    func `Only the form that Claude Code replaces is accepted`(line: String, accepted: Bool) {
        #expect(Self.rootProblems("```bash\n\(line)\n```").isEmpty == accepted, "\(line)")
    }

    // spectra-scenario: umbrella-marketplace-layout / An install under another marketplace name runs the skills
    @Test func `Every skill finds the root of its plugin without the marketplace name`() throws {
        let skills = Self.pluginFiles().filter { $0.hasSuffix("/SKILL.md") }
        #expect(skills.count > 20, "\(skills)")
        var setting = 0
        for rel in skills {
            let skill = try Self.text(rel)
            let problems = Self.rootProblems(skill)
            #expect(problems.isEmpty, "\(rel): \(problems.joined(separator: "; "))")
            if skill.contains(Self.rootLine) { setting += 1 }
        }
        #expect(setting == 11, "\(setting) skills set PLUGIN_ROOT")
        let setup = try Self.text("plugins/propositions/docs/skill-setup/README.md")
        #expect(setup.contains(Self.rootLine) && !setup.contains("plugins/cache"))
    }

    // spectra-scenario: umbrella-marketplace-layout / The manifest, the specification and the documents name one marketplace
    @Test func `The manifest, the specification and the documents name the same marketplace`() throws {
        let manifest = try JSONSerialization.jsonObject(
            with: try Data(contentsOf: repositoryRoot.appendingPathComponent(".claude-plugin/marketplace.json"))) as? [String: Any]
        #expect(manifest?["name"] as? String == Self.name)
        let requirement = try SecondReadingFix1.specRequirement("umbrella-marketplace-layout", "Umbrella marketplace manifest")
        #expect(requirement.contains("the marketplace name `\(Self.name)`"))
        let install = try LedgerSkill.section(try Self.text("README.md"), from: "\n## Install\n", to: "\n## Migration notes\n")
        #expect(FlowPlugin.missing(["claude plugin marketplace add ManuscriptTools/\(Self.name)",
                                    "propositions@\(Self.name)", "flow@\(Self.name)", "tschema-check@\(Self.name)", "cite-check@\(Self.name)"],
                                   in: install).isEmpty)
        #expect(!install.contains(Self.formerName))
        let flow = try Self.text("docs/RELEASE-FLOW.md")
        #expect(flow.contains("claude plugin marketplace update \(Self.name)") && !flow.contains(Self.formerName))
    }

    /// What ships names the repository by its present address. The former name stays only in
    /// references to issues, such as `propositions-projects#24`.
    @Test func `No file of a plugin gives the former address`() throws {
        for rel in Self.pluginFiles() {
            guard let text = try? Self.text(rel) else { continue }   // not UTF-8
            let rest = text.replacingOccurrences(of: "\(Self.formerName)#", with: "")
            let named = rest.contains(Self.formerName)
            #expect(!named, "\(rel) names \(Self.formerName)")
        }
        let hook = try Self.text("plugins/propositions/hooks/fetch-cli.sh")
        let present = FlowPlugin.lines(hook).contains("REPO=\"ManuscriptTools/\(Self.name)\"")
        #expect(present, "fetch-cli.sh does not download from ManuscriptTools/\(Self.name)")
    }

    // spectra-scenario: umbrella-marketplace-layout / An install from propositions-projects moves to the new name
    @Test func `The migration notes give the commands that move an install`() throws {
        let notes = try LedgerSkill.section(try Self.text("README.md"), from: "\n## Migration notes\n", to: "\n## Quick start\n")
        let missing = FlowPlugin.missing([
            "claude plugin marketplace remove \(Self.formerName)",
            "claude plugin marketplace add ManuscriptTools/\(Self.name)",
            "claude plugin install propositions@\(Self.name)",
            "keeps working and keeps updating under its old id",
            "claude plugin uninstall math-tools@psychquant-claude-plugins",
        ], in: notes)
        #expect(missing.isEmpty, "\(missing)")
    }
}
