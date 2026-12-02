import Foundation
import Testing

/// Every skill the documentation tells a user to invoke is shipped (issue 166, item 10).
///
/// Spec: openspec/specs/plugin-payload-integrity/spec.md, requirement "Published plugin ships every
/// documented skill", scenario "Documented invocation resolves to a shipped skill".
///
/// An invocation is `<plugin>:<name>`, where `<plugin>` is the name of a plugin entry of
/// `.claude-plugin/marketplace.json` and `<name>` is a skill name: lowercase words joined by
/// hyphens. It resolves when the plugin's `skills/<name>/SKILL.md` exists, or its
/// `agents/<name>.md`: an agent is invoked by the same form.
///
/// The documentation is every tracked Markdown file, every tracked file under a plugin's
/// `skills/`, `agents/` and `templates/`, and the two kinds of manifest, whose descriptions a user
/// reads when installing. Three places are left out, each for its reason:
///
/// - `openspec/`: the specifications and the archived changes record what each change decided,
///   in the names of its time;
/// - `CHANGELOG.md`: it names the retired skills in order to say which skills replace them;
/// - `tests/`: tests write names that do not exist on purpose, to see them reported.
enum DocumentedInvocation {
    /// A plugin of the marketplace: its name and its directory relative to the repository root.
    struct Plugin: Equatable {
        let name: String
        let directory: String
    }

    /// The plugins of `.claude-plugin/marketplace.json` under `root`.
    static func plugins(root: URL) -> [Plugin] {
        let url = root.appendingPathComponent(".claude-plugin/marketplace.json")
        guard let data = FileManager.default.contents(atPath: url.path),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let entries = object["plugins"] as? [[String: Any]] else { return [] }
        return entries.compactMap { entry in
            guard let name = entry["name"] as? String, let source = entry["source"] as? String else { return nil }
            let directory = source.hasPrefix("./") ? String(source.dropFirst(2)) : source
            return Plugin(name: name, directory: directory)
        }
    }

    /// The names a user can invoke for `plugin`: its skill directories that hold a SKILL.md, and
    /// its agent files without `.md`.
    static func shipped(_ plugin: Plugin, root: URL) -> Set<String> {
        let base = root.appendingPathComponent(plugin.directory)
        let skills = SkillDivision.skillDirectories(base.appendingPathComponent("skills"))
        let agentFiles = (try? FileManager.default.contentsOfDirectory(atPath: base.appendingPathComponent("agents").path)) ?? []
        let agents = agentFiles.filter { $0.hasSuffix(".md") }.map { String($0.dropLast(3)) }
        return Set(skills + agents)
    }

    /// Whether the tracked file `rel` is documentation that this test reads.
    static func isDocumentation(_ rel: String, plugins: [Plugin]) -> Bool {
        if rel.hasPrefix("openspec/") || rel.hasPrefix("tests/") || rel == "CHANGELOG.md" { return false }
        if rel.hasSuffix(".md") || rel == ".claude-plugin/marketplace.json" { return true }
        return plugins.contains { plugin in
            rel == "\(plugin.directory)/.claude-plugin/plugin.json"
                || ["skills", "agents", "templates"].contains { rel.hasPrefix("\(plugin.directory)/\($0)/") }
        }
    }

    /// Every invocation `<plugin>:<name>` in `text` whose plugin is one of `plugins`, with its line.
    static func invocations(in text: String, plugins: [Plugin]) -> [(line: Int, plugin: String, name: String)] {
        let names = plugins.map { NSRegularExpression.escapedPattern(for: $0.name) }.joined(separator: "|")
        guard !names.isEmpty else { return [] }
        // Built from the plugin names, escaped; it cannot fail to compile.
        let pattern = try! Regex("\\b(\(names)):([a-z][a-z0-9]*(?:-[a-z0-9]+)*)").wordBoundaryKind(.simple)
        var found: [(line: Int, plugin: String, name: String)] = []
        for (number, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
            for match in line.matches(of: pattern) {
                let plugin = match.output[1].substring.map(String.init) ?? ""
                let name = match.output[2].substring.map(String.init) ?? ""
                found.append((number + 1, plugin, name))
            }
        }
        return found
    }

