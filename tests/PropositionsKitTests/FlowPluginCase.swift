import Foundation

/// Guards of the `flow` plugin (Spectra change idd-142-flow-plugin, #142).
///
/// Specs: openspec/specs/flow-file/spec.md and openspec/specs/flow-skills/spec.md. The expected
/// forms, lists and sentences are written here as constants, copied from those specifications.
///
/// The checking functions take a directory or a text, so that a test can run them on a temporary
/// copy as well as on the repository's own tree. The tests of the tree state what is true when the
/// change is done. While the change was under way, a tree test that a later task made true was
/// wrapped in `withKnownIssue`, and that task removed the wrapper; since task 5.1 no test is
/// wrapped, and every tree test holds on the repository's own tree.
enum FlowPlugin {
    // MARK: - Paths and names

    static let pluginRel = "plugins/flow"
    static let root = repositoryRoot.appendingPathComponent(pluginRel)
    static let skillsDirectory = root.appendingPathComponent("skills")
    static let formatDocument = root.appendingPathComponent("docs/FLOW.md")
    static let skillTable = root.appendingPathComponent("docs/SKILLS.md")
    static let manifest = root.appendingPathComponent(".claude-plugin/plugin.json")
    static let readme = root.appendingPathComponent("README.md")
    static let templates = root.appendingPathComponent("templates/flow")
    static let marketplace = repositoryRoot.appendingPathComponent(".claude-plugin/marketplace.json")
    static let agentsRel = "plugins/propositions/agents"
    static let agentsDirectory = repositoryRoot.appendingPathComponent(agentsRel)
    static let proofread = repositoryRoot.appendingPathComponent("plugins/propositions/skills/prop-proofread/SKILL.md")
    static let propositionsSkillTable = repositoryRoot.appendingPathComponent("plugins/propositions/docs/SKILLS.md")

    /// The six skills, as `plugins/flow/skills/` lists them (flow-sync since #190, flow-write since #189).
    static let skills = ["flow-approve", "flow-draft", "flow-revise", "flow-status", "flow-sync", "flow-write"]
    /// The request each skill answers, as the table of the requirement "The flow plugin ships one
    /// skill for each request" gives it.
    static let requests: [String: String] = [
        "flow-draft": "lay out the flow of an article, a section or one idea",
        "flow-revise": "make the next version of a flow from the author's comments",
        "flow-approve": "record that the author approves a flow",
        "flow-status": "say which version a flow is at and what is missing",
        "flow-sync": "bring the flow into line with its manuscript after the text of the manuscript was edited",
        "flow-write": "write the sentences of an article from its flow",
    ]
    static let judge = "propositions:prop-proofread"
    static let agents = ["flow-reader", "flow-sentence-checker", "flow-agreement-checker"]
    /// The one command line the plugin's text may give.
    static let shasum = "shasum -a 256 FLOW.md SOURCES.md"
    /// The one Bash permission a skill may hold: the command above and nothing else.
    static let shasumPermission = "Bash(\(shasum))"
    /// The phrase every agent's description holds.
    static let dispatchedOnly = "Dispatch only from the flow procedures of /propositions:prop-proofread"

    // MARK: - The format, as the specification writes it

    /// The table of the requirement "A flow file is made of five kinds of line", cell for cell.
    static let flowKinds: [[String]] = [
        ["title", "`# <label of the article>: the flow`, the first line, once"],
        ["section", "`# Section <number>. <title>` or `# Appendix <capital letter>. <title>`"],
        ["idea", "`## <idea id> <name>`"],
        ["point", "`> point: <one proposition>`, the line immediately after an idea line"],
        ["position", "`- <position id> \\| <role> \\| <content>`"],
    ]
    /// The table of the requirement "The flow file holds only what a reader is given".
    static let sourceKinds: [[String]] = [
        ["version", "`> version: <integer>`, the first line, once"],
        ["field", "`> field: <text>`, the line after the version line, when there is one"],
        ["section", "the section line of `FLOW.md`, repeated as written"],
        ["section note", "`> enters with: <text>`, `> hands on: <text>`, `> note: <text>` or `> displays: <text>`, one line each, after a section line"],
        ["source", "`- <position id> \\| <sources>`"],
    ]
    /// The table of the requirement "A position has one of nine roles".
    static let roles: [[String]] = [
        ["question", "states a question the following positions answer", "answerable by a later position of the same or the next idea"],
        ["context", "recalls a known fact, a cited result or the state of the literature", "carries a citation in its sources, or is common knowledge of the field"],
        ["definition", "fixes the meaning of a term or symbol", "the term is used only after it"],
        ["claim", "states a result or a thesis of the article or of a cited source", "a claim of a cited source carries the citation in its sources"],
        ["support", "gives the reason for the preceding claim", "follows the claim it supports"],
        ["example", "a concrete instance", "the reader already has the question or the definition it illustrates"],
        ["contrast", "sets one statement against another", "both sides are already in front of the reader"],
        ["scope", "states where a claim holds", "follows the claim it limits"],
        ["transition", "hands the reader from one idea to the next", "carries no new claim"],
    ]
    static let roleNames = roles.map { $0[0] }
    /// The two points of an idea that has a function and no proposition.
    static let functionPoints = ["> point: — (function: road map)", "> point: — (function: data availability)"]
    static let removedHeading = "## removed from <idea id> in version <integer>: <reason in one sentence>"
    static let reportName = "v<version>-<read or sentences>-<scope>-<integer>.md"
    /// The five forms of line, as a reader is told them: the code spans of the five rows, with the
    /// table's escaped bar written as a bar.
    static let flowForms: [String: [String]] = [
        "title": ["# <label of the article>: the flow"],
        "section": ["# Section <number>. <title>", "# Appendix <capital letter>. <title>"],
        "idea": ["## <idea id> <name>"],
        "point": ["> point: <one proposition>"],
        "position": ["- <position id> | <role> | <content>"],
    ]
    static let flowKindNames = flowKinds.map { $0[0] }

