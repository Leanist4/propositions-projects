import Foundation
import Testing
@testable import PropositionsKit

/// `propositions outline edit`: the records of an outline written by the tool from plain text (issue 281).
struct OutlineEditTests {
    typealias Box = LedgerOrderTests.Box

    // Written with other spacing than the tool's, so that a line written again shows.
    static let sections = [
        #"{"id":"s-a","heading":"A","says":"Section A says this."}"#,
        #"{"id":"s-a1","heading":"A1","says":"Under A.","parent":"s-a"}"#,
        #"{"id":"s-b","heading":"B","says":"Section B says that."}"#,
    ]
    static let paragraphs = [
        #"{"id":"p-1","section":"s-a","n":1.50,"points":[{"id":"p-1.1","text":"One."},{"id":"p-1.2","text":"Two."}]}"#,
        #"{"id":"p-2","section":"s-a1","points":[{"id":"p-2.1","text":"Three."}],"from":[{"file":"m.tex","label":"a"}]}"#,
        #"{"id":"p-3","section":"s-b","points":[{"id":"p-3.1","text":"Four."}],"note":"n"}"#,
    ]

    static func box(approvals: String? = nil, choices: String? = nil) throws -> Box {
        let box = try Box()
        _ = try OutlineToolTests.write(sections, paragraphs, to: box)
        if let approvals { _ = try box.write(approvals, to: "o/outline-approvals.jsonl") }
        if let choices { _ = try box.write(choices, to: "o/outline-choices.jsonl") }
        try FileManager.default.createDirectory(at: box.url.appendingPathComponent("stage"), withIntermediateDirectories: true)
        return box
    }

    static func run(_ changes: String, in box: Box, _ options: [String] = ["--backup=stage", "--write"]) throws -> CommandResult {
        _ = try box.write(changes, to: "stage/changes.txt")
        return PropositionsCLI.run(["outline", "edit", "--changes=stage/changes.txt"] + options + ["--", "o"], workingDirectory: box.url)
    }

    static func text(_ name: String, _ box: Box) -> String? {
        FileManager.default.contents(atPath: box.url.appendingPathComponent("o/outline-\(name).jsonl").path).map { String(decoding: $0, as: UTF8.self) }
    }

    static func files(_ box: Box) -> [String?] { ["sections", "paragraphs", "choices", "approvals"].map { text($0, box) } }

    static func lines(_ name: String, _ box: Box) -> [String] { (text(name, box) ?? "").split(separator: "\n").map(String.init) }

    static func ids(_ name: String, _ box: Box) throws -> [String] {
        try lines(name, box).map { line in
            let record = try JSONValue.parse(line)
            return ([record["id"]] + (record["points"]?.array ?? []).map { $0["id"] }).map { $0?.string ?? "?" }.joined(separator: " ")
        }
    }

    // spec-example: article-outline / the words of a record written by the tool
    @Test(arguments: [
        #"The slope $\beta$ is "small" in every panel."#, #"G\"odel, Erd\H{o}s and \'etale"#, #"First \\ second \\[2pt] third"#,
        #"\frac{1}{2}\nu\ref{x}\text{y}\/ and \u00e9"#, "一句話 = 「引號」 := {\"a\": 1}", #"@change is no change here"#, #"Ends with a backslash \"#,
    ])
    func `The words of a record written by the tool`(words: String) throws {
        let box = try Self.box()
        let done = try Self.run("@change point p-1.2\ntext = \(words)\n@change section s-b\n  says =   \(words)  \n", in: box)
        #expect(done.exitCode == 0 && done.stdout.last == "ok outline edit: written", "\(done)")
        #expect(try JSONValue.parse(Self.lines("paragraphs", box)[0])["points"]?.array?[1]["text"]?.string == words)
        #expect(try JSONValue.parse(Self.lines("sections", box)[2])["says"]?.string == words)
        // The lines no change names keep their bytes, and a number the way it was written.
        #expect(Self.lines("sections", box).prefix(2) == Self.sections.prefix(2))
        #expect(Self.lines("paragraphs", box).suffix(2) == Self.paragraphs.suffix(2))
        #expect(Self.lines("paragraphs", box)[0].contains(#""n": 1.50"#))
        #expect(PropositionsCLI.run(["outline", "check", "o"], workingDirectory: box.url).exitCode == 0)
    }

