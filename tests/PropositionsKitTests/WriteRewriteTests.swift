import Foundation
import Testing
@testable import PropositionsKit

/// `write prepare --rewrite`: a whole manuscript rewritten from an outline approved as a whole (issue 115).
struct WriteRewriteTests {
    typealias Box = LedgerOrderTests.Box
    let base = WriteParagraphTests()

    static let section = #"{"id":"s-a","heading":"A","says":"Section A says this."}"#
    static func paragraph(_ id: String) -> String { #"{"id":"\#(id)","section":"s-a","points":[{"id":"\#(id).1","text":"A point."}]}"# }
    static func approval(whole: Bool) -> String {
        #"{"approved_at":"2026-11-21T23:30:00+08:00","statement":"approved",\#(whole ? #""whole":true,"# : "")"sections":[{"section":\#(section),"paragraphs":[\#(paragraph("p-1")),\#(paragraph("p-2"))]}]}"#
    }
    static let old = "019a3c5e-7a00-7000-8000-00000000000c"
    static let new = "019a3c5e-7a00-7000-8000-00000000000d"
    static let prepare = WriteParagraphTests.prepare + ["--outline", "paper/outline", "--rewrite"]

    func setUp(whole: Bool = true) throws -> Box {
        let box = try base.setUp()
        _ = try box.write(Self.section + "\n", to: "paper/outline/outline-sections.jsonl")
        _ = try box.write(Self.paragraph("p-1") + "\n" + Self.paragraph("p-2") + "\n", to: "paper/outline/outline-paragraphs.jsonl")
        _ = try box.write(Self.approval(whole: whole) + "\n", to: "paper/outline/outline-approvals.jsonl")
        return box
    }

    func run(_ arguments: [String], in box: Box) -> CommandResult { PropositionsCLI.run(["write"] + arguments, workingDirectory: box.url) }

    func edit(_ box: Box, _ path: String, _ change: (String) -> String) throws {
        let url = box.url.appendingPathComponent(path)
        try change(try String(contentsOf: url, encoding: .utf8)).write(to: url, atomically: true, encoding: .utf8)
    }

    /// The last paragraph rewritten: its proposition retired, a new one in its place, the ledger
    /// lines in another order, and the map of both outline records.
    func rewrite(_ box: Box, map: [String]? = nil) throws {
        try edit(box, "stage/manuscript/main.tex") {
            $0.replacingOccurrences(of: "In addition, future studies could test whether the advantage lasts beyond one week.",
                                    with: "Future studies could test a longer interval.")
        }
        try edit(box, "stage/ledger/main.jsonl") { text in
            var lines = text.components(separatedBy: "\n").filter { !$0.isEmpty }
            let i = lines.firstIndex { $0.contains(Self.old) }!
            lines[i] = String(lines[i].dropLast()) + #", "retired": {"since": "2026-11-21", "mechanism": "removed", "match": "exact", "reason": "rewritten", "replaced_by": ["\#(Self.new)"]}}"#
            lines.swapAt(0, 1)
            lines.append(#"{"id": "\#(Self.new)", "text": "Future studies could test a longer interval.", "location": "main.tex:L30", "claim_type": "commentary", "asserts": ["x"], "cites": []}"#)
            return lines.joined(separator: "\n") + "\n"
        }
        let lines = map ?? [#"{"outline": "p-1", "first_prop": "019a3c5e-7a00-7000-8000-000000000001"}"#,
                            #"{"outline": "p-2", "first_prop": "\#(Self.new)"}"#]
        _ = try box.write(lines.joined(separator: "\n") + "\n", to: "stage/outline-map.jsonl")
    }

    // spec-example: write / a manuscript is rewritten from an outline approved as a whole
    @Test func `A rewrite keeps every proposition, writes the changed files and traces every record`() throws {
        let box = try setUp()
        #expect(run(Self.prepare, in: box).exitCode == 0)
        try rewrite(box)
        #expect(run(["check", "--stage", "stage"], in: box)
            == CommandResult(stdout: ["rewrite: 1 file(s) changed, 1 new proposition(s), 2 outline record(s) listed"], exitCode: 0))
        let committed = run(["commit", "--stage", "stage"], in: box)
        #expect(committed.exitCode == 0)
        #expect(try String(contentsOf: box.url.appendingPathComponent("paper/main.tex"), encoding: .utf8).contains("Future studies could test a longer interval."))
        let trace = try String(contentsOf: box.url.appendingPathComponent("paper/outline/outline-trace.jsonl"), encoding: .utf8)
        #expect(trace.components(separatedBy: "\n").filter { !$0.isEmpty } == [
            #"{"outline": "p-1", "first_prop": "019a3c5e-7a00-7000-8000-000000000001", "section": "s-a", "approval_line": 1}"#,
            #"{"outline": "p-2", "first_prop": "\#(Self.new)", "section": "s-a", "approval_line": 1}"#,
        ])
        #expect(FileManager.default.fileExists(atPath: box.url.appendingPathComponent("stage/backup/ledger").path))
    }