    // MARK: - What the skills and agents say

    /// The four conditions of a complete version (requirement "A flow is revised one version at a time").
    static let conditions = [
        "every change the version called for is in the files",
        "the whole flow has had a sequential reading by a reader who had read no earlier version",
        "the corrections made after that reading have been read by another reader",
        "every item that DECISIONS.md lists as to do for the version is done or carries the author's word to leave it",
    ]
    /// The five statements that do not approve a flow (requirement "Only the author's statement in
    /// the current message approves a flow").
    static let nonApprovals = [
        "a statement in an earlier message",
        "a reply such as \"continue\" or \"fine\" that does not name the flow",
        "the skill's own inference",
        "the absence of findings",
        "an answer chosen from a list of options",
    ]
    /// The eight kinds of finding and the three severities of the sequential reading.
    static let kinds = ["FORWARD", "GAP", "ORDER", "RETURN", "REPEAT", "CONTRA", "OVERCLAIM", "WORDING"]
    static let severities = ["HIGH", "MEDIUM", "LOW"]
    /// The six items of the sentence check, and its three results.
    static let items = [
        "the sentence holds one main proposition",
        "what the sentence refers to can be identified from this sentence and the ones before it",
        "a sentence that states a gap or a criticism says what the problem is and whether the conclusion still holds",
        "every thread in the positions of an idea is in its point or has a recorded reason for being left out",
        "the sentence does what the author's recorded comment asks of it and no more",
        "the sentence is not a step supported only by analogy",
    ]
    /// The six items as the summary in prop-proofread gives them: its item 5 covers the entries
    /// whose `Applied:` names the sentence, taken together (#170).
    static let proofreadItems = Array(items.prefix(4)) + [
        "the sentence does what each entry whose Applied: names it asks, and nothing that none of them asks, leaving out an entry that a later entry's Supersedes: replaces for that sentence, and a sentence whose every such entry is superseded has no item 5; entries that cannot all be met, or an entry with no words of the author for its change, give cannot-tell 5 unless an item fails",
        items[5],
    ]
    static let results = ["ok", "finding", "cannot-tell"]
    /// The files of a flow that judging does not change.
    static let flowFiles = ["FLOW.md", "SOURCES.md", "REMOVED.md", "DECISIONS.md", "APPROVALS.md"]
    /// Sentences every skill of the plugin states (requirements "The flow plugin depends on
    /// propositions and changes none of its files" and "What no command checks is said in the output").
    static let everySkillSays = [
        "does not write a ledger, a structure sidecar, an outline file, a verification record or the manuscript",
        "does not report a flow as valid, verified or passed",
        // Newer models are not given TaskCreate by default; the steps still run in order.
        "When the TaskCreate tool is not available, go through the steps in order and name each step in the reply as it is done",
    ]
    /// What flow-write says instead of the first of them: it is the one skill that writes the manuscript (#189).
    static let writerSays = "does not write a ledger, a structure sidecar, an outline file, a verification record or the bibliography"
    /// The checks a skill makes by reading, item by item (requirement "What no command checks is
    /// said in the output").
    static let readingChecks = [
        "both files follow the format",
        "ids are unique",
        "every position has one source line",
    ]
    /// The clause each of those checks carries in the report forms of the skills.
    static let perCheckClauses = [
        "no command checked the format",
        "no command checked the ids",
        "no command checked the source lines",
    ]
    static let revisionCheck = "every id of the previous version is in the flow file or the removed file"
    /// The `allowed-tools` of each skill, as its frontmatter lists them.
    static let allowedTools: [String: [String]] = [
        "flow-draft": ["Read", "Glob", "Grep", "Write"],
        "flow-revise": ["Read", "Glob", "Grep", "Write", "Edit"],
        "flow-approve": ["Read", "Glob", "Grep", "Write", "Edit", shasumPermission],
        "flow-status": ["Read", "Glob", "Grep", shasumPermission],
        "flow-sync": ["Read", "Glob", "Grep", "Write", "Edit"],
        "flow-write": ["Read", "Glob", "Grep", "Write", "Edit", shasumPermission],
    ]
    /// The sentence of each judging procedure of prop-proofread that says what the task message
    /// holds, as the section heading and the sentence without its final full stop.
    static let taskMessages: [[String]] = [
        ["### The sequential reading", "The task message holds the path of `FLOW.md`, the part to examine and, when the field line says that analogy is not accepted, the fixed sentence on support by analogy, and nothing else"],
        ["### The sentence check", "The task message holds the path of `FLOW.md`, the path of `DECISIONS.md`, the range of ideas to examine by its first and last idea id and, when the field line says that analogy is not accepted, the fixed sentence on support by analogy, and nothing else"],
        ["### The agreement check", "The task message holds the path of `FLOW.md`, the paths of the files of the manuscript in the order they are read, and the range of ideas to examine by its first and last idea id, and nothing else"],
    ]
    /// The fields of an entry of DECISIONS.md, as the format document names them.
    static let decisionFields = ["Author's words:", "Read as:", "Applied:", "Not applied, and why:", "To do in version", "Left for the author:"]

