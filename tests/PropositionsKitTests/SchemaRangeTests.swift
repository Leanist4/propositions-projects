import Foundation
import Testing

/// Issue 176: the supported range of the ledger schema is stated in four places (the README of
/// the propositions plugin, the `description` of its manifest, the requirement of the
/// specification `umbrella-marketplace-layout` that pins the README section, and the `description`
/// of the `propositions` entry of `.claude-plugin/marketplace.json`), and the table of the README
/// says what the validator does for each version, v1.8 and v1.9 included, the row of v1.4 claiming
/// no more than what the validator checks of a `retired` block.
struct SchemaRangeTests {
    static func text(_ rel: String) throws -> String {
        try FlowPlugin.read(repositoryRoot.appendingPathComponent(rel))
    }

    /// The rows, header left out, of the table of the section "Schema compatibility" of the README.
    static func compatibilityRows() throws -> [[String]] {
        let readme = try Self.text("plugins/propositions/README.md")
        let section = try LedgerSkill.section(readme, from: "\n## Schema compatibility\n")
        let table = try #require(FlowPlugin.tables(section).first, "the section has no table")
        return Array(table.dropFirst())
    }

    /// The first capture of `pattern` in `text`, or nil.
    static func capture(_ pattern: String, in text: String) throws -> String? {
        let regex = try NSRegularExpression(pattern: pattern)
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: range), match.numberOfRanges > 1,
              let found = Range(match.range(at: 1), in: text) else { return nil }
        return String(text[found])
    }

    @Test func `The table has a row for each schema version, v1.8 and v1.9 included`() throws {
        let rows = try Self.compatibilityRows()
        #expect(rows.map { $0.first ?? "" } == ["v1.0 / v1.1", "v1.2 / v1.3", "v1.4", "v1.5", "v1.6", "v1.7", "v1.8", "v1.9"],
                "\(rows.map { $0.first ?? "" })")
        let v18 = try #require(rows.first { $0.first == "v1.8" }?.last)
        #expect(FlowPlugin.missing([
            "`retired.replaced_by` is not read",
            "a v1.8 ledger gets the checks of a v1.7 ledger",
            "`propositions revise check` checks it (`ledger:replaced-by`)",
        ], in: v18).isEmpty, "\(v18)")
        let v19 = try #require(rows.first { $0.first == "v1.9" }?.last)
        #expect(FlowPlugin.missing([
            "`{\"ledger\", \"id\"}`",
            "a v1.9 ledger gets the checks of a v1.7 ledger",
            "`propositions revise check` reads the other ledger",
        ], in: v19).isEmpty, "\(v19)")
    }

    /// The `description` of the `propositions` entry of `.claude-plugin/marketplace.json`.
    static func marketplaceDescription() throws -> String {
        let url = repositoryRoot.appendingPathComponent(".claude-plugin/marketplace.json")
        let object = try JSONSerialization.jsonObject(with: try Data(contentsOf: url)) as? [String: Any]
        let entries = try #require(object?["plugins"] as? [[String: Any]], "the marketplace lists no plugins")
        let entry = try #require(entries.first { $0["name"] as? String == "propositions" }, "the marketplace has no propositions entry")
        return try #require(entry["description"] as? String, "the propositions entry has no description")
    }

    @Test func `The README, the manifest, the specification and the marketplace name the same supported version`() throws {
        let readme = try Self.text("plugins/propositions/README.md")
        let manifest = try JSONSerialization.jsonObject(
            with: try Data(contentsOf: repositoryRoot.appendingPathComponent("plugins/propositions/.claude-plugin/plugin.json"))) as? [String: Any]
        let description = try #require(manifest?["description"] as? String)
        let requirement = try SecondReadingFix1.specRequirement("umbrella-marketplace-layout", "Supported ledger schema range is declared, not vendored")
        let stated = try Self.capture(#"\*\*Supported range: up to ([0-9]+\.[0-9]+)\.\*\*"#, in: readme)
        let declared = try Self.capture(#"schema versions up to ([0-9]+\.[0-9]+)"#, in: description)
        let pinned = try Self.capture(#"\(currently up to ([0-9]+\.[0-9]+)\)"#, in: requirement)
        let listed = try Self.capture(#"schema ≤ ([0-9]+\.[0-9]+)"#, in: try Self.marketplaceDescription())
        let found = "README \(stated ?? "-"), manifest \(declared ?? "-"), specification \(pinned ?? "-"), marketplace \(listed ?? "-")"
        #expect(stated != nil && declared != nil && pinned != nil && listed != nil, "\(found)")
        #expect(stated == declared && declared == pinned && pinned == listed, "\(found)")
        let last = try Self.compatibilityRows().last?.first
        #expect(last == stated.map { "v\($0)" }, "the last row of the table is \(last ?? "-"), the range \(stated ?? "-")")
    }

    /// The row of v1.4 claims only what the validator checks of a `retired` block: that it is an
    /// object whose four required keys have their documented formats; the optional keys, among them
    /// `replaced_by` of v1.8, are not checked. The four keys are the ones the validator requires.
    @Test func `The v1.4 row names what the validator checks of a retired block`() throws {
        let rows = try Self.compatibilityRows()
        let v14 = try #require(rows.first { $0.first == "v1.4" }?.last)
        #expect(FlowPlugin.missing([
            "grants no exemption to a malformed block (the validator checks that the block is an object and that its four required keys, `since`, `mechanism`, `match` and `reason`, each have their documented format; it does not check the optional keys)",
        ], in: v14).isEmpty, "\(v14)")
        #expect(!v14.contains("every documented format is checked"), "\(v14)")
        let validator = try Self.text("plugins/propositions/scripts/validate-propositions.py")
        let keys = try #require(try Self.capture(#"RETIRED_REQUIRED_KEYS = \(([^)]*)\)"#, in: validator))
        #expect(keys == #""since", "mechanism", "match", "reason""#, "the validator requires \(keys)")
    }
}
