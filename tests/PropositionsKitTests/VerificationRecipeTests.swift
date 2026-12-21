import Foundation
import Testing

private enum Recipe {
    static let jq = ((ProcessInfo.processInfo.environment["PATH"] ?? "").split(separator: ":").map { "\($0)/jq" } + ["/opt/homebrew/bin/jq", "/usr/local/bin/jq", "/usr/bin/jq"])
        .first { FileManager.default.isExecutableFile(atPath: $0) }
    static let canRun = ParityTests.interpreter != nil && jq != nil
    static let methods = ["lean", "exact_certificate", "cas", "cross_model", "human"]
    static let first = "019e2fbe-c7f3-77a7-be41-bfde9e052faf"
    static let second = "019e2fbe-c7f3-77a7-be41-bfde9e052fb0"
}

/// The recipe of `docs/VERIFICATION.md` for the methods that have no checklist to convert (issue 21).
/// The command is taken from the document and run as it is written there; only the lines that set
/// paths and names are replaced.
struct VerificationRecipeTests {
    static func section() throws -> String {
        let text = try String(contentsOf: repositoryRoot.appending(path: "plugins/propositions/docs/VERIFICATION.md"), encoding: .utf8)
        let start = try #require(text.range(of: "\n### Other methods\n"))
        return String(text[start.lowerBound...])
    }