    // MARK: - Text

    /// `text` with backticks removed, runs of white space made one space, and lower case, so that
    /// rewrapping a line or marking a name as code does not change whether a phrase is found.
    static func plain(_ text: String) -> String {
        text.replacingOccurrences(of: "`", with: "")
            .split(whereSeparator: \.isWhitespace).joined(separator: " ").lowercased()
    }

    /// The phrases of `phrases` that `text` does not hold, compared with `plain`.
    static func missing(_ phrases: [String], in text: String) -> [String] {
        let body = plain(text)
        return phrases.filter { !body.contains(plain($0)) }
    }

    /// The words of `words` that `text` does not hold as whole words, in the case given. The kinds
    /// of finding, the severities and the results are matched this way: `GAP` is not `gap`.
    static func missingWords(_ words: [String], in text: String) -> [String] {
        func isWordCharacter(_ character: Character?) -> Bool {
            guard let character else { return false }
            return character.isLetter || character.isNumber || character == "-"
        }
        return words.filter { word in
            var start = text.startIndex
            while let range = text.range(of: word, range: start..<text.endIndex) {
                let before = range.lowerBound == text.startIndex ? nil : text[text.index(before: range.lowerBound)]
                let after = range.upperBound == text.endIndex ? nil : text[range.upperBound]
                if !isWordCharacter(before), !isWordCharacter(after) { return false }
                start = text.index(after: range.lowerBound)
            }
            return true
        }
    }

    static func read(_ url: URL) throws -> String { try String(contentsOf: url, encoding: .utf8) }

    static func lines(_ text: String) -> [String] {
        var lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        if lines.last == "" { lines.removeLast() }
        return lines
    }

    // MARK: - Markdown tables

    /// The cells of a table row, split at every bar that is not escaped; an escaped bar stays as written.
    static func cells(_ row: String) -> [String] {
        var body = Substring(row.trimmed)
        if body.hasPrefix("|") { body = body.dropFirst() }
        if body.hasSuffix("|"), !body.hasSuffix("\\|") { body = body.dropLast() }
        var cells: [String] = []
        var current = ""
        var previous: Character?
        for character in body {
            if character == "|", previous != "\\" {
                cells.append(current.trimmed)
                current = ""
            } else {
                current.append(character)
            }
            previous = character
        }
        cells.append(current.trimmed)
        return cells
    }

    /// Every table of `text`: its rows, header first, without the separator row.
    static func tables(_ text: String) -> [[[String]]] {
        var tables: [[[String]]] = []
        var current: [[String]] = []
        for line in lines(text) + [""] {
            guard line.trimmed.hasPrefix("|") else {
                if !current.isEmpty { tables.append(current) }
                current = []
                continue
            }
            let row = cells(line)
            if row.allSatisfy({ $0.wholeMatch(of: /:?-+:?/) != nil }) { continue }
            current.append(row)
        }
        return tables
    }

    /// The rows, header left out, of the first table of `text` whose first column is `firstColumn`.
    static func table(in text: String, firstColumn: [String]) -> [[String]]? {
        tables(text).map { Array($0.dropFirst()) }.first { $0.map { $0.first ?? "" } == firstColumn }
    }

    // MARK: - Code in Markdown

    struct CodeText: Equatable {
        let text: String
        let line: Int
        let inline: Bool
        /// For a line of a fenced block: the first word of the fence's info string, in lower case.
        var language: String? = nil
        /// For a line of a fenced block: the line number of its opening fence.
        var block: Int? = nil
    }