    // spec-example: article-outline / records added, moved and removed
    @Test(arguments: [
        ("@add paragraph p-4 after p-2\n@add point p-4.1 in p-4\ntext = T.", ["s-a", "s-a1", "s-b"], ["p-1 p-1.1 p-1.2", "p-2 p-2.1", "p-4 p-4.1", "p-3 p-3.1"]),
        ("@add paragraph p-4 before p-2\n@add point p-4.1 in p-4\ntext = T.", ["s-a", "s-a1", "s-b"], ["p-1 p-1.1 p-1.2", "p-4 p-4.1", "p-2 p-2.1", "p-3 p-3.1"]),
        ("@add point p-1.3 before p-1.2\ntext = T.", ["s-a", "s-a1", "s-b"], ["p-1 p-1.1 p-1.3 p-1.2", "p-2 p-2.1", "p-3 p-3.1"]),
        ("@move point p-1.1 after p-3.1", ["s-a", "s-a1", "s-b"], ["p-1 p-1.2", "p-2 p-2.1", "p-3 p-3.1 p-1.1"]),
        ("@move paragraph p-3 in s-a", ["s-a", "s-a1", "s-b"], ["p-1 p-1.1 p-1.2", "p-3 p-3.1", "p-2 p-2.1"]),
        ("@move paragraph p-1 in s-b", ["s-a", "s-a1", "s-b"], ["p-2 p-2.1", "p-3 p-3.1", "p-1 p-1.1 p-1.2"]),
        // The section under it and the records of both go along.
        ("@move section s-a after s-b", ["s-b", "s-a", "s-a1"], ["p-3 p-3.1", "p-1 p-1.1 p-1.2", "p-2 p-2.1"]),
        ("@move section s-b before s-a", ["s-b", "s-a", "s-a1"], ["p-3 p-3.1", "p-1 p-1.1 p-1.2", "p-2 p-2.1"]),
        // After a section means after the sections under it.
        ("@add section s-c after s-a\nheading = C\nsays = C.\n@add paragraph p-4 in s-c\n@add point p-4.1 in p-4\ntext = T.",
         ["s-a", "s-a1", "s-c", "s-b"], ["p-1 p-1.1 p-1.2", "p-2 p-2.1", "p-4 p-4.1", "p-3 p-3.1"]),
        ("@add section s-c\nheading = C\nsays = C.", ["s-a", "s-a1", "s-b", "s-c"], ["p-1 p-1.1 p-1.2", "p-2 p-2.1", "p-3 p-3.1"]),
        ("@remove point p-1.1\n@remove paragraph p-3\n@remove section s-b", ["s-a", "s-a1"], ["p-1 p-1.2", "p-2 p-2.1"]),
    ])
    func `Records added, moved and removed`(changes: String, sections: [String], paragraphs: [String]) throws {
        let box = try Self.box()
        let before = Self.files(box)
        let dry = try Self.run(changes, in: box, [])
        #expect(dry.exitCode == 1 && dry.stdout.last == "a dry run: nothing was written")
        #expect(Self.files(box) == before)
        let done = try Self.run(changes, in: box)
        #expect(done.exitCode == 0, "\(done)")
        #expect(try Self.ids("sections", box) == sections)
        #expect(try Self.ids("paragraphs", box) == paragraphs)
        // What moved whole is the line it was.
        for line in Self.paragraphs where !changes.contains(try JSONValue.parse(line)["id"]!.string!) && !changes.contains("point p-") {
            #expect(Self.lines("paragraphs", box).contains(line))
        }
        #expect(PropositionsCLI.run(["outline", "check", "o"], workingDirectory: box.url).exitCode == 0)
    }

    @Test func `Keys and lists`() throws {
        let box = try Self.box()
        let done = try Self.run("""
            @change paragraph p-2
            from[2].file = m.tex
            from[2].starts = Some \\emph{words}
            delete from[1].label
            from[1].starts = Others
            uses := ["p-1.1"]
            carry := true
            edits = one sentence is gone
            @change paragraph p-3
            delete note
            dropped = Said in A.
            """, in: box)
        #expect(done.exitCode == 0, "\(done)")
        let record = try JSONValue.parse(Self.lines("paragraphs", box)[1])
        #expect(record == (try JSONValue.parse(#"{"id":"p-2","section":"s-a1","points":[{"id":"p-2.1","text":"Three."}],"from":[{"file":"m.tex","starts":"Others"},{"file":"m.tex","starts":"Some \\emph{words}"}],"uses":["p-1.1"],"carry":true,"edits":"one sentence is gone"}"#)))
        let left = try JSONValue.parse(Self.lines("paragraphs", box)[2])
        #expect(!left.has("note") && left["dropped"]?.string == "Said in A.")
        #expect(try Self.run("@change paragraph p-3\ndropped = Said in A.", in: box) == CommandResult(stdout: ["ok outline edit: nothing to change"], exitCode: 0))
    }

