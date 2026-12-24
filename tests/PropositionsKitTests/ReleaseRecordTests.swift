import Foundation
import Testing
@testable import PropositionsKit

/// What a release leaves in the repository: a section of the changelog with one contract statement,
/// and an annotated tag for each plugin whose version it changed (issue 192).
struct ReleaseRecord {
    struct Version: Hashable {
        let plugin: String, number: String
        /// Whether the newest release brought it in: its tag is made after the tests have run.
        var isNewest = false
        var tag: String { "\(plugin)-v\(number)" }
    }

    static let statements = ["Pinned entry-point contract unchanged", "Pinned entry-point contract changed:"]
    /// Released before the statement was a rule of the changelog; closed.
    static let olderThanTheRule = ["0.24.1", "0.23.0"]
    /// The first version of each plugin that has a tag of the form `<plugin>-v<X.Y.Z>` by rule; closed.
    /// `tschema-check` 0.1.0 is older than the rule.
    static let firstTagged = ["propositions": "0.24.0", "flow": "0.1.0", "tschema-check": "0.1.1"]

    let changelog: String
    let versions: [Version]
    let annotatedTags: Set<String>

    static func isBefore(_ one: String, _ other: String) -> Bool {
        one.split(separator: ".").compactMap { Int($0) }.lexicographicallyPrecedes(other.split(separator: ".").compactMap { Int($0) })
    }

    /// The sections that belong to a release: what stands in the brackets, and the lines below.
    var sections: [(name: String, lines: [String])] {
        changelog.components(separatedBy: "\n## [").dropFirst().map { section in
            let lines = section.components(separatedBy: "\n")
            return (String(lines[0].prefix { $0 != "]" }), Array(lines.dropFirst()))
        }.filter { $0.name != "Unreleased" }
    }

    var statementProblems: [String] {
        sections.compactMap { name, lines in
            let found = lines.filter { line in Self.statements.contains { line.hasPrefix($0) } }.count
            if found == 1 || (found == 0 && Self.olderThanTheRule.contains(name)) { return nil }
            return "[\(name)] carries \(found) contract statements, not one"
        }
    }

    /// Versions of this rule's time that no section names: `[0.24.3]` for `propositions`, and for another
    /// plugin its name with the version, in the brackets or on one line of the section.
    var sectionProblems: [String] {
        due.compactMap { version in
            let isNamed = sections.contains { name, lines in
                let names = name.components(separatedBy: ", ")
                if version.plugin == "propositions" { return names.contains(version.number) }
                return names.contains("\(version.plugin) \(version.number)")
                    || lines.contains { $0.contains("`\(version.plugin)`") && $0.contains(" \(version.number)") }
            }
            return isNamed ? nil : "no release section of CHANGELOG.md names \(version.plugin) \(version.number)"
        }
    }

    var tagProblems: [String] {
        due.filter { !$0.isNewest && !annotatedTags.contains($0.tag) }.map {
            "no annotated tag \($0.tag): run `git fetch --tags origin`, and when it is not there either, make it as docs/RELEASE-FLOW.md, step 4, says"
        }
    }

    private var due: [Version] {
        versions.filter { version in Self.firstTagged[version.plugin].map { !Self.isBefore(version.number, $0) } ?? true }
    }
}

struct ReleaseRecordTests {
    static func plugins() throws -> [String] {
        let marketplace = try JSONValue.parse(ReleaseDocumentsTests.text(".claude-plugin/marketplace.json"))
        return try #require(marketplace["plugins"]?.array).compactMap { $0["name"]?.string }
    }

    static func manifest(_ plugin: String) -> String { "plugins/\(plugin)/.claude-plugin/plugin.json" }

