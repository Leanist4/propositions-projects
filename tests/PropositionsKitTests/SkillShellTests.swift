import Foundation
import Testing
@testable import PropositionsKit

/// Each Bash call of Claude Code is a new shell (#79): a command block of a skill gets its values
/// from the block itself, from the lines that begin every call, or from a printed `NAME=<value>`.
struct SkillShellTests {
    static let root = "plugins/propositions/"
    static let state = root + "docs/skill-setup/article-state.md"
    static let files: [String] = {
        let skills = repositoryRoot.appendingPathComponent(root + "skills")
        let names = (try? FileManager.default.contentsOfDirectory(atPath: skills.path)) ?? []
        return names.sorted().map { root + "skills/\($0)/SKILL.md" } + [state]
    }()

    static func text(_ path: String) throws -> String {
        try String(contentsOf: repositoryRoot.appendingPathComponent(path), encoding: .utf8)
    }

    struct Block { var before: Substring; var code: String }

    /// The `bash` blocks of a file, each with the text that stands before it.
    static func blocks(_ text: String) -> [Block] {
        text.matches(of: /(?ms)^ *```bash\n(.*?)^ *```/).map { Block(before: text[..<$0.range.lowerBound], code: String($0.output.1)) }
    }

    static func names(_ code: String, _ pattern: Regex<(Substring, Substring)>) -> Set<String> {
        Set(code.matches(of: pattern).map { String($0.output.1) })
    }