    // spec-example: article-outline / changes that are refused
    @Test(arguments: [
        ("text = T.", "line 1 of the changes: the file has to begin with"),
        ("\n\n", "holds no change"),
        ("@rename paragraph p-1", "`@rename` is not one of"),
        ("@change sentence p-1", "not `@add`"),
        ("@add paragraph p-4", "say where"),
        ("@move section s-b in s-a", "what it is under is its `parent`"),
        ("@change paragraph p-9\nnote = x", "line 1 of the changes: no paragraph has the id \"p-9\""),
        ("@change paragraph p-1\nnote", "line 2 of the changes: not `key = text`"),
        ("@change paragraph p-1\nnote =", "no value"),
        ("@change paragraph p-1\nuses := [p-2]", "is not JSON"),
        ("@change paragraph p-2\nfrom := [{\"file\":\"m.tex\",\"label\":\"a\",\"label\":\"b\"}]", "holds the key \"label\" twice in one object"),
        // A sentence broken over two lines, a key with a typing error, and a key given twice.
        ("@change point p-1.1\ntext = The estimator is consistent when\nn = 2m holds.", "line 3 of the changes: \"n\" is no key the format has for a point"),
        ("@change point p-1.1\ntext = The estimator is consistent when\nthe sample grows.", "a text is one line"),
        ("@add point p-1.3 in p-1\ntetx = T.", "\"tetx\" is no key the format has for a point"),
        ("@change point p-1.1\ntext = One.\ntext = Two.", "line 3 of the changes: line 2 of the same change sets this"),
        ("@change paragraph p-2\nfrom[1].starts = W\nfrom := [{\"file\":\"m.tex\",\"label\":\"a\"}]", "or something in it, already"),
        // After an entry is taken out, a number no longer says which one is meant.
        ("@change paragraph p-2\ndelete from[1]\ndelete from[2]", "line 3 of the changes: line 2 took an entry out of this list"),
        ("@change paragraph p-2\nfrom[2].file = m.tex\nfrom[2].label = b\ndelete from[1]\nfrom[1].starts = W", "line 5 of the changes: line 4 took an entry out of this list"),
        ("@change paragraph p-1\nid = p-9", "an id does not change"),
        ("@change paragraph p-1\nsection = s-b", "`@move paragraph p-1 in`"),
        ("@change paragraph p-1\npoints[1].text = T.", "a point has a change of its own"),
        ("@change paragraph p-1\ndelete note", "nothing at that key"),
        ("@change paragraph p-2\nfrom[3].file = m.tex", "the list has 1 entries; a new one takes the number 2"),
        ("@move section s-a after s-a1", "or one under it"),
        ("@move paragraph p-1 in s-b\nnote = x", "no line stands under"),
        // Ids: one of a record, one only an approval holds, one a change of the same file took out.
        ("@add point p-2.1 in p-1\ntext = T.", "is in use, or was in an approval"),
        ("@add paragraph p-old in s-a", "is in use, or was in an approval"),
        ("@remove paragraph p-3\n@add paragraph p-3 in s-b", "is in use, or was in an approval"),
        // What the check reports.
        ("@remove section s-a", "does not pass outline check"),
        ("@remove point p-3.1", "points is not a list of one or more points"),
        ("@change paragraph p-1\nuses := [\"p-3\"]", "which is not a record or a point on an earlier line"),
    ])
    func `Changes that are refused`(changes: String, message: String) throws {
        let approval = #"{"approved_at":"2026-12-25T10:00:00+08:00","statement":"Yes.","sections":[{"section":{"id":"s-a","heading":"A","says":"S."},"paragraphs":[{"id":"p-old","section":"s-a","points":[{"id":"p-old.1","text":"T."}]}]}]}"#
        let box = try Self.box(approvals: approval + "\n")
        let before = Self.files(box)
        let refused = try Self.run(changes, in: box)
        #expect(refused.exitCode == 2 && refused.stdout.isEmpty)
        #expect(refused.stderr.joined(separator: "\n").contains(message), "\(refused.stderr)")
        #expect(refused.stderr.joined(separator: "\n").contains("nothing was written"))
        #expect(Self.files(box) == before)
        #expect(try FileManager.default.contentsOfDirectory(atPath: box.url.appendingPathComponent("stage").path) == ["changes.txt"])
    }