    static let preview = Self.prepare + ["--preview"]

    // spec-example: write / a preview before the outline is approved
    @Test func `A preview before the outline is approved`() throws {
        let box = try setUp()
        // An outline that was never approved has no approvals file at all.
        try FileManager.default.removeItem(at: box.url.appendingPathComponent("paper/outline/outline-approvals.jsonl"))
        let before = try String(contentsOf: box.url.appendingPathComponent("paper/main.tex"), encoding: .utf8)
        #expect(run(Self.prepare, in: box).exitCode == 2)
        let prepared = run(Self.preview, in: box)
        #expect(prepared.exitCode == 0 && prepared.stdout.first?.hasPrefix("preview: ") == true, "\(prepared)")
        // Nothing changed yet: every proposition is there.
        let live = try ReviseLedger.lines(try Data(contentsOf: box.url.appendingPathComponent("paper/propositions/main.jsonl"))).filter { !$0.isRetired }.count
        let untouched = run(["check", "--stage", "stage"], in: box)
        #expect(untouched == CommandResult(stdout: ["preview: 0 file(s) changed, 0 of \(live) live proposition(s) not in it word for word"], exitCode: 0))

        try edit(box, "stage/manuscript/main.tex") {
            $0.replacingOccurrences(of: "In addition, future studies could test whether the advantage lasts beyond one week.",
                                    with: "Future studies could test a longer interval.")
        }
        let checked = run(["check", "--stage", "stage"], in: box)
        #expect(checked.exitCode == 0 && checked.stdout.count == 2, "\(checked)")
        #expect(checked.stdout.first?.hasPrefix("not in the preview\t\(Self.old)\tmain.tex:L") == true
            || checked.stdout.first?.hasPrefix("not in the preview\t\(Self.old)\tL") == true, "\(checked)")
        #expect(checked.stdout.last == "preview: 1 file(s) changed, 1 of \(live) live proposition(s) not in it word for word")