    static func assigned(_ code: String) -> Set<String> {
        names(code, /(?m)(?:^|[\s;&|(])([A-Z][A-Z0-9_]*)=/)
    }

    /// The variables a block uses, comment lines left out.
    static func used(_ code: String) -> Set<String> {
        let lines = code.split(separator: "\n", omittingEmptySubsequences: false).filter { !$0.drop(while: { $0 == " " }).hasPrefix("#") }
        return names(lines.joined(separator: "\n"), /\$\{?([A-Z][A-Z0-9_]*)/)
    }

    /// Whether the block reads the variable at a place before the one that sets it.
    static func usedBeforeSet(_ name: String, in code: String) -> Bool {
        guard let use = code.range(of: #"\$\{?\#(name)\b"#, options: .regularExpression),
              let set = code.range(of: #"(^|[\s;&|(])\#(name)="#, options: .regularExpression) else { return false }
        return use.lowerBound < set.lowerBound
    }

    /// Set by Claude Code in the text of a skill, or by the system.
    static let given: Set<String> = ["CLAUDE_PLUGIN_ROOT", "CLAUDE_PLUGIN_DATA", "TMPDIR", "HOME"]

    /// The uses of a file's blocks that have no source, as `<block number> <variable>`.
    static func withoutSource(_ text: String, known start: Set<String>, scripts: Set<String>) -> [String] {
        var known = start, missing: [String] = []
        for (index, block) in blocks(text).enumerated() {
            let own = assigned(block.code)
            var here = known.union(own).union(given)
            if block.code.contains(#"# here the lines of "The scripts""#) { here.formUnion(scripts) }
            missing += used(block.code).subtracting(here).sorted().map { "\(index + 1) \($0)" }
            missing += own.subtracting(known).filter { usedBeforeSet($0, in: block.code) }.sorted().map { "\(index + 1) \($0) before it is set" }
            if !block.before.contains("begin every") {  // the opening lines, which begin every later call
                known = here
            }
            known.formUnion(names(block.code, /(?m)^([A-Z][A-Z0-9_]*)='<[^']*>'/))
            known.formUnion(names(block.code, /echo "([A-Z][A-Z0-9_]*)=\$/))
        }
        return missing
    }

    static func scripts() throws -> Set<String> {
        assigned(try #require(blocks(try text(root + "docs/skill-setup/scripts-and-paths.md")).first).code)
    }

    // spectra-scenario: skill-division / A block uses a value of an earlier call
    @Test(arguments: files) func `Every variable of a command block has a source`(file: String) throws {
        let text = try Self.text(file)
        let start: Set<String> = file == Self.state ? ["PLUGIN_ROOT", "SCRIPTS", "STAGE", "LEDGER", "MAIN"]
            : text.contains("scripts-and-paths.md") || text.contains("article-state.md") ? ["LEDGER", "MAIN"] : []
        #expect(Self.withoutSource(text, known: start, scripts: try Self.scripts()) == [])
    }

    // spectra-scenario: skill-division / A block uses a value of an earlier call
    @Test(arguments: files) func `A directory made with mktemp is printed`(file: String) throws {
        for block in Self.blocks(try Self.text(file)) {
            for name in Self.names(block.code, /([A-Z][A-Z0-9_]*)=\$\(mktemp/) {
                #expect(block.code.contains("echo \"\(name)=$\(name)\""), "\(file) makes \(name) and does not print it")
            }
        }
    }

    @Test func `A skill whose blocks take values from an earlier call says which lines begin every call`() throws {
        for file in Self.files {
            let text = try Self.text(file)
            let shared = Self.blocks(text).contains { !Self.used($0.code).subtracting(Self.assigned($0.code)).subtracting(Self.given).isEmpty }
            if shared { #expect(LedgerSkill.flat(text).contains("begin every"), "\(file) does not say which lines begin every call") }
        }
    }

    /// The checks above find a missing source and a directory that is not printed.
    @Test func `A block without a source is found`() {
        #expect(Self.withoutSource("```bash\necho \"$RUN\"; RUN=$(mktemp -d)\n```\n", known: [], scripts: []) == ["1 RUN before it is set"])
        let text = "```bash\nROOT=1\n```\nbegin every call with it\n```bash\nSTAGE=$(mktemp -d)\n```\n```bash\ncat \"$ROOT\" \"$STAGE\" \"$ID\"\n```\n"
        #expect(Self.withoutSource(text, known: [], scripts: []) == ["3 ID", "3 STAGE"])
    }

    // spectra-scenario: skill-division / A skill runs steps of another skill
    @Test(arguments: ["prop-write", "prop-reorganize"]) func `Its printed names are its own`(skill: String) throws {
        func printed(_ skill: String) throws -> Set<String> {
            Self.blocks(try LedgerSkill.text(skill)).reduce(into: []) { $0.formUnion(Self.names($1.code, /echo "([A-Z][A-Z0-9_]*)=\$/)) }
        }
        let own = try printed(skill)
        #expect(own == ["WRITE_STAGE"])
        for other in ["prop-extract", "prop-annotate"] { #expect(try own.isDisjoint(with: printed(other))) }
    }

    // spectra-scenario: skill-division / The opening lines use the paths / what the opening lines set
    @Test(arguments: ["prop-sync", "prop-validate"]) func `The opening lines after the paths name the files`(skill: String) throws {
        let blocks = Self.blocks(try LedgerSkill.text(skill)).map(\.code)
        let lines = try #require(blocks.first { $0.contains("JSONL=") }).split(separator: "\n").filter { $0.contains("$LEDGER") || $0.contains("$MAIN") }
        let result = try Self.run("LEDGER='/a b/it'\\''s'\nMAIN='/a b/main.tex'\n" + lines.joined(separator: "\n") + "\nprintf '%s\\n' \"$JSONL\" \"$TEX\" \"$META\"", in: repositoryRoot)
        #expect(result.output == "/a b/it's/main.jsonl\n/a b/main.tex\n/a b/it's/_meta.json\n")
    }

    /// Runs one command block in a shell of its own, after the lines that begin the call.
    static func run(_ lines: String, in directory: URL) throws -> (output: String, status: Int32) {
        let process = Process(), pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = ["-c", lines]
        process.currentDirectoryURL = directory
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (String(decoding: data, as: UTF8.self), process.terminationStatus)
    }

    // spectra-scenario: skill-division / The comparison is run in a later call / what the comparison prints
    @Test(arguments: ["prop-next", "prop-structure", "prop-annotate"], ["nothing", "ledger", "scratch", "both"])
    func `The comparison in a later call`(skill: String, changed: String) throws {
        let box = FileManager.default.temporaryDirectory.appendingPathComponent("skill-shell-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: box, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: box) }
        for name in ["main.tex", "main.jsonl", "structure.json", "discourse.jsonl"] {
            try "{}\n".write(to: box.appendingPathComponent(name), atomically: true, encoding: .utf8)
        }
        let paths = "LEDGER='\(box.path)'\nMAIN='\(box.path)/main.tex'\n"
        let code = Self.blocks(try LedgerSkill.text(skill)).map(\.code)
        let first = try #require(code.first { $0.contains("shasum") }, "\(skill) takes no fingerprint")
        let line = try #require(code.last { $0.contains("shasum") }.map { block in
            block.split(separator: "\n").filter { $0.contains("shasum") || $0.contains("stop and report") }.joined(separator: "\n") })
        try #require(first != line)

        let taken = try Self.run(paths + "TMPDIR='\(box.path)'\n" + first, in: box)
        let printed = try #require(taken.output.split(separator: "\n").first { $0.wholeMatch(of: /[A-Z]+=\/.*/) != nil }, "\(skill) prints no directory: \(taken.output)")
        if changed == "ledger" { try "{}\n{}\n".write(to: box.appendingPathComponent("main.jsonl"), atomically: true, encoding: .utf8) }
        if changed == "both" { try FileManager.default.removeItem(at: box.appendingPathComponent("main.jsonl")) }
        if changed == "scratch" || changed == "both" { try FileManager.default.removeItem(atPath: String(printed.split(separator: "=", maxSplits: 1)[1])) }
        let later = try Self.run(paths + printed + "\n" + line, in: box)
        if changed == "nothing" {
            #expect(later.output == "", "\(skill): \(later.output)")
        } else {
            #expect(later.output.contains("stop and report"), "\(skill), \(changed): \(later.output)")
        }
    }
}