    /// The keys the tool takes for a new record are those of the tables of `docs/OUTLINE.md`.
    @Test func `The keys of the format`() throws {
        let text = try String(contentsOf: repositoryRoot.appendingPathComponent("plugins/propositions/docs/OUTLINE.md"), encoding: .utf8)
        for (kind, start) in [(OutlineEdit.Kind.section, "Each line of `outline-sections.jsonl` is a section record."), (.paragraph, "Each line of `outline-paragraphs.jsonl` is a paragraph record."),
                              (.point, "\nA point is an object.\n"), (.choice, "Each line is a **group**:")] {
            let after = try #require(text.range(of: start))
            let table = text[after.upperBound...].split(separator: "\n", omittingEmptySubsequences: true)
                .drop(while: { !$0.hasPrefix("| Key |") }).dropFirst(2).prefix(while: { $0.hasPrefix("|") })
            #expect(Set(table.map { String($0.split(separator: "`")[1]) }) == kind.keys, "\(kind)")
        }
    }

    @Test func `A key of the author's own, on a record that has it`() throws {
        let box = try Self.box()
        #expect(try Self.run("@change paragraph p-1\nn := 2", in: box).exitCode == 0)
        #expect(try JSONValue.parse(Self.lines("paragraphs", box)[0])["n"] == JSONValue.parse("2"))
        // The entries that are left are counted again in a second change of the record.
        #expect(try Self.run("@change paragraph p-2\nfrom[2].file = m.tex\nfrom[2].label = b\ndelete from[1]\n@change paragraph p-2\nfrom[1].label = c", in: box).exitCode == 0)
        #expect(try JSONValue.parse(Self.lines("paragraphs", box)[1])["from"] == JSONValue.parse(#"[{"file":"m.tex","label":"c"}]"#))
    }

    // spec-example: article-outline / records the tool does not write again
    @Test func `Records the tool does not write again`() throws {
        let twice = #"{"id":"p-1","section":"s-a","note":"the first","points":[{"id":"p-1.1","text":"One."}],"note":"the second"}"#
        let noList = #"{"id":"p-1","section":"s-a","points":{"id":"p-1.1","text":"One."}}"#
        for (line, changes, message) in [
            (twice, "@change paragraph p-1\ndropped = No.", "the record \"p-1\" holds the key \"note\" twice"), (twice, "@change point p-1.1\ntext = T.", "holds the key \"note\" twice"),
            (twice, "@move paragraph p-1 in s-b", "holds the key \"note\" twice"), (noList, "@add point p-1.2 in p-1\ntext = T.", "is not a list"),
        ] {
            let box = try Self.box()
            _ = try OutlineToolTests.write(Self.sections, [line] + Self.paragraphs.dropFirst(), to: box)
            let before = Self.files(box), refused = try Self.run(changes, in: box)
            #expect(refused.exitCode == 2 && refused.stderr.first?.contains(message) == true && refused.stderr.first?.contains("nothing was written") == true, "\(refused)")
            #expect(Self.files(box) == before)
        }
    }

    // spec-example: article-outline / an approvals file that cannot be read
    @Test func `An approvals file that cannot be read`() throws {
        let box = try Self.box(approvals: "{\"approved_at\":\n")
        let refused = try Self.run("@add point p-1.3 in p-1\ntext = T.", in: box)
        #expect(refused.exitCode == 2 && refused.stderr.first?.contains("the ids in use are not known") == true, "\(refused)")
        #expect(try Self.run("@change point p-1.1\ntext = T.", in: box).exitCode == 0)
        #expect(Self.text("approvals", box) == "{\"approved_at\":\n")
    }