    static func git(_ arguments: [String]) throws -> [String] {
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

    /// Every version each manifest has had: in the history, newest commit first, and in the working tree.
    static func versions() throws -> [ReleaseRecord.Version] {
        let plugins = try plugins()
        var found: [ReleaseRecord.Version] = [], commit = "", newest = "", plugin = ""
        for line in try git(["log", "-G\"version\"", "-p", "--no-ext-diff", "--no-color", "--src-prefix=a/", "--dst-prefix=b/", "--format=commit %H", "--"] + plugins.map(manifest)) {
            if line.hasPrefix("commit ") { commit = line }
            if line.hasPrefix("+++ b/") { plugin = plugins.first { line == "+++ b/\(manifest($0))" } ?? "" }
            let parts = line.components(separatedBy: "\"")
            guard line.hasPrefix("+ "), parts.count >= 5, parts[1] == "version", !plugin.isEmpty else { continue }
            if newest.isEmpty { newest = commit }
            found.append(.init(plugin: plugin, number: parts[3], isNewest: commit == newest))
        }
        let now = try plugins.map { plugin in
            ReleaseRecord.Version(plugin: plugin, number: try #require(JSONValue.parse(ReleaseDocumentsTests.text(manifest(plugin)))["version"]?.string))
        }
        let known = Set(found.map(\.tag)), coming = now.filter { !known.contains($0.tag) }
        // A version that is not committed yet is the newest release; the last committed one then has its tag.
        guard !coming.isEmpty else { return found }
        return found.map { .init(plugin: $0.plugin, number: $0.number) } + coming.map { .init(plugin: $0.plugin, number: $0.number, isNewest: true) }
    }

    static func record() throws -> ReleaseRecord {
        ReleaseRecord(changelog: try ReleaseDocumentsTests.text("CHANGELOG.md"), versions: try versions(),
                      annotatedTags: Set(try git(["for-each-ref", "--format=%(objecttype) %(refname:lstrip=2)", "refs/tags"])
                        .filter { $0.hasPrefix("tag ") }.map { String($0.dropFirst(4)) }))
    }

    /// A clone made without tags, or an export that is no repository, has no tags to compare.
    static let hasTags = ((try? record())?.annotatedTags ?? []).contains { tag in
        ReleaseRecord.firstTagged.keys.contains { tag.hasPrefix("\($0)-v") }
    }

    @Test func `Every release section carries one contract statement, and every version has a section`() throws {
        let record = try Self.record()
        #expect(record.sections.count >= 8)
        for problem in record.statementProblems + record.sectionProblems { Issue.record("\(problem)") }
        let step = try ReleaseDocumentsTests.text("docs/RELEASE-FLOW.md")
        for statement in ReleaseRecord.statements { #expect(step.contains("`\(statement)`"), "\(statement)") }
    }

    @Test(.enabled(if: hasTags)) func `Every release before the newest one has its annotated tags`() throws {
        for problem in try Self.record().tagProblems { Issue.record("\(problem)") }
    }

    static let changelog = """
        # Changelog
        ## [Unreleased]
        ## [0.25.0, tschema-check 0.1.1] - 2027-01-02
        Pinned entry-point contract changed:
        - The path of one shim.
        ## [flow 0.1.4] - 2026-12-18
        Pinned entry-point contract unchanged: as before.
        ## [0.24.3] - 2026-12-03
        The `flow` plugin is 0.1.3 with this release.
        Pinned entry-point contract unchanged
        ## [0.24.1] - 2026-12-03
        """
    static let released: [ReleaseRecord.Version] = [
        .init(plugin: "propositions", number: "0.25.0", isNewest: true), .init(plugin: "tschema-check", number: "0.1.1", isNewest: true),
        .init(plugin: "flow", number: "0.1.4"), .init(plugin: "flow", number: "0.1.3"), .init(plugin: "propositions", number: "0.24.3"),
        .init(plugin: "propositions", number: "0.23.0"), .init(plugin: "tschema-check", number: "0.1.0"),
    ]
    static let tags: Set<String> = ["flow-v0.1.4", "flow-v0.1.3", "propositions-v0.24.3"]

    // spec-example: plugin-release-flow / a changelog section without its statement
    @Test func `A section without a statement, or with two, is named`() {
        func problems(_ old: String, _ new: String) -> [String] {
            #expect(old.isEmpty || Self.changelog.contains(old))
            return ReleaseRecord(changelog: Self.changelog.replacingOccurrences(of: old, with: new), versions: [], annotatedTags: []).statementProblems
        }
        #expect(problems("", "") == [])
        #expect(problems("Pinned entry-point contract unchanged: as before.", "None.") == ["[flow 0.1.4] carries 0 contract statements, not one"])
        #expect(problems("- The path of one shim.", "Pinned entry-point contract unchanged") == ["[0.25.0, tschema-check 0.1.1] carries 2 contract statements, not one"])
        // A section older than the rule may have one, not two.
        let one = "## [0.24.1] - 2026-12-03\nPinned entry-point contract unchanged"
        #expect(problems("## [0.24.1] - 2026-12-03", one) == [])
        #expect(problems("## [0.24.1] - 2026-12-03", one + "\nPinned entry-point contract unchanged") == ["[0.24.1] carries 2 contract statements, not one"])
    }

    // spec-example: plugin-release-flow / a release that was left without its tag
    @Test func `A version without its tag is named, also one released beside propositions`() {
        func problems(without tag: String) -> [String] {
            ReleaseRecord(changelog: Self.changelog, versions: Self.released, annotatedTags: Self.tags.subtracting([tag])).tagProblems
        }
        #expect(problems(without: "") == [])
        for tag in Self.tags {
            let found = problems(without: tag)
            #expect(found.count == 1 && found[0].hasPrefix("no annotated tag \(tag): run `git fetch --tags origin`"), "\(found)")
        }
    }

    // spec-example: plugin-release-flow / a version without its section
    @Test func `A version that no release section names is named`() {
        func problems(_ old: String, _ new: String) -> [String] {
            ReleaseRecord(changelog: Self.changelog.replacingOccurrences(of: old, with: new), versions: Self.released, annotatedTags: Self.tags).sectionProblems
        }
        #expect(problems("", "") == [])
        #expect(problems("## [0.25.0, tschema-check 0.1.1]", "## [Unreleased]")
            == ["no release section of CHANGELOG.md names propositions 0.25.0", "no release section of CHANGELOG.md names tschema-check 0.1.1"])
        #expect(problems("`flow` plugin is 0.1.3", "`flow` plugin changed") == ["no release section of CHANGELOG.md names flow 0.1.3"])
    }

    @Test(.enabled(if: hasTags)) func `The versions come from the manifests of the history`() throws {
        let versions = Set(try Self.versions().map(\.tag))
        // A shallow clone knows fewer.
        if try Self.git(["rev-parse", "--is-shallow-repository"]) == ["false"] {
            #expect(versions.isSuperset(of: ["flow-v0.1.0", "flow-v0.1.3", "flow-v0.1.4", "propositions-v0.23.0", "propositions-v0.24.5", "tschema-check-v0.1.0"]))
        }
    }

    @Test func `Every plugin manifest names an author`() throws {
        let plugins = try Self.plugins()
        #expect(plugins.count >= 3)
        for plugin in plugins {
            let manifest = try JSONValue.parse(ReleaseDocumentsTests.text(Self.manifest(plugin)))
            #expect(manifest["author"]?["name"]?.nonEmptyString != nil, "\(plugin)")
        }
    }
}
