import Foundation
import Testing
@testable import PropositionsKit

/// Two documents that issue 170 brings up to the 0.24.x release: the README of the propositions
/// plugin names every agent the plugin ships, and step 5 of docs/RELEASE-FLOW.md says where the
/// release notes of a plugin version are.
struct ReleaseDocumentsTests {
    static func text(_ rel: String) throws -> String {
        try String(contentsOf: repositoryRoot.appendingPathComponent(rel), encoding: .utf8)
    }

    /// The `name:` line of the frontmatter of each agent file of the propositions plugin.
    static func agentNames() throws -> [String] {
        let directory = repositoryRoot.appendingPathComponent("plugins/propositions/agents")
        let files = try FileManager.default.contentsOfDirectory(atPath: directory.path).filter { $0.hasSuffix(".md") }.sorted()
        return try files.map { file in
            let lines = try text("plugins/propositions/agents/\(file)").components(separatedBy: "\n")
            let line = try #require(lines.first { $0.hasPrefix("name: ") }, "\(file) has no name line")
            return String(line.dropFirst("name: ".count)).trimmingCharacters(in: .whitespaces)
        }
    }

    @Test func `The propositions README names every agent of the plugin as its file names it`() throws {
        let readme = try Self.text("plugins/propositions/README.md")
        let names = try Self.agentNames()
        #expect(names.count == 4, "\(names)")
        for name in names {
            #expect(readme.contains("`\(name)`"), "README.md does not name the agent `\(name)`")
        }
        for needle in [
            "- **Agents** (`agents/`): four, each with Read as its only tool and dispatched only from the skill steps its file names; the skills call each one `propositions:<name>`.",
            "`flow-reader` reads a flow from the top for the sequential reading of `prop-proofread` (findings of eight kinds)",
            "`flow-sentence-checker` checks every point and position of a range of ideas against five items for the sentence check of `prop-proofread`",
        ] {
            #expect(readme.contains(needle), "README.md lacks \(needle)")
        }
    }

    /// The sections of the changelog that belong to a release, by heading.
    static func releases() throws -> [(heading: String, body: String)] {
        try text("CHANGELOG.md").components(separatedBy: "\n## [").dropFirst().map { section in
            let end = section.firstIndex(of: "\n") ?? section.endIndex
            return (String(section[..<end]), String(section[end...]))
        }.filter { !$0.heading.hasPrefix("Unreleased") }
    }

    static let statements = ["Pinned entry-point contract unchanged", "Pinned entry-point contract changed:"]
    /// Released before the statement was a rule of the changelog; closed.
    static let withoutStatement = ["0.24.1] - 2026-12-03", "0.23.0] - 2026-12-02"]

    // spec-example: plugin-release-flow / a changelog section without its statement
    @Test func `Every release section of the changelog carries one contract statement`() throws {
        let releases = try Self.releases()
        #expect(releases.count >= 8)
        for (heading, body) in releases {
            let found = body.components(separatedBy: "\n").filter { line in Self.statements.contains { line.hasPrefix($0) } }.count
            #expect(found == (Self.withoutStatement.contains(heading) ? 0 : 1), "[\(heading) carries \(found) contract statement(s)")
        }
        let step = try Self.text("docs/RELEASE-FLOW.md")
        for statement in Self.statements { #expect(step.contains("`\(statement)`"), "\(statement)") }
    }

    static func git(_ arguments: String...) throws -> [String] {
        let process = Process(), output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["git", "-C", repositoryRoot.path] + arguments
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        try process.run()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return String(decoding: data, as: UTF8.self).components(separatedBy: "\n").filter { !$0.isEmpty }
    }

    /// A clone made without tags, or an export that is no repository, has nothing to compare.
    static let hasTags = ((try? git("tag", "--list", "propositions-v*")) ?? []).isEmpty == false

    // spec-example: plugin-release-flow / a release that was left without its tag
    @Test(.enabled(if: hasTags)) func `Every release before the newest one has its annotated tag`() throws {
        let tags = Set(try Self.git("for-each-ref", "--format=%(objecttype) %(refname:short)", "refs/tags"))
        let headings = try Self.releases().map(\.heading).filter { $0 != "0.23.0] - 2026-12-02" }  // before these tags
        let names = headings.map { heading in
            let inside = heading.prefix { $0 != "]" }.components(separatedBy: ", ")
            return inside.map { $0.contains(" ") ? $0.replacingOccurrences(of: " ", with: "-v") : "propositions-v\($0)" }
        }
        #expect(names.flatMap { $0 }.contains("flow-v0.1.4"))
        for name in names.dropFirst().flatMap({ $0 }) {
            #expect(tags.contains("tag \(name)"), "no annotated tag \(name): make it as docs/RELEASE-FLOW.md, step 4, says")
        }
    }

    @Test func `Every plugin manifest names an author`() throws {
        for plugin in ["propositions", "flow", "tschema-check"] {
            let manifest = try JSONValue.parse(Self.text("plugins/\(plugin)/.claude-plugin/plugin.json"))
            #expect(manifest["author"]?["name"]?.nonEmptyString != nil, "\(plugin)")
        }
    }

    @Test func `Step 5 of the release document says where the release notes of a plugin version are`() throws {
        let text = try Self.text("docs/RELEASE-FLOW.md")
        let start = try #require(text.range(of: "## 5. Release notes"))
        let end = try #require(text.range(of: "## 6. ", range: start.upperBound..<text.endIndex))
        let step = String(text[start.lowerBound..<end.lowerBound])
        for needle in [
            "The release notes of a plugin version are its section of `CHANGELOG.md` at the repository root, and the section of each new version MUST carry the statement above.",
            "A plugin version has an annotated tag only, `<plugin>-v<X.Y.Z>`",
            "is not published as a GitHub release, which this repository now makes for the command-line binary only",
            "Pinned entry-point contract unchanged",
        ] {
            #expect(step.contains(needle), "step 5 of docs/RELEASE-FLOW.md lacks \(needle)")
        }
    }
}