    @Test func `Line ends, and a file of choices without a group`() throws {
        let box = try Self.box(choices: "\n")
        _ = try box.write(Self.sections.map { $0 + "\r\n" }.joined(), to: "o/outline-sections.jsonl")
        #expect(try Self.run("@add section s-c\nheading = C\nsays = C.\nparent = s-a", in: box).exitCode == 0)
        let written = Data((Self.text("sections", box) ?? "").utf8)
        #expect(written.filter { $0 == 0x0A }.count == 4 && written.filter { $0 == 0x0D }.count == 4)
        #expect(Self.text("choices", box) == "\n")
        // Without a place a section goes last, also one with a parent.
        let last = try #require(Self.text("sections", box)?.split(separator: "\r\n").last.map(String.init))
        #expect(try JSONValue.parse(last)["id"]?.string == "s-c")
    }

    @Test func `A file that changed after it was read`() throws {
        let box = try Self.box(), place = box.url.appendingPathComponent("o")
        let names = [Outline.sectionFile, Outline.paragraphFile, Outline.choiceFile]
        var held: [String: LedgerOrder.Snapshot] = [:]
        for name in names { held[name] = LedgerOrder.read(place.appendingPathComponent(name)) }
        #expect(OutlineRun.changed(names, since: held, in: place) == nil)
        _ = try box.write("", to: "o/outline-choices.jsonl")
        #expect(OutlineRun.changed(names, since: held, in: place) == Outline.choiceFile)
        _ = try box.write(Self.paragraphs[0] + "\n", to: "o/outline-paragraphs.jsonl")
        #expect(OutlineRun.changed(names, since: held, in: place) == Outline.paragraphFile)
    }

    // spec-example: article-outline / the copies kept before an edit
    @Test func `The copies kept before an edit`() throws {
        let box = try Self.box()
        let first = Self.files(box)
        let change = "@change point p-1.1\ntext = Once.\n@add choice g-1\noptions := [[\"p-1\"], [\"p-3\"]]"
        #expect(try Self.run(change, in: box, ["--write"]).stderr.first?.contains("--write needs --backup") == true)
        #expect(try Self.run(change, in: box, ["--write", "--backup=o"]).exitCode == 2)
        #expect(Self.files(box) == first)
        #expect(try Self.run(change, in: box).exitCode == 0)
        let second = Self.files(box)
        #expect(second[2] == "{\"id\": \"g-1\", \"options\": [[\"p-1\"], [\"p-3\"]]}\n")
        let chosen = try Self.run("@change choice g-1\nchosen := 2", in: box)
        #expect(chosen.stdout.first == "group of choices \"g-1\": changed" && chosen.stdout.contains { $0.hasSuffix("/stage/before-edit-2") }, "\(chosen)")
        // The last group gone, the file of choices goes with it.
        #expect(try Self.run("@remove choice g-1", in: box).exitCode == 0)
        #expect(Self.files(box)[2] == nil)

        // The block of the shared file that takes an edit back: the second one, and then the first.
        let block = try #require(OutlineSkill.fencedBlocks(try OutlineSkill.sharedText()).first { $0.hasPrefix("B=\"$STAGE/before-edit-1\"") })
        let begin = OutlineActionCommands.names(box.url.appendingPathComponent("o")) + "STAGE='\(box.url.appendingPathComponent("stage").path)'\n"
        #expect(OutlineActionCommands.run(begin + block.replacingOccurrences(of: "edit-1", with: "edit-2"), in: box.url).out == ["ok the edit is taken back"])
        #expect(Self.files(box) == second)
        #expect(OutlineActionCommands.run(begin + block, in: box.url).out == ["ok the edit is taken back"])
        #expect(Self.files(box) == first)
    }