    /// The code of a Markdown text: every line of a fenced block, every line indented by four
    /// spaces or a tab, and every inline code span, also one that runs across a line break.
    static func codeTexts(_ text: String) -> [CodeText] {
        var result: [CodeText] = []
        var fence: (character: Character, count: Int, language: String?, line: Int)?
        var paragraph: [(Int, String)] = []
        func flush() {
            result += inlineSpans(paragraph)
            paragraph = []
        }
        for (index, line) in lines(text).enumerated() {
            let number = index + 1
            let stripped = line.drop { $0 == " " }
            if let open = fence {
                let run = stripped.prefix { $0 == open.character }
                if run.count >= open.count, String(stripped.dropFirst(run.count)).trimmed.isEmpty {
                    fence = nil
                } else {
                    result.append(CodeText(text: line, line: number, inline: false, language: open.language, block: open.line))
                }
                continue
            }
            if let first = stripped.first, first == "`" || first == "~" {
                let run = stripped.prefix { $0 == first }.count
                if run >= 3 {
                    flush()
                    let info = String(stripped.dropFirst(run)).trimmed
                    let word = info.split(whereSeparator: \.isWhitespace).first.map { String($0).lowercased() }
                    let language = word?.trimmingCharacters(in: CharacterSet(charactersIn: "{}."))
                    fence = (first, run, language?.isEmpty == false ? language : nil, number)
                    continue
                }
            }
            if line.trimmed.isEmpty {
                flush()
                continue
            }
            if line.hasPrefix("    ") || line.hasPrefix("\t") {
                result.append(CodeText(text: line, line: number, inline: false))
            }
            paragraph.append((number, line))
        }
        flush()
        return result
    }

    /// The inline code spans of one paragraph (its lines with their numbers). A span opens with a
    /// run of backticks and closes at the next run of the same length; a line break inside it
    /// counts as a space. A backtick escaped with a backslash outside a span opens nothing.
    static func inlineSpans(_ paragraph: [(Int, String)]) -> [CodeText] {
        guard let firstLine = paragraph.first?.0 else { return [] }
        let characters = Array(paragraph.map(\.1).joined(separator: "\n"))
        var spans: [CodeText] = []
        var index = 0
        while index < characters.count {
            if characters[index] == "\\" {
                index += 2
                continue
            }
            guard characters[index] == "`" else {
                index += 1
                continue
            }
            let start = index
            while index < characters.count, characters[index] == "`" { index += 1 }
            let length = index - start
            var search = index
            var close: Int?
            while search < characters.count {
                guard characters[search] == "`" else {
                    search += 1
                    continue
                }
                let runStart = search
                while search < characters.count, characters[search] == "`" { search += 1 }
                if search - runStart == length {
                    close = runStart
                    break
                }
            }
            guard let close else { continue }
            var content = String(characters[index..<close]).replacingOccurrences(of: "\n", with: " ")
            if content.count >= 2, content.first == " ", content.last == " ", content.contains(where: { $0 != " " }) {
                content = String(content.dropFirst().dropLast())
            }
            let line = firstLine + characters[0..<start].filter { $0 == "\n" }.count
            spans.append(CodeText(text: content, line: line, inline: true))
            index = close + length
        }
        return spans
    }

    /// Names of executables whose appearance as the first word makes a text a command line.
    static let executables: Set<String> = [
        "python3", "python", "bash", "sh", "zsh", "fish", "jq", "sed", "awk", "grep", "rg", "cat", "cp", "mv", "rm",
        "find", "git", "shasum", "sha256sum", "propositions", "swift", "node", "npx", "npm", "ruby", "perl", "env",
        "xargs", "curl", "wget", "osascript", "pip", "pip3", "uv", "chmod", "ln", "mkdir", "tee", "gh", "claude",
        "cd", "ls", "head", "tail", "echo", "printf", "date", "touch",
    ]
    static let scriptSuffixes = [".py", ".sh", ".swift", ".pl", ".rb", ".js", ".bash", ".zsh"]
    /// Shell words that come before the command they run; they are set aside like assignments.
    static let shellWords: Set<String> = ["do", "then", "else", "elif", "if", "while", "until", "for", "time", "sudo",
                                          "exec", "command", "nohup", "!", "{", "("]
    /// Info strings of a fenced block that hand the whole block to a shell or an interpreter.
    static let interpreterLanguages: Set<String> = [
        "sh", "bash", "zsh", "fish", "shell", "console", "shell-session", "shellsession", "python", "python3", "py",
        "swift", "jq", "ruby", "rb", "perl", "pl", "node", "js", "javascript", "ts", "typescript", "applescript",
        "osascript", "awk", "sed", "powershell", "pwsh", "ps1", "r", "make", "makefile", "bat", "cmd",
    ]

