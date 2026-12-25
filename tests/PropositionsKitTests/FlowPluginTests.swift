import Foundation
import Testing

/// The tests of the `flow` plugin (#142). The helpers, the constants copied from the specifications
/// and the account of which task makes each tree test hold are in FlowPluginCase.swift.

// MARK: - The checking functions

struct FlowPluginCheckTests {
    static let title = "# A ferry timetable study: the flow"
    static let idea = "## K3 Why the timetable changed"
    static let point = "> point: The timetable changed because the second ferry was withdrawn."
    static let position = "- K3.4 | claim | The second ferry was withdrawn in March."

    static func flow(_ lines: String...) -> String { lines.joined(separator: "\n") + "\n" }

    // MARK: No executable code

    /// A small plugin in a temporary directory: a skill, a document, a template and a manifest.
    static func plugin(_ changed: [String: String] = [:]) throws -> Manuscript {
        var files = [
            ".claude-plugin/plugin.json": "{\"name\": \"flow\"}\n",
            "skills/flow-approve/SKILL.md": "---\nname: flow-approve\n---\n\nRun `\(FlowPlugin.shasum)` in the directory of the flow, then ask `propositions:prop-proofread`.\n",
            "docs/FLOW.md": "# Format\n\n| Kind | Form |\n| --- | --- |\n| position | `- <position id> \\| <role> \\| <content>` |\n\n```\n- K3.4 | claim | The second ferry was withdrawn in March.\n```\n\nA report line reads `K2.3 | finding 2 | none named`; the plugin `propositions` is a name.\n",
            "templates/flow/FLOW.md": Self.flow(Self.title, "# Section 2. Setting", Self.idea, Self.point, Self.position),
        ]
        for (name, text) in changed { files[name] = text }
        return try Manuscript(files)
    }

    @Test func `A plugin with only the shasum command has no problem`() throws {
        let tree = try Self.plugin()
        #expect(FlowPlugin.executableProblems(tree.root) == [])
    }

    // spec-example: flow-skills / a file plugins/flow/scripts/check.sh
    @Test func `A planted check.sh is one problem`() throws {
        let tree = try Self.plugin(["scripts/check.sh": "echo checked\n"])
        let problems = FlowPlugin.executableProblems(tree.root)
        #expect(problems == ["scripts/check.sh: a source file"])
    }

    @Test func `A file with a shebang and a Python or Swift file are each one problem`() throws {
        let tree = try Self.plugin(["tools/run": "#!/usr/bin/env zsh\necho x\n", "a.py": "print(1)\n", "b.swift": "let x = 1\n"])
        #expect(FlowPlugin.executableProblems(tree.root).sorted() == ["a.py: a source file", "b.swift: a source file", "tools/run: a source file"])
    }

    // spec-example: flow-skills / jq '.version' file.json
    @Test func `A planted jq span in a document is one problem`() throws {
        let document = "# Format\n\nRead the version with `jq '.version' file.json` first.\n"
        let tree = try Self.plugin(["docs/FLOW.md": document])
        let problems = FlowPlugin.executableProblems(tree.root)
        #expect(problems.count == 1 && problems[0].hasPrefix("docs/FLOW.md:3:"), "\(problems)")
    }

    // spec-example: flow-skills / a fenced block beginning python3 - <<'PY'
    @Test func `A fenced block that hands a program to python3 is one problem`() throws {
        let skill = "---\nname: flow-status\n---\n\n```bash\npython3 - <<'PY'\nimport json\nPY\n```\n"
        let tree = try Self.plugin(["skills/flow-status/SKILL.md": skill])
        let problems = FlowPlugin.executableProblems(tree.root)
        #expect(problems.count == 1 && problems[0].contains("python3"), "\(problems)")
    }

