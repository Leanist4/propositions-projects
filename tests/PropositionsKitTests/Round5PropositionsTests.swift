import Foundation
import Testing

/// Round 5 of #170 on the propositions side: the five points a checker left on the text of
/// round 4 (the count of propositions that are not retired, the threshold in the description of
/// `prop-annotate` and in the repository guide, the boundary row of the batching Example, the
/// state `no-moves` with a tree that is not in place, and the case with no run left out), and two
/// points a reader left on the release procedure (the release notes are checked before the tag,
/// and how plugins released together share them), with the version line of the README. Every rule
/// here is the coordinator's reading under the maintainer's general answer of 2026-12-03
/// 「沒問題，照著你的方式改就好」; none of them is a choice the maintainer made.
struct Round5PropositionsTests {
    static func text(_ rel: String) throws -> String {
        try FlowPlugin.read(repositoryRoot.appendingPathComponent(rel))
    }

    // MARK: - P1

    /// P1: the explanation of the count says why a line test matches the key that
    /// `structure-batch.py` tests: the schema has no other object with a `retired` key.
    @Test func `P1 the count names why a line test matches the top-level key`() throws {
        let state = try Self.text(AnnotationPathFindingsTests.stateRel)
        #expect(FlowPlugin.missing([
            "It counts the lines that are neither empty, nor a `//` comment, nor a record with a `\"retired\"` key.",
            "The schema has no other object with a `retired` key, so the line test matches the top-level key that `structure-batch.py` tests.",
        ], in: state).isEmpty, "article-state.md does not say why the line test matches the key")
    }

    /// P1: the claim holds of the schema document: the only table row that names a key
    /// `retired` is the field of the record itself. A nested `retired` key added to the schema
    /// makes this fail, and the explanation of the count must then be read again.
    @Test func `P1 the schema has one retired key, on the record`() throws {
        let schema = try Self.text("docs/SCHEMA.md")
        let rows = FlowPlugin.lines(schema).filter { $0.hasPrefix("| `retired`") }
        #expect(rows.count == 1, "\(rows)")
        #expect(rows.first?.contains("Present **only** when the prop's passage is no longer in the compiled paper") == true, "\(rows)")
        #expect(Self.nestedRetiredKeys(schema).isEmpty, "\(Self.nestedRetiredKeys(schema))")
    }

    /// Places of a schema text where a key `retired` stands inside another object: a table row whose
    /// key is written with a dotted name that ends in it, and a JSON example in which it is not a key
    /// of the record.
    static func nestedRetiredKeys(_ schema: String) -> [String] {
        let rows = FlowPlugin.lines(schema).filter { $0.firstMatch(of: /^\|\s*`[^`]*\.retired(\[\])?`/) != nil }
        // The JSON of the fenced blocks, record by record: the depth of the braces around each key.
        let blocks = FlowPlugin.codeTexts(schema).filter { !$0.inline && ["json", "jsonl", "jsonc"].contains($0.language ?? "") }
        var nested: [String] = []
        for (_, lines) in Dictionary(grouping: blocks, by: { $0.block ?? 0 }) {
            var depth = 0
            // A block that begins with a key shows the inside of a record.
            if lines.first(where: { !$0.text.trimmed.isEmpty })?.text.trimmed.hasPrefix("\"") == true { depth = 1 }
            for line in lines {
                var quoted = false, escaped = false, word = ""
                for character in line.text {
                    if quoted {
                        if escaped { escaped = false } else if character == "\\" { escaped = true } else if character == "\"" { quoted = false } else { word.append(character) }
                        continue
                    }
                    switch character {
                    case "\"": (quoted, word) = (true, "")
                    case "{": depth += 1
                    case "}": depth -= 1
                    case ":" where word == "retired" && depth > 1: nested.append("line \(line.line): \(line.text.trimmed)")
                    default: break
                    }
                }
            }
        }
        return rows + nested
    }

    /// Issue 179, point 13: a nested key is found however the schema documents it.
    @Test func `P1 a nested retired key is found in a dotted row and in a JSON example`() {
        #expect(Self.nestedRetiredKeys("| `source.retired` | no | a nested key |").count == 1)
        #expect(Self.nestedRetiredKeys("```json\n{\"id\": \"x\", \"source\": {\"retired\": true}}\n```").count == 1)
        #expect(Self.nestedRetiredKeys("```jsonc\n\"source\": {\n  \"retired\": true\n}\n```").count == 1)
        #expect(Self.nestedRetiredKeys("```json\n{\"id\": \"x\", \"retired\": {\"since\": \"2026-11-01\"}}\n```\n| `retired` | no | the record |").isEmpty)
    }

    // MARK: - P2

    /// P2: the description of `prop-annotate` and the sentence of the repository guide that state
    /// the threshold count the propositions that are not retired. The sentence the decisions of the
    /// second reading pin stays as it is.
    @Test func `P2 the description and the guide count the propositions that are not retired`() throws {
        let annotate = try LedgerSkill.text("prop-annotate")
        let description = try #require(SkillDivision.frontmatter(annotate)["description"])
        #expect(description.contains("A ledger of 100 propositions or more, or one not in reading order, is annotated in batches"), "\(description)")
        #expect(FlowPlugin.plain(description).contains("in batches (counting only the propositions that are not retired) by subagents"), "\(description)")
        let guide = try Self.text("CLAUDE.md")
        let row = try #require(FlowPlugin.lines(guide).first { $0.hasPrefix("| `/propositions:prop-annotate`") })
        #expect(row.contains("長稿(沒有退役的命題 100 筆以上,或帳冊不在閱讀順序)"), "\(row)")
        #expect(!row.contains("100 筆命題以上"), "\(row)")
    }

    // MARK: - P3

    // spec-example: article-construction / which path a ledger takes
    /// P3: the boundary row is 100 records, one of them retired, so 99 that are not retired: one pass.
    @Test func `P3 the boundary row is 100 records with one retired`() throws {
        let paths = try SecondReading.specExample("article-construction", "which path a ledger takes")
        #expect(paths.contains(["100 records in reading order, one of them retired", "in one pass"]), "\(paths)")
        #expect(!paths.contains { $0.first == "99 propositions in reading order and one retired" }, "\(paths)")
    }

    // MARK: - P4

    // spec-example: article-analysis / no-moves and the tree
    /// P4: the scenario of `no-moves` says that the tree is in place, in the words of its Example,
    /// and that Example holds that one row. The state with a head still `pending`, where
    /// `prop-annotate` does one full annotation, has a scenario and an Example of its own
    /// (`Round5PropFixTests`). The only unfinished tree the state admits is a head still `pending`:
    /// `validate-structure.py --partial` reports a missing record under S1 as an error, so a tree
    /// without the records of a section is `structure-invalid`, not `no-moves`.
    @Test func `P4 no-moves with a tree not in place is one full annotation`() throws {
        let analysis = try SecondReadingFix1.specRequirement("article-analysis", "Each state has one action")
        #expect(FlowPlugin.missing([
            "- **WHEN** the state is `no-moves`, the ledger holds 40 propositions and the tree is in place",
            "the skill invokes `propositions:prop-annotate`, which takes the moves-only path when the tree is in place and leaves the dependency tree alone",
        ], in: analysis).isEmpty, "article-analysis does not say that the tree is in place")
        let rows = try SecondReading.specExample("article-analysis", "no-moves and the tree")
        #expect(rows == [
            ["the tree is in place; moves and types are missing", "the moves-only path; the tree is left alone"],
        ], "\(rows)")
    }

    // MARK: - P5

    // spec-example: article-analysis / no run left out
    /// P5: the case with no run left out has its own scenario and its own Example, and the Example
    /// of the author's answer keeps the two runs of its scenario.
    @Test func `P5 no run left out has its own scenario`() throws {
        let analysis = try SecondReadingFix1.specRequirement("article-analysis", "Coverage is judged from the uncovered text")
        #expect(FlowPlugin.missing([
            "#### Scenario: No run was left out",
            "- **WHEN** there is no uncovered run that the skill did not count",
            "- **THEN** the skill asks the author no question about runs to leave out and passes no run to `propositions:prop-annotate`",
        ], in: analysis).isEmpty, "article-analysis has no scenario for the case with no run left out")
        let scenario = try #require(analysis.range(of: "#### Scenario: No run was left out"))
        let example = try #require(analysis.range(of: "##### Example: no run left out"))
        #expect(scenario.upperBound <= example.lowerBound, "the Example comes before its scenario")
        #expect(try SecondReading.specExample("article-analysis", "no run left out") == [["none", "no question asked", "none"]])
        let answers = try SecondReading.specExample("article-analysis", "uncovered runs and the author's answer")
        #expect(!answers.contains { $0.first == "none" }, "\(answers)")
    }

    // MARK: - P6

    static func step(_ number: Int, in text: String) throws -> String {
        try LedgerSkill.section(text, from: "\n## \(number). ", to: "\n## \(number + 1). ")
    }

    /// P6: before the tag, the verification step checks that the release notes are in the commit
    /// to be tagged, and step 3 says how plugins released together, and one released alone, are
    /// given their section.
    @Test func `P6 the release notes are checked before the tag`() throws {
        let flow = try Self.text("docs/RELEASE-FLOW.md")
        let gates = try Self.step(4, in: flow)
        #expect(FlowPlugin.missing([
            "`CHANGELOG.md` at the repository root, in the commit to be tagged, has the section of the version being released, headed as step 3 says, and that section carries the contract statement of step 3.",
            "A missing section or statement blocks the release: write it before step 5, because the tag that step 5 pushes is what pinned consumers check out.",
        ], in: gates).isEmpty, "step 4 does not check the release notes before the tag")
        let notes = try Self.step(3, in: flow)
        #expect(FlowPlugin.missing([
            "The release notes of a plugin version are its section of `CHANGELOG.md` at the repository root, and the section of each new version MUST carry the statement above.",
            "- `propositions`, alone or with other plugins: the version of `propositions`, as `## [0.24.2] - 2026-12-03`; the text of the section gives the version of each other plugin released with it (that section gives `flow` 0.1.2).",
            "- One plugin other than `propositions`: that plugin's name and version, as `## [flow <X.Y.Z>] - <YYYY-MM-DD>`.",
        ], in: notes).isEmpty, "step 3 does not say how plugins released together share a section")
    }

    // MARK: - P7

    /// The `version` of `plugins/propositions/.claude-plugin/plugin.json`.
    static func manifestVersion() throws -> String {
        let url = repositoryRoot.appendingPathComponent("plugins/propositions/.claude-plugin/plugin.json")
        let object = try JSONSerialization.jsonObject(with: try Data(contentsOf: url)) as? [String: Any]
        return try #require(object?["version"] as? String, "the manifest of propositions gives no version")
    }

    /// P7: the README of the plugin states its version on one line, which equals `version` in
    /// `plugin.json`, and step 1 of the release procedure names that line.
    @Test func `P7 the README states the version that the manifest gives`() throws {
        let readme = try Self.text("plugins/propositions/README.md")
        let lines = FlowPlugin.lines(readme).filter { $0.hasPrefix("Version: ") }
        #expect(lines.count == 1, "\(lines)")
        let stated = lines.first.map { String($0.dropFirst("Version: ".count)) }
        #expect(stated == (try Self.manifestVersion()), "README states \(stated ?? "no version")")
        let bump = try Self.step(1, in: try Self.text("docs/RELEASE-FLOW.md"))
        #expect(FlowPlugin.missing([
            "For `propositions`, set the line `Version: <X.Y.Z>` at the top of `plugins/propositions/README.md` to the new version; `swift test` fails while the two differ.",
        ], in: bump).isEmpty, "step 1 does not name the version line of the README")
    }
}