    /// Whether a code text is a command line.
    ///
    /// The rule: a line that begins with `#!` is one. Otherwise, after a leading `$` or `%` prompt,
    /// `NAME=value` assignments and the shell words of `shellWords` are set aside, the first word
    /// of the text, or of any part of it after `|`, `||`, `&&` or `;`, is the name of an executable
    /// in `executables` (a path counts by its last component, and quotes and `$(` around it are
    /// ignored) or the name of a script (a word ending in one of `scriptSuffixes`). Two kinds of
    /// text are not command lines: one that begins with `-`, `#`, `>` or `|` (a line of a flow file,
    /// a Markdown list item, heading, quotation or table row), and an inline span of one word (it
    /// names a program, as `propositions` names the plugin; it runs nothing). A fenced block whose
    /// info string names a shell or an interpreter is judged as a whole by `commandProblems`.
    static func isCommandLine(_ code: CodeText) -> Bool {
        let text = code.text.trimmed
        if text.hasPrefix("#!") { return true }
        guard let first = text.first, !"-#>|".contains(first) else { return false }
        if code.inline, !text.contains(where: \.isWhitespace) { return false }
        for segment in text.split(separator: /\|\||&&|;|\|/) {
            var words = segment.split(whereSeparator: \.isWhitespace).map(String.init)
            if let prompt = words.first, prompt == "$" || prompt == "%" { words.removeFirst() }
            while let word = words.first,
                  shellWords.contains(word) || word.wholeMatch(of: /[A-Za-z_][A-Za-z0-9_]*=.*/) != nil {
                words.removeFirst()
            }
            guard let word = words.first else { continue }
            let bare = word.trimmingCharacters(in: CharacterSet(charactersIn: "\"'$("))
            let name = bare.split(separator: "/").last.map(String.init) ?? bare
            if executables.contains(name) || scriptSuffixes.contains(where: { name.hasSuffix($0) }) { return true }
        }
        return false
    }

    /// The command lines of a Markdown text other than the one allowed, each with its line. A
    /// fenced block whose info string names a shell or an interpreter is one problem as a whole,
    /// unless its only line is the allowed command; its lines are not judged one by one.
    static func commandProblems(_ text: String, file: String) -> [String] {
        let codes = codeTexts(text)
        var problems: [String] = []
        var judgedBlocks = Set<Int>()
        for code in codes {
            if let block = code.block, let language = code.language, interpreterLanguages.contains(language) {
                guard judgedBlocks.insert(block).inserted else { continue }
                let lines = codes.filter { $0.block == block }.map { $0.text.trimmed }.filter { !$0.isEmpty }
                if lines != [shasum] {
                    problems.append("\(file):\(block): a block handed to \(language): \(lines.first ?? "")")
                }
            } else if isCommandLine(code), code.text.trimmed != shasum {
                problems.append("\(file):\(code.line): a command line other than `\(shasum)`: \(code.text.trimmed)")
            }
        }
        return problems
    }

    // MARK: - Files of a plugin

    /// The regular files under `directory`, relative to it, sorted.
    static func files(_ directory: URL) -> [String] { listing(directory).files }