    /// An entry the walk cannot list or a file it cannot read is reported, not skipped, so that the
    /// check of the plugin's text cannot pass over what it did not see (T3).
    @Test(.disabled(if: geteuid() == 0, "the superuser reads a file whatever its permissions"))
    func `An unreadable directory and an unreadable file are each one problem`() throws {
        let tree = try Self.plugin(["locked/inner.md": "Text.\n", "docs/closed.md": "Text.\n"])
        let locked = tree.root.appendingPathComponent("locked").path
        let closed = tree.root.appendingPathComponent("docs/closed.md").path
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: locked)
            try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: closed)
        }
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: locked)
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: closed)
        let problems = FlowPlugin.executableProblems(tree.root)
        #expect(problems.sorted() == ["docs/closed.md: cannot be read", "locked: cannot be listed"], "\(problems)")
    }

    @Test(arguments: [
        ("`propositions outline check`", 1),
        ("`git diff -- FLOW.md`", 1),
        ("`cd flow && shasum -a 256 FLOW.md SOURCES.md`", 1),
        ("`shasum -a 256 FLOW.md SOURCES.md > hashes.txt`", 1),
        ("`$ shasum -a 256 FLOW.md`", 1),
        ("`/usr/bin/python3 -c 'print(1)'`", 1),
        ("`FOO=1 bash run`", 1),
        ("`./check.sh FLOW.md`", 1),
        ("`cut -f1 x | jq '.a'`", 1),
        ("the command `jq\n'.x' f.json` across a line break", 1),
        ("`propositions:prop-proofread`", 0),
        ("`flow:flow-revise`", 0),
        ("`K2.3 | finding 2 | \"its inequality\": none named`", 0),
        ("`- K3.4 | claim | find the timetable`", 0),
        ("`propositions`", 0),
        ("`${CLAUDE_PLUGIN_ROOT}/docs/FLOW.md`", 0),
        ("`> point: — (function: road map)`", 0),
        ("`shasum -a 256 FLOW.md SOURCES.md`", 0),
        ("\\`git status\\` is not code", 0),
        ("`touch FLOW.md`", 1),
    ])
    func `What counts as a command line`(text: String, expected: Int) {
        #expect(FlowPlugin.commandProblems("Some text \(text) here.\n", file: "x.md").count == expected)
    }

    @Test func `Fenced and indented lines are read; flow lines in them are not commands`() {
        let fenced = "```\n# Section 2. Setting\n- K3.4 | claim | The second ferry was withdrawn in March.\nshasum -a 256 FLOW.md SOURCES.md\n```\n"
        #expect(FlowPlugin.commandProblems(fenced, file: "x.md") == [])
        #expect(FlowPlugin.commandProblems("~~~~\nrm -r readers\n~~~~\n", file: "x.md").count == 1)
        #expect(FlowPlugin.commandProblems("Text.\n\n    grep -n point FLOW.md\n", file: "x.md").count == 1)
    }

    /// A program need not begin with the name of an executable: a block handed to an interpreter by
    /// its info string, a shebang line, and a loop whose body runs a command are each one problem.
    @Test(arguments: [
        ("```python\nimport json\nprint(json.dumps({}))\n```\n", 1),
        ("```\n#!/bin/sh\nset -e\n```\n", 1),
        ("```bash\nshasum -a 256 FLOW.md SOURCES.md\n```\n", 0),
        ("```text\nimport json\n```\n", 0),
        ("Run `for f in *.md; do shasum \"$f\"; done` here.\n", 1),
        ("Take the time from `date +%H:%M` here.\n", 1),
        ("Read it `if the flow holds a point` here.\n", 0),
    ])
    func `What counts as a program in a block or a loop`(text: String, expected: Int) {
        let problems = FlowPlugin.commandProblems(text, file: "x.md")
        #expect(problems.count == expected, "\(problems)")
    }

    // MARK: The flow file

    // spec-example: flow-file / lines that are and are not in the format
    @Test(arguments: [
        (FlowPluginCheckTests.title, true),
        ("# Section 2. Setting", true),
        ("# Appendix B. Proofs", true),
        (FlowPluginCheckTests.idea, true),
        ("## K3b The winter exception", true),
        (FlowPluginCheckTests.point, true),
        (FlowPluginCheckTests.position, true),
        ("> version: 3", false),
        ("> hands on: To Section 3: the withdrawal date.", false),
        ("- K3.4 | claim | The second ferry was withdrawn in March. || ledger: 0198f3a2", false),
        ("### K3.4", false),
    ])
    func `Lines that are and are not in the format`(line: String, inFormat: Bool) {
        let text: String
        if line == Self.title {
            text = Self.flow(line)
        } else if line.hasPrefix("# ") {
            text = Self.flow(Self.title, line)
        } else if line.hasPrefix("## ") {
            text = Self.flow(Self.title, "# Section 2. Setting", line, Self.point)
        } else if line == Self.point {
            text = Self.flow(Self.title, "# Section 2. Setting", Self.idea, line)
        } else {
            text = Self.flow(Self.title, "# Section 2. Setting", Self.idea, Self.point, "- K3.1 | question | Why did the timetable change?", line)
        }
        let problems = FlowPlugin.flowProblems(text)
        if inFormat {
            #expect(problems == [], "\(problems)")
        } else {
            let number = text.split(separator: "\n").count
            #expect(problems.count == 1 && problems[0].hasPrefix("line \(number):"), "\(problems)")
        }
    }

    /// The title line is the first line of the flow file: a blank line before it, and a file with
    /// no title line, are each one problem (T1).
    @Test func `A blank first line or a missing title line is one problem`() {
        let body = Self.flow(Self.title, "# Section 2. Setting", Self.idea, Self.point, Self.position)
        let blank = FlowPlugin.flowProblems("\n" + body)
        #expect(blank.count == 1 && blank[0].hasPrefix("line 1:"), "\(blank)")
        #expect(FlowPlugin.flowProblems("") == ["the file has no title line"])
        #expect(FlowPlugin.flowProblems("\n\n") == ["the file has no title line"])
        let untitled = FlowPlugin.flowProblems(Self.flow("# Section 2. Setting", Self.idea, Self.point, Self.position))
        #expect(untitled.count == 1 && untitled[0].hasPrefix("line 1:"), "\(untitled)")
    }

    /// A point line states a point: `> point: ` with nothing after it is one problem (T2).
    @Test(arguments: ["> point: ", "> point:    "])
    func `A point line with nothing after it is one problem`(line: String) {
        let problems = FlowPlugin.flowProblems(Self.flow(Self.title, "# Section 2. Setting", Self.idea, line))
        #expect(problems.count == 1 && problems[0].hasPrefix("line 4:"), "\(problems)")
    }

    @Test func `A continuation line follows its position`() {
        let text = Self.flow(Self.title, "# Section 2. Setting", Self.idea, Self.point, Self.position, "  It was withdrawn after the storm.", "", "  and not replaced.")
        #expect(FlowPlugin.flowProblems(text) == [])
        let stray = Self.flow(Self.title, "# Section 2. Setting", "  A line indented after a section.")
        #expect(FlowPlugin.flowProblems(stray).count == 1)
    }

    // spec-example: flow-file / the line after an idea line
    @Test(arguments: [
        ([FlowPluginCheckTests.point], 0),
        (["- K3.1 | question | Why did the timetable change?"], 1),
        (["", FlowPluginCheckTests.point], 2),
    ])
    func `The line after an idea line`(after: [String], expected: Int) {
        let text = ([Self.title, "# Section 2. Setting", Self.idea] + after).joined(separator: "\n") + "\n"
        let problems = FlowPlugin.flowProblems(text)
        #expect(problems.count == expected, "\(problems)")
        let named = problems.contains { $0.contains("idea K3 has no point") }
        if expected > 0 { #expect(named, "\(problems)") }
    }

    @Test func `A function idea uses one of the two forms`() {
        let road = Self.flow(Self.title, "# Section 1. Introduction", "## A1 Road map", FlowPlugin.functionPoints[0])
        #expect(FlowPlugin.flowProblems(road) == [])
        let other = Self.flow(Self.title, "# Section 1. Introduction", "## A1 Thanks", "> point: — (function: acknowledgements)")
        #expect(FlowPlugin.flowProblems(other).count == 1)
    }

    @Test func `A role outside the list is a format problem that names the nine roles`() {
        let text = Self.flow(Self.title, "# Section 2. Setting", Self.idea, Self.point, "- K3.4 | remark | The second ferry was withdrawn in March.")
        let problems = FlowPlugin.flowProblems(text)
        #expect(problems.count == 1 && FlowPlugin.roleNames.allSatisfy { problems[0].contains($0) }, "\(problems)")
    }

    // spec-example: flow-file / ids that are and are not well formed
    @Test(arguments: [
        ("K3", true, true), ("K3b", true, true), ("K03", true, true), ("k3", true, false),
        ("K3.4", false, true), ("K3b.4", false, false), ("K3.4a", false, false),
    ])
    func `Ids that are and are not well formed`(id: String, isIdea: Bool, wellFormed: Bool) {
        #expect((isIdea ? FlowPlugin.isIdeaId(id) : FlowPlugin.isPositionId(id)) == wellFormed)
    }

    @Test func `An id used twice is a problem`() {
        let text = Self.flow(Self.title, "# Section 2. Setting", Self.idea, Self.point, Self.position, Self.position)
        #expect(FlowPlugin.flowProblems(text).count == 1)
    }

    // MARK: The sources file

    static let threePositions = flow(title, "# Section 2. Setting", idea, point,
                                     "- K3.1 | question | Why did the timetable change?",
                                     "- K3.2 | context | The timetable had two ferries.",
                                     position)

    // spec-example: flow-file / lines of the two files side by side
    @Test func `Every position has one source line`() {
        let sources = Self.flow("> version: 3", "# Section 2. Setting", "> hands on: To Section 3: the withdrawal date.",
                                "- K3.1 | new", "- K3.2 | manuscript: Section 2, first paragraph", "- K3.4 | ledger: 0198f3a2; v3: reworded (2026-12-02, version 3)")
        #expect(FlowPlugin.sourcesProblems(flow: Self.threePositions, sources: sources) == [])
    }

    @Test func `A position without a source line is reported`() {
        let flow = Self.threePositions + "- K3.8 | transition | The next section asks what replaced it.\n"
        let sources = Self.flow("> version: 3", "# Section 2. Setting", "- K3.1 | new", "- K3.2 | new", "- K3.4 | new")
        #expect(FlowPlugin.sourcesProblems(flow: flow, sources: sources) == ["K3.8: no source line"])
    }

    @Test func `A source line out of order, extra or out of place is reported`() {
        let swapped = Self.flow("> version: 3", "# Section 2. Setting", "- K3.2 | new", "- K3.1 | new", "- K3.4 | new", "- K3.3 | new")
        let problems = FlowPlugin.sourcesProblems(flow: Self.threePositions, sources: swapped)
        #expect(problems.contains("K3.3: a source line for an id that FLOW.md lacks"), "\(problems)")
        #expect(problems.contains("the source lines are not in the order of FLOW.md"), "\(problems)")
        let noVersion = Self.flow("# Section 2. Setting", "- K3.1 | new", "- K3.2 | new", "- K3.4 | new", "> note: late")
        #expect(FlowPlugin.sourcesProblems(flow: Self.threePositions, sources: noVersion).count == 2)
    }

    /// The version line is the first line of the sources file: a blank line before it, and a file
    /// with no version line, are each one problem (T1).
    @Test func `A blank first line or a missing version line of the sources file is one problem`() {
        let sources = Self.flow("> version: 3", "# Section 2. Setting", "- K3.1 | new", "- K3.2 | new", "- K3.4 | new")
        let blank = FlowPlugin.sourcesProblems(flow: Self.threePositions, sources: "\n" + sources)
        #expect(blank.count == 1 && blank[0].hasPrefix("line 1:"), "\(blank)")
        #expect(FlowPlugin.sourcesProblems(flow: Self.flow(Self.title), sources: "") == ["the file has no version line"])
    }

    // MARK: Tables, frontmatter and forms

    @Test func `A table cell keeps an escaped bar`() {
        #expect(FlowPlugin.cells("| position | `- <position id> \\| <role> \\| <content>` |") == ["position", "`- <position id> \\| <role> \\| <content>`"])
    }

    @Test func `Closed-list words are matched whole and in their case`() {
        #expect(FlowPlugin.missingWords(["GAP", "ORDER", "ok"], in: "a gap in the order; GAPS; `K2.4 | ok`") == ["GAP", "ORDER"])
        #expect(FlowPlugin.missingWords(["cannot-tell"], in: "`K3 point | cannot-tell 5 | Applied: names it as changed; no entry gives the author's words for that change`") == [])
    }

    @Test func `Tools are read from a list or from one line`() {
        let list = "---\nname: x\nallowed-tools:\n  - Read\n  - \"Bash(shasum -a 256 FLOW.md SOURCES.md)\"\ndescription: y\n---\n"
        #expect(FlowPlugin.toolList(list) == ["Read", FlowPlugin.shasumPermission])
        #expect(FlowPlugin.toolList("---\ntools: Read, Grep\n---\n", key: "tools") == ["Read", "Grep"])
    }

    @Test func `The forms of an agent are compared with those of the document`() {
        var document = "| Kind | Form |\n| --- | --- |\n"
        for row in FlowPlugin.flowKinds { document += "| \(row[0]) | \(row[1]) |\n" }
        let agent = FlowPlugin.flowKindNames.map { kind in
            "- \(kind): " + FlowPlugin.flowForms[kind]!.map { "`\($0)`" }.joined(separator: " or ")
        }.joined(separator: "\n")
        #expect(FlowPlugin.documentForms(document) == FlowPlugin.flowForms)
        #expect(FlowPlugin.agentForms(agent) == FlowPlugin.flowForms)
        let changed = agent.replacingOccurrences(of: "<content>", with: "<text>")
        #expect(FlowPlugin.agentForms(changed) != FlowPlugin.documentForms(document))
    }

    /// A skill text that states everything `commonSkillProblems` asks for.
    static func skillText() -> String {
        let description = "Lay out the flow of an article, a section or one idea; judging is \(FlowPlugin.judge)."
        var skill = "---\nname: flow-draft\ndescription: >-\n  \(description)\nallowed-tools:\n  - Read\n---\n\n"
        skill += "Read `${CLAUDE_PLUGIN_ROOT}/docs/FLOW.md`; when it cannot be read, stop and name the file.\n"
        let sentences = FlowPlugin.everySkillSays + FlowPlugin.perCheckClauses + FlowPlugin.readingChecks
        return skill + sentences.joined(separator: ". ") + ".\n"
    }

    @Test func `A skill that restates a table or calls a flow valid is named`() {
        let skill = Self.skillText()
        #expect(FlowPlugin.commonSkillProblems("flow-draft", skill) == [])
        let table = skill + "\n| Role | Does |\n|---|---|\n| claim | x |\n| scope | y |\n"
        #expect(FlowPlugin.commonSkillProblems("flow-draft", table).count == 1)
        #expect(FlowPlugin.commonSkillProblems("flow-draft", skill + "The flow is valid.\n").count == 1)
        let bash = skill.replacingOccurrences(of: "  - Read\n", with: "  - Read\n  - Bash\n")
        #expect(FlowPlugin.commonSkillProblems("flow-draft", bash).count == 1)
    }

    /// Each report form gives every check made by reading with its own clause (T6).
    @Test(arguments: FlowPlugin.perCheckClauses)
    func `A skill that drops the clause of one check is named`(clause: String) {
        let skill = Self.skillText().replacingOccurrences(of: clause, with: "no command checked it")
        let problems = FlowPlugin.commonSkillProblems("flow-draft", skill)
        #expect(problems.count == 1 && problems[0].contains(clause), "\(problems)")
    }

    /// The tools of a skill are its list exactly, so that a frontmatter without the key fails (T4).
    @Test func `The tools of a skill are compared with its list exactly`() {
        let skill = "---\nname: flow-status\nallowed-tools:\n  - Read\n  - Glob\n  - Grep\n  - \(FlowPlugin.shasumPermission)\n---\n"
        #expect(FlowPlugin.toolProblems("flow-status", skill) == [])
        #expect(FlowPlugin.toolProblems("flow-status", "---\nname: flow-status\n---\n").count == 1)
        let extra = skill.replacingOccurrences(of: "  - Read\n", with: "  - Read\n  - Write\n")
        #expect(FlowPlugin.toolProblems("flow-status", extra).count == 1)
    }

    /// The task message sentence is compared whole, after flattening its line breaks, so that a
    /// file named without backticks is caught (T5).
    @Test func `A task message sentence is compared with the expected sentence whole`() {
        let row = FlowPlugin.taskMessages[0]
        let wrapped = row[1].replacingOccurrences(of: " and the part", with: "\n   and the part")
        let part = "\(row[0])\n\n2. Dispatch the agent `propositions:flow-reader`.\n   \(wrapped).\n   The main sections are read by one reader.\n"
        #expect(FlowPlugin.taskMessageProblems(part, expected: row[1]) == [])
        let planted = part.replacingOccurrences(of: "the part to examine", with: "the part to examine with SOURCES.md")
        #expect(FlowPlugin.taskMessageProblems(planted, expected: row[1]).count == 1)
        #expect(FlowPlugin.taskMessageProblems("\(row[0])\n\nNo sentence here.\n", expected: row[1]).count == 1)
    }
}