    /// For the tracked files `paths` under `root`, each invocation in the documentation that names
    /// no shipped skill or agent, as `<file>:<line>: <plugin>:<name>`.
    static func unresolved(root: URL, paths: [String]) -> [String] {
        let plugins = plugins(root: root)
        let shipped = Dictionary(uniqueKeysWithValues: plugins.map { ($0.name, Self.shipped($0, root: root)) })
        var problems: [String] = []
        for rel in paths.sorted() where isDocumentation(rel, plugins: plugins) {
            guard let data = FileManager.default.contents(atPath: root.appendingPathComponent(rel).path) else { continue }
            for hit in invocations(in: String(decoding: data, as: UTF8.self), plugins: plugins)
            where !(shipped[hit.plugin]?.contains(hit.name) ?? false) {
                problems.append("\(rel):\(hit.line): \(hit.plugin):\(hit.name)")
            }
        }
        return problems
    }
}

struct DocumentedInvocationTests {
    static let marketplace = """
        {"name": "m", "plugins": [{"name": "propositions", "source": "./plugins/propositions"}]}
        """

    /// A repository with one skill and one agent, and the files of `documents`.
    static func repository(_ documents: [String: String]) throws -> Manuscript {
        var files = documents
        files[".claude-plugin/marketplace.json"] = marketplace
        files["plugins/propositions/skills/prop-fix/SKILL.md"] = "---\nname: prop-fix\n---\n"
        files["plugins/propositions/agents/outline-checker.md"] = "---\nname: outline-checker\n---\n"
        return try Manuscript(files)
    }

    @Test func `An invocation of a shipped skill or agent passes`() throws {
        let tree = try Self.repository(["README.md": "Run `/propositions:prop-fix`; it dispatches propositions:outline-checker.\n"])
        #expect(DocumentedInvocation.unresolved(root: tree.root, paths: ["README.md"]) == [])
    }

    @Test func `An invocation with no skill directory is named with its file and line`() throws {
        let tree = try Self.repository([
            "docs/GUIDE.md": "Start here.\nThen run /propositions:prop-check and propositions:prop-fix.\n",
            "plugins/propositions/skills/prop-fix/notes.txt": "see propositions:prop-gone\n",
        ])
        let problems = DocumentedInvocation.unresolved(
            root: tree.root, paths: ["docs/GUIDE.md", "plugins/propositions/skills/prop-fix/notes.txt"])
        #expect(problems == [
            "docs/GUIDE.md:2: propositions:prop-check",
            "plugins/propositions/skills/prop-fix/notes.txt:1: propositions:prop-gone",
        ])
    }

    /// A directory without a SKILL.md is not a shipped skill.
    @Test func `A skill directory without its SKILL.md does not count`() throws {
        let tree = try Self.repository(["README.md": "propositions:prop-empty\n", "plugins/propositions/skills/prop-empty/x.md": "x\n"])
        #expect(DocumentedInvocation.unresolved(root: tree.root, paths: ["README.md"]) == ["README.md:1: propositions:prop-empty"])
    }

    @Test func `Text that only looks like an invocation is not one`() throws {
        // A capitalised word after the colon is prose ("propositions:LLM writes …"), and a JSON key is not an invocation.
        let tree = try Self.repository(["README.md": "paragraph → propositions:LLM writes it\n{\"propositions\": 1}\npropositions:<skill>\n"])
        #expect(DocumentedInvocation.unresolved(root: tree.root, paths: ["README.md"]) == [])
    }

    @Test func `The places left out are not read`() throws {
        let gone = "propositions:prop-gone\n"
        let paths = ["CHANGELOG.md", "openspec/specs/x/spec.md", "tests/notes.md", "scripts/tool.py", "plugins/propositions/scripts/tool.py"]
        let tree = try Self.repository(Dictionary(uniqueKeysWithValues: paths.map { ($0, gone) }))
        #expect(DocumentedInvocation.unresolved(root: tree.root, paths: paths) == [])
    }

    @Test func `The manifests and the templates are read`() throws {
        let paths = [".claude-plugin/marketplace.json", "plugins/propositions/.claude-plugin/plugin.json",
                     "plugins/propositions/templates/ledger/_meta.template.json"]
        let tree = try Self.repository([:])
        for rel in paths {
            #expect(DocumentedInvocation.isDocumentation(rel, plugins: DocumentedInvocation.plugins(root: tree.root)), "\(rel)")
        }
    }

    @Test(.enabled(if: SkillDivisionTests.trackedFiles != nil, "git cannot say which files are tracked"))
    func `Documented invocation resolves to a shipped skill`() throws {
        let tracked = try #require(SkillDivisionTests.trackedFiles)
        #expect(!DocumentedInvocation.plugins(root: repositoryRoot).isEmpty, "the marketplace lists no plugin")
        let problems = DocumentedInvocation.unresolved(root: repositoryRoot, paths: tracked)
        #expect(problems.isEmpty, "invocations in the documentation that name no shipped skill or agent:\n\(problems.joined(separator: "\n"))")
    }
}
