import Foundation
import Testing

/// The files that `propositions:prop-onboard` copies into a new ledger are in the plugin (issues 163, 210).
struct OnboardFilesTests {
    static let plugin = repositoryRoot.appendingPathComponent("plugins/propositions")

    // spectra-scenario: umbrella-marketplace-layout / A ledger is made from the installed plugin alone
    @Test func `The schema of the plugin is the schema of the repository`() throws {
        let copy = try Data(contentsOf: Self.plugin.appendingPathComponent("docs/SCHEMA.md"))
        let canonical = try Data(contentsOf: repositoryRoot.appendingPathComponent("docs/SCHEMA.md"))
        #expect(copy == canonical, "plugins/propositions/docs/SCHEMA.md is not docs/SCHEMA.md: change both in one commit")
    }

    /// Every relative link of a skill, and of a document it can send a reader to, leads to a file of the plugin.
    @Test(arguments: ["skills", "docs", "templates"])
    func `Each relative link in the plugin leads to a file inside it`(directory: String) throws {
        let root = Self.plugin.standardizedFileURL.path + "/"
        let walker = try #require(FileManager.default.enumerator(at: Self.plugin.appendingPathComponent(directory), includingPropertiesForKeys: nil))
        var read = 0
        for case let url as URL in walker where url.pathExtension == "md" {
            read += 1
            let text = try String(contentsOf: url, encoding: .utf8)
            for match in text.matches(of: #/\]\((\.[^)#\s]*)(?:#[^)\s]*)?\)/#) {
                let target = url.deletingLastPathComponent().appendingPathComponent(String(match.1)).standardizedFileURL
                #expect(target.path.hasPrefix(root), "\(url.lastPathComponent) links to \(match.1), outside the plugin")
                #expect(FileManager.default.fileExists(atPath: target.path), "\(url.path.dropFirst(root.count)) links to \(match.1), which is not there")
            }
        }
        #expect(read > 0)
    }

    @Test func `The onboarding skill links to both contracts`() throws {
        let skill = try String(contentsOf: Self.plugin.appendingPathComponent("skills/prop-onboard/SKILL.md"), encoding: .utf8)
        for name in ["SCHEMA.md", "EXTRACTION-PROMPT.md"] { #expect(skill.contains("](../../docs/\(name))"), "\(name)") }
    }
}
