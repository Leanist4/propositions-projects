import Foundation
import Testing

/// Issue 176: the supported range of the ledger schema is stated in three places (the README of
/// the propositions plugin, the `description` of its manifest, and the requirement of the
/// specification `umbrella-marketplace-layout` that pins the README section), and the table of the
/// README says what the validator does for each version, v1.8 and v1.9 included.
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

    @Test func `The README, the manifest and the specification name the same supported version`() throws {
        let readme = try Self.text("plugins/propositions/README.md")
        let manifest = try JSONSerialization.jsonObject(
            with: try Data(contentsOf: repositoryRoot.appendingPathComponent("plugins/propositions/.claude-plugin/plugin.json"))) as? [String: Any]
        let description = try #require(manifest?["description"] as? String)
        let requirement = try SecondReadingFix1.specRequirement("umbrella-marketplace-layout", "Supported ledger schema range is declared, not vendored")
        let stated = try Self.capture(#"\*\*Supported range: up to ([0-9]+\.[0-9]+)\.\*\*"#, in: readme)
        let declared = try Self.capture(#"schema versions up to ([0-9]+\.[0-9]+)"#, in: description)
        let pinned = try Self.capture(#"\(currently up to ([0-9]+\.[0-9]+)\)"#, in: requirement)
        #expect(stated != nil && declared != nil && pinned != nil, "README \(stated ?? "-"), manifest \(declared ?? "-"), specification \(pinned ?? "-")")
        #expect(stated == declared && declared == pinned, "README \(stated ?? "-"), manifest \(declared ?? "-"), specification \(pinned ?? "-")")
        let last = try Self.compatibilityRows().last?.first
        #expect(last == stated.map { "v\($0)" }, "the last row of the table is \(last ?? "-"), the range \(stated ?? "-")")
    }
}
