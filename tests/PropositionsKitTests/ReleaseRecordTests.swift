import Foundation
import Testing
@testable import PropositionsKit

/// What a release leaves in the repository: a section of the changelog with one contract statement,
/// and an annotated tag for each plugin whose version it changed (issue 192).
struct ReleaseRecord {
    struct Version: Hashable {
        let plugin: String, number: String
        var tag: String { "\(plugin)-v\(number)" }
    }

    static let statements = ["Pinned entry-point contract unchanged", "Pinned entry-point contract changed:"]
    /// Released before the statement was a rule of the changelog; closed.
    static let olderThanTheRule = ["0.24.1", "0.23.0"]
    /// The first version of each plugin that has a tag of the form `<plugin>-v<X.Y.Z>` by rule; closed.
    /// `tschema-check` 0.1.0 is older than the rule; `cite-check` has 0.0.0 until its first release.
    static let firstTagged = ["propositions": "0.24.0", "flow": "0.1.0", "tschema-check": "0.1.1", "cite-check": "0.1.0"]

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

    /// How a section names a version of a plugin that is not in its heading; a line may end anywhere in it.
    static func phrases(_ version: Version) -> [String] {
        let (plugin, number) = (version.plugin, version.number)
        return ["The `\(plugin)` plugin (`plugins/\(plugin)/`) is \(number) with this release", "`\(plugin)` \(number) (`plugins/\(plugin)/`)"]
    }

    /// The place of the first section that names the version, the newest release being 0: `[0.24.3]` names
    /// one of `propositions`, `[flow 0.1.4]` or one of the phrases one of another plugin.
    func release(of version: Version) -> Int? {
        sections.firstIndex { name, lines in
            let names = name.components(separatedBy: ", ")
            if version.plugin == "propositions" { return names.contains(version.number) }
            let text = lines.joined(separator: " ").split(separator: " ", omittingEmptySubsequences: true).joined(separator: " ")
            return names.contains("\(version.plugin) \(version.number)") || Self.phrases(version).contains { text.contains($0) }
        }
    }

    /// Versions of this rule's time that no section names.
    var sectionProblems: [String] {
        due.filter { release(of: $0) == nil }.map { "no release section of CHANGELOG.md names \($0.plugin) \($0.number); it is named as `\(Self.phrases($0)[0])`, or in the heading" }
    }