    /// The regular files under `directory`, relative to it, sorted, and the entries that could not
    /// be listed or examined, each as one problem.
    static func listing(_ directory: URL) -> (files: [String], problems: [String]) {
        let base = directory.resolvingSymlinksInPath().path
        func relative(_ url: URL) -> String {
            let path = url.resolvingSymlinksInPath().path
            return path.hasPrefix(base + "/") ? String(path.dropFirst(base.count + 1)) : path
        }
        var problems: [String] = []
        let walker = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: [.isRegularFileKey]) { url, _ in
            problems.append("\(relative(url)): cannot be listed")
            return true
        }
        guard let walker else { return ([], ["\(directory.path): cannot be listed"]) }
        var files: [String] = []
        for case let url as URL in walker {
            do {
                guard try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else { continue }
                files.append(relative(url))
            } catch {
                problems.append("\(relative(url)): cannot be examined")
            }
        }
        return (files.sorted(), problems.sorted())
    }

    static let sourceExtensions: Set<String> = ["py", "sh", "swift"]
    static let documentExtensions: Set<String> = ["md", "markdown", "txt"]

    /// Requirement "The flow plugin ships no executable code", for one plugin directory: every
    /// source file (by extension, or a first line that is a shebang), and every command line of
    /// its documents other than the one allowed. One problem per file or per command line. A
    /// directory the walk cannot list and a file it cannot read are each one problem, so that the
    /// check does not pass over what it did not see.
    static func executableProblems(_ directory: URL) -> [String] {
        let walk = listing(directory)
        var problems = walk.problems
        for rel in walk.files {
            let url = directory.appendingPathComponent(rel)
            guard let data = FileManager.default.contents(atPath: url.path) else {
                problems.append("\(rel): cannot be read")
                continue
            }
            if sourceExtensions.contains(url.pathExtension) || data.starts(with: Array("#!".utf8)) {
                problems.append("\(rel): a source file")
            } else if documentExtensions.contains(url.pathExtension.lowercased()) {
                problems += commandProblems(String(decoding: data, as: UTF8.self), file: rel)
            }
        }
        return problems
    }

    // MARK: - The flow file

    static func isIdeaId(_ id: String) -> Bool { id.wholeMatch(of: /[A-Z][0-9]+[a-z]?/) != nil }
    static func isPositionId(_ id: String) -> Bool { id.wholeMatch(of: /[A-Z][0-9]+\.[0-9]+/) != nil }

    static func isSectionLine(_ line: String) -> Bool {
        line.wholeMatch(of: /# Section [0-9]+\. \S.*/) != nil || line.wholeMatch(of: /# Appendix [A-Z]\. \S.*/) != nil
    }

    /// A position line split as the format says: the id ends at the first ` | `, the role at the
    /// second, and everything after the second is the content.
    static func positionParts(_ line: String) -> (id: String, role: String, content: String)? {
        guard line.hasPrefix("- ") else { return nil }
        let rest = line.dropFirst(2)
        guard let first = rest.range(of: " | ") else { return nil }
        let afterId = rest[first.upperBound...]
        guard let second = afterId.range(of: " | ") else { return nil }
        return (String(rest[..<first.lowerBound]), String(afterId[..<second.lowerBound]), String(afterId[second.upperBound...]))
    }

    /// The format problems of a flow file, each with its line number (requirements "A flow file is
    /// made of five kinds of line", "Ideas and positions carry identifiers that are never reused",
    /// "A position has one of nine roles" and "Every idea states one point"). A position whose
    /// content holds ` || ` carries a source, which the flow file does not hold.
    static func flowProblems(_ text: String) -> [String] {
        var problems: [String] = []
        var ideas = Set<String>()
        var positions = Set<String>()
        var previousLine: String?
        var lastNonBlank: String?  // "idea", "position", "continuation" or another kind
        var ideaWaiting: (id: String, line: Int)?
        var blankFirstLine = false
        for (index, line) in lines(text).enumerated() {
            let number = index + 1
            defer { previousLine = line }
            if let idea = ideaWaiting {
                ideaWaiting = nil
                if !line.hasPrefix("> point: ") {
                    problems.append("line \(idea.line): idea \(idea.id) has no point: the line after it is not a point line")
                }
            }
            if line.trimmed.isEmpty {
                if number == 1 { blankFirstLine = true }
                continue
            }
            // The first line that is not blank stands for the title line; a blank line before it is
            // one problem, and a first line that is not the title is another.
            if lastNonBlank == nil {
                if line.wholeMatch(of: /# \S.*: the flow/) != nil {
                    if blankFirstLine { problems.append("line 1: a blank line before the title line; the title line is the first line") }
                    lastNonBlank = "title"
                } else {
                    problems.append("line \(number): the first line is not the title line: \(line)")
                    lastNonBlank = "other"
                }
                continue
            }
            if line.hasPrefix("  ") {
                if lastNonBlank == "position" || lastNonBlank == "continuation" {
                    lastNonBlank = "continuation"
                } else {
                    problems.append("line \(number): a continuation line that follows no position")
                }
                continue
            }
            if isSectionLine(line) {
                lastNonBlank = "section"
            } else if line.hasPrefix("## "), let match = line.wholeMatch(of: /## (\S+) (\S.*)/) {
                let id = String(match.1)
                if !isIdeaId(id) { problems.append("line \(number): \(id) is not a well-formed idea id") }
                if !ideas.insert(id).inserted { problems.append("line \(number): the idea id \(id) is used twice") }
                ideaWaiting = (id, number)
                lastNonBlank = "idea"
            } else if line.hasPrefix("> point: ") {
                let point = line.dropFirst("> point: ".count)
                if previousLine.map({ $0.hasPrefix("## ") }) != true {
                    problems.append("line \(number): a point line that does not follow its idea line immediately")
                }
                if String(point).trimmed.isEmpty {
                    problems.append("line \(number): a point line that states no point")
                } else if point.wholeMatch(of: /\s*(—.*|[\s—–-]*\(function:.*)/) != nil, !functionPoints.contains(line) {
                    problems.append("line \(number): a function point other than road map and data availability: \(line)")
                }
                lastNonBlank = "point"
            } else if let parts = positionParts(line) {
                if !isPositionId(parts.id) { problems.append("line \(number): \(parts.id) is not a well-formed position id") }
                if !positions.insert(parts.id).inserted { problems.append("line \(number): the position id \(parts.id) is used twice") }
                if !roleNames.contains(parts.role) {
                    problems.append("line \(number): the role \(parts.role) is not one of the nine roles (\(roleNames.joined(separator: ", ")))")
                }
                if parts.content.contains(" || ") {
                    problems.append("line \(number): the position carries a source after ` || `; sources are kept in SOURCES.md")
                }
                lastNonBlank = "position"
            } else {
                let kind = line.wholeMatch(of: /# \S.*: the flow/) != nil ? "a second title line" : "not one of the five kinds of line"
                problems.append("line \(number): \(kind): \(line)")
                lastNonBlank = "other"
            }
        }
        if let idea = ideaWaiting {
            problems.append("line \(idea.line): idea \(idea.id) has no point: it is the last line")
        }
        if lastNonBlank == nil { problems.append("the file has no title line") }
        return problems
    }

    /// The section lines of a flow file, and its position ids with the index of the section each
    /// stands under (-1 before the first section).
    static func outline(_ flow: String) -> (sections: [String], positions: [(id: String, section: Int)]) {
        var sections: [String] = []
        var positions: [(id: String, section: Int)] = []
        for line in lines(flow) {
            if isSectionLine(line) {
                sections.append(line)
            } else if let parts = positionParts(line) {
                positions.append((parts.id, sections.count - 1))
            }
        }
        return (sections, positions)
    }

    /// The problems of a sources file against its flow file (requirement "The flow file holds only
    /// what a reader is given"): its five kinds of line, its section lines (those of the flow file,
    /// in order), and one source line for every position of the flow file, in its order, under the
    /// same section, and none for an id the flow file lacks. A section note follows its section
    /// line or another note of that section.
    static func sourcesProblems(flow: String, sources: String) -> [String] {
        var problems: [String] = []
        var sections: [String] = []
        var seen: [(id: String, section: Int)] = []
        var previous: String?
        var blankFirstLine = false
        for (index, line) in lines(sources).enumerated() {
            let number = index + 1
            if line.trimmed.isEmpty {
                if number == 1 { blankFirstLine = true }
                continue
            }
            let isVersion = line.wholeMatch(of: /> version: [0-9]+/) != nil
            // The first line that is not blank stands for the version line, as in `flowProblems`.
            if previous == nil {
                previous = "version"
                if isVersion {
                    if blankFirstLine { problems.append("line 1: a blank line before the version line; the version line is the first line") }
                    continue
                }
                problems.append("line \(number): the first line is not the version line: \(line)")
            }
            if isVersion {
                problems.append("line \(number): a second version line")
            } else if line.wholeMatch(of: /> field: .*\S.*/) != nil {
                if number != 2 { problems.append("line \(number): a field line that is not directly after the version line") }
            } else if isSectionLine(line) {
                sections.append(line)
                previous = "section"
            } else if line.wholeMatch(of: /> (enters with|hands on|note|displays): \S.*/) != nil {
                if previous != "section" && previous != "note" {
                    problems.append("line \(number): a section note that does not follow its section line")
                }
                previous = "note"
            } else if let match = line.wholeMatch(of: /- (.+?) \| (\S.*)/) {
                let id = String(match.1)
                if !isPositionId(id) { problems.append("line \(number): \(id) is not a well-formed position id") }
                seen.append((id, sections.count - 1))
                previous = "source"
            } else {
                problems.append("line \(number): not one of the five kinds of line: \(line)")
            }
        }
        if previous == nil { problems.append("the file has no version line") }
        let expected = outline(flow)
        if sections != expected.sections {
            problems.append("the section lines are not those of FLOW.md, in its order")
        }
        let expectedIds = expected.positions.map(\.id)
        let seenIds = seen.map(\.id)
        for id in expectedIds where !seenIds.contains(id) {
            problems.append("\(id): no source line")
        }
        for id in Set(seenIds).sorted() where !expectedIds.contains(id) {
            problems.append("\(id): a source line for an id that FLOW.md lacks")
        }
        for id in Set(seenIds).sorted() where seenIds.filter({ $0 == id }).count > 1 {
            problems.append("\(id): more than one source line")
        }
        let common = seenIds.filter { expectedIds.contains($0) }
        if common != expectedIds.filter({ seenIds.contains($0) }) {
            problems.append("the source lines are not in the order of FLOW.md")
        }
        for (id, section) in expected.positions {
            if let line = seen.first(where: { $0.id == id }), line.section != section {
                problems.append("\(id): its source line stands under another section than its position")
            }
        }
        return problems
    }

    // MARK: - Skills and agents

    /// The tools listed under `allowed-tools` (or `tools`) in a frontmatter, a YAML list or one line
    /// of comma-separated names.
    static func toolList(_ text: String, key: String = "allowed-tools") -> [String] {
        let all = lines(text)
        guard all.first?.trimmed == "---", let end = all.indices.dropFirst().first(where: { all[$0].trimmed == "---" }) else { return [] }
        var tools: [String] = []
        var inside = false
        for line in all[1..<end] {
            if let head = line.first, head != " ", head != "\t" {
                inside = line.hasPrefix(key + ":")
                if inside {
                    let value = String(line.dropFirst(key.count + 1)).trimmed
                    tools += value.split(separator: ",").map { String($0).trimmed }.filter { !$0.isEmpty }
                }
            } else if inside, let match = line.wholeMatch(of: /\s*-\s+(.+)/) {
                tools.append(String(match.1).trimmed.trimmingCharacters(in: CharacterSet(charactersIn: "\"'")))
            }
        }
        return tools
    }

    /// The problem of a skill's `allowed-tools`: the list differs from `allowedTools`, or is absent.
    static func toolProblems(_ name: String, _ text: String) -> [String] {
        guard let expected = allowedTools[name] else { return ["\(name): no list of allowed-tools is expected for it"] }
        let tools = toolList(text)
        if tools.isEmpty { return ["\(name): the frontmatter lists no allowed-tools"] }
        return tools == expected ? [] : ["\(name): allowed-tools are \(tools), not \(expected)"]
    }

    /// The sentences of `text` that say what a task message holds, each flattened to one line and
    /// without its final full stop.
    static func taskMessageSentences(_ text: String) -> [String] {
        let flat = text.split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }.joined(separator: " ")
        return flat.components(separatedBy: ". ").filter { $0.contains("message holds") }
            .map { $0.trimmed.hasSuffix(".") ? String($0.trimmed.dropLast()) : $0.trimmed }
    }

    /// The problems of the task-message sentences of one judging procedure: every such sentence,
    /// flattened, is `expected` exactly, so that a file named in any form is caught.
    static func taskMessageProblems(_ part: String, expected: String) -> [String] {
        let sentences = taskMessageSentences(part)
        if sentences.isEmpty { return ["no sentence says what the task message holds"] }
        return sentences.filter { $0 != expected }.map { "the task message sentence differs: \($0)" }
    }

    /// Problems every skill of the plugin shares: it reads the format document first and stops when
    /// it cannot; it restates no table of the format; it names the request in its description,
    /// with `propositions:prop-proofread`; it says the sentences of `everySkillSays`, the checks
    /// it makes by reading and the clause each check carries (`perCheckClauses`); and it calls nothing valid, verified or passed outside the sentence that
    /// says it does not.
    static func commonSkillProblems(_ name: String, _ text: String) -> [String] {
        var problems: [String] = []
        let frontmatter = SkillDivision.frontmatter(text)
        if frontmatter["name"] != name { problems.append("\(name): the SKILL.md declares the name \(frontmatter["name"] ?? "None")") }
        let description = frontmatter["description"] ?? ""
        if let request = requests[name], !plain(description).contains(plain(request)) {
            problems.append("\(name): the description does not state the request '\(request)'")
        }
        if !description.contains(judge) { problems.append("\(name): the description does not name \(judge)") }
        if !text.contains("${CLAUDE_PLUGIN_ROOT}/docs/FLOW.md") {
            problems.append("\(name): it does not read ${CLAUDE_PLUGIN_ROOT}/docs/FLOW.md")
        }
        if missing(["cannot be read, stop and name the file"], in: text).count == 1 {
            problems.append("\(name): it does not say that it stops and names the file when the format document cannot be read")
        }
        let says = name == "flow-write" ? [writerSays] + everySkillSays.dropFirst() : everySkillSays
        problems += missing(says + readingChecks + perCheckClauses, in: text).map { "\(name): it does not say '\($0)'" }
        problems += tableProblems(name, text)
        let rest = plain(text).replacingOccurrences(of: plain(everySkillSays[1]), with: "")
        if rest.firstMatch(of: /\b(valid|verified|passed)\b/) != nil {
            problems.append("\(name): it uses valid, verified or passed outside the sentence that says it does not")
        }
        let tools = toolList(text)
        for tool in tools where tool.hasPrefix("Bash") && tool != shasumPermission {
            problems.append("\(name): allowed-tools holds \(tool), a Bash permission other than \(shasumPermission)")
        }
        return problems
    }

    /// Requirement "The format is written in one document": a skill names the document and holds
    /// no table of the kinds of line or of the roles, and none of their forms or descriptions.
    static func tableProblems(_ name: String, _ text: String) -> [String] {
        var problems: [String] = []
        let restated = Set(roleNames + flowKindNames + sourceKinds.map { $0[0] })
        for table in tables(text) where table.dropFirst().filter({ restated.contains($0.first?.replacingOccurrences(of: "`", with: "") ?? "") }).count >= 2 {
            problems.append("\(name): a table of kinds of line or of roles: \(table.first?.joined(separator: " | ") ?? "")")
        }
        let forms = flowForms.values.flatMap { $0 } + ["> version: <integer>", "> field: <text>", "- <position id> | <sources>"]
        for form in forms where text.contains(form) {
            problems.append("\(name): it restates the form \(form)")
        }
        for role in roles where text.contains(role[1]) || text.contains(role[2]) {
            problems.append("\(name): it restates the role \(role[0])")
        }
        return problems
    }

    /// The forms of line an agent states: the code spans of its line `- <kind>: …` for each kind.
    static func agentForms(_ text: String) -> [String: [String]] {
        var forms: [String: [String]] = [:]
        for kind in flowKindNames {
            guard let line = lines(text).first(where: { $0.hasPrefix("- \(kind): ") }) else { continue }
            forms[kind] = inlineSpans([(1, line)]).map(\.text)
        }
        return forms
    }

    /// The forms of line the format document states: the code spans of the five rows of its table,
    /// with the escaped bar written as a bar.
    static func documentForms(_ text: String) -> [String: [String]] {
        guard let rows = table(in: text, firstColumn: flowKindNames) else { return [:] }
        var forms: [String: [String]] = [:]
        for row in rows where row.count > 1 {
            forms[row[0]] = inlineSpans([(1, row[1])]).map { $0.text.replacingOccurrences(of: "\\|", with: "|") }
        }
        return forms
    }
}