// MARK: - The repository

/// The final state of the change, on the repository's own tree.
struct FlowPluginTreeTests {
    static func text(_ url: URL) throws -> String { try FlowPlugin.read(url) }

    static func json(_ url: URL) throws -> [String: Any] {
        let data = try Data(contentsOf: url)
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    // MARK: The plugin's shell (task 1.3)

    /// Requirement "The flow plugin depends on propositions and changes none of its files".
    @Test func `The manifest names the plugin and declares the dependency on propositions`() throws {
        let manifest = try Self.json(FlowPlugin.manifest)
        #expect(manifest["name"] as? String == "flow")
        let dependencies = manifest["dependencies"] as? [Any] ?? []
        let names = dependencies.compactMap { ($0 as? String) ?? (($0 as? [String: Any])?["name"] as? String) }
        #expect(names.contains("propositions"), "dependencies: \(dependencies)")
    }

    /// The entry is listed since the plugin ships its skills: tests/test_marketplace_entries.py
    /// refuses an entry whose directory ships no skill and no script.
    @Test func `The marketplace lists flow at the version of its manifest`() throws {
        let marketplace = try Self.json(FlowPlugin.marketplace)
        let entries = marketplace["plugins"] as? [[String: Any]] ?? []
        #expect(Set(entries.compactMap { $0["name"] as? String }) == ["propositions", "tschema-check", "flow", "cite-check"])
        let entry = try #require(entries.first { $0["name"] as? String == "flow" })
        #expect(entry["source"] as? String == "./plugins/flow")
        let manifest = try Self.json(FlowPlugin.manifest)
        #expect(entry["version"] as? String == manifest["version"] as? String)
    }

    @Test func `The README says what the plugin does and what it does not check`() throws {
        let text = try Self.text(FlowPlugin.readme)
        let phrases = FlowPlugin.skills.map { "flow:\($0)" } + [FlowPlugin.judge, "no command checks", "not been tried"]
        let absent = FlowPlugin.missing(phrases, in: text)
        #expect(absent.isEmpty, "README.md lacks \(absent)")
    }

    // spec-example: flow-skills / the plugin directory holds no program
    @Test func `The plugin directory holds no executable code`() throws {
        try #require(SkillDivision.isDirectory(FlowPlugin.root), "plugins/flow does not exist")
        let problems = FlowPlugin.executableProblems(FlowPlugin.root)
        #expect(problems.isEmpty, "\(problems.joined(separator: "\n"))")
    }

    /// The walk of the plugin directory finds the files it is known to hold, so that the check
    /// above cannot pass on an empty walk (T3).
    @Test func `The walk of the plugin directory finds its known files`() throws {
        let listing = FlowPlugin.listing(FlowPlugin.root)
        let known = ["README.md", "docs/FLOW.md"] + FlowPlugin.skills.map { "skills/\($0)/SKILL.md" }
        #expect(known.filter { !listing.files.contains($0) } == [], "\(listing.files)")
        #expect(listing.problems == [])
    }

    /// The check of the plugin's own text, on a copy with one thing planted at a time (task 1.2).
    @Test func `In a copy of the plugin a planted jq span and a planted check.sh are each one problem`() throws {
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("flow-plugin-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: copy) }
        try FileManager.default.copyItem(at: FlowPlugin.root, to: copy)
        let before = FlowPlugin.executableProblems(copy)
        let readme = copy.appendingPathComponent("README.md")
        let original = try FlowPlugin.read(readme)
        try (original + "\nRead the version with `jq '.x' f.json`.\n").write(to: readme, atomically: true, encoding: .utf8)
        let withJq = FlowPlugin.executableProblems(copy)
        #expect(withJq.count == before.count + 1, "\(withJq)")
        try original.write(to: readme, atomically: true, encoding: .utf8)
        try FileManager.default.createDirectory(at: copy.appendingPathComponent("scripts"), withIntermediateDirectories: true)
        try "echo checked\n".write(to: copy.appendingPathComponent("scripts/check.sh"), atomically: true, encoding: .utf8)
        let withScript = FlowPlugin.executableProblems(copy)
        #expect(withScript == before + ["scripts/check.sh: a source file"], "\(withScript)")
    }

    @Test(.enabled(if: SkillDivisionTests.trackedFiles != nil, "git cannot say which files are tracked"))
    func `Every file of the plugin is tracked`() throws {
        let tracked = Set(try #require(SkillDivisionTests.trackedFiles))
        let files = FlowPlugin.files(FlowPlugin.root).filter { !($0.split(separator: "/").last ?? "").hasPrefix(".") }
        #expect(!files.isEmpty, "plugins/flow holds no file")
        let untracked = files.map { "\(FlowPlugin.pluginRel)/\($0)" }.filter { !tracked.contains($0) }
        #expect(untracked.isEmpty, "files of plugins/flow that git does not track: \(untracked)")
    }

    // MARK: The format document (task 2.1)

    // spec-example: flow-file / the five kinds of line
    @Test func `The format document gives the five kinds of line as the specification does`() throws {
        let text = try Self.text(FlowPlugin.formatDocument)
        #expect(FlowPlugin.table(in: text, firstColumn: FlowPlugin.flowKindNames) == FlowPlugin.flowKinds)
    }

    @Test func `The format document gives the five kinds of line of the sources file as the specification does`() throws {
        let text = try Self.text(FlowPlugin.formatDocument)
        #expect(FlowPlugin.table(in: text, firstColumn: FlowPlugin.sourceKinds.map { $0[0] }) == FlowPlugin.sourceKinds)
    }

    @Test func `The format document gives the nine roles as the specification does`() throws {
        let text = try Self.text(FlowPlugin.formatDocument)
        #expect(FlowPlugin.table(in: text, firstColumn: FlowPlugin.roleNames) == FlowPlugin.roles)
    }

    /// Requirement "The format is written in one document": the rest of what it states.
    @Test func `The format document states the ids, the exceptions, the files and the report names`() throws {
        let text = try Self.text(FlowPlugin.formatDocument)
        let phrases = FlowPlugin.functionPoints + [
            FlowPlugin.removedHeading, FlowPlugin.reportName,
            "An id that has left the flow is not given to another position",
            // Scenarios "A reworded position keeps its id" and "A new position takes an unused number".
            "A position keeps its id when it is reworded and when it moves to another idea",
            "A new position takes the next integer that has not been used for that letter and integer in the flow file or in the removed file",
            "When the ids K3.1 to K3.6 are in the flow file and K3.7 is in the removed file, a position added to idea K3b is K3.8",
            "A reworded K3.4 still begins - K3.4 |",
            "REMOVED.md", "DECISIONS.md", "APPROVALS.md", "readers/",
            "the time with its UTC offset", "the SHA-256 of FLOW.md and of SOURCES.md", "the author's statement verbatim",
            "v3-read-main-1.md", "v3-read-appendix-B-2.md", "v4-sentences-K1-K9-1.md",
        ] + FlowPlugin.decisionFields
        let absent = FlowPlugin.missing(phrases, in: text)
        #expect(absent.isEmpty, "docs/FLOW.md lacks \(absent)")
    }

    /// The rules the review of the change added to the format document: ids of ideas, the time of a
    /// decision, the author's words, the readings after a change, the parts of the flow, and what a
    /// position is.
    @Test func `The format document states the rules added after the review`() throws {
        let text = try Self.text(FlowPlugin.formatDocument)
        let absent = FlowPlugin.missing([
            "An idea id that has left the flow is not given to another idea",
            "a new idea takes an id that FLOW.md, REMOVED.md and DECISIONS.md do not name",
            "the time of day with its UTC offset when the conversation gives it",
            "## 2026-12-02, version 3 (2)",
            "names the comment it answers by the heading of its entry",
            "Author's words: always quotes the author",
            "Any change made to FLOW.md within a version after the version's sequential reading",
            "one line Read again in: for each part of the flow that holds a changed idea",
            "v<version>-read-<first changed idea of the part>-<last changed idea of the part>-<integer>.md",
            "A change that only removes positions is read at the idea they were removed from",
            "A reading that answers a line Read again in: is saved under the name that line gives",
            "The main sections are everything before the first appendix line",
            "a flow with no idea before its first appendix line needs no main report",
            "An item the author has left, as the fourth condition says, is not counted as missing here",
            "A position is its position line together with its continuation lines",
            "Blank lines are allowed between the lines of SOURCES.md and carry no meaning",
        ], in: text)
        #expect(absent.isEmpty, "docs/FLOW.md lacks \(absent)")
        #expect(!FlowPlugin.plain(text).contains(FlowPlugin.plain("in place of a quotation")), "docs/FLOW.md still lets Author's words: name a report in place of a quotation")
        // Every tag the format document shows names an entry by its heading (G7).
        let shown = text.matches(of: /v[0-9]+: (?:reworded|added|moved)[^;`|\n]*/).map { String($0.output) }
        #expect(!shown.isEmpty, "docs/FLOW.md shows no tag")
        let bare = shown.filter { $0.firstMatch(of: /\([0-9]{4}-[0-9]{2}-[0-9]{2}/) == nil }
        #expect(bare.isEmpty, "docs/FLOW.md shows a tag that names no heading of an entry: \(bare)")
    }

    // spec-example: flow-file / lines that are and are not in the format
    // spec-example: flow-file / ids that are and are not well formed
    @Test func `The format document carries the examples of the specification`() throws {
        let text = try Self.text(FlowPlugin.formatDocument)
        let lines = [
            ["`# A ferry timetable study: the flow`", "yes", "title"],
            ["`# Section 2. Setting`", "yes", "section"],
            ["`# Appendix B. Proofs`", "yes", "section"],
            ["`## K3 Why the timetable changed`", "yes", "idea"],
            ["`## K3b The winter exception`", "yes", "idea split off from K3"],
            ["`> point: The timetable changed because the second ferry was withdrawn.`", "yes", "point"],
            ["`- K3.4 \\| claim \\| The second ferry was withdrawn in March.`", "yes", "position"],
            ["`> version: 3`", "no", "the version is kept in the sources file"],
            ["`> hands on: To Section 3: the withdrawal date.`", "no", "section notes are kept in the sources file"],
            ["`- K3.4 \\| claim \\| The second ferry was withdrawn in March. \\|\\| ledger: 0198f3a2`", "no", "sources are kept in the sources file"],
            ["`### K3.4`", "no", "not one of the five kinds"],
        ]
        #expect(FlowPlugin.table(in: text, firstColumn: lines.map { $0[0] }) == lines)
        let ids = [
            ["`K3`", "idea", "yes", ""], ["`K3b`", "idea", "yes", "split off from K3"],
            ["`K03`", "idea", "yes", "read as written; leading zeros are not removed"],
            ["`k3`", "idea", "no", "lower-case letter first"], ["`K3.4`", "position", "yes", "created under K3 or K3b"],
            ["`K3b.4`", "position", "no", "a position id drops the lower-case letter"],
            ["`K3.4a`", "position", "no", "no letter after the number"],
        ]
        #expect(FlowPlugin.table(in: text, firstColumn: ids.map { $0[0] }) == ids)
    }

    // spec-example: flow-file / lines of the two files side by side
    // spec-example: flow-file / where an id is after a revision
    @Test func `The format document carries the two tables of the two files`() throws {
        let text = try Self.text(FlowPlugin.formatDocument)
        let sideBySide = [
            ["(none)", "`> version: 3`"],
            ["`# Section 2. Setting`", "`# Section 2. Setting`"],
            ["(none)", "`> hands on: To Section 3: the withdrawal date.`"],
            ["`## K3 Why the timetable changed`", "(none)"],
            ["`> point: The timetable changed because the second ferry was withdrawn.`", "(none)"],
            ["`- K3.4 \\| claim \\| The second ferry was withdrawn in March.`",
             "`- K3.4 \\| ledger: 0198f3a2; v3: reworded (2026-12-02, version 3)`"],
            ["`- K3.8 \\| transition \\| The next section asks what replaced it.`",
             "`- K3.8 \\| new; v3: added (2026-12-02, version 3)`"],
        ]
        #expect(FlowPlugin.table(in: text, firstColumn: sideBySide.map { $0[0] }) == sideBySide)
        let afterRevision = [
            ["`K3.4`", "reworded", "one line", "one line", "none"],
            ["`K3.5`", "dropped", "none", "none", "position line and source line"],
            ["`K3.6`", "moved to idea `K4`", "one line, under `K4`", "one line", "none"],
        ]
        #expect(FlowPlugin.table(in: text, firstColumn: afterRevision.map { $0[0] }) == afterRevision)
    }

    // MARK: The templates (task 2.2)

    @Test func `The template flow file is in the format`() throws {
        let flow = try Self.text(FlowPlugin.templates.appendingPathComponent("FLOW.md"))
        #expect(FlowPlugin.flowProblems(flow) == [])
        let lines = FlowPlugin.lines(flow)
        let outline = FlowPlugin.outline(flow)
        #expect(outline.sections.count >= 2)
        #expect((3...4).contains(lines.filter { $0.hasPrefix("## ") }.count))
        // 13 since the review: the example of B1b has its question before it (F16).
        #expect((8...13).contains(outline.positions.count))
        let example = lines.firstIndex { $0.hasPrefix("- B1.8 | example |") }
        let question = lines.firstIndex { $0.hasPrefix("- B1.6 | question |") }
        #expect(example != nil && question != nil && question! < example!, "the example of B1b has no question before it")
        let functionIdea = lines.contains { FlowPlugin.functionPoints.contains($0) }
        #expect(functionIdea, "no function idea")
        let continuation = lines.contains { $0.hasPrefix("  ") && !$0.trimmed.isEmpty }
        #expect(continuation, "no continuation line")
    }

    @Test func `The template sources file has one line for each position, in order`() throws {
        let flow = try Self.text(FlowPlugin.templates.appendingPathComponent("FLOW.md"))
        let sources = try Self.text(FlowPlugin.templates.appendingPathComponent("SOURCES.md"))
        #expect(FlowPlugin.sourcesProblems(flow: flow, sources: sources) == [])
    }

    /// A tag names the comment it answers by the heading of its entry: each tag of the template's
    /// source lines ends with a heading that the template's decisions file holds (G7).
    @Test func `Each tag of the template sources file names a heading of the template decisions file`() throws {
        let sources = try Self.text(FlowPlugin.templates.appendingPathComponent("SOURCES.md"))
        let decisions = try Self.text(FlowPlugin.templates.appendingPathComponent("DECISIONS.md"))
        let headings = Set(FlowPlugin.lines(decisions).filter { $0.hasPrefix("## ") }.map { String($0.dropFirst(3)) })
        var tags = 0
        var problems: [String] = []
        for line in FlowPlugin.lines(sources) where line.hasPrefix("- ") {
            for part in line.split(separator: ";").map({ String($0).trimmed }) where part.wholeMatch(of: /v[0-9]+: .*/) != nil {
                tags += 1
                guard let open = part.firstIndex(of: "("), part.hasSuffix(")") else {
                    problems.append("'\(part)' names no heading")
                    continue
                }
                let named = String(part[part.index(after: open)...].dropLast())
                if !headings.contains(named) { problems.append("'\(part)' names '\(named)', which is no heading of DECISIONS.md") }
            }
        }
        #expect(tags > 0, "the template sources file shows no tag")
        #expect(problems.isEmpty, "\(problems.joined(separator: "\n"))")
    }

    /// Each entry of the template decisions file is dated and gives every field; since #170 it
    /// holds the entry that applied version 2 as well (finding 8).
    @Test func `The template decisions file holds dated entries, each with its fields`() throws {
        let text = try Self.text(FlowPlugin.templates.appendingPathComponent("DECISIONS.md"))
        let headings = FlowPlugin.lines(text).filter { $0.hasPrefix("## ") }
        #expect(headings.count >= 2 && headings.allSatisfy { $0.wholeMatch(of: /## [0-9]{4}-[0-9]{2}-[0-9]{2} .*/) != nil }, "\(headings)")
        // The file begins with "## ", so a newline is put before it: every entry, the first
        // included, is then one component after the first (#170 correction round, item 12).
        let entries = Array(("\n" + text).components(separatedBy: "\n## ").dropFirst())
        #expect(entries.count == headings.count, "\(entries.count) entries for \(headings.count) headings")
        for entry in entries {
            let absent = FlowPlugin.missing(FlowPlugin.decisionFields, in: entry)
            #expect(absent.isEmpty, "an entry of templates/flow/DECISIONS.md lacks \(absent)")
        }
    }

    // MARK: The skills (tasks 3.1 to 3.3)

    static func skill(_ name: String) throws -> String {
        try FlowPlugin.read(FlowPlugin.skillsDirectory.appendingPathComponent(name).appendingPathComponent("SKILL.md"))
    }

    /// Requirement "Drafting keeps every claim of the base text", and the manuscript without a ledger.
    @Test func `flow-draft keeps every claim, marks what is new and does not overwrite`() throws {
        let text = try Self.skill("flow-draft")
        var problems = FlowPlugin.commonSkillProblems("flow-draft", text)
        problems += FlowPlugin.toolProblems("flow-draft", text)
        problems += FlowPlugin.missing([
            "keeps every claim of the base text in some position",
            "keeps the body of each theorem-like environment unchanged as one position",
            "[lemma <label>: <name>]",
            "writes new in the sources of every position that says something the base text does not",
            "lists those new positions and any problem it found in the base text for the author",
            "does not state a result, a number or a citation that neither the base text nor the author supplied",
            "writes the files only after showing the author what it will write and receiving the author's agreement",
            "does not overwrite a flow that exists",
            "flow:flow-revise",
            "sources cannot cite ledger propositions",
            "propositions:prop-onboard", "propositions:prop-extract", "propositions:prop-validate",
            "writes no ledger file",
            // Rules added after the review (F1 to F3, F7, F17, F18).
            "When that directory already holds any file of a flow (FLOW.md, SOURCES.md, REMOVED.md, DECISIONS.md, APPROVALS.md, or a directory readers/), stop here",
            "say which of them it holds",
            // A directory that holds a file of a flow but no FLOW.md: no skill is named, as
            // flow-status says of the same directory (G1); flow-revise has no rule for it.
            "When the directory of the flow already holds FLOW.md, it writes nothing, says which files of a flow it found, and names flow:flow-revise",
            "When the directory holds another file of a flow but no FLOW.md, it writes nothing, says which files it found, and names no skill: the author decides what to do with the directory",
            "When FLOW.md and SOURCES.md are among them, say that a flow exists in that directory and name flow:flow-revise, the skill that makes its next version",
            "When FLOW.md is not among them, say that the directory holds files of a flow without its flow file, and name no skill: the author decides what to do with the directory",
            // Every file that appeared is named, and the skill is named from all of them (finding 10).
            "say which of them appeared, and name a skill or none as step 2 says, from all the files of a flow the directory then holds",
            "look at the directory of the flow again, immediately before writing",
            "has appeared there since step 2, stop: write nothing, say which of them appeared",
            "A claim is kept when some position states it and the source line of that position names where it comes from",
            "a claim of the base text that the ledger lacks is listed for the author, not dropped, and no ledger file is written for it",
            "[<environment> <label>]", "[<environment>: <name>]", "[<environment>]",
            "Nothing is made up for a missing label or name",
            "the author's agreement is still to come, and is added to that field after the reply",
            "the time of day with its UTC offset when the conversation gives it",
            "do not guess a time and do not run a command for it",
            "When there is no manuscript and the author has not named the directory, ask the author for it before going on",
            "The ledger of a manuscript is the propositions/ directory that propositions:prop-onboard placed for it",
            // The date of the entry is settled before the directory is looked at again (G2).
            "when the conversation does not give the date for the heading of the entry of DECISIONS.md, ask for the date in the same question",
            "when the date for the heading of the entry of DECISIONS.md is still missing after the author's reply to step 7, write none of the four files and ask for it",
            "Take the date from the conversation or from the author's reply to step 7",
            // The guarantee covers an environment without a label or without a name (G3).
            "When the environment has no label or no name, the content begins with the shorter form of step 4 instead",
        ], in: text).map { "flow-draft does not say '\($0)'" }
        if FlowPlugin.plain(text).contains(FlowPlugin.plain("ask for the date when the conversation does not give it")) {
            problems.append("flow-draft still asks for the date in step 8")
        }
        for retired in ["or any other file of a flow, it writes nothing, says which file it found, and names flow:flow-revise",
                        "say which of them it holds and that a flow exists in that directory, and name flow:flow-revise",
                        "say which one appeared, and name flow:flow-revise",
                        "say which one appeared, and name a skill or none as step 2 says for a directory that holds it"]
        where FlowPlugin.plain(text).contains(FlowPlugin.plain(retired)) {
            problems.append("flow-draft still sends a directory without FLOW.md to flow:flow-revise: '\(retired)'")
        }
        if FlowPlugin.toolList(text).contains(where: { $0.hasPrefix("Bash") }) { problems.append("flow-draft: allowed-tools holds Bash") }
        #expect(problems.isEmpty, "\(problems.joined(separator: "\n"))")
    }

    // spec-example: flow-skills / what a version accepts
    @Test func `flow-revise starts a version only when the previous one is complete`() throws {
        let text = try Self.skill("flow-revise")
        var problems = FlowPlugin.commonSkillProblems("flow-revise", text)
        problems += FlowPlugin.toolProblems("flow-revise", text)
        problems += FlowPlugin.missing(FlowPlugin.conditions + [
            FlowPlugin.revisionCheck,
            "only these four are asked",
            "only these are applied: the corrections, which are the correction of an error of fact, of mathematics or of citation",
            "records the author's comments verbatim in DECISIONS.md before changing the flow",
            "leaves every position line that no comment touches unchanged byte for byte",
            "adds a version tag naming the comment to the source line of each position it changes",
            "moves dropped positions to REMOVED.md",
            "A reworded position keeps its id",
            "raises the version line by one",
            "does not change the body of a theorem-like environment without the author's word for that environment",
            FlowPlugin.judge,
            // Rules added after the review (F5 to F12, F17, F18).
            "or asks for the next version from the comments already recorded under To do in version <next>",
            "The author asks to correct what a reading found (name the report it answers)",
            "the items that earlier entries recorded under To do in version <this version>",
            "do not guess a time and do not run a command for it",
            "Author's words: always quotes the author",
            "A position is its position line with its continuation lines",
            // A tag names the entry that holds the comment, as the format document says; for an item
            // carried over from an earlier entry that is the earlier entry.
            "(<the heading of the entry that holds the comment>)",
            "That entry is the entry of step 5 for a comment or a correction of this run, and the earlier entry for an item it recorded under To do in version <this version>",
            // One tag per version for every kind of change, stated once for all the bullets (G4).
            // Each later change of the same version is joined with its entry, as the format document shows (finding 4).
            "A source line holds one tag for each version: a position changed more than once in the same version, by rewording, by a move or by both, keeps one tag of that version, extended with and <the later change> (<the heading of its entry>)",
            "new when its content is in no base text",
            "takes an id the format allows that FLOW.md, REMOVED.md and DECISIONS.md do not name",
            "An idea id that has left the flow is not given to another idea",
            "Any change made to FLOW.md within a version after the version's sequential reading",
            "The entry gets one line Read again in: for each part of the flow that holds a changed idea",
            "A change that only removes positions is read at the idea they were removed from",
            "A format problem that step 2 already listed stays as listed unless the author asked for its correction",
            "Checked by reading in step 2; no command checked any of these:",
            "ask for it before reading",
        ], in: text).map { "flow-revise does not say '\($0)'" }
        let plainText = FlowPlugin.plain(text)
        for retired in ["names the report the corrections answer in place of a quotation", "the reading named under Read again in",
                        "A position changed a second time in the same version", "(<the heading of the entry of step 5>)"]
        where plainText.contains(FlowPlugin.plain(retired)) {
            problems.append("flow-revise still says '\(retired)'")
        }
        let rows = FlowPlugin.tables(text).flatMap { $0 }
        let expected = [
            ["a date a reader found wrong against the cited page", "version 3"],
            ["a sign error in a derivation", "version 3"],
            ["the author's wish to move an example later", "version 4"],
            ["the author's wish to move an example later, with the words \"apply it now\"", "version 3"],
        ]
        problems += expected.filter { !rows.contains($0) }.map { "flow-revise lacks the row \($0)" }
        if FlowPlugin.toolList(text).contains(where: { $0.hasPrefix("Bash") }) { problems.append("flow-revise: allowed-tools holds Bash") }
        #expect(problems.isEmpty, "\(problems.joined(separator: "\n"))")
    }

    // spec-example: flow-skills / replies and whether they approve
    @Test func `flow-approve records only the author's statement in the current message`() throws {
        let text = try Self.skill("flow-approve")
        var problems = FlowPlugin.commonSkillProblems("flow-approve", text)
        problems += FlowPlugin.toolProblems("flow-approve", text)
        problems += FlowPlugin.missing(FlowPlugin.nonApprovals + FlowPlugin.conditions + [
            "only these five",
            "in the message being answered",
            "does not change or remove an earlier entry",
            "`\(FlowPlugin.shasum)`",
            "do not prevent the approval",
            "of the whole flow",
            // Rules added after the review (F7, F12 to F14, F17, F18).
            "The reply still gives the checks made by reading in step 2, each with its clause that no command checked it, in the form of step 9",
            // When a finding of severity HIGH is answered is stated in the format document, which
            // flow-approve names (decision 3-5); FlowSecondReadingDecisionTests checks both.
            "When the position or the point it names was changed after the reading for another reason, the finding is still listed, with that change beside it, for the author to judge",
            "the paths of the FLOW.md and the SOURCES.md whose values are shown",
            "decide the four conditions of step 3 once more. When one of them no longer holds, write no entry, and say which",
            "When the conversation gives a time of day without its date or without its UTC offset, ask in the same question for what is missing",
            "ask for it before reading",
        ], in: text).map { "flow-approve does not say '\($0)'" }
        problems += FlowPlugin.missingWords(["HIGH"], in: text).map { "flow-approve does not name the severity \($0)" }
        let replies = [
            ["\"I approve this flow.\"", "yes"],
            ["\"Version 4 is approved; go on to the sentences.\"", "yes"],
            ["\"continue\"", "no"],
            ["\"fine\"", "no"],
            ["the second option of a list the skill offered", "no"],
            // Decision 4-3: an approval stated when the skill is asked for is a statement in an earlier message.
            ["\"I approve this flow.\", in the message that asked for this skill, before version 4 was shown", "no"],
        ]
        if FlowPlugin.table(in: text, firstColumn: replies.map { $0[0] }) != replies {
            problems.append("flow-approve lacks the table of replies \(replies)")
        }
        let tools = FlowPlugin.toolList(text)
        for tool in ["Agent", "Task", "Skill", "AskUserQuestion"] where tools.contains(tool) {
            problems.append("flow-approve: allowed-tools holds \(tool)")
        }
        #expect(problems.isEmpty, "\(problems.joined(separator: "\n"))")
    }

    /// Requirement "Reporting the state runs nothing and writes nothing".
    @Test func `flow-status runs nothing and writes nothing`() throws {
        let text = try Self.skill("flow-status")
        var problems = FlowPlugin.commonSkillProblems("flow-status", text)
        problems += FlowPlugin.toolProblems("flow-status", text)
        problems += FlowPlugin.missing(FlowPlugin.conditions + [
            "author to decide",
            "stands as approved",
            "invokes no skill and no agent",
            "writes no file",
            "`\(FlowPlugin.shasum)`",
            FlowPlugin.judge,
            // Rules added after the review (F5, F17).
            "ask for it before reading",
            "An entry can carry several lines Read again in:, one for each part of the flow it changed; name each report that is missing",
            "each reading named by a line Read again in: that no line Releases: of a later entry names and whose report is not in readers/",
            "each report named by a line Read again in: that no later entry releases and that is not in readers/",
            // The directory is asked for before step 1 looks at it, and a directory without FLOW.md is one of two cases (G1).
            "When it holds no file of a flow (FLOW.md, SOURCES.md, REMOVED.md, DECISIONS.md, APPROVALS.md, or a directory readers/), there is no flow to report on: say so and name flow:flow-draft",
            "When it holds no FLOW.md but holds another of them, say which it holds, that there is no flow to report on, and that flow:flow-draft writes nothing in a directory that holds a file of a flow",
            "Name no skill: the author decides what to do with the directory",
        ], in: text).map { "flow-status does not say '\($0)'" }
        if FlowPlugin.plain(text).contains(FlowPlugin.plain("the reading named under Read again in:")) {
            problems.append("flow-status still names one reading under Read again in:")
        }
        if FlowPlugin.plain(text).contains(FlowPlugin.plain("for conditions 1 and 4")) {
            problems.append("flow-status restates which records decide which condition; the format document says it")
        }
        let asking = FlowPlugin.plain("ask for it before reading")
        let stepOne = try LedgerSkill.section(text, from: "### 1. Read the format", to: "\n### ")
        let stepTwo = try LedgerSkill.section(text, from: "### 2. Read the files", to: "\n### ")
        if !FlowPlugin.plain(stepOne).contains(asking) { problems.append("flow-status: step 1 does not ask for the directory") }
        if FlowPlugin.plain(stepTwo).contains(asking) { problems.append("flow-status: step 2 still asks for the directory") }
        let nextRows = FlowPlugin.tables(text).flatMap { $0 }.map { $0.map(FlowPlugin.plain) }
        for row in [["no file of a flow in the directory", "`flow:flow-draft`"],
                    ["no `FLOW.md` in the directory, but another file of a flow", "nothing in this plugin"]]
        where !nextRows.contains(row.map(FlowPlugin.plain)) {
            problems.append("flow-status lacks the row \(row)")
        }
        if nextRows.contains(["no `FLOW.md` in the directory", "`flow:flow-draft`"].map(FlowPlugin.plain)) {
            problems.append("flow-status still sends a directory without FLOW.md to flow:flow-draft in every case")
        }
        let tools = FlowPlugin.toolList(text)
        for tool in ["Write", "Edit", "Agent", "Task", "Skill", "NotebookEdit"] where tools.contains(tool) {
            problems.append("flow-status: allowed-tools holds \(tool)")
        }
        #expect(problems.isEmpty, "\(problems.joined(separator: "\n"))")
    }

    // spec-example: flow-skills / the skills directory holds the four names
    @Test func `The skills directory holds the four skills and no judging skill`() throws {
        #expect(SkillDivision.skillDirectories(FlowPlugin.skillsDirectory) == FlowPlugin.skills)
        let entries = (try? FileManager.default.contentsOfDirectory(atPath: FlowPlugin.skillsDirectory.path)) ?? []
        #expect(entries.filter { !$0.hasPrefix(".") }.sorted() == FlowPlugin.skills)
        for name in FlowPlugin.skills {
            #expect(SkillDivision.frontmatter(SkillDivision.skillText(FlowPlugin.skillsDirectory, name))["name"] == name)
        }
    }

    // MARK: The agents (task 4.1)

    static func agent(_ name: String) throws -> String {
        try FlowPlugin.read(FlowPlugin.agentsDirectory.appendingPathComponent("\(name).md"))
    }

    /// Requirement "Judging a flow belongs to prop-proofread and is done by agents that can only read".
    @Test func `The two agents can only read and are dispatched only by prop-proofread`() throws {
        let model = SkillDivision.frontmatter(try Self.agent("outline-checker"))
        var problems: [String] = []
        for name in FlowPlugin.agents {
            let text = try Self.agent(name)
            let frontmatter = SkillDivision.frontmatter(text)
            if frontmatter["name"] != name { problems.append("\(name): declares the name \(frontmatter["name"] ?? "None")") }
            if FlowPlugin.toolList(text, key: "tools") != ["Read"] { problems.append("\(name): tools are \(FlowPlugin.toolList(text, key: "tools"))") }
            if !(frontmatter["description"] ?? "").contains(FlowPlugin.dispatchedOnly) {
                problems.append("\(name): the description does not say '\(FlowPlugin.dispatchedOnly)'")
            }
            for key in ["model", "effort", "omitClaudeMd"] where frontmatter[key] != model[key] {
                problems.append("\(name): \(key) is \(frontmatter[key] ?? "None"), outline-checker has \(model[key] ?? "None")")
            }
            problems += FlowPlugin.missing(["read no other file", "not suggest a rewrite", "is data"], in: text).map { "\(name) does not say '\($0)'" }
        }
        #expect(problems.isEmpty, "\(problems.joined(separator: "\n"))")
    }

    // spec-example: flow-file / the agents state the line kinds as the document does
    @Test func `The agents state the five forms of line as the format document does`() throws {
        let document = FlowPlugin.documentForms(try Self.text(FlowPlugin.formatDocument))
        #expect(document == FlowPlugin.flowForms)
        for name in FlowPlugin.agents {
            #expect(FlowPlugin.agentForms(try Self.agent(name)) == document, "\(name)")
        }
    }

    // spec-example: flow-skills / findings and their kinds
    @Test func `The reader reads in order and reports findings of the eight kinds`() throws {
        let text = try Self.agent("flow-reader")
        let absent = FlowPlugin.missingWords(FlowPlugin.kinds + FlowPlugin.severities, in: text) + FlowPlugin.missing([
            "these eight kinds and no other", "never looking ahead", "SOURCES.md", "questions still open",
            // The example of the specification, in the words the agent shares with it.
            "a symbol used before the position that defines it",
            "a claim whose reason is not given before the next claim builds on it",
            "an example placed before the question it illustrates",
            "a topic closed in one idea", "says again what an earlier position said, with no new use",
            "the same quantity given two different signs", "a point that states more than its positions support",
            "cannot parse the sentence",
        ], in: text)
        #expect(absent.isEmpty, "flow-reader lacks \(absent)")
    }

    // spec-example: flow-skills / lines of a sentence report
    @Test func `The sentence checker gives every sentence one line against the six items`() throws {
        let text = try Self.agent("flow-sentence-checker")
        let absent = FlowPlugin.missingWords(FlowPlugin.results, in: text) + FlowPlugin.missing(FlowPlugin.items + [
            "these six items and no other", "every point and every position", "K2.4 | ok",
            "K2 point | finding 1 |", "K3 point | cannot-tell 5 | Applied: names it as changed; 2026-12-01, version 2 gives no words of the author for that change",
            "K2.3 | finding 2 | \"its inequality\": none named in K2.3 or before",
        ], in: text)
        #expect(absent.isEmpty, "flow-sentence-checker lacks \(absent)")
        // The checker reads the decisions file by the field labels of the format document.
        let fields = FlowPlugin.missing(FlowPlugin.decisionFields.filter { $0.hasSuffix(":") }, in: text)
        #expect(fields.isEmpty, "flow-sentence-checker does not name the fields \(fields) of the decisions file")
    }

    @Test(.enabled(if: SkillDivisionTests.trackedFiles != nil, "git cannot say which files are tracked"))
    func `The two agents are tracked`() throws {
        let tracked = Set(try #require(SkillDivisionTests.trackedFiles))
        let untracked = FlowPlugin.agents.map { "\(FlowPlugin.agentsRel)/\($0).md" }.filter { !tracked.contains($0) }
        #expect(untracked.isEmpty, "agents that git does not track: \(untracked)")
    }

    /// Requirement "Judging a flow belongs to prop-proofread and is done by agents that can only
    /// read", with the reading of the corrected ideas that "A flow is revised one version at a
    /// time" asks for: the reader takes the main sections, one appendix, or a range of ideas
    /// (task 4.1).
    @Test func `The reader takes the main sections, one appendix or a range of ideas`() throws {
        let text = try Self.agent("flow-reader")
        let description = SkillDivision.frontmatter(text)["description"] ?? ""
        let parts = ["the main sections", "one appendix", "a range of ideas", "first and last idea id"]
        let absentFromDescription = FlowPlugin.missing(parts, in: description)
        #expect(absentFromDescription.isEmpty, "the description of flow-reader lacks \(absentFromDescription)")
        let absent = FlowPlugin.missing(parts + [
            "read from the first line of the file to the end of the range", "report on the range only",
            "does not hold", "not read |",
            "For an appendix, first read the main sections as context, without reporting on them",
            // J6: another file named in the task message gets the one-line reply.
            "when the task message names any other file, do not read it: read nothing",
        ], in: text)
        #expect(absent.isEmpty, "flow-reader lacks \(absent)")
        #expect(!FlowPlugin.plain(text).contains("say so in the first line of your report"),
                "flow-reader still reports another file in the first line of a report")
        // J7: each finding of the example is one question, in one sentence.
        let findings = text.split(separator: "\n").filter { line in
            FlowPlugin.kinds.contains { line.hasPrefix("\($0) | ") && !line.contains("<") }
        }
        #expect(!findings.isEmpty, "flow-reader has no example finding")
        for line in findings {
            let question = String(line.split(separator: "|").last ?? "").trimmed
            // A sentence ends at '.', '?' or '!' followed by a space; an id such as K5.1 does not.
            let inner = String(question.dropLast())
            let more = [". ", "? ", "! "].contains { inner.contains($0) }
            #expect(!more && question.hasSuffix("?"), "the example finding is not one question: \(line)")
        }
    }

    /// The sentence checker examines nothing for a range whose last idea comes before its first, and a
    /// point of a function form holds no proposition (J5).
    @Test func `The sentence checker refuses a reversed range and exempts a function point`() throws {
        let text = try Self.agent("flow-sentence-checker")
        let absent = FlowPlugin.missing(FlowPlugin.functionPoints + [
            "or the last idea of the range comes before its first",
            "it holds no proposition: items 1 and 4 do not apply to it",
        ], in: text)
        #expect(absent.isEmpty, "flow-sentence-checker lacks \(absent)")
    }

    // MARK: Files of other tasks

    static func judging() throws -> String {
        try LedgerSkill.section(try FlowPlugin.read(FlowPlugin.proofread), from: "\n## Judging a flow\n", to: "\n## ")
    }

    /// The section of prop-proofread for judging a flow (task 4.1, the part of prop-proofread).
    @Test func `prop-proofread judges a flow with the two agents and changes none of its files`() throws {
        let section = try Self.judging()
        let absent = FlowPlugin.missingWords(FlowPlugin.kinds + FlowPlugin.severities + FlowPlugin.results, in: section)
            + FlowPlugin.missing(FlowPlugin.agents + FlowPlugin.proofreadItems + FlowPlugin.flowFiles + [
                "readers/", "a fresh agent for every reading", "and nothing else",
                "the only files of a flow it writes are the reports under readers/",
                "a reply that examined nothing is not saved under readers/",
            ], in: section)
        #expect(absent.isEmpty, "the section Judging a flow of prop-proofread lacks \(absent)")
    }

    // spec-example: flow-skills / a readers folder that is a link
    @Test func `prop-proofread does not write through a readers folder that is a link`() throws {
        let common = try LedgerSkill.section(try Self.judging(), from: "## Judging a flow", to: "\n### The sequential reading")
        let absent = FlowPlugin.missing([
            "Before an agent is dispatched, and again before a report is saved, look whether readers/ is itself a symbolic link",
            "Dispatch nothing and save nothing, and leave the link as it is",
            "tell the author that readers/ of this flow is a symbolic link and where it points",
            "the reading or the check can be run once readers/ is a directory of the flow",
            "show the author what the agent returned as well",
        ], in: common)
        #expect(absent.isEmpty, "the common part of Judging a flow lacks \(absent)")
    }

    /// The scopes of a report name, as the format document gives them, in the sequential reading.
    @Test func `The sequential reading of prop-proofread names the three scopes`() throws {
        let reading = try LedgerSkill.section(try Self.judging(), from: "### The sequential reading", to: "\n### ")
        let absent = ["`main`", "`appendix-<letter>`", "`<first idea>-<last idea>`"].filter { !reading.contains($0) }
        #expect(absent.isEmpty, "the sequential reading of prop-proofread does not name the scopes \(absent)")
    }

    /// The rules of judging a flow added after the review: a range lies within one part and the
    /// corrections are read once for each line `Read again in:` (J1); a reading that answers such a
    /// line is saved under its name (J2); a reply that is not a finished report is not saved (J3).
    @Test func `prop-proofread reads one part at a time and saves only finished reports`() throws {
        let section = try Self.judging()
        let absent = FlowPlugin.missing([
            // J1
            "one line Read again in: for each part of the flow that holds a changed idea",
            "a range of ideas lies within one part of the flow",
            "run one reading for each part, each over the ideas of the range in that part and each by a fresh reader",
            "Run one sequential reading for each name that a line Read again in: of an entry for the current version gives",
            "when there is no such line, say so and run no reading",
            "a sentence check takes one range of ideas, which may run across parts, and one checker",
            // J2
            "a reading that answers a line Read again in: is saved under the name that line gives",
            "that reading has been made: say so",
            "only when the author asks for one",
            // J3
            "does not end with its line Read:, it is not a finished report",
            "lacks the line of a point or a position of the range, it is not a finished report",
            "show the author what came back",
            "neither is a reply that is not a finished report",
        ], in: section)
        #expect(absent.isEmpty, "the section Judging a flow of prop-proofread lacks \(absent)")
        let plain = FlowPlugin.plain(section)
        for old in [
            "compare the name of the report with the name that line gives",
            "when there is no such entry, or more than one, ask",
            "has a line read again in: with the name of the report",
        ] {
            #expect(!plain.contains(old), "the section Judging a flow still says '\(old)'")
        }
    }

    /// Requirement "What no command checks is said in the output", scenario "The judging skill says
    /// it did not check": each procedure says so in its reply (J4).
    @Test(arguments: ["### The sequential reading", "### The sentence check", "### The agreement check"])
    func `Each judging procedure says that nothing checked the format`(heading: String) throws {
        let part = try LedgerSkill.section(try Self.judging(), from: heading, to: "\n### ")
        let absent = FlowPlugin.missing([
            "no command checked the format of the flow files",
            "this skill did not check them by reading either",
            "of SOURCES.md it reads only the version line and the field line",
            "flow:flow-status reports those checks",
        ], in: part)
        #expect(absent.isEmpty, "\(heading) of prop-proofread lacks \(absent)")
    }

    /// The same requirement for every reply, also one that stops before a reading or saves
    /// nothing: the part common to the two procedures says so once (G5).
    @Test func `The common part of judging a flow says that nothing checked the format in every reply`() throws {
        let common = try LedgerSkill.section(try Self.judging(), from: "## Judging a flow", to: "\n### The sequential reading")
        let absent = FlowPlugin.missing([
            "Every reply this skill gives the author about a flow, the one question it asks for what is missing included, and also one that stops before a reading is run or that saves nothing, says that no command checked the format of the flow files and that this skill did not check them by reading",
        ], in: common)
        #expect(absent.isEmpty, "the common part of Judging a flow lacks \(absent)")
    }

    /// Requirement "Judging a flow belongs to prop-proofread and is done by agents that can only
    /// read", scenario "The reader is not given the sources": each sentence of a procedure that
    /// says what the task message holds is, flattened, the expected sentence (T5).
    @Test(arguments: FlowPlugin.taskMessages)
    func `The task message of a flow procedure names the files the specification allows and no other`(row: [String]) throws {
        let part = try LedgerSkill.section(try Self.judging(), from: row[0], to: "\n### ")
        let problems = FlowPlugin.taskMessageProblems(part, expected: row[1])
        #expect(problems.isEmpty, "\(row[0]): \(problems)")
    }

    @Test func `prop-proofread names the request to judge a flow in its description`() throws {
        let description = SkillDivision.frontmatter(try FlowPlugin.read(FlowPlugin.proofread))["description"] ?? ""
        #expect(description.firstMatch(of: /\bflow\b/.ignoresCase()) != nil, "the description of prop-proofread does not name a flow")
    }

    /// The four skills of the plugin, as a document of propositions names them.
    static let flowSkillNames = FlowPlugin.skills.map { "flow:\($0)" }

    @Test func `The skill table of propositions names the request to judge a flow`() throws {
        let text = try FlowPlugin.read(FlowPlugin.propositionsSkillTable)
        let rows = FlowPlugin.tables(text).flatMap { $0 }.filter { row in row.contains { $0.contains("prop-proofread") } }
        let named = rows.contains { $0.joined(separator: " ").firstMatch(of: /\bflow\b/) != nil }
        #expect(named, "no row of prop-proofread names a flow")
        // The four skills of the plugin are named in the prose, not in the Skill column, which
        // names only the eighteen skills of propositions.
        let absent = Self.flowSkillNames.filter { !text.contains("`\($0)`") }
        #expect(absent.isEmpty, "plugins/propositions/docs/SKILLS.md does not name \(absent)")
    }

    // spec-example: flow-skills / which skill a request goes to
    @Test func `The skill table of the plugin sends each request to its skill`() throws {
        let text = try FlowPlugin.read(FlowPlugin.skillTable)
        // F19: a correction within the version goes to flow-revise too.
        let correction = "A correction within the current version is also flow:flow-revise; the corrections are the correction of an error of fact, of mathematics or of citation, the addition of a unit that a number lacks, the removal of a clause that no source supports, and a change that answers a finding of a reading of this version"
        #expect(FlowPlugin.missing([correction], in: text).isEmpty, "docs/SKILLS.md does not send a correction within the version to flow:flow-revise")
        let rows = FlowPlugin.tables(text).flatMap { $0 }
            .map { $0.map { $0.replacingOccurrences(of: "`", with: "") } }
        let expected = [
            ["lay out the flow of the Introduction", "flow:flow-draft"],
            ["get someone who has not seen it to read this flow from the top", FlowPlugin.judge],
            ["check every sentence of Section 2 of the flow", FlowPlugin.judge],
            ["apply my comments and give me the next version", "flow:flow-revise"],
            ["I approve this flow", "flow:flow-approve"],
            ["which version is this, and what is still missing", "flow:flow-status"],
        ]
        let absent = expected.filter { !rows.contains($0) }
        #expect(absent.isEmpty, "docs/SKILLS.md lacks the rows \(absent)")
    }

    /// The version that the manifest of propositions gives.
    static func propositionsVersion() throws -> String {
        let url = repositoryRoot.appendingPathComponent("plugins/propositions/.claude-plugin/plugin.json")
        let object = try JSONSerialization.jsonObject(with: try Data(contentsOf: url)) as? [String: Any]
        return try #require(object?["version"] as? String, "the manifest of propositions gives no version")
    }

    /// Each root document names the plugin, its skills and the skill that judges a flow. In the
    /// change log the section of the release that brought the plugin in names the four it brought;
    /// a skill added later is named in a section of its own time.
    @Test(arguments: ["README.md", "CLAUDE.md", "CHANGELOG.md"])
    func `The root documents mention the flow plugin`(rel: String) throws {
        var text = try FlowPlugin.read(repositoryRoot.appendingPathComponent(rel))
        var skills = FlowPlugin.skills
        if rel == "CHANGELOG.md" {
            // The version of the manifest has a section of its own.
            _ = try LedgerSkill.section(text, from: "\n## [\(try Self.propositionsVersion())]", to: "\n## [")
            // The release that brought the plugin in, not the newest: a release that leaves flow alone
            // does not have to mention it (#195).
            let unnamed = skills.filter { !text.contains("flow:\($0)") }
            #expect(unnamed.isEmpty, "no section of \(rel) names \(unnamed)")
            text = try LedgerSkill.section(text, from: "\n## [0.24.0]", to: "\n## [")
            skills = ["flow-approve", "flow-draft", "flow-revise", "flow-status"]
        }
        #expect(text.contains("plugins/flow") || text.contains("flow:flow-"), "\(rel) does not mention the flow plugin")
        let absent = (skills + ["prop-proofread"]).filter { !text.contains($0) }
        #expect(absent.isEmpty, "\(rel) does not name \(absent)")
    }
}