    /// Versions without their tag. The tags of the newest release, whose section comes first, are made
    /// after the tests have run.
    var tagProblems: [String] {
        due.filter { (release(of: $0) ?? 0) > 0 && !annotatedTags.contains($0.tag) }.map {
            "no annotated tag \($0.tag): run `git fetch --tags origin`, and when it is not there either, make it as docs/RELEASE-FLOW.md, step 5, says"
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
        try #require(process.terminationStatus == 0, "git \(arguments.joined(separator: " ")) exited with \(process.terminationStatus)")
        return String(decoding: data, as: UTF8.self).components(separatedBy: "\n").filter { !$0.isEmpty }
    }

    /// The version a manifest gives the plugin itself, not one it writes for a dependency.
    static func version(manifest text: String) -> String? { (try? JSONValue.parse(text))?["version"]?.string }

    /// Every version each manifest has had on the main line, where a pull request is one commit whatever
    /// it holds, and the one it has in the working tree.
    static func versions() throws -> [ReleaseRecord.Version] {
        try plugins().flatMap { plugin in
            let path = manifest(plugin)
            let commits = try git(["log", "--first-parent", "-m", "--diff-filter=d", "--format=%H", "--", path])
            var texts = [try ReleaseDocumentsTests.text(path)]
            for commit in commits { texts.append(try git(["show", "\(commit):\(path)"]).joined(separator: "\n")) }
            return Set(texts.compactMap(version(manifest:))).sorted().map { ReleaseRecord.Version(plugin: plugin, number: $0) }
        }
    }

    static func record() throws -> ReleaseRecord {
        ReleaseRecord(changelog: try ReleaseDocumentsTests.text("CHANGELOG.md"), versions: try versions(),
                      annotatedTags: Set(try git(["for-each-ref", "--format=%(objecttype) %(refname:lstrip=2)", "refs/tags"])
                        .filter { $0.hasPrefix("tag ") }.map { String($0.dropFirst(4)) }))
    }

    /// Whether the whole history is here. An export that is no repository and a shallow clone have none to
    /// compare, and the tests that need it are then reported as skipped. A git that fails is no such case.
    static let hasHistory = FileManager.default.fileExists(atPath: repositoryRoot.appendingPathComponent(".git").path)
        && (try? git(["rev-parse", "--is-shallow-repository"])) != ["true"]

    /// Whether the clone has tags of the plugins; one made without tags has none to compare.
    static let hasTags = hasHistory && (try? git(["tag", "--list"] + ReleaseRecord.firstTagged.keys.map { "\($0)-v*" }))?.isEmpty != true

    @Test func `Every release section carries one contract statement`() throws {
        let record = ReleaseRecord(changelog: try ReleaseDocumentsTests.text("CHANGELOG.md"), versions: [], annotatedTags: [])
        #expect(record.sections.count >= 8)
        for problem in record.statementProblems { Issue.record("\(problem)") }
        let step = try ReleaseDocumentsTests.text("docs/RELEASE-FLOW.md")
        for statement in ReleaseRecord.statements { #expect(step.contains("`\(statement)`"), "\(statement)") }
        for phrase in ReleaseRecord.phrases(.init(plugin: "flow", number: "<X.Y.Z>")).prefix(1) { #expect(step.contains(phrase), "\(phrase)") }
    }

    @Test(.enabled(if: hasHistory, "the clone does not hold the whole history")) func `Every version has a section`() throws {
        for problem in try Self.record().sectionProblems { Issue.record("\(problem)") }
    }

    @Test(.enabled(if: hasTags, "the clone does not hold the whole history and the tags")) func `Every release before the newest one has its annotated tags`() throws {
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
        The `flow` plugin (`plugins/flow/`) is 0.1.3 with
        this release, and `tschema-check` stays at 0.1.0.
        Pinned entry-point contract unchanged
        ## [0.24.1] - 2026-12-03
        """
    static let released: [ReleaseRecord.Version] = [
        .init(plugin: "propositions", number: "0.25.0"), .init(plugin: "tschema-check", number: "0.1.1"),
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
        #expect(problems("## [0.25.0, tschema-check 0.1.1]", "## [Unreleased]").map { $0.components(separatedBy: ";")[0] }
            == ["no release section of CHANGELOG.md names propositions 0.25.0", "no release section of CHANGELOG.md names tschema-check 0.1.1"])
        // The number of another plugin on the same line, a longer number and a plugin that stays do not count.
        for other in ["The `flow` plugin (`plugins/flow/`) stays at 0.1.3 with", "The `flow` plugin (`plugins/flow/`) is 0.1.30 with",
                      "The `flow` plugin changes, and `propositions` is 0.1.3 with"] {
            let found = problems("The `flow` plugin (`plugins/flow/`) is 0.1.3 with", other)
            #expect(found.count == 1 && found[0].hasPrefix("no release section of CHANGELOG.md names flow 0.1.3;"), "\(found)")
        }
    }

    // spec-example: plugin-release-flow / a version range for a dependency is no version of the plugin
    @Test func `A version written for a dependency is not read as the plugin's own`() {
        let manifest = """
            {
              "dependencies": [
                {
                  "name": "propositions",
                  "version": "^0.25.0"
                }
              ],
              "version": "0.1.5"
            }
            """
        #expect(Self.version(manifest: manifest) == "0.1.5")
    }

    @Test(.enabled(if: hasHistory, "the clone does not hold the whole history")) func `The versions come from the manifests of the history`() throws {
        let versions = Set(try Self.versions().map(\.tag))
        #expect(versions.isSuperset(of: ["flow-v0.1.0", "flow-v0.1.3", "flow-v0.1.4", "propositions-v0.23.0", "propositions-v0.24.5", "tschema-check-v0.1.0"]))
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
