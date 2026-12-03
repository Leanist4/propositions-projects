import Foundation
import Testing

/// Round 4 of #170, the confirmed findings L3-1 to L3-6 of the readers on the propositions side:
/// the count of propositions that are not retired, the threshold of 100 stated with that count,
/// the path of a ledger whose sidecars exist, the `no-moves` action left to prop-annotate, the
/// scenario of uncovered text, and the case with no uncovered run left out. Written under the
/// maintainer's general answer of 2026-12-03 「沒問題，照著你的方式改就好」; every rule here is the
/// coordinator's reading, and none of them is a choice the maintainer made.
struct AnnotationPathFindingsTests {
    static let stateRel = "plugins/propositions/docs/skill-setup/article-state.md"
    static let countCommand = #"grep -cvE '^[[:space:]]*(//|$)|"retired"[[:space:]]*:' "$LEDGER/main.jsonl""#

    static func state() throws -> String { try FlowPlugin.read(repositoryRoot.appendingPathComponent(stateRel)) }

    // MARK: - L3-1

    /// L3-1: the count is taken directly, by key, not by subtracting every line that holds the
    /// characters "retired".
    @Test func `L3-1 the article state counts the propositions that are not retired directly`() throws {
        let state = try Self.state()
        #expect(state.contains(Self.countCommand), "article-state.md does not count by key")
        #expect(FlowPlugin.missing([
            "This prints the number of propositions that are not retired; the batched path applies when it is 100 or more",
        ], in: state).isEmpty, "article-state.md does not say what the count is for")
        #expect(!state.contains(#"grep -c '"retired"'"#), "article-state.md still counts every line that holds \"retired\"")
        #expect(!FlowPlugin.plain(state).contains(FlowPlugin.plain("subtract it from the count above")), "article-state.md still subtracts")
    }

    /// L3-1: the command, run as article-state.md writes it, counts what structure-batch.py's
    /// `load` keeps: records without a top-level `retired` key; blank lines and `//` lines are not
    /// records, and a string that reads "retired" is not a key.
    @Test func `L3-1 the count command counts records without a retired key`() throws {
        let state = try Self.state()
        let line = try #require(FlowPlugin.lines(state).first { $0.hasPrefix("grep -cvE ") }, "no count command")
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("l3-1-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let ledger = [
            #"{"id": "a", "text": "x", "asserts": ["retired"]}"#,
            #"{"id": "b", "text": "y", "retired": {"since": "2026-01-01", "mechanism": "removed", "match": "exact", "reason": "r"}}"#,
            #"{"id":"c","text":"the key \"retired\": is quoted","retired":{"since":"2026-01-01","mechanism":"removed","match":"exact","reason":"r"}}"#,
            #"{"id": "d", "notes": "the word \"retired\": in a note"}"#,
            "",
            #"// {"id": "e", "retired": {}}"#,
            "   ",
            #"{"id": "f", "text": "z"}"#,
        ].joined(separator: "\n") + "\n"
        try ledger.write(to: directory.appendingPathComponent("main.jsonl"), atomically: true, encoding: .utf8)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", line]
        process.environment = ["LEDGER": directory.path, "PATH": "/usr/bin:/bin"]
        let output = Pipe()
        process.standardOutput = output
        try process.run()
        process.waitUntilExit()
        let printed = String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        #expect(printed.trimmingCharacters(in: .whitespacesAndNewlines) == "3", "the count command printed \(printed)")
    }

    // MARK: - L3-2

    // spec-example: article-construction / which path a ledger takes
    /// L3-2: the threshold of 100 counts the propositions that are not retired, in every place
    /// that states it.
    @Test func `L3-2 the threshold of 100 counts the propositions that are not retired`() throws {
        let annotate = try LedgerSkill.text("prop-annotate")
        #expect(FlowPlugin.missing([
            "any other ledger is annotated in one pass. The 100 counts the propositions that are not retired (records without a retired key).",
        ], in: annotate).isEmpty, "prop-annotate does not say what the 100 counts")
        let construction = try SecondReadingFix1.specRequirement("article-construction", "Each construction request is its own skill")
        #expect(FlowPlugin.missing([
            "in batches when the ledger holds 100 or more propositions that are not retired or is not in reading order",
            "runs on a ledger that holds 100 or more propositions that are not retired",
        ], in: construction).isEmpty, "article-construction does not count the propositions that are not retired")
        let paths = try SecondReading.specExample("article-construction", "which path a ledger takes")
        #expect(paths.contains(["100 records in reading order, one of them retired", "in one pass"]), "\(paths)")
        let analysis = try SecondReadingFix1.specRequirement("article-analysis", "Each state has one action")
        #expect(FlowPlugin.missing([
            "which annotates in batches when the ledger holds 100 or more propositions that are not retired or is not in reading order",
        ], in: analysis).isEmpty, "article-analysis does not count the propositions that are not retired")
    }

    // MARK: - L3-3

    /// L3-3: the scenario and the Example of the order of a ledger are about a ledger with no
    /// sidecars; sidecars whose tree is in place take the moves-only path in any order.
    @Test func `L3-3 the order of a ledger decides the path only without sidecars`() throws {
        let construction = try SecondReadingFix1.specRequirement("article-construction", "Each construction request is its own skill")
        #expect(FlowPlugin.missing([
            "runs on a ledger of 40 propositions with no sidecars, two of which are not in reading order",
            "| Ledger (no sidecars) | Path |",
            "Sidecars whose tree is in place and that lack only moves and types take the moves-only path at any length and in any order; see the path of sidecars that exist.",
        ], in: construction).isEmpty, "article-construction still gives the order of a ledger with sidecars")
    }

    // MARK: - L3-4

    /// L3-4: `no-moves` invokes prop-annotate, which chooses its own path; the state side no
    /// longer orders the moves-only path for an unfinished tree.
    @Test func `L3-4 the no-moves action leaves the path to prop-annotate`() throws {
        let action = try #require(try CompositionSkill.stateRows()["no-moves"]?.last)
        #expect(FlowPlugin.missing([
            "`/propositions:prop-annotate`, which takes its moves-only path at any length when the tree is in place and only moves and types are missing, and otherwise does one full annotation",
        ], in: action).isEmpty, "\(action)")
        let analysis = try SecondReadingFix1.specRequirement("article-analysis", "Each state has one action")
        #expect(FlowPlugin.missing([
            "`no-moves` invokes `propositions:prop-annotate`, which takes its moves-only path at any length when the tree is in place and moves and types are the only thing missing, and otherwise does everything that is missing by one full annotation",
            "the skill invokes `propositions:prop-annotate`, which takes the moves-only path when the tree is in place and leaves the dependency tree alone",
        ], in: analysis).isEmpty, "article-analysis still orders the moves-only path")
        #expect(!FlowPlugin.plain(analysis).contains(FlowPlugin.plain("no-moves invokes the moves-only path of")), "article-analysis still orders the moves-only path")
    }

    // MARK: - L3-5

    /// L3-5: the scenario that stops annotation is about a run the author has not accepted.
    @Test func `L3-5 uncovered text stops annotation only when the author has not accepted it`() throws {
        let construction = try SecondReadingFix1.specRequirement("article-construction", "Annotation starts from a validated, fully covered ledger")
        #expect(FlowPlugin.missing([
            "the coverage check reports an uncovered run in the introduction that the author has not accepted in this conversation",
        ], in: construction).isEmpty, "the scenario stops on a run the author accepted")
    }

    // MARK: - L3-6

    // spec-example: article-analysis / no run left out
    /// L3-6: with no uncovered run left out, nothing is asked and nothing is passed. Round 5 moved
    /// this case to a scenario and an Example of its own.
    @Test func `L3-6 with no run left out the author is not asked`() throws {
        #expect(FlowPlugin.missing([
            "you never accept one on the author's behalf. When you kept no such run, ask nothing and pass none.",
        ], in: try Self.state()).isEmpty, "article-state.md asks a question over an empty list")
        let analysis = try SecondReadingFix1.specRequirement("article-analysis", "Coverage is judged from the uncovered text")
        #expect(FlowPlugin.missing([
            "When there is no uncovered run it did not count, the skill SHALL NOT ask the question and SHALL pass none.",
        ], in: analysis).isEmpty, "article-analysis does not say what happens with no run left out")
        let answers = try SecondReading.specExample("article-analysis", "no run left out")
        #expect(answers == [["none", "no question asked", "none"]], "\(answers)")
    }
}