        // Nothing is written from it, whatever becomes of the outline.
        _ = try box.write(Self.approval(whole: true) + "\n", to: "paper/outline/outline-approvals.jsonl")
        let committed = run(["commit", "--stage", "stage"], in: box)
        #expect(committed.exitCode == 2 && committed.stderr.first?.contains("this is a preview: nothing is written from it") == true, "\(committed)")
        #expect(try String(contentsOf: box.url.appendingPathComponent("paper/main.tex"), encoding: .utf8) == before)
        #expect(!FileManager.default.fileExists(atPath: box.url.appendingPathComponent("stage/backup").path))
    }

    // spec-example: write / what a preview does not pass over
    @Test func `What a preview does not pass over`() throws {
        let alone = run(WriteParagraphTests.prepare + ["--preview"], in: try setUp())
        #expect(alone == CommandResult(stderr: ["error: --preview goes with --rewrite"], exitCode: 2))
        // An approvals file with no record is as good as none.
        let empty = try setUp()
        _ = try empty.write("", to: "paper/outline/outline-approvals.jsonl")
        #expect(run(Self.preview, in: empty).exitCode == 0)
        #expect(run(["check", "--stage", "stage"], in: empty).exitCode == 0)
        // The outline has to keep the format.
        let broken = try setUp()
        _ = try broken.write("[1]\n", to: "paper/outline/outline-paragraphs.jsonl")
        #expect(run(Self.preview, in: broken).stderr.first?.contains("does not pass outline check") == true)
        // Taking the mark out of write.json leads to the gate of a rewrite.
        let box = try setUp(whole: false)
        #expect(run(Self.preview, in: box).exitCode == 0)
        try edit(box, "stage/write.json") { $0.replacingOccurrences(of: #",\s*"preview" : true"#, with: "", options: .regularExpression) }
        #expect(!(try String(contentsOf: box.url.appendingPathComponent("stage/write.json"), encoding: .utf8)).contains("preview"))
        #expect(run(["commit", "--stage", "stage"], in: box).exitCode == 2)
        // The manuscript changed since: the preview is of another text.
        let later = try setUp()
        #expect(run(Self.preview, in: later).exitCode == 0)
        try edit(later, "paper/main.tex") { $0 + "% a note\n" }
        let stale = run(["check", "--stage", "stage"], in: later)
        #expect(stale.exitCode == 1 && stale.stdout.first?.contains("changed after prepare: the preview is of the text before") == true, "\(stale)")
    }

    // spec-example: write / a rewrite writes the paragraphs the author chose
    @Test func `A rewrite writes the paragraphs the author chose`() throws {
        func setUp(_ chosen: String) throws -> Box {
            let box = try self.setUp()
            let lines = ["p-1", "p-2", "p-3"].map(Self.paragraph)
            let group = #"{"id":"g-1","options":[["p-2"],["p-3"]]\#(chosen)}"#
            _ = try box.write(lines.map { $0 + "\n" }.joined(), to: "paper/outline/outline-paragraphs.jsonl")
            _ = try box.write(group + "\n", to: "paper/outline/outline-choices.jsonl")
            _ = try box.write(#"{"approved_at":"2026-12-25T16:30:00+08:00","statement":"approved","whole":true,"sections":[{"section":\#(Self.section),"paragraphs":[\#(lines.joined(separator: ","))]}],"choices":[\#(group)]}"# + "\n", to: "paper/outline/outline-approvals.jsonl")
            return box
        }
        let waits = run(Self.prepare, in: try setUp(""))
        #expect(waits.exitCode == 2 && waits.stderr.first?.contains("groups that wait for a choice: not 0") == true, "\(waits)")
        let box = try setUp(#","chosen":1"#)
        #expect(run(Self.prepare, in: box).exitCode == 0)
        try rewrite(box)
        #expect(run(["check", "--stage", "stage"], in: box)
            == CommandResult(stdout: ["rewrite: 1 file(s) changed, 1 new proposition(s), 2 outline record(s) listed"], exitCode: 0))
        // The record of the other option is not one a rewrite lists.
        try rewrite(box, map: [#"{"outline": "p-1", "first_prop": "019a3c5e-7a00-7000-8000-000000000001"}"#, #"{"outline": "p-3", "first_prop": "\#(Self.new)"}"#])
        let wrong = run(["check", "--stage", "stage"], in: box)
        #expect(wrong.exitCode == 1 && wrong.stdout.contains { $0.contains("p-3 is no paragraph record of the outline that is not dropped") }, "\(wrong)")
    }

    // spec-example: write / a rewrite that loses or changes a proposition is refused
    @Test func `A rewrite may not change a proposition's text, drop a line, or leave a record unwritten`() throws {
        let box = try setUp()
        #expect(run(Self.prepare, in: box).exitCode == 0)
        try rewrite(box, map: [#"{"outline": "p-2", "first_prop": "\#(Self.new)"}"#])
        try edit(box, "stage/ledger/main.jsonl") { text in
            var lines = text.components(separatedBy: "\n").filter { !$0.isEmpty }
            lines.removeAll { $0.contains("019a3c5e-7a00-7000-8000-000000000002") }
            return lines.joined(separator: "\n").replacingOccurrences(of: "Spaced review", with: "Spacing") + "\n"
        }
        let result = run(["check", "--stage", "stage"], in: box)
        #expect(result.exitCode == 1)
        #expect(result.stdout.contains { $0.contains("000000000002 is not one line of the staged ledger") })
        #expect(result.stdout.contains { $0.contains("changed in more than location, cites and retired") })
        #expect(result.stdout.contains { $0.contains("the paragraph record p-1 of the outline was not written") })
        #expect(run(["commit", "--stage", "stage"], in: box).exitCode == 2)
    }

    // spec-example: write / a rewrite needs the outline approved as a whole
    @Test func `A rewrite needs the outline approved as a whole, and takes neither a record nor a heading`() throws {
        let box = try setUp(whole: false)
        let result = run(Self.prepare, in: box)
        #expect(result.exitCode == 2)
        #expect(result.stderr.first?.contains("order of sections does not stand as approved") == true)
        let other = try setUp()
        #expect(run(Self.prepare + ["--outline-paragraph", "p-1"], in: other).exitCode == 2)
        #expect(run(Self.prepare + ["--heading"], in: other).exitCode == 2)
    }

    // MARK: the first review

    @Test func `Prepare refuses a file the run writes named twice, an included file as a sidecar`() throws {
        let box = try setUp()
        try edit(box, "paper/main.tex") { $0.replacingOccurrences(of: "\\end{document}", with: "\\input{part}\n\\end{document}") }
        _ = try box.write("Part.\n", to: "paper/part.tex")
        var arguments = Self.prepare
        arguments[arguments.firstIndex(of: "paper/propositions/structure.json")!] = "paper/part.tex"
        let result = run(arguments, in: box)
        #expect(result.exitCode == 2)
        #expect(result.stderr.first?.contains("named twice") == true)
    }

    @Test func `The check reads the ledger strictly and the map against the text`() throws {
        let box = try setUp()
        #expect(run(Self.prepare, in: box).exitCode == 0)
        try rewrite(box, map: [#"{"outline": "p-1", "first_prop": "019a3c5e-7a00-7000-8000-000000000002"}"#,
                               #"{"outline": "p-2", "first_prop": "\#(Self.new)"}"#])
        try edit(box, "stage/ledger/main.jsonl") {
            $0.replacingOccurrences(of: #"{"id": "\#(Self.new)", "text": "Future studies could test a longer interval.""#,
                                    with: #"{"id": "\#(Self.new)", "text": "Future studies could test a longer interval.", "text": "Other.""#)
        }
        let result = run(["check", "--stage", "stage"], in: box)
        #expect(result.exitCode == 1)
        #expect(result.stdout.contains { $0.contains("000000000002, listed in outline-map.jsonl, does not start a paragraph") })
        #expect(result.stdout.contains { $0.contains("writes a key twice") })
    }

    @Test func `A key written twice inside a nested object of a ledger line is reported with its line`() throws {
        let box = try setUp()
        #expect(run(Self.prepare, in: box).exitCode == 0)
        try rewrite(box)
        try edit(box, "stage/ledger/main.jsonl") {
            $0.replacingOccurrences(of: #""reason": "rewritten""#, with: #""reason": "rewritten", "reason": "other""#)
        }
        let result = run(["check", "--stage", "stage"], in: box)
        #expect(result.exitCode == 1)
        #expect(result.stdout.contains { $0.hasPrefix("line ") && $0.contains("of the staged ledger writes a key twice") })
        #expect(WriteRewrite.writesAKeyTwice(try JSONValue.parse(#"{"a": [{"b": 1, "b": 2}]}"#)))
        #expect(!WriteRewrite.writesAKeyTwice(try JSONValue.parse(#"{"a": [{"b": 1}, {"b": 2}]}"#)))
    }

    @Test func `The rewrite checks read the bytes they are handed, not the file again`() throws {
        let box = try setUp()
        #expect(run(Self.prepare, in: box).exitCode == 0)
        try rewrite(box)
        let main = box.url.appendingPathComponent("stage/manuscript/main.tex")
        let ledger = try Data(contentsOf: box.url.appendingPathComponent("stage/ledger/main.jsonl"))
        let onDisk = try String(contentsOf: main, encoding: .utf8)
        // The bytes handed to the check put the new proposition mid-paragraph; the file on disk does not.
        var lines = onDisk.components(separatedBy: "\n")
        lines[28] = "Joined to the paragraph."
        let handed = lines.joined(separator: "\n")
        let reader: (URL) -> String? = { $0.lastPathComponent == "main.tex" ? handed : try? String(contentsOf: $0, encoding: .utf8) }
        let fromDisk = WriteRewrite.locations(stagedMain: main, source: .disk, ledger: ledger, mapped: [Self.new])
        let fromHanded = WriteRewrite.locations(stagedMain: main, source: TreeSource(read: reader), ledger: ledger, mapped: [Self.new])
        #expect(fromDisk.isEmpty)
        #expect(fromHanded.contains { $0.contains("does not start a paragraph") })
    }

    /// What the checks of a rewrite say after the staged files were read, before and after `swap`.
    /// `main` and `part` are what the staged main file and the file it includes hold beside their text.
    func problems(main: String = "", part: String = "", swap: (URL, Box) throws -> Void) throws -> (before: [String], after: [String]) {
        let box = try setUp()
        try edit(box, "paper/main.tex") { $0.replacingOccurrences(of: "\\end{document}", with: "\\input{part}\n\\end{document}") }
        _ = try box.write("Part.\n", to: "paper/part.tex")
        #expect(run(Self.prepare, in: box).exitCode == 0)
        try rewrite(box)
        try edit(box, "stage/manuscript/main.tex") { $0.replacingOccurrences(of: "\\end{document}", with: main + "\n\\end{document}") }
        try edit(box, "stage/manuscript/part.tex") { $0 + part + "\n" }
        _ = try box.write("Extra.\n", to: "stage/manuscript/extra.tex")
        _ = try box.write("Other text.\n\\input{extra}\n", to: "elsewhere/main.tex")
        _ = try box.write("Other text.\n\\input{extra}\n", to: "elsewhere/part.tex")
        _ = try box.write("Extra.\n", to: "elsewhere/extra.tex")
        let manifest = try WriteParagraph.manifest(box.url.appendingPathComponent("stage"))
        let payload = try WriteParagraph.load(manifest)
        let before = WriteParagraph.check(manifest, payload).problems
        try swap(box.url.appendingPathComponent("stage/manuscript"), box)
        return (before, WriteParagraph.check(manifest, payload).problems)
    }

    func link(_ staged: URL, to other: URL) throws {
        try FileManager.default.removeItem(at: staged)
        try FileManager.default.createSymbolicLink(at: staged, withDestinationURL: other)
    }

    // spec-example: write / a staged file swapped for a link after it was read
    @Test(arguments: ["manuscript/main.tex", "manuscript/part.tex", "manuscript"]) func `A staged file swapped for a link is judged by the bytes that were read`(name: String) throws {
        let other = name.replacingOccurrences(of: "manuscript", with: "elsewhere")
        let clean = try problems { try link($1.url.appendingPathComponent("stage/\(name)"), to: $1.url.appendingPathComponent(other)) }
        #expect(clean.before.isEmpty && clean.after.isEmpty, "\(clean)")
    }

    @Test func `A file the staged text adds is reported whatever the staged path has become`() throws {
        let found = ["the staged manuscript includes extra.tex, which prepare did not copy: a rewrite cannot add a file to the input tree"]
        let main = try problems(main: "\\input{extra}") { stage, box in
            _ = try box.write("Other text.\n", to: "elsewhere/main.tex")
            try link(stage.appendingPathComponent("main.tex"), to: box.url.appendingPathComponent("elsewhere/main.tex"))
        }
        #expect(main.before == found && main.after == found, "\(main)")
        let part = try problems(part: "\\input{extra}") {
            _ = try $1.write("Other text.\n", to: "elsewhere/part.tex")
            try link($0.appendingPathComponent("part.tex"), to: $1.url.appendingPathComponent("elsewhere/part.tex"))
        }
        #expect(part.before == found && part.after == found, "\(part)")
        let gone = try problems(part: "\\input{extra}") { stage, _ in try FileManager.default.removeItem(at: stage.appendingPathComponent("part.tex")) }
        #expect(gone.before == found && gone.after == found, "\(gone)")
    }

    /// What the checks of a rewrite say when the staged main file includes `part.tex` as `Part`, and the ledger
    /// and the map name a paragraph of it at `PART.tex`: at once, and after `swap`. `ignoresCase` stands for what
    /// `load` found out about the volume, so that the case is tested on every volume.
    func otherCase(ignoresCase: Bool? = nil, swap: (URL, Box) throws -> Void) throws -> (found: Bool, before: [String], after: [String]) {
        let box = try setUp()
        try edit(box, "paper/main.tex") { $0.replacingOccurrences(of: "\\end{document}", with: "\\input{part}\n\\end{document}") }
        _ = try box.write("Part.\n", to: "paper/part.tex")
        try edit(box, "paper/propositions/main.jsonl") {
            $0 + #"{"id": "p", "text": "Part.", "location": "part.tex:L1", "claim_type": "commentary", "asserts": ["x"], "cites": []}"# + "\n"
        }
        #expect(run(Self.prepare, in: box).exitCode == 0)
        try rewrite(box, map: [#"{"outline": "p-1", "first_prop": "p"}"#, #"{"outline": "p-2", "first_prop": "\#(Self.new)"}"#])
        try edit(box, "stage/manuscript/main.tex") { $0.replacingOccurrences(of: "\\input{part}", with: "\\input{Part}") }
        try edit(box, "stage/ledger/main.jsonl") { $0.replacingOccurrences(of: "part.tex:L1", with: "PART.tex:L1") }
        _ = try box.write("Other text.\n\\input{extra}\n", to: "elsewhere/part.tex")
        let manifest = try WriteParagraph.manifest(box.url.appendingPathComponent("stage"))
        var payload = try WriteParagraph.load(manifest)
        let found = payload.ignoresCase
        if let ignoresCase { payload.ignoresCase = ignoresCase }
        let before = WriteParagraph.check(manifest, payload).problems
        try swap(box.url.appendingPathComponent("stage/manuscript"), box)
        return (found, before, WriteParagraph.check(manifest, payload).problems)
    }

    // spec-example: write / a staged file included in another letter case and gone after it was read
    @Test func `A staged file included in another letter case is judged by the bytes that were read`() throws {
        let gone = try otherCase(ignoresCase: true) { stage, _ in try FileManager.default.removeItem(at: stage.appendingPathComponent("part.tex")) }
        #expect(gone.found == ReadingOrderTests.ignoresCase)
        #expect(gone.before.isEmpty && gone.after.isEmpty, "\(gone)")
        let linked = try otherCase(ignoresCase: true) { try link($0.appendingPathComponent("part.tex"), to: $1.url.appendingPathComponent("elsewhere/part.tex")) }
        #expect(linked.before.isEmpty && linked.after.isEmpty, "\(linked)")
        let directory = try otherCase(ignoresCase: true) { try link($0, to: $1.url.appendingPathComponent("elsewhere")) }
        #expect(directory.before.isEmpty && directory.after.isEmpty, "\(directory)")
    }

    @Test(.enabled(if: !ReadingOrderTests.ignoresCase)) func `On a volume that tells letter case apart another spelling is another file`() throws {
        let kept = try otherCase { _, _ in }
        #expect(!kept.found && kept.before.contains("the input tree of the staged manuscript cannot be read"), "\(kept)")
    }

    // spec-example: write / the staged ledger swapped for a link after it was read
    @Test(arguments: [("stage/ledger/main.jsonl", "../supp/supp.jsonl", [String]()), ("paper/propositions/main.jsonl", "../supp/supp.jsonl", []),
                      ("stage/ledger/main.jsonl", "../../stage/ledger/main.jsonl", ["names this ledger: write the id alone"]),
                      ("stage/ledger/main.jsonl", "main.jsonl", ["names this ledger: write the id alone"])])
    func `A ledger swapped for a link to another one after it was read does not make that one this ledger`(swapped: String, named: String, why: [String]) throws {
        let box = try setUp()
        _ = try box.write(#"{"id": "s1", "text": "Moved.", "location": "supp.tex:L1", "cites": []}"# + "\n", to: "paper/supp/supp.jsonl")
        #expect(run(Self.prepare, in: box).exitCode == 0)
        try rewrite(box)
        try edit(box, "stage/ledger/main.jsonl") {
            $0.replacingOccurrences(of: #""replaced_by": ["\#(Self.new)"]"#, with: #""replaced_by": [{"ledger": "\#(named)", "id": "s1"}]"#)
        }
        let manifest = try WriteParagraph.manifest(box.url.appendingPathComponent("stage"))
        let payload = try WriteParagraph.load(manifest)
        let expected = why.map { "\(Self.old) is replaced by \(named)#s1, which \($0)" }
        #expect(WriteParagraph.check(manifest, payload).problems == expected)
        try link(box.url.appendingPathComponent(swapped), to: box.url.appendingPathComponent("paper/supp/supp.jsonl"))
        #expect(WriteParagraph.check(manifest, payload).problems == expected)
    }

    // spec-example: write / a rewrite retires a passage moved to another document
    @Test func `A rewrite checks a replacement in another ledger from the original ledger's directory`() throws {
        let box = try setUp()
        _ = try box.write(#"{"id": "s1", "text": "Moved.", "location": "supp.tex:L1", "cites": []}"# + "\n", to: "paper/supp/supp.jsonl")
        #expect(run(Self.prepare, in: box).exitCode == 0)
        try rewrite(box)
        let other = { (id: String) in #""replaced_by": [{"ledger": "../supp/supp.jsonl", "id": "\#(id)"}]"# }
        try edit(box, "stage/ledger/main.jsonl") { $0.replacingOccurrences(of: #""replaced_by": ["\#(Self.new)"]"#, with: other("s1")) }
        #expect(run(["check", "--stage", "stage"], in: box).exitCode == 0)
        try edit(box, "stage/ledger/main.jsonl") { $0.replacingOccurrences(of: other("s1"), with: other("s9")) }
        let result = run(["check", "--stage", "stage"], in: box)
        #expect(result.exitCode == 1)
        #expect(result.stdout.contains { $0.contains("is replaced by ../supp/supp.jsonl#s9, which is no proposition of that ledger") })
    }

    @Test func `The rewrite check judges the bytes load read, though the file changes after`() throws {
        let box = try setUp()
        #expect(run(Self.prepare, in: box).exitCode == 0)
        try rewrite(box)
        let stage = box.url.appendingPathComponent("stage")
        let manifest = try WriteParagraph.manifest(stage)
        let payload = try WriteParagraph.load(manifest)
        // After load, the staged main file changes on disk so that the new proposition is mid-paragraph.
        try edit(box, "stage/manuscript/main.tex") { text in
            var lines = text.components(separatedBy: "\n")
            lines[28] = "Joined to the paragraph."
            return lines.joined(separator: "\n")
        }
        #expect(!WriteParagraph.rewriteCheck(manifest, payload).problems.contains { $0.contains("does not start a paragraph") })
        #expect(WriteParagraph.rewriteCheck(manifest, try WriteParagraph.load(manifest)).problems.contains { $0.contains("does not start a paragraph") })
    }

    /// A rewrite of a ledger in which `earlier` was retired before, replaced by the proposition this
    /// rewrite retires; the staged ledger holds the new proposition, and nothing is retired in it yet.
    func rewriteAfterAnEarlierOne() throws -> Box {
        let box = try setUp()
        try edit(box, "paper/propositions/main.jsonl") {
            $0 + #"{"id": "earlier", "text": "Gone.", "location": "main.tex:L30", "claim_type": "commentary", "asserts": ["x"], "cites": [], "#
                + #""retired": {"since": "2026-11-01", "mechanism": "removed", "match": "exact", "reason": "rewritten", "replaced_by": ["\#(Self.old)"]}}"# + "\n"
        }
        #expect(run(Self.prepare, in: box).exitCode == 0)
        try rewrite(box)
        try edit(box, "stage/ledger/main.jsonl") {
            $0.replacingOccurrences(of: #", "retired": {"since": "2026-11-21", "mechanism": "removed", "match": "exact", "reason": "rewritten", "replaced_by": ["\#(Self.new)"]}"#, with: "")
        }
        return box
    }

    // spec-example: write / a rewrite retires what replaced an earlier proposition
    @Test func `A rewrite that retires a replacement names what replaces it in the earlier retirement too`() throws {
        let box = try rewriteAfterAnEarlierOne()
        func revise(_ arguments: [String]) -> CommandResult {
            PropositionsCLI.run(["revise", arguments[0], "--jsonl", "stage/ledger/main.jsonl"] + arguments.dropFirst(), workingDirectory: box.url)
        }
        let retire = ["retire", "--retire", "\(Self.old)=\(Self.new)", "--since", "2026-11-21", "--reason", "rewritten", "--write"]
        let refused = revise(retire)
        #expect(refused.exitCode == 2 && refused.stderr.first?.hasSuffix("change what replaces it with revise repoint first") == true, "\(refused)")
        #expect(revise(["repoint", "--repoint", "earlier=\(Self.new)", "--write"]).exitCode == 0)
        #expect(revise(retire).exitCode == 0)
        #expect(revise(["check"]).exitCode == 0)
        let check = run(["check", "--stage", "stage"], in: box)
        #expect(check.exitCode == 0, "\(check)")
        #expect(run(["commit", "--stage", "stage"], in: box).exitCode == 0)
        let ledger = try String(contentsOf: box.url.appendingPathComponent("paper/propositions/main.jsonl"), encoding: .utf8)
        let earlier = try #require(ledger.components(separatedBy: "\n").first { $0.hasPrefix(#"{"id": "earlier""#) })
        #expect(earlier.hasSuffix(#""reason": "rewritten", "replaced_by": ["\#(Self.new)"]}}"#), "\(earlier)")
    }

    // spec-example: write / an earlier retirement changed in another way
    @Test(arguments: [
        (#""since": "2026-11-01""#, #""since": "2026-11-02""#, "earlier was retired, and its retirement changed in more than replaced_by"),
        (#"["OLD"]"#, #"["zz"]"#, "earlier is replaced by zz, which is no proposition of the ledger"),
        (#"["OLD"]"#, #"["earlier"]"#, "earlier is replaced by earlier, which is retired"),
        (#"["OLD"]"#, "7", "the replaced_by of earlier is not a list"),
        (#", "replaced_by": ["OLD"]"#, "", "the replaced_by of earlier was removed"),
        (#"["OLD"]"#, "[7]", #"the replaced_by of earlier holds a value that is neither an id nor {"ledger", "id"}"#),
        (#"["OLD"]"#, #"[{"ledger": "none.jsonl", "id": "s1"}]"#, "earlier is replaced by none.jsonl#s1, which is in a ledger that is not there, is no regular file or cannot be opened"),
    ])
    func `An earlier retirement changed in another way is a problem`(old: String, new: String, problem: String) throws {
        let box = try rewriteAfterAnEarlierOne()
        try edit(box, "stage/ledger/main.jsonl") { $0.replacingOccurrences(of: old.replacingOccurrences(of: "OLD", with: Self.old), with: new) }
        let result = run(["check", "--stage", "stage"], in: box)
        #expect(result.exitCode == 1)
        #expect(result.stdout.contains { $0.contains(problem) }, "\(result.stdout)")
    }

    // spec-example: write / a retirement whose replaced_by is not a list
    @Test(arguments: [#""x""#, "{}", "null", "7"])
    func `A retirement of the rewrite whose replaced_by is not a list is a problem`(value: String) throws {
        let box = try setUp()
        #expect(run(Self.prepare, in: box).exitCode == 0)
        try rewrite(box)
        try edit(box, "stage/ledger/main.jsonl") {
            $0.replacingOccurrences(of: #""replaced_by": ["\#(Self.new)"]"#, with: #""replaced_by": \#(value)"#)
        }
        let result = run(["check", "--stage", "stage"], in: box)
        #expect(result.exitCode == 1)
        #expect(result.stdout.contains { $0.contains("the replaced_by of ") && $0.contains(" is not a list") }, "\(result.stdout)")
    }

    @Test func `A malformed replacement or one naming this ledger's staged copy is a problem of the rewrite`() throws {
        let box = try setUp()
        #expect(run(Self.prepare, in: box).exitCode == 0)
        try rewrite(box)
        let replaced = #""replaced_by": ["\#(Self.new)"]"#
        for (item, why) in [(#"{"ledger": "../supp/supp.jsonl", "id": "s1", "x": 1}"#, "neither an id nor"),
                            (#"{"ledger": "../../stage/ledger/main.jsonl", "id": "\#(Self.new)"}"#, "names this ledger")] {
            try edit(box, "stage/ledger/main.jsonl") { $0.replacingOccurrences(of: replaced, with: #""replaced_by": [\#(item)]"#) }
            let result = run(["check", "--stage", "stage"], in: box)
            #expect(result.exitCode == 1)
            #expect(result.stdout.contains { $0.contains(why) }, "\(result.stdout)")
            try edit(box, "stage/ledger/main.jsonl") { $0.replacingOccurrences(of: #""replaced_by": [\#(item)]"#, with: replaced) }
        }
    }

    @Test func `A rewrite writes the trace anew and keeps the old one with a restore list`() throws {
        let box = try setUp()
        _ = try box.write(#"{"outline": "p-9", "first_prop": "x", "section": "s-z", "approval_line": 1}"# + "\n", to: "paper/outline/outline-trace.jsonl")
        #expect(run(Self.prepare, in: box).exitCode == 0)
        try rewrite(box)
        #expect(run(["commit", "--stage", "stage"], in: box).exitCode == 0)
        let trace = try String(contentsOf: box.url.appendingPathComponent("paper/outline/outline-trace.jsonl"), encoding: .utf8)
        #expect(!trace.contains("p-9"))
        #expect(try String(contentsOf: box.url.appendingPathComponent("stage/backup/trace"), encoding: .utf8).contains("p-9"))
        let restore = try String(contentsOf: box.url.appendingPathComponent("stage/backup/restore.jsonl"), encoding: .utf8)
        #expect(restore.contains(#""backup": "ledger""#) && restore.contains(#""backup": "trace""#))
    }

    @Test func `A write json that mixes the two modes is refused`() throws {
        let box = try setUp()
        #expect(run(Self.prepare, in: box).exitCode == 0)
        try rewrite(box)
        let url = box.url.appendingPathComponent("stage/write.json")
        var object = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        #expect(object.removeValue(forKey: "rewriteFiles") != nil)
        try JSONSerialization.data(withJSONObject: object).write(to: url)
        #expect(run(["commit", "--stage", "stage"], in: box).exitCode == 2)
    }

    @Test func `A proposition the map names needs a location`() throws {
        let box = try setUp()
        #expect(run(Self.prepare, in: box).exitCode == 0)
        try rewrite(box)
        try edit(box, "stage/ledger/main.jsonl") { text in
            text.components(separatedBy: "\n").map { line in
                line.contains(#""id": "019a3c5e-7a00-7000-8000-000000000001""#) ? line.replacingOccurrences(of: #""location": "main.tex:L"#, with: #""location": "nowhere:X"#) : line
            }.joined(separator: "\n")
        }
        let check = run(["check", "--stage", "stage"], in: box)
        #expect(check.exitCode == 1)
        #expect(check.stdout.contains { $0.contains("019a3c5e-7a00-7000-8000-000000000001, listed in outline-map.jsonl, has no location that can be read") }, "\(check.stdout)")
    }
}
