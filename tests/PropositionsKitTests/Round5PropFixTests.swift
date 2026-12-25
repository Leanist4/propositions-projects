import Foundation
import Testing

/// The corrections to round 5 of #170 on the propositions side, after a checker read the round:
/// the threshold of the state table counts the propositions that are not retired; the state
/// `no-moves` with a head still `pending` has a scenario and an Example of its own, and "the tree
/// is in place" is the one term for a finished tree; the release procedure gives the heading of a
/// release in every case, with the date, and its verification step states what it checks. Every
/// rule here is the coordinator's reading under the maintainer's general answer of 2026-12-03
/// 「沒問題，照著你的方式改就好」; none of them is a choice the maintainer made.
struct Round5PropFixTests {
    static func text(_ rel: String) throws -> String {
        try FlowPlugin.read(repositoryRoot.appendingPathComponent(rel))
    }

    // MARK: - Y1

    /// Y1: the action of `no-structure` keeps the words the decisions of the second reading pin and
    /// says, after them, that the 100 counts only the propositions that are not retired.
    @Test func `Y1 the threshold of no-structure counts only propositions that are not retired`() throws {
        let action = try #require(try CompositionSkill.stateRows()["no-structure"]?.last)
        let flat = LedgerSkill.flat(action)
        let pinned = try #require(flat.range(of: "annotates 100 propositions or more, or a ledger not in reading order, in batches"), "\(action)")
        let clause = try #require(flat.range(of: "the 100 counts only the propositions that are not retired"), "\(action)")
        #expect(pinned.upperBound <= clause.lowerBound, "the clause comes before the words it qualifies: \(action)")
    }

    // MARK: - Y2

    // spec-example: article-analysis / no-moves and a pending head
    /// Y2: a head still `pending` under `no-moves` has its own scenario and its own one-row Example,
    /// placed after the scenario and Example of a tree in place, and the requirement uses one term,
    /// "the tree is in place", for a finished tree.
    @Test func `Y2 a pending head under no-moves has its own scenario and Example`() throws {
        let requirement = try SecondReadingFix1.specRequirement("article-analysis", "Each state has one action")
        #expect(FlowPlugin.missing([
            "#### Scenario: A manuscript without moves whose tree has a pending head",
            "- **WHEN** the state is `no-moves` and a head of the tree is still `pending`",
            "- **THEN** the skill invokes `propositions:prop-annotate`, which does everything that is missing by one full annotation",
        ], in: requirement).isEmpty, "article-analysis has no scenario for a pending head")
        #expect(!requirement.contains("hold the tree"), "the requirement still says that the sidecars hold the tree")
        let markers = [
            "#### Scenario: A short manuscript without moves",
            "##### Example: no-moves and the tree",
            "#### Scenario: A manuscript without moves whose tree has a pending head",
            "##### Example: no-moves and a pending head",
        ]
        var positions: [String.Index] = []
        for marker in markers {
            let found = try #require(requirement.range(of: marker), "the requirement has no \(marker)")
            positions.append(found.lowerBound)
        }
        #expect(positions == positions.sorted(), "the two scenarios and their Examples are not in order")
        #expect(try SecondReading.specExample("article-analysis", "no-moves and a pending head") == [
            ["a head is still `pending`; moves and types are missing", "one full annotation"],
        ])
    }

    // MARK: - Y4

    static let releaseFlow = "docs/RELEASE-FLOW.md"

    /// Y4: the steps keep their numbers and titles, which other files quote. The section of `CHANGELOG.md`
    /// comes before the step that asks for it and the step that makes the tag (#179, point 14).
    @Test func `Y4 the steps of the release procedure keep their numbers`() throws {
        let headings = FlowPlugin.lines(try Self.text(Self.releaseFlow)).filter { $0.hasPrefix("## ") }
        #expect(Array(headings.prefix(7)) == [
            "## 1. Version bump",
            "## 2. Manifest drift check (blocking)",
            "## 3. Release notes — pinned entry-point contract statement (required field)",
            "## 4. Verification gates",
            "## 5. Tag + push",
            "## 6. Marketplace propagation check",
            "## 7. Downstream pin bump (coordinated, not automatic)",
        ], "\(headings)")
    }

    /// Y4: step 3 gives the heading of a release in every case, and every heading it shows has the
    /// form of the headings of `CHANGELOG.md`, the date included; the dated example is a heading
    /// that `CHANGELOG.md` has.
    @Test func `Y4 step 3 gives the heading of a release in every case, with the date`() throws {
        let notes = try Round5PropositionsTests.step(3, in: try Self.text(Self.releaseFlow))
        #expect(FlowPlugin.missing([
            "Each release has one section, which carries one statement that covers every plugin the release changes, and its heading is `## [<release>] - <YYYY-MM-DD>`, ending in the date of the release.",
            "- Two or more plugins, none of them `propositions`: each plugin's name and version, separated by a comma and a space, as `## [flow <X.Y.Z>, tschema-check <X.Y.Z>] - <YYYY-MM-DD>`.",
        ], in: notes).isEmpty, "step 3 does not give the heading of every release")
        let spans = notes.matches(of: /`(## \[[^`]*)`/).map { String($0.output.1) }
        #expect(spans.count >= 4, "\(spans)")
        for span in spans {
            #expect(span.wholeMatch(of: /## \[[^\]]+\] - (\d{4}-\d{2}-\d{2}|<YYYY-MM-DD>)/) != nil, "the heading \(span) has no date")
        }
        let changelog = FlowPlugin.lines(try Self.text("CHANGELOG.md"))
        #expect(changelog.contains("## [0.24.2] - 2026-12-03"), "CHANGELOG.md has no heading ## [0.24.2] - 2026-12-03")
    }

    /// Y4: the verification step states in its own words the two things it checks, and points to
    /// step 3 for the full rules.
    @Test func `Y4 the verification step states its two checks`() throws {
        let gates = try Round5PropositionsTests.step(4, in: try Self.text(Self.releaseFlow))
        #expect(FlowPlugin.missing([
            "These are two checks.",
            "The section's heading is `## [<version of propositions>] - <YYYY-MM-DD>` when the release changes `propositions`, and otherwise names each plugin the release changes with its version, as `## [flow <X.Y.Z>] - <YYYY-MM-DD>`.",
            "The section holds exactly one of these: the line `Pinned entry-point contract unchanged`, or a list of the breaking changes to the pinned entry-point contract, each with a migration instruction for pinned consumers.",
            "Step 3 gives both rules in full, with examples.",
        ], in: gates).isEmpty, "step 4 does not state the two checks in its own words")
    }
}