    // spec-example: article-outline / a new outline from a file of changes
    @Test func `A new outline from a file of changes`() throws {
        let box = try Box()
        for name in ["o", "stage"] { try FileManager.default.createDirectory(at: box.url.appendingPathComponent(name), withIntermediateDirectories: true) }
        let whole = "@add section s-a\nheading = A\nsays = A says $\\nu$.\n@add paragraph p-1 in s-a\nfrom[1].file = m.tex\nfrom[1].starts = \\begin{proof}\n@add point p-1.1 in p-1\ntext = T.\n"
        #expect(try Self.run(whole, in: box).exitCode == 2, "without --new there is no outline to change")
        #expect(try Self.run(whole.replacingOccurrences(of: "says =", with: "said ="), in: box, ["--new", "--write"]).exitCode == 2)
        #expect(Self.files(box) == [nil, nil, nil, nil])
        #expect(try Self.run(whole, in: box, ["--new", "--write"]).stdout.last == "ok outline edit: written")
        #expect(Self.lines("sections", box) == [#"{"id": "s-a", "heading": "A", "says": "A says $\\nu$."}"#])
        #expect(Self.lines("paragraphs", box) == [#"{"id": "p-1", "section": "s-a", "from": [{"file": "m.tex", "starts": "\\begin{proof}"}], "points": [{"id": "p-1.1", "text": "T."}]}"#])
        #expect(try Self.run(whole, in: box, ["--new", "--write"]).stderr.first?.contains("outline-sections.jsonl is there") == true)

        let sectionsOnly = try Box()
        try FileManager.default.createDirectory(at: sectionsOnly.url.appendingPathComponent("o"), withIntermediateDirectories: true)
        let empty = try Self.run("@add section s-a\nheading = A\nsays = S.", in: sectionsOnly, ["--new", "--write"])
        #expect(empty.stdout.suffix(2) == ["EMPTY: the paragraph file holds no record", "ok outline edit: written"])
        #expect(Self.text("paragraphs", sectionsOnly) == "")
    }

    @Test func `A file that is a link, or a line that is not a record, stops it`() throws {
        let box = try Self.box()
        let paragraphs = box.url.appendingPathComponent("o/outline-paragraphs.jsonl")
        _ = try box.write(Self.paragraphs.joined(separator: "\n") + "\n[1]\n", to: "o/outline-paragraphs.jsonl")
        #expect(try Self.run("@change section s-a\nsays = S.", in: box).stderr.first?.contains("line 4 is not a JSON object") == true)
        try FileManager.default.moveItem(at: paragraphs, to: box.url.appendingPathComponent("elsewhere.jsonl"))
        try FileManager.default.createSymbolicLink(at: paragraphs, withDestinationURL: box.url.appendingPathComponent("elsewhere.jsonl"))
        #expect(try Self.run("@change section s-a\nsays = S.", in: box).stderr.first?.contains("cannot read outline-paragraphs.jsonl") == true)
    }

    /// The example of the shared file, on an outline that has the records it names, by the blocks that
    /// call the tool there.
    @Test func `The example and the calls of the shared file`() throws {
        let blocks = OutlineSkill.fencedBlocks(try OutlineSkill.sharedText())
        let example = try #require(blocks.first { $0.hasPrefix("@add paragraph p-7 after p-6") })
        let box = try Box()
        func paragraph(_ id: String, _ section: String, _ extra: String = "") -> String { OutlineToolTests.paragraph(id, extra).replacingOccurrences(of: "s-a", with: section) }
        _ = try OutlineToolTests.write(["s-results", "s-method"].map { OutlineToolTests.section.replacingOccurrences(of: "s-a", with: $0) },
            [#"{"id":"p-2","section":"s-results","points":[{"id":"p-2.1","text":"A."},{"id":"p-2.4","text":"B."}]}"#, paragraph("p-3", "s-results", #","note":"n""#), paragraph("p-6", "s-method")], to: box)
        try FileManager.default.createDirectory(at: box.url.appendingPathComponent("stage"), withIntermediateDirectories: true)
        _ = try box.write(example, to: "stage/changes.txt")
        func arguments(_ block: String) throws -> [String] {
            let call = try #require(block.split(separator: "\n").last { $0.hasPrefix("\"${CLI[@]}\" outline edit") })
            return call.split(separator: " ").dropFirst().map {
                $0.replacingOccurrences(of: "\"", with: "").replacingOccurrences(of: "$STAGE", with: "stage").replacingOccurrences(of: "$O", with: "o")
            }
        }
        let calls = blocks.filter { $0.contains("outline edit") }
        #expect(calls.count == 2)
        let done = PropositionsCLI.run(try arguments(calls[0]), workingDirectory: box.url)
        #expect(done.exitCode == 0, "\(done)")
        #expect(try Self.ids("paragraphs", box) == ["p-6 p-6.1", "p-7 p-7.1", "p-2 p-2.1", "p-3 p-3.1"])
        _ = try box.write("@add section s-x\nheading = X\nsays = S.", to: "stage/changes.txt")
        #expect(PropositionsCLI.run(try arguments(calls[1]), workingDirectory: box.url).exitCode == 0)
        #expect(FileManager.default.fileExists(atPath: box.url.appendingPathComponent("stage/outline-sections.jsonl").path))
    }
}