    /// Runs the documented command on `verdicts`; returns its exit status and the sidecar afterwards.
    func run(method: String, verdicts: String = "", bytes: Data? = nil, link: Bool = false, existing: String? = nil, mode: Int = 0o644) throws -> (status: Int32, records: String?) {
        let folder = FileManager.default.temporaryDirectory.appending(path: "recipe-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let ledger = [Recipe.first, Recipe.second].map { #"{"id": "\#($0)", "text": "t", "location": "L1"}"# }.joined(separator: "\n") + "\n"
        try ledger.write(to: folder.appending(path: "main.jsonl"), atomically: true, encoding: .utf8)
        try (bytes ?? Data(verdicts.utf8)).write(to: folder.appending(path: "verdicts.tsv"))
        let records = folder.appending(path: "verification.jsonl")
        if link {
            try Data().write(to: folder.appending(path: "other.jsonl"))
            try FileManager.default.createSymbolicLink(at: records, withDestinationURL: folder.appending(path: "other.jsonl"))
        }
        if let existing { try existing.write(to: records, atomically: true, encoding: .utf8) }
        if existing != nil { try FileManager.default.setAttributes([.posixPermissions: mode], ofItemAtPath: records.path) }

        let section = try Self.section()
        let open = try #require(section.range(of: "```bash\n"))
        let close = try #require(section.range(of: "\n```", range: open.upperBound..<section.endIndex))
        let settings = ["METHOD=": "METHOD=\(method) TOOL=t VERSION=1 CHECKER='a b' CHECKED_AT=2026-12-21",
                        "VERDICTS=": "VERDICTS=verdicts.tsv", "RECORDS=": "RECORDS=verification.jsonl", "LEDGER=": "LEDGER=main.jsonl",
                        "VALIDATOR=": "VALIDATOR=$RECIPE_VALIDATOR"]
        var replaced = 0
        let command = section[open.upperBound..<close.lowerBound].split(separator: "\n", omittingEmptySubsequences: false).map { line in
            guard let setting = settings.first(where: { line.hasPrefix($0.key) }) else { return String(line) }
            replaced += 1
            return setting.value
        }.joined(separator: "\n")
        try #require(replaced == settings.count)

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = ["-c", command]
        process.currentDirectoryURL = folder
        let tools = [try #require(ParityTests.interpreter), try #require(Recipe.jq)].map { URL(fileURLWithPath: $0).deletingLastPathComponent().path }
        process.environment = ["PATH": (tools + ["/usr/bin", "/bin"]).joined(separator: ":"), "TMPDIR": folder.path,
                               "RECIPE_VALIDATOR": repositoryRoot.appending(path: "plugins/propositions/scripts/validate-verification.py").path]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        if existing != nil { try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: records.path) }
        return (process.terminationStatus, try? String(contentsOf: records, encoding: .utf8))
    }

    @Test(.enabled(if: Recipe.canRun), arguments: Recipe.methods)
    func `The recipe writes records the validator accepts`(method: String) throws {
        let verdicts = "\(Recipe.first)\tsupported\tfile:1\tby \"hand\"\n\n\(Recipe.second)\tnot_attempted\t\tleft out\n"
        let result = try run(method: method, verdicts: verdicts)
        #expect(result.status == 0)
        let rows = try (result.records ?? "").split(separator: "\n").map {
            try #require(JSONSerialization.jsonObject(with: Data($0.utf8)) as? [String: Any])
        }
        try #require(rows.count == 2)
        #expect(rows[0]["prop_id"] as? String == Recipe.first)
        #expect(rows[0]["method"] as? String == method)
        #expect(rows[0]["evidence_ref"] as? String == "file:1")
        #expect(rows[0]["notes"] as? String == "by \"hand\"")
        #expect(rows[0]["checker"] as? String == "a b")
        #expect(rows[1]["status"] as? String == "not_attempted")
        #expect(rows[1]["evidence_ref"] == nil)
    }

    /// Each file has a good line first, so a command that wrote line by line would leave a record behind.
    @Test(.enabled(if: Recipe.canRun), arguments: ["019e2fbe\tsupported\tfile:1", "019e2fbe-c7f3-77a7-be41-000000000000\tsupported\tfile:1",
                      "\(Recipe.second)\tproved\tfile:1", "\(Recipe.second)\tsupported\t", "\(Recipe.second)\tsupported",
                      "\(Recipe.second)\tsupported\tfile:1\tnote\tmore", "\t\t", "  ", "\(Recipe.second)\tnot_attempted\t"])
    func `One bad line writes nothing`(line: String) throws {
        let before = #"{"prop_id": "\#(Recipe.first)", "method": "cas", "status": "supported", "checked_at": "2026-12-01", "evidence_ref": "old:1"}"# + "\n"
        let result = try run(method: "lean", verdicts: "\(Recipe.first)\tsupported\tfile:1\n\(line)\n", existing: before)
        #expect(result.status != 0)
        #expect(result.records == before)
    }

    static let old = #"{"prop_id": "\#(Recipe.first)", "method": "cas", "status": "supported", "checked_at": "2026-12-01", "evidence_ref": "old:1"}"#

    @Test(.enabled(if: Recipe.canRun), arguments: ["", "\n"])
    func `The records of an earlier run stay as they are, with or without a final line break`(end: String) throws {
        let result = try run(method: "lean", verdicts: "\(Recipe.second)\tpartial\tfile:1\tone\u{2028}two\n", existing: Self.old + end)
        #expect(result.status == 0)
        let records = try #require(result.records)
        #expect(records.hasPrefix(Self.old + "\n{"))
        #expect(records.split(separator: "\n").count == 2)
    }

    @Test(.enabled(if: Recipe.canRun && getuid() != 0))
    func `A sidecar that cannot be read is left alone`() throws {
        let result = try run(method: "lean", verdicts: "\(Recipe.second)\tsupported\tfile:1\n", existing: "not json\n", mode: 0o200)
        #expect(result.status != 0)
        #expect(result.records == "not json\n")
    }

    @Test(.enabled(if: Recipe.canRun))
    func `A verdict file that is not UTF-8 is refused`() throws {
        let result = try run(method: "lean", bytes: Data("\(Recipe.second)\tsupported\tcaf".utf8) + [0xE9] + Data(".txt\n".utf8))
        #expect(result.status != 0)
        #expect(result.records == nil)
    }

    @Test(.enabled(if: Recipe.canRun))
    func `A sidecar that is a symbolic link is refused`() throws {
        let result = try run(method: "lean", bytes: Data("\(Recipe.second)\tsupported\tfile:1\n".utf8), link: true)
        #expect(result.status != 0)
        #expect(result.records == "")
    }

    @Test(.enabled(if: Recipe.canRun)) func `An empty file of verdicts is refused`() throws {
        let result = try run(method: "lean", verdicts: "\n")
        #expect(result.status != 0)
        #expect(result.records == nil)
    }

    @Test(arguments: Recipe.methods)
    func `Each method says when each status is given`(method: String) throws {
        let section = try Self.section()
        let start = try #require(section.range(of: "\n#### \(method)\n"))
        let end = section.range(of: "\n#### ", range: start.upperBound..<section.endIndex)?.lowerBound ?? section.endIndex
        for status in ["supported", "partial", "refuted", "unresolved"] {
            #expect(section[start.upperBound..<end].contains("\n| `\(status)` | "), "\(method) has no rule for \(status)")
        }
        #expect(section[start.upperBound..<end].contains("`evidence_ref` is"))
        #expect(section[..<start.lowerBound].contains("**`not_attempted` is a decision, not a gap.**"))
    }
}
