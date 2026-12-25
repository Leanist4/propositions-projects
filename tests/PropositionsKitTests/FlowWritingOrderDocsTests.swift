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

    /// The lines of a text, a line ending of CRLF read like LF: a carriage return left at the end of a line would
    /// make a blank line count as text and a heading fail to match.
    static func lines(of text: String) -> [String] {
        text.components(separatedBy: "\n").map { $0.hasSuffix("\r") ? String($0.dropLast()) : $0 }
    }

    /// The text with each run of white space, a line break included, as one space: rewrapping a paragraph neither
    /// hides a phrase nor makes one.
    static func flat(_ text: String) -> String { text.split(whereSeparator: \.isWhitespace).joined(separator: " ") }

    /// The lines after `heading` up to the next heading of the same or a higher level.
    static func section(_ text: String, heading: String) -> String? {
        let lines = lines(of: text)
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
        let lines = lines(of: text)
        var from = 0
        if lines.first == "---", let close = lines.dropFirst().firstIndex(of: "---") { from = close + 1 }
        guard let title = lines[from...].firstIndex(where: { $0.hasPrefix("# ") }) else { return nil }
        var index = title + 1
        // A heading that follows the title at once is not the opening.
        while index < lines.count,
              lines[index].hasPrefix("#") || lines[index].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { index += 1 }
        var paragraph: [String] = []
        while index < lines.count, !lines[index].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            paragraph.append(lines[index])
            index += 1
        }
        return paragraph.isEmpty ? nil : flat(paragraph.joined(separator: " "))
    }

    /// The text of a description before its first colon.
    static func beforeFirstColon(_ description: String) -> String {
        description.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ?? description
    }

    static let draftFirstSkills = ["flow:flow-draft", FlowPlugin.judge, "flow:flow-revise"]
    static let oldOpening = "The whole flow is approved by the author before its sentences are written."

    /// What keeps a README from describing both orders of writing; empty when it does.
    static func readmeProblems(_ readme: String) -> [String] {
        guard let text = section(readme, heading: heading) else { return ["no section headed \(heading)"] }
        let body = flat(text)
        var problems = draftFirstSkills.filter { !body.contains("`\($0)`") }.map { "the section does not name `\($0)`" }
        if !body.contains("not yet tested") { problems.append("the section lacks the words `not yet tested`") }
        return problems
    }

    /// What keeps two descriptions of the plugin from agreeing and giving no single order; empty when they do.
    static func descriptionProblems(own: String, listed: String) -> [String] {
        let own = flat(own), listed = flat(listed)
        var problems: [String] = []
        if !own.contains(":") || !listed.contains(":") { problems.append("a description has no colon") }
        if beforeFirstColon(own) != beforeFirstColon(listed) { problems.append("the descriptions differ before the first colon") }
        if own.contains(oldOrder) || listed.contains(oldOrder) { problems.append("a description says \(oldOrder)") }
        return problems
    }

    /// What keeps the opening of flow-approve from speaking of a flow laid out from a draft; empty when it does.
    static func approveProblems(_ skill: String) -> [String] {
        guard let paragraph = firstParagraphAfterTitle(skill) else { return ["no paragraph after the title"] }
        var problems: [String] = []
        if !paragraph.contains("draft") { problems.append("the opening does not speak of a flow laid out from a draft") }
        if paragraph.hasPrefix(oldOpening) { problems.append("the opening begins with the single order") }
        return problems
    }

    static let settleWords = ["before the flow is read", "within version 1", "at once"]
    static let laterVersion = "in the next version"

    /// What keeps a README from saying that a draft's unsettled content is settled within version 1, before
    /// the flow is read; empty when it says so. `flow:flow-revise` starts a new version only after the whole
    /// flow has been read, so content put off to the next version is settled after the reading.
    static func settleProblems(_ readme: String) -> [String] {
        guard let text = section(readme, heading: heading) else { return ["no section headed \(heading)"] }
        let body = flat(text)
        var problems = settleWords.filter { !body.contains($0) }.map { "the section lacks the words `\($0)`" }
        if body.contains(laterVersion) { problems.append("the section says `\(laterVersion)`") }
        return problems
    }

    static let fromDraft = "from a draft"

    /// What keeps the opening of a README from giving no single order; empty when it gives none.
    static func readmeOpeningProblems(_ readme: String) -> [String] {
        guard let paragraph = firstParagraphAfterTitle(readme) else { return ["no paragraph after the title"] }
        return paragraph.contains(oldOrder) ? ["the opening says `\(oldOrder)`"] : []
    }

    /// What keeps the opening of flow-approve from naming a flow laid out from a draft; empty when it names one.
    static func approveOpeningProblems(_ skill: String) -> [String] {
        guard let paragraph = firstParagraphAfterTitle(skill) else { return ["no paragraph after the title"] }
        return paragraph.contains(fromDraft) ? [] : ["the opening lacks the words `\(fromDraft)`"]
    }

    // spectra-scenario: flow-skills / The README names both orders of writing
    @Test func `the README says when to lay out the flow first and names the skills of the draft-first order`() throws {
        let readme = try FlowPlugin.read(FlowPlugin.readme)
        let problems = Self.readmeProblems(readme)
        #expect(problems.isEmpty, "plugins/flow/README.md: \(problems)")
        // The skills the section names are skills that exist.
        #expect(FlowPlugin.skills.contains("flow-draft") && FlowPlugin.skills.contains("flow-revise"),
                "the flow plugin no longer ships flow-draft and flow-revise")
        #expect(FlowPlugin.judge == "propositions:prop-proofread", "the skill that judges a flow is no longer prop-proofread")
        // docs/SKILLS.md points readers to the section by its heading.
        let table = try FlowPlugin.read(FlowPlugin.skillTable)
        #expect(table.contains(Self.headingText), "docs/SKILLS.md does not point to the README section \(Self.headingText)")
    }

    // spec-example: flow-skills / READMEs and whether they describe both orders
    // spectra-scenario: flow-skills / The README names both orders of writing / READMEs and whether they describe both orders
    @Test func `each row of the README example meets the requirement as the example says`() {
        let full = "`flow:flow-draft`, `propositions:prop-proofread` and `flow:flow-revise`. This rule is not yet tested."
        let rows: [(readme: String, meets: Bool)] = [
            ("# flow\n\n\(Self.heading)\n\nA draft comes first with \(full)\n\n## Files\n", true),
            ("# flow\n\n\(Self.heading)\n\nA draft comes first with `flow:flow-draft` and `flow:flow-revise`. This rule is not yet tested.\n\n## Files\n", false),
            ("# flow\n\n\(Self.heading)\n\nA draft comes first with `flow:flow-draft`, `propositions:prop-proofread` and `flow:flow-revise`.\n\n## Files\n", false),
            ("# flow\n\n## Files\n\nA draft comes first with \(full)\n", false),
        ]
        for (index, row) in rows.enumerated() {
            #expect(Self.readmeProblems(row.readme).isEmpty == row.meets, "row \(index + 1) of the README example")
        }
    }

    // spectra-scenario: flow-skills / The two descriptions of the plugin agree and give no single order
    @Test func `the two descriptions of the flow plugin agree before the first colon and give no single order`() throws {
        let manifest = try JSONSerialization.jsonObject(with: Data(contentsOf: FlowPlugin.manifest)) as? [String: Any]
        let marketplace = try JSONSerialization.jsonObject(with: Data(contentsOf: FlowPlugin.marketplace)) as? [String: Any]
        let entry = (marketplace?["plugins"] as? [[String: Any]])?.first { $0["name"] as? String == "flow" }
        let own = try #require(manifest?["description"] as? String, "plugins/flow/.claude-plugin/plugin.json has no description")
        let listed = try #require(entry?["description"] as? String, ".claude-plugin/marketplace.json has no description for flow")
        let problems = Self.descriptionProblems(own: own, listed: listed)
        #expect(problems.isEmpty, "the descriptions of the flow plugin: \(problems)")
    }

    // spec-example: flow-skills / descriptions of the flow plugin
    // spectra-scenario: flow-skills / The two descriptions of the plugin agree and give no single order / descriptions of the flow plugin
    @Test func `each row of the descriptions example meets the requirement as the example says`() {
        let both = "Plan an article as a flow, before its sentences or from a draft: "
        let old = "Plan an article as a flow before its sentences are written: "
        let rows: [(own: String, listed: String, meets: Bool)] = [(both, both, true), (old, old, false), (both, old, false)]
        for (index, row) in rows.enumerated() {
            #expect(Self.descriptionProblems(own: row.own, listed: row.listed).isEmpty == row.meets,
                    "row \(index + 1) of the descriptions example")
        }
    }

    // spectra-scenario: flow-skills / flow-approve speaks of a flow laid out from a draft
    @Test func `flow-approve opens with a flow laid out from a draft as well`() throws {
        let skill = try FlowPlugin.read(FlowPlugin.skillsDirectory.appendingPathComponent("flow-approve/SKILL.md"))
        let problems = Self.approveProblems(skill)
        #expect(problems.isEmpty, "plugins/flow/skills/flow-approve/SKILL.md: \(problems)")
    }

    // spec-example: flow-skills / opening paragraphs of flow-approve
    // spectra-scenario: flow-skills / flow-approve speaks of a flow laid out from a draft / opening paragraphs of flow-approve
    @Test func `each row of the flow-approve example meets the requirement as the example says`() {
        func skill(_ paragraph: String) -> String {
            "---\nname: flow-approve\n---\n\n# Approve — record that the author approves a flow\n\n\(paragraph)\n\n## Step 0. Read the format\n"
        }
        let rows: [(paragraph: String, meets: Bool)] = [
            ("The author approves the whole flow: before its sentences are written, or, when the flow was laid out from a draft, before the draft is revised from it. This skill records …", true),
            ("The whole flow is approved by the author before its sentences are written. This skill records …", false),
        ]
        for (index, row) in rows.enumerated() {
            #expect(Self.approveProblems(skill(row.paragraph)).isEmpty == row.meets, "row \(index + 1) of the flow-approve example")
        }
    }

    // spectra-scenario: flow-skills / The README settles a draft's unsettled content within version 1
    @Test func `the README settles a draft's unsettled content within version 1, before the flow is read`() throws {
        let readme = try FlowPlugin.read(FlowPlugin.readme)
        let problems = Self.settleProblems(readme)
        #expect(problems.isEmpty, "plugins/flow/README.md: \(problems)")
    }

    // spec-example: flow-skills / READMEs and when they settle unsettled content
    // spectra-scenario: flow-skills / The README settles a draft's unsettled content within version 1 / READMEs and when they settle unsettled content
    @Test func `each row of the example on settling unsettled content meets the requirement as the example says`() {
        func readme(_ text: String) -> String { "# flow\n\n\(Self.heading)\n\n\(text)\n\n## Files\n" }
        let rows: [(text: String, meets: Bool)] = [
            ("the author settles that content before the flow is read: with flow:flow-revise, as a change within version 1 that the author says to apply at once", true),
            ("the author settles those positions first, in the next version made with flow:flow-revise; the flow is then read in order", false),
            ("the flow is read in order with propositions:prop-proofread and revised with flow:flow-revise", false),
        ]
        for (index, row) in rows.enumerated() {
            #expect(Self.settleProblems(readme(row.text)).isEmpty == row.meets, "row \(index + 1) of the example on settling unsettled content")
        }
    }

    /// Cases outside the examples. Each case of a helper's check is caught by that check only: without it every
    /// row of the examples would still pass (#198, verify round 1, rows 7 and 8, and round 2, rows 1, 4 and 5).
    /// The CRLF cases are about how lines are read: the README case fails without the carriage return being
    /// stripped from each line, and the flow-approve cases fail only when that and the newline-aware test for a
    /// blank line are both gone.
    @Test func `each check of the helpers catches the case that only it catches`() {
        let full = "`flow:flow-draft`, `propositions:prop-proofread` and `flow:flow-revise`. This rule is not yet tested."
        // The section ends at the next heading of the same level: the skills under `## Files` do not count.
        #expect(!Self.readmeProblems("# flow\n\n\(Self.heading)\n\n## Files\n\nA draft comes first with \(full)\n").isEmpty,
                "the skills named under the next heading were counted as part of the section")
        let both = "Plan an article as a flow, before its sentences or from a draft: "
        // The two descriptions differ before the colon, and neither says the single order.
        #expect(!Self.descriptionProblems(own: both, listed: "Plan an article as a flow, in either order: ").isEmpty,
                "descriptions that differ before the colon were accepted")
        // A description without a colon.
        #expect(!Self.descriptionProblems(own: "Plan an article as a flow", listed: "Plan an article as a flow").isEmpty,
                "descriptions without a colon were accepted")
        func skill(_ body: String) -> String { "---\nname: flow-approve\n---\n\n# Approve\n\n\(body)\n\n## Step 0. Read the format\n" }
        // The opening holds the word draft but still begins with the single order.
        #expect(!Self.approveProblems(skill("The whole flow is approved by the author before its sentences are written. A flow from a draft is approved the same way.")).isEmpty,
                "an opening that begins with the single order was accepted because it holds the word draft")
        // The opening does not begin with the old sentence but never speaks of a draft.
        #expect(!Self.approveProblems(skill("The author approves the whole flow before its sentences are written, and this skill records it.")).isEmpty,
                "an opening without the word draft was accepted")
        // Line endings written as CRLF: the blank line after the title is a carriage return, and the opening
        // that begins with the single order is still found and still refused.
        let crlf = "---\r\nname: flow-approve\r\n---\r\n\r\n# Approve\r\n\r\nThe whole flow is approved by the author before its sentences are written.\r\n\r\n| `flow:flow-draft` | lays out |\r\n"
        #expect(!Self.approveProblems(crlf).isEmpty, "an opening with CRLF line endings that begins with the single order was accepted")
        // With CRLF line endings the paragraph after the opening is a paragraph of its own: its words from a
        // draft do not count for the opening.
        let crlfNext = "---\r\nname: flow-approve\r\n---\r\n\r\n# Approve\r\n\r\nThe whole flow is approved by the author before its sentences are written.\r\n\r\nA flow from a draft is approved the same way.\r\n"
        #expect(!Self.approveOpeningProblems(crlfNext).isEmpty, "with CRLF line endings the paragraph after the opening was read as part of it")
        // A README with CRLF line endings whose section is complete: the heading is still found.
        #expect(Self.readmeProblems("# flow\r\n\r\n\(Self.heading)\r\n\r\nA draft comes first with \(full)\r\n\r\n## Files\r\n").isEmpty,
                "a complete section was not found in a README with CRLF line endings")
        // Settling unsettled content: each of the four words is caught on its own.
        func readme(_ text: String) -> String { "# flow\n\n\(Self.heading)\n\n\(text)\n\n## Files\n" }
        #expect(!Self.settleProblems(readme("Settle it before the flow is read, as a change within version 1 that the author says to apply at once, or else in the next version.")).isEmpty,
                "a section that also says in the next version was accepted")
        #expect(!Self.settleProblems(readme("Settle it after the flow is read, as a change within version 1 that the author says to apply at once.")).isEmpty,
                "a section that settles the content after the flow is read was accepted")
        #expect(!Self.settleProblems(readme("Settle it as a change within version 1, before the flow is read.")).isEmpty,
                "a section without the words at once was accepted")
        #expect(!Self.settleProblems(readme("Settle it as a change the author says to apply at once, before the flow is read.")).isEmpty,
                "a section without the words within version 1 was accepted")
    }

    // spec-example: flow-skills / wrapped phrases and a heading after the title
    @Test func `A phrase is found over a line break, and a heading is not the opening`() {
        func readme(_ text: String) -> String { "# flow\n\n\(Self.heading)\n\n\(text)\n\n## Files\n" }
        #expect(Self.settleProblems(readme("Settle it before the flow\nis read, as a change within  version 1 that the author says to apply at\nonce.")).isEmpty)
        #expect(!Self.settleProblems(readme("Settle it before the flow is read, within version 1, at once, or else in the next\nversion.")).isEmpty)
        #expect(!Self.readmeOpeningProblems("# flow\n\nA flow is approved before its\nsentences are written.\n").isEmpty)
        #expect(!Self.readmeOpeningProblems("# flow\n## Skills\n\nA flow is approved before its sentences are written.\n").isEmpty)
    }

    enum Opening { case readme, flowApprove }

    // spectra-scenario: flow-skills / The opening paragraphs give both orders
    @Test func `the openings of the README and of flow-approve give no single order`() throws {
        let readme = try FlowPlugin.read(FlowPlugin.readme)
        let skill = try FlowPlugin.read(FlowPlugin.skillsDirectory.appendingPathComponent("flow-approve/SKILL.md"))
        let readmeProblems = Self.readmeOpeningProblems(readme)
        let approveProblems = Self.approveOpeningProblems(skill)
        #expect(readmeProblems.isEmpty, "plugins/flow/README.md: \(readmeProblems)")
        #expect(approveProblems.isEmpty, "plugins/flow/skills/flow-approve/SKILL.md: \(approveProblems)")
    }

    // spec-example: flow-skills / opening paragraphs of the README and of flow-approve
    // spectra-scenario: flow-skills / The opening paragraphs give both orders / opening paragraphs of the README and of flow-approve
    @Test func `each row of the opening paragraphs example meets the requirement as the example says`() {
        func readme(_ paragraph: String) -> String { "# flow\n\n\(paragraph)\n\n## Skills\n" }
        func skill(_ paragraph: String) -> String {
            "---\nname: flow-approve\n---\n\n# Approve — record that the author approves a flow\n\n\(paragraph)\n\n## Step 0. Read the format\n"
        }
        let rows: [(file: Opening, paragraph: String, meets: Bool)] = [
            (.readme, "A flow is the plan of an article … revises it one version at a time, and approves it. A flow can be laid out before the sentences are written or from a draft that already exists; …", true),
            (.readme, "A flow is the plan of an article … revises it one version at a time, and approves the whole flow before its sentences are written.", false),
            (.flowApprove, "The author approves the whole flow: before its sentences are written, or, when the flow was laid out from a draft, before the draft is revised from it. This skill records …", true),
            (.flowApprove, "The whole flow is approved by the author before its sentences are written; a flow laid out by flow:flow-draft is no exception. This skill records …", false),
        ]
        for (index, row) in rows.enumerated() {
            let problems = row.file == .readme
                ? Self.readmeOpeningProblems(readme(row.paragraph))
                : Self.approveOpeningProblems(skill(row.paragraph))
            #expect(problems.isEmpty == row.meets, "row \(index + 1) of the opening paragraphs example")
        }
    }
}
