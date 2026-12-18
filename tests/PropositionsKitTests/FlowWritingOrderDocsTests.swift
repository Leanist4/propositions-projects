import Foundation
import Testing

/// The requirement "The flow documentation describes both orders of writing" of `flow-skills`
/// (#198, from the decision of #197): the flow may be laid out before the sentences are written,
/// or from a draft that already exists. The README says when to take which order, the two
/// descriptions of the plugin agree and give no single order, and `flow:flow-approve` opens with
/// both orders. The wording of the README section is the author's to change; what is checked
/// here is what other files rely on: the heading `docs/SKILLS.md` points to, the skills the
/// section names, the two descriptions that must agree, and the opening an agent reads.
struct FlowWritingOrderDocsTests {
    static let headingText = "When to lay out the flow first"
    static let heading = "## \(headingText)"
    static let oldOrder = "before its sentences are written"

    /// The lines after `heading` up to the next heading of the same or a higher level.
    static func section(_ text: String, heading: String) -> String? {
        let lines = text.components(separatedBy: "\n")
        guard let start = lines.firstIndex(of: heading) else { return nil }
        var body: [String] = []
        for line in lines[(start + 1)...] {
            if line.hasPrefix("## ") || line.hasPrefix("# ") { break }
            body.append(line)
        }
        return body.joined(separator: "\n")
    }

    /// The first paragraph after the title (`# …`) of a skill, its front matter skipped.
    static func firstParagraphAfterTitle(_ text: String) -> String? {
        let lines = text.components(separatedBy: "\n")
        var from = 0
        if lines.first == "---", let close = lines.dropFirst().firstIndex(of: "---") { from = close + 1 }
        guard let title = lines[from...].firstIndex(where: { $0.hasPrefix("# ") }) else { return nil }
        var index = title + 1
        while index < lines.count, lines[index].trimmingCharacters(in: .whitespaces).isEmpty { index += 1 }
        var paragraph: [String] = []
        while index < lines.count, !lines[index].trimmingCharacters(in: .whitespaces).isEmpty {
            paragraph.append(lines[index])
            index += 1
        }
        return paragraph.isEmpty ? nil : paragraph.joined(separator: " ")
    }

    /// The text of a description before its first colon.
    static func beforeFirstColon(_ description: String) -> String {
        description.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ?? description
    }

    // spec-example: flow-skills / READMEs and whether they describe both orders
    // spectra-scenario: flow-skills / The README names both orders of writing
    // spectra-scenario: flow-skills / The README names both orders of writing / READMEs and whether they describe both orders
    @Test func `the README says when to lay out the flow first and names the skills of the draft-first order`() throws {
        let readme = try FlowPlugin.read(FlowPlugin.readme)
        let body = try #require(Self.section(readme, heading: Self.heading),
                                "plugins/flow/README.md has no section headed \(Self.heading)")
        let named = ["flow:flow-draft", FlowPlugin.judge, "flow:flow-revise"]
        for skill in named {
            #expect(body.contains("`\(skill)`"), "the section \(Self.heading) does not name `\(skill)`")
        }
        // The skills the section names are skills that exist.
        #expect(FlowPlugin.skills.contains("flow-draft") && FlowPlugin.skills.contains("flow-revise"),
                "the flow plugin no longer ships flow-draft and flow-revise")
        #expect(FlowPlugin.judge == "propositions:prop-proofread", "the skill that judges a flow is no longer prop-proofread")
        #expect(body.contains("not yet tested"), "the section does not say, with the words `not yet tested`, that its rule is a candidate")
        // docs/SKILLS.md points readers to the section by its heading.
        let table = try FlowPlugin.read(FlowPlugin.skillTable)
        #expect(table.contains(Self.headingText), "docs/SKILLS.md does not point to the README section \(Self.headingText)")
    }

    // spec-example: flow-skills / descriptions of the flow plugin
    // spectra-scenario: flow-skills / The two descriptions of the plugin agree and give no single order
    // spectra-scenario: flow-skills / The two descriptions of the plugin agree and give no single order / descriptions of the flow plugin
    @Test func `the two descriptions of the flow plugin agree before the first colon and give no single order`() throws {
        let manifest = try JSONSerialization.jsonObject(with: Data(contentsOf: FlowPlugin.manifest)) as? [String: Any]
        let marketplace = try JSONSerialization.jsonObject(with: Data(contentsOf: FlowPlugin.marketplace)) as? [String: Any]
        let entry = (marketplace?["plugins"] as? [[String: Any]])?.first { $0["name"] as? String == "flow" }
        let own = try #require(manifest?["description"] as? String, "plugins/flow/.claude-plugin/plugin.json has no description")
        let listed = try #require(entry?["description"] as? String, ".claude-plugin/marketplace.json has no description for flow")
        #expect(own.contains(":") && listed.contains(":"), "a description of the flow plugin has no colon")
        #expect(Self.beforeFirstColon(own) == Self.beforeFirstColon(listed),
                "the two descriptions differ before the first colon: \(Self.beforeFirstColon(own)) | \(Self.beforeFirstColon(listed))")
        #expect(!own.contains(Self.oldOrder), "plugin.json still says the flow comes \(Self.oldOrder)")
        #expect(!listed.contains(Self.oldOrder), "marketplace.json still says the flow comes \(Self.oldOrder)")
    }

    // spec-example: flow-skills / opening paragraphs of flow-approve
    // spectra-scenario: flow-skills / flow-approve speaks of a flow laid out from a draft
    // spectra-scenario: flow-skills / flow-approve speaks of a flow laid out from a draft / opening paragraphs of flow-approve
    @Test func `flow-approve opens with a flow laid out from a draft as well`() throws {
        let skill = try FlowPlugin.read(FlowPlugin.skillsDirectory.appendingPathComponent("flow-approve/SKILL.md"))
        let paragraph = try #require(Self.firstParagraphAfterTitle(skill), "flow-approve has no paragraph after its title")
        #expect(paragraph.contains("draft"), "the opening of flow-approve does not speak of a flow laid out from a draft")
        #expect(!paragraph.hasPrefix("The whole flow is approved by the author before its sentences are written."),
                "the opening of flow-approve still gives the single order")
    }
}
