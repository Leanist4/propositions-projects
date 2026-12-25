import Foundation
import Testing
@testable import PropositionsKit

/// The commands that stand for the blocks of the shared file (issue 282): both are run on the same
/// repositories and outlines, and give the same answers.
struct OutlineActionsTests {
    typealias Box = LedgerOrderTests.Box

    static let git = "git -c user.name=t -c user.email=t@example.com -c protocol.file.allow=always "

    /// A repository with a paper, two other ledgers, files git ignores, and a submodule that holds a
    /// paper of its own; and beside it a directory in no repository.
    struct Place {
        let box: Box
        /// As the system names it, which is how the commands print it.
        let top: String

        init() throws {
            box = try Box()
            _ = try box.write("Sub.\n", to: "module/paper/main.tex")
            _ = try box.write("Text.\n", to: "outer/paper/main.tex")
            _ = try box.write("More.\n", to: "outer/paper/Part.TEX")
            _ = try box.write("Made.\n", to: "outer/paper/gen.tex")
            _ = try box.write("gen.tex\nbuilt/\n", to: "outer/.gitignore")
            _ = try box.write("Made.\n", to: "outer/built/x.tex")
            _ = try box.write("Other.\n", to: "outer/other/main.tex")
            _ = try box.write(#"{"source":{"file":"paper/main.tex"}}"#, to: "outer/paper/propositions/_meta.json")
            _ = try box.write(#"{"source":{"file":"other/main.tex"}}"#, to: "outer/other/_meta.json")
            _ = try box.write(#"{"source":{"file":"main.tex"},"extra":01}"#, to: "outer/bad/_meta.json")
            _ = try box.write(#"{"title":"no source"}"#, to: "outer/none/_meta.json")
            _ = try box.write(#"{"source":{"file":"../../outside.tex"}}"#, to: "outer/away/_meta.json")
            _ = try box.write("Outside.\n", to: "outside.tex")
            let made = OutlineActionCommands.run("""
                set -e; cd module; \(OutlineActionsTests.git) init -q; \(OutlineActionsTests.git) add -A; \(OutlineActionsTests.git) commit -qm a
                cd ../outer; \(OutlineActionsTests.git) init -q; \(OutlineActionsTests.git) submodule --quiet add ../module sub >/dev/null; \(OutlineActionsTests.git) add -A; \(OutlineActionsTests.git) commit -qm a
                ln -s main.tex paper/link.tex; ln -s ../paper other/way; echo done
                """, in: box.url)
            #expect(made.out == ["done"], "the repositories could not be made: \(made)")
            top = try #require(OutlinePaths.real(box.url.path))
        }

        var outer: String { top + "/outer" }
    }

    /// The first block of the shared file that begins with one of `starts`, with the values its first
    /// lines name filled in.
    static func block(_ starts: String, _ marker: String, _ values: [String: String]) throws -> String {
        var code = try #require(OutlineSkill.fencedBlocks(try OutlineSkill.sharedText()).first { $0.hasPrefix(starts) && $0.contains(marker) && !$0.contains("${CLI") })
        for (name, value) in values {
            code = code.replacing(try Regex("\(name)='<[^']*>'"), with: "\(name)='\(value)'")
        }
        return code
    }

    static func own(_ starts: String, _ marker: String, _ values: [String: String], in box: Box) throws -> [String] {
        OutlineActionCommands.run(try block(starts, marker, values), in: box.url).out
    }

    static func tool(_ arguments: [String], in box: Box) -> CommandResult {
        PropositionsCLI.run(["outline"] + arguments, workingDirectory: box.url)
    }

    /// The value of `NAME=` in the output.
    static func value(_ name: String, _ out: [String]) -> String? { out.first { $0.hasPrefix(name + "=") }.map { String($0.dropFirst(name.count + 1)) } }

    static func stopped(_ out: [String]) -> Bool { out.contains { $0.hasPrefix("STOP ") } && !out.contains { $0.hasPrefix("ok ") && $0 != "ok tools" } }

    static func stage(_ root: String, _ place: Place) throws -> String { try OutlinePaths.makeStage(root: root, temporary: place.top) }

    // spec-example: article-outline / the paths, by the blocks and by the tool
    @Test func `The first command`() throws {
        guard OutlineActionCommands.available else { return }
        let place = try Place()
        for (directory, root) in [("outer/paper", "outer"), ("outer/other/way", "outer"), ("outer/sub/paper", "outer"), ("module/paper", "module"), ("outer/nowhere", nil), ("", nil)] {
            let path = place.top + "/" + directory
            let own = try Self.own("DIR=", "mktemp", ["DIR": path], in: place.box), tool = Self.tool(["begin", "--", path], in: place.box)
            #expect(Self.value("ROOT", own) == root.map { place.top + "/" + $0 }, "\(own)")
            #expect(Self.value("ROOT", tool.stdout) == Self.value("ROOT", own), "\(tool)")
            #expect((tool.exitCode == 0) == (root != nil) && Self.stopped(tool.stdout) == Self.stopped(own))
            for out in [own, tool.stdout] {
                guard let stage = Self.value("STAGE", out) else { continue }
                #expect(FileManager.default.contents(atPath: stage + "/root.txt") == Data((Self.value("ROOT", out)! + "\n").utf8))
                #expect(((try FileManager.default.attributesOfItem(atPath: stage))[.posixPermissions] as? Int) == 0o700)
                try FileManager.default.removeItem(atPath: stage)
            }
        }
        #expect(Self.tool(["begin", "paper"], in: place.box).stdout == ["STOP the directory does not begin with /"])
        // A temporary directory inside the repository, and one that is not there.
        #expect(OutlineActions.begin(directory: place.outer, temporary: place.outer + "/paper").stdout == ["STOP the temporary directory of this machine is inside the repository"])
        #expect(OutlineActions.begin(directory: place.outer, temporary: place.outer + "/no").stdout == ["STOP the temporary directory of this machine cannot be entered"])
    }

    @Test func `Git that is missing, too old, or refuses to answer`() throws {
        let box = try Box(), directory = try #require(OutlinePaths.real(box.url.path))
        // Nothing was asked, so this is no answer such as "git does not list the file".
        #expect(throws: OutlinePaths.Stop("missing git")) { try OutlinePaths.git(directory, ["version"], program: "git-that-is-not-there") }
        for (version, knows) in [("git version 2.38.0", true), ("git version 2.39.5 (Apple Git-154)", true), ("git version 3.0", true), ("git version 2.37.9", false), ("git version 1.99.1", false), ("", false)] {
            #expect(OutlinePaths.knowsBareRepository(version) == knows, "\(version)")
        }
        // What git says itself is passed on: here, a directory laid out like a repository.
        let made = OutlineActionCommands.run("git init -q --bare bare && touch said.txt && echo done", in: box.url)
        #expect(made.out == ["done"])
        let said = box.url.appendingPathComponent("said.txt"), errors = try FileHandle(forWritingTo: said)
        #expect(throws: OutlinePaths.Stop.self) { try OutlinePaths.outermost(directory + "/bare", errors: errors) }
        try errors.close()
        #expect(try String(contentsOf: said, encoding: .utf8).contains("bareRepository"))
    }

    @Test func `Many questions to git leave no file open`() throws {
        let box = try Box(), directory = try #require(OutlinePaths.real(box.url.path))
        func open() -> Int { (0..<4096).filter { fcntl($0, F_GETFD) != -1 }.count }
        let before = open()
        for _ in 0..<300 { #expect(try OutlinePaths.git(directory, ["version"]) != nil) }
        // Other tests run at the same time and have files of their own open.
        #expect(open() < before + 150)
    }

    @Test func `A new file is written whole or not at all`() throws {
        let box = try Box(), path = try #require(OutlinePaths.real(box.url.path)) + "/new.jsonl"
        try OutlinePaths.create(Data("one\n".utf8), at: path)
        #expect(throws: OutlinePaths.Stop("a file of that name is there")) { try OutlinePaths.create(Data("two\n".utf8), at: path) }
        #expect(throws: OutlinePaths.Stop.self) { try OutlinePaths.create(Data("three\n".utf8), at: box.url.path + "/no/new.jsonl") }
        #expect(FileManager.default.contents(atPath: path) == Data("one\n".utf8))
        // Nothing else is left, and the file has the permissions any new file gets.
        #expect(try FileManager.default.contentsOfDirectory(atPath: box.url.path) == ["new.jsonl"])
        #expect(((try FileManager.default.attributesOfItem(atPath: path))[.posixPermissions] as? Int) != 0o600)
        #expect(!OutlinePaths.same("/caf\u{e9}", "/cafe\u{301}") && OutlinePaths.same("/a", "/a") && !OutlinePaths.same(nil, "/a"))
    }

    @Test func `The manuscript check`() throws {
        guard OutlineActionCommands.available else { return }
        let place = try Place(), stage = try Self.stage(place.outer, place)
        _ = try place.box.write("x\n", to: "outer/.git/x.tex")
        _ = try place.box.write("x\n", to: "outer/paper/new\u{2028}.tex")
        for (file, name) in [("paper/main.tex", "paper/main.tex"), ("paper/../paper/main.tex", "paper/main.tex"), ("other/way/main.tex", "paper/main.tex"), ("sub/paper/main.tex", "sub/paper/main.tex"),
                             ("paper/link.tex", nil), ("paper/gen.tex", nil), ("built/x.tex", nil), ("paper", nil), ("paper/no.tex", nil), ("../outside.tex", nil), (".git/x.tex", nil), ("paper/new\u{2028}.tex", nil)] {
            let path = place.outer + "/" + file
            let own = try Self.own("ROOT=", "NAME=%s", ["ROOT": place.outer, "STAGE": stage, "M": path], in: place.box)
            let tool = Self.tool(["manuscript", "--root=\(place.outer)", "--stage=\(stage)", "--", path], in: place.box)
            #expect(Self.value("NAME", own) == name, "\(file): \(own)")
            #expect(name == nil ? Self.stopped(own) && Self.stopped(tool.stdout) && tool.exitCode == 2 : tool.stdout == own, "\(file): \(tool)")
        }
        let wrong = Self.tool(["manuscript", "--root=\(place.top)", "--stage=\(stage)", "--", place.outer + "/paper/main.tex"], in: place.box)
        #expect(Self.stopped(wrong.stdout))
    }

    @Test func `The ledgers and the manuscript each is for`() throws {
        guard OutlineActionCommands.available else { return }
        let place = try Place(), stage = try Self.stage(place.outer, place), main = place.outer + "/paper/main.tex"
        _ = try place.box.write("", to: "outer/other/outline-sections.jsonl")
        // Characters that turn the direction of text or break a line, in the name a ledger gives (issue 89).
        _ = try place.box.write("{\"source\":{\"file\":\"paper/\u{202E}xet.niam\u{2066}\u{2028}\u{85}é\\u202c\\u007f\"}}", to: "outer/turned/_meta.json")
        let listed = try Self.own("ROOT=", "meta-all.txt", ["ROOT": place.outer, "STAGE": stage], in: place.box)
        var own = Set(listed.filter { $0.hasPrefix("not one ledger\t") || $0.hasPrefix("outline file\t") })
        for line in listed where line.first?.isNumber == true {
            let parts = line.split(separator: "\t")
            guard let ledger = listed.first(where: { $0.hasPrefix("ledger\t\(parts[1])\t") }) else { continue }
            for manuscript in [main, ""] {
                let code = try Self.block("ROOT=", "this ledger names MAIN", ["ROOT": place.outer, "STAGE": stage, "M": manuscript]).replacingOccurrences(of: "\nN=1\n", with: "\nN=\(parts[0])\n")
                let answer = try #require(OutlineActionCommands.run(code, in: place.box.url).out.last)
                let words = ["ok this ledger names MAIN": "names MAIN", "ok this ledger names another manuscript, or none": "names another manuscript, or none", "ok there is no manuscript yet, so no ledger names it": "there is no manuscript yet"]
                own.insert("\(ledger)\t\(words[answer] ?? answer)")
            }
        }
        let with = Self.tool(["ledgers", "--root=\(place.outer)", "--manuscript=\(main)"], in: place.box), without = Self.tool(["ledgers", "--root=\(place.outer)"], in: place.box)
        #expect(with.stdout.last == "ok listed" && without.stdout.last == "ok listed")
        #expect(Set(with.stdout + without.stdout).subtracting(["ok listed"]) == own)
        #expect(own.contains("ledger\t\"\(place.outer)/turned/_meta.json\"\tfor \"paper/\\u202exet.niam\\u2066\\u2028\\u0085é\\u202c\\u007f\"\tthere is no manuscript yet"))
        #expect(with.stdout.filter { $0.hasSuffix("\tnames MAIN") } == ["ledger\t\"\(place.outer)/paper/propositions/_meta.json\"\tfor \"paper/main.tex\"\tnames MAIN"])
        #expect(with.stdout.filter { $0.hasPrefix("not one ledger") } == ["not one ledger\t\"\(place.outer)/bad/_meta.json\""])
    }

    @Test func `The root, and the lines that begin every call`() throws {
        guard OutlineActionCommands.available else { return }
        let place = try Place()
        _ = try place.box.write("", to: "outer/linked/x")
        #expect(OutlineActionCommands.run("ln -s ../outside.tex outer/linked/outline-sections.jsonl", in: place.box.url).status == 0)
        for (directory, main, root) in [
            ("paper/propositions", "paper/main.tex", "outer"), ("paper/new", "paper/main.tex", "outer"), ("other/way/propositions/", "paper/main.tex", "outer"), ("", "paper", "outer"),
            ("sub/paper", "sub/paper/main.tex", "outer/sub"), ("sub/new", "sub/paper", "outer/sub"),
            ("sub/paper", "paper/main.tex", nil), ("paper/new/deeper", "paper/main.tex", nil), ("paper/main.tex", "paper/main.tex", nil), (".git/o", "paper/main.tex", nil),
            ("..", "paper/main.tex", nil), ("linked", "paper/main.tex", nil), ("paper/propositions", "paper/no.tex", nil),
        ] {
            let outdir = place.outer + "/" + directory, manuscript = place.outer + "/" + main
            let stages = [try Self.stage(place.outer, place), try Self.stage(place.outer, place)]
            let own = try Self.own("ROOT=", "links.bin", ["ROOT": place.outer, "STAGE": stages[0], "OUTDIR": outdir, "M": manuscript], in: place.box)
            let tool = Self.tool(["root", "--root=\(place.outer)", "--stage=\(stages[1])", "--manuscript=\(manuscript)", "--", outdir], in: place.box)
            #expect(Self.value("ROOT", own) == root.map { place.top + "/" + $0 }, "\(directory): \(own)")
            #expect(Self.value("ROOT", tool.stdout) == Self.value("ROOT", own) && own.last == tool.stdout.last || (Self.stopped(own) && Self.stopped(tool.stdout)), "\(directory): \(tool)")
            #expect(FileManager.default.contents(atPath: stages[0] + "/root.txt") == FileManager.default.contents(atPath: stages[1] + "/root.txt"))
            guard let real = Self.value("OUTDIR", tool.stdout), let set = Self.value("ROOT", tool.stdout) else { continue }

            // Both guards let the paths pass that were printed, and stop at others.
            func guards(_ root: String, _ outdir: String, _ stage: String) throws -> (own: Bool, tool: Bool) {
                let code = try Self.block("ROOT=", "CHO=", ["ROOT": root, "OUTDIR": outdir, "STAGE": stage]) + "\nprintf 'ok outline directory: %s\\n' \"$O\""
                let mine = OutlineActionCommands.run(code, in: place.box.url).out, its = Self.tool(["confirm", "--root=\(root)", "--stage=\(stage)", "--", outdir], in: place.box)
                #expect(mine == its.stdout || (Self.stopped(mine) && Self.stopped(its.stdout)), "\(mine) \(its)")
                return (mine == ["ok outline directory: \(outdir)"], its.exitCode == 0)
            }
            #expect(try guards(set, real, stages[1]) == (true, true))
            #expect(try guards(set, place.outer + "/no/where", stages[1]) == (false, false))
            #expect(try guards(set, real, place.top) == (false, false))
            if set != place.outer { #expect(try guards(place.outer, real, stages[1]) == (false, false)) }
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: stages[1])
            #expect(try guards(set, real, stages[1]) == (false, false))
        }
    }

    @Test func `No outline yet, and the staged files put in place`() throws {
        let place = try Place(), stage = try Self.stage(place.outer, place), outdir = place.outer + "/paper/new"
        let paths = ["--root=\(place.outer)", "--stage=\(stage)", "--", outdir]
        #expect(Self.tool(["confirm", "--none"] + paths, in: place.box).stdout == ["ok no outline files yet", "ok outline directory: \(outdir)"])
        #expect(Self.stopped(Self.tool(["place", "--stage=\(stage)", "--", outdir], in: place.box).stdout))
        let sections = OutlineToolTests.section + "\n", paragraphs = OutlineToolTests.paragraph("p-1") + "\n"
        try Data(sections.utf8).write(to: URL(fileURLWithPath: stage + "/outline-sections.jsonl"))
        try Data("[1]\n".utf8).write(to: URL(fileURLWithPath: stage + "/outline-paragraphs.jsonl"))
        #expect(Self.stopped(Self.tool(["place", "--stage=\(stage)", "--", outdir], in: place.box).stdout))
        #expect(OutlinePaths.kind(outdir) == nil)
        try Data(paragraphs.utf8).write(to: URL(fileURLWithPath: stage + "/outline-paragraphs.jsonl"))
        #expect(Self.tool(["place", "--stage=\(stage)", "--", outdir], in: place.box) == CommandResult(stdout: ["ok outline files written"], exitCode: 0))
        #expect(try String(contentsOfFile: outdir + "/outline-sections.jsonl", encoding: .utf8) == sections)
        #expect(try String(contentsOfFile: outdir + "/outline-paragraphs.jsonl", encoding: .utf8) == paragraphs)
        #expect(Self.tool(["place", "--stage=\(stage)", "--", outdir], in: place.box).stdout == ["STOP an outline file exists: outline-sections.jsonl; nothing was written"])
        #expect(Self.tool(["confirm", "--none"] + paths, in: place.box).stdout == ["STOP an outline file exists: outline-sections.jsonl, outline-paragraphs.jsonl"])
    }

    @Test func `The files an outline is derived from`() throws {
        guard OutlineActionCommands.available else { return }
        let place = try Place(), stage = try Self.stage(place.outer, place)
        let own = OutlineActionCommands.run("R='\(place.outer)'; STAGE='\(stage)'\n" + (try Self.block("find \"$R\" '('", "tex-all.txt", [:])), in: place.box.url).out
        let tool = Self.tool(["sources", "--root=\(place.outer)"], in: place.box)
        #expect(own.last == "ok files listed" && tool.stdout.last == "ok files listed")
        let listed = tool.stdout.filter { !$0.hasPrefix("left out\t") }
        #expect(Set(listed) == Set(own))
        let all = try String(contentsOfFile: stage + "/tex-all.txt", encoding: .utf8).split(separator: "\n").map(String.init)
        #expect(tool.stdout.filter { $0.hasPrefix("left out\t") } == all.filter { !own.contains($0) }.sorted().map { "left out\t\"\($0)\"" })
        #expect(tool.stdout.contains("left out\t\"\(place.outer)/paper/link.tex\"") && tool.stdout.contains("left out\t\"\(place.outer)/paper/gen.tex\""))
        #expect(listed.dropLast() == ["other/main.tex", "paper/Part.TEX", "paper/main.tex", "sub/paper/main.tex"].map { place.outer + "/" + $0 })
    }

    // spec-example: article-outline / references to another outline, by the blocks and by the tool
    @Test func `References to another outline`() throws {
        guard OutlineActionCommands.available else { return }
        let place = try Place(), stage = try Self.stage(place.outer, place)
        for directory in ["other", "sub/paper"] {
            _ = try place.box.write(OutlineToolTests.paragraph("p-9") + "\n", to: "outer/\(directory)/outline-paragraphs.jsonl")
        }
        func uses(_ entry: String) -> String { #","uses":[\#(entry)]"# }
        let cases: [(String, Bool)] = [
            (uses(#"{"outline":"other","id":"p-9"}"#), true), (uses(#"{"outline":"other","id":"p-9.1"}"#), true), (uses(#"{"outline":"other/","id":"p-9"}"#), true),
            (uses(#"{"outline":"other","id":"p-8"}"#), false), (uses(#"{"outline":"none","id":"p-9"}"#), false), (uses(#"{"outline":"sub/paper","id":"p-9"}"#), false),
            (uses(#"{"outline":"../module","id":"p-9"}"#), false), (uses(#"{"outline":"o","id":"p-1"}"#), false), (uses(#"{"outline":"/other","id":"p-9"}"#), false),
            (uses(#"{"outline":"other"}"#), false), (uses(#"{"outline":"other","id":"p-9","file":"m.tex"}"#), false), (uses("7"), false), (#","uses":"p-1""#, false),
            (#","from":[{"outline":"other","id":"p-9"}]"#, false),
        ]
        let paragraphs = cases.enumerated().map { OutlineToolTests.paragraph("p-\($0.offset + 1)", $0.element.0) }
            + [OutlineToolTests.paragraph("p-20", basis: #","basis":[{"outline":"other","id":"p-7"}]"#), OutlineToolTests.paragraph("p-21", basis: #","basis":[{"outline":"other","id":"p-9"}]"#)]
        let bad = Set(cases.indices.filter { !cases[$0].1 }.map { "p-\($0 + 1)" } + ["p-20"])
        _ = try place.box.write(OutlineToolTests.section + "\n", to: "outer/o/outline-sections.jsonl")
        _ = try place.box.write(paragraphs.map { $0 + "\n" }.joined(), to: "outer/o/outline-paragraphs.jsonl")

        let begin = OutlineActionCommands.names(URL(fileURLWithPath: place.outer + "/o")) + "R='\(place.outer)'; STAGE='\(stage)'\n"
        let blocks = try OutlineActionCommands.blocks(under: "References to another outline: do they resolve")
        let listed = OutlineActionCommands.run(begin + blocks[0], in: place.box.url).out
        var own = Set<String>()
        func owner(_ line: String) -> String? { line.firstMatch(of: /^"(p-[0-9]+)"/).map { String($0.output.1) } }
        for line in listed where !line.contains(" is named by ") { if let id = owner(line) { own.insert(id) } }
        for line in listed where line.first?.isNumber == true {
            let parts = line.split(separator: "\t")
            let out = OutlineActionCommands.run(begin + blocks[1].replacingOccurrences(of: "\nN=1\n", with: "\nN=\(parts[0])\n"), in: place.box.url).out
            if out.isEmpty {
                let named = try #require(listed.first { $0.hasPrefix("\"\(parts[1])\" is named by ") })
                own.formUnion(named.matches(of: /"(p-[0-9]+)" for\s/).map { String($0.output.1) })
            } else { own.formUnion(out.compactMap(owner)) }
        }
        #expect(own == bad)
        let tool = Self.tool(["references", "--root=\(place.outer)", "--", place.outer + "/o"], in: place.box)
        #expect(tool.exitCode == 1 && Set(tool.stdout.compactMap(owner)) == bad, "\(tool)")
        _ = try place.box.write(paragraphs[0] + "\n", to: "outer/o/outline-paragraphs.jsonl")
        #expect(Self.tool(["references", "--root=\(place.outer)", "--", place.outer + "/o"], in: place.box) == CommandResult(stdout: ["ok references"], exitCode: 0))
    }

    // MARK: ids, differences and approvals

    static let start = (sections: ["s-a", "s-b", "s-c"], paragraphs: [("p-1", "s-a"), ("p-2", "s-b"), ("p-3", "s-b"), ("p-4", "s-c")])

    static func outline(_ sections: [String] = start.sections, _ paragraphs: [(String, String)] = start.paragraphs, choices: String? = nil, in place: Place) throws -> String {
        let heads = sections.map { #"{"id":"\#($0)","heading":"H","says":"S."}"# + "\n" }.joined()
        let records = paragraphs.map { OutlineToolTests.paragraph($0.0).replacingOccurrences(of: "s-a", with: $0.1) + "\n" }.joined()
        _ = try place.box.write(heads, to: "outer/o/outline-sections.jsonl")
        _ = try place.box.write(records, to: "outer/o/outline-paragraphs.jsonl")
        let file = place.outer + "/o/outline-choices.jsonl"
        if let choices { _ = try place.box.write(choices, to: "outer/o/outline-choices.jsonl") } else { try? FileManager.default.removeItem(atPath: file) }
        return place.outer + "/o"
    }

    /// The approval by the blocks of the shared file or by the tool: whether it was added.
    static func approve(_ first: String, _ words: String, byTool: Bool, ids: [String]? = nil, between: () throws -> Void = {}, directory: String, in place: Place) throws -> [String] {
        let stage = try stage(place.outer, place), begin = OutlineActionCommands.names(URL(fileURLWithPath: directory)) + "STAGE='\(stage)'\n"
        let blocks = try OutlineActionCommands.blocks(under: "approve").filter { !$0.isEmpty }
        let kept = byTool ? tool(["keep", "--stage=\(stage)", "--", directory], in: place.box).stdout
            : OutlineActionCommands.run(begin + blocks[0], in: place.box.url).out + OutlineActionCommands.run(begin + blocks[1], in: place.box.url).out
        #expect(kept == ["ok shown copies kept", "ok every section will be shown"])
        if let ids { try JSONEncoder().encode(ids).write(to: URL(fileURLWithPath: stage + "/shown-ids.json")) }
        try Data("\(first)\n\(words)".utf8).write(to: URL(fileURLWithPath: stage + "/approval-input.txt"))
        try between()
        let out = byTool ? tool(["approve", "--stage=\(stage)", "--", directory], in: place.box).stdout : OutlineActionCommands.run(begin + blocks[2], in: place.box.url).out
        #expect(!FileManager.default.fileExists(atPath: stage + "/approval-input.txt"))
        return out
    }

    static func approvals(_ directory: String) -> [JSONValue] {
        OutlineCommitments.objects(FileManager.default.contents(atPath: directory + "/outline-approvals.jsonl") ?? Data()).map { record in
            .object((record.members ?? []).filter { $0.key != "approved_at" })
        }
    }

    // spec-example: article-outline / approvals, by the blocks and by the tool
    @Test func `Approvals by the blocks and by the tool`() throws {
        guard OutlineActionCommands.available else { return }
        let group = #"{"id":"g-1","options":[["p-1"],["p-4"]]}"# + "\n"
        let cases: [(first: String, words: String, ids: [String]?, choices: String?, added: Bool)] = [
            (#""all-shown""#, "I approve \"all\" of it \\ $x$.\nSecond line.\n\n", nil, nil, true),
            (#"["s-c","s-a"]"#, "Yes, these two.", nil, nil, true), (#""all-shown""#, "Yes.", ["s-b"], nil, true),
            (#"["s-a"]"#, "Yes.", ["s-b"], nil, false), (#"["s-x"]"#, "Yes.", nil, nil, false), ("s-a", "Yes.", nil, nil, false), ("[]", "Yes.", nil, nil, false),
            (#""all-shown""#, "  \n\n", nil, nil, false),
            (#"["s-a"]"#, "Yes.", nil, group, false), (#"["s-a","s-c"]"#, "Yes.", nil, group, true),
            (#"["s-a"]"#, "Yes.", nil, group.replacingOccurrences(of: "]]}", with: #"]],"chosen":1}"#), true),
        ]
        for one in cases {
            var records: [[JSONValue]] = []
            for byTool in [false, true] {
                let place = try Place(), directory = try Self.outline(choices: one.choices, in: place)
                // A last line without a line feed, which the new record must not join.
                _ = try Self.approve(#""all-shown""#, "First.", byTool: true, directory: directory, in: place)
                let file = URL(fileURLWithPath: directory + "/outline-approvals.jsonl")
                let before = Data(try Data(contentsOf: file).dropLast())
                try before.write(to: file)
                let out = try Self.approve(one.first, one.words, byTool: byTool, ids: one.ids, directory: directory, in: place)
                #expect((out.last == "ok approval appended") == one.added, "\(one) \(byTool): \(out)")
                let after = try Data(contentsOf: file)
                #expect(one.added ? after.starts(with: before + Data([0x0A])) : after == before)
                #expect(!byTool || one.added || (Self.stopped(out) && out[0].contains("nothing was appended")))
                records.append(Self.approvals(directory))
            }
            #expect(records[0] == records[1] && records[0].count == (one.added ? 2 : 1), "\(one)")
        }
    }

    @Test func `An approval input with CRLF line ends`() throws {
        let place = try Place(), directory = try Self.outline(in: place)
        #expect(try Self.approve(#"["s-a"]"# + "\r", "Yes, this one.\r\nOnly this one.\r\n", byTool: true, directory: directory, in: place) == ["ok approval appended"])
        let record = try #require(Self.approvals(directory).first)
        #expect(record["statement"]?.string == "Yes, this one.\nOnly this one." && record["sections"]?.array?.count == 1)
    }

    @Test func `An outline that changed after it was shown is not approved`() throws {
        let place = try Place(), directory = try Self.outline(in: place)
        func refused(_ message: String, _ change: () throws -> Void) throws {
            let out = try Self.approve(#""all-shown""#, "Yes.", byTool: true, between: change, directory: directory, in: place)
            #expect(out.count == 1 && out[0].hasPrefix("STOP ") && out[0].contains(message), "\(out)")
        }
        try refused("outline-paragraphs.jsonl changed after it was shown") { _ = try Self.outline(Self.start.sections, Array(Self.start.paragraphs.prefix(3)), in: place) }
        _ = try Self.outline(in: place)
        try refused("outline-choices.jsonl changed after it was shown") { _ = try Self.outline(choices: "{}\n", in: place) }
        _ = try Self.outline(Array(Self.start.sections.prefix(2)), in: place)
        try refused("names no section") {}
        _ = try Self.outline(in: place)
        #expect(OutlinePaths.kind(directory + "/outline-approvals.jsonl") == nil)
        try refused("holds a line that is not an approval record") { _ = try place.box.write("{\"sections\": 7}\n", to: "outer/o/outline-approvals.jsonl") }
        // Words of one approval do not serve a second one, and without copies there is nothing to approve.
        let stage = try Self.stage(place.outer, place)
        #expect(Self.tool(["approve", "--stage=\(stage)", "--", directory], in: place.box).stdout == ["STOP shown-dir.txt is not in the stage directory; nothing was appended"])
        #expect(OutlineActions.time(Date(timeIntervalSince1970: 1_793_954_600), TimeZone(secondsFromGMT: 28800)!) == "2026-11-06T16:43:20+08:00")
        #expect(OutlineActions.time(Date(timeIntervalSince1970: 0), TimeZone(secondsFromGMT: 0)!) == "1970-01-01T00:00:00+00:00")
    }

    // spec-example: article-outline / ids and differences, by the blocks and by the tool
    @Test func `Ids and differences`() throws {
        guard OutlineActionCommands.available else { return }
        let place = try Place()
        let group = #"{"id":"g-1","options":[["p-1"],["p-4"]]}"# + "\n"
        /// A line with the JSON in it read, so that two spellings of one value are one.
        func read(_ lines: [String]) -> [[JSONValue]] {
            lines.map { line in
                line.replacingOccurrences(of: "\tapproved ", with: "\tapproved\t").replacingOccurrences(of: ", current ", with: "\tcurrent\t").replacingOccurrences(of: "\tcurrent ", with: "\tcurrent\t")
                    .split(separator: "\t").map { (try? JSONValue.parse(String($0))) ?? .string(String($0)) }
            }
        }
        func compare(_ name: String, _ directory: String) throws -> [String] {
            let url = URL(fileURLWithPath: directory)
            let own = try OutlineActionCommands.differences(in: url), tool = Self.tool(["status", "--differences", "--", directory], in: place.box)
            #expect(own.last == "ok differences listed" && read(tool.stdout) == read(own), "\(name)\n\(own.joined(separator: "\n"))\n\(tool)")
            let block = try #require(try OutlineActionCommands.blocks(under: "revise").first { $0.contains("ok ids listed") })
            let ids = OutlineActionCommands.run(OutlineActionCommands.names(url) + block, in: url).out
            #expect(Self.tool(["ids", "--", directory], in: place.box).stdout.filter { $0 != "\"g-1\"" } == ids.filter { $0 != "\"g-1\"" }, "\(name)")
            return tool.stdout
        }
        let directory = try Self.outline(choices: group, in: place)
        #expect(try compare("never approved", directory) == ["order of sections\tnever approved\tcurrent [\"s-a\",\"s-b\",\"s-c\"]", "ok differences listed"])
        #expect(try Self.approve(#""all-shown""#, "Yes.", byTool: true, directory: directory, in: place).last == "ok approval appended")
        #expect(try compare("as approved", directory) == ["ok differences listed"])
        let changes: [(String, [String], [(String, String)], String?)] = [
            ("a record moved within its section", ["s-a", "s-b", "s-c"], [("p-1", "s-a"), ("p-3", "s-b"), ("p-2", "s-b"), ("p-4", "s-c")], group),
            ("a record added and one gone", ["s-a", "s-b", "s-c"], [("p-1", "s-a"), ("p-5", "s-b"), ("p-3", "s-b"), ("p-4", "s-c")], group),
            ("the sections in another order", ["s-b", "s-a", "s-c"], [("p-2", "s-b"), ("p-3", "s-b"), ("p-1", "s-a"), ("p-4", "s-c")], group),
            ("a section gone and one new", ["s-a", "s-d", "s-c"], [("p-1", "s-a"), ("p-6", "s-d"), ("p-4", "s-c")], group),
            ("the group gone", ["s-a", "s-b", "s-c"], Self.start.paragraphs, nil),
            ("a choice made", ["s-a", "s-b", "s-c"], Self.start.paragraphs, group.replacingOccurrences(of: "]]}", with: #"]],"chosen":2}"#)),
        ]
        for (name, sections, paragraphs, choices) in changes {
            let found = try compare(name, try Self.outline(sections, paragraphs, choices: choices, in: place))
            #expect((found.count > 1) == (name != "a choice made"), "\(name): \(found)")
        }
    }

    // spec-example: article-outline / the table of the shared file
    @Test func `Every call the table names is one the tool knows`() throws {
        let text = try LedgerSkill.section(try OutlineSkill.sharedText(), from: "\n### The plugin's tool\n", to: "\n## ")
        let calls = text.split(separator: "\n").filter { $0.hasPrefix("| ") }.compactMap { $0.firstMatch(of: /`"\$\{CLI\[@\]\}" ([^`]+)`/).map { String($0.output.1) } }
        #expect(calls.count == 12)
        let place = try Place(), directory = try Self.outline(in: place)
        let stage = try Self.stage(place.outer, place), main = place.outer + "/paper/main.tex"
        func run(_ call: String, _ outdir: String) -> CommandResult {
            var line = call
            for (name, value) in [("$ROOT", place.outer), ("$R", place.outer), ("$STAGE", stage), ("$OUTDIR", outdir), ("$O", outdir), ("$DIR", place.outer), ("$M", main)] {
                line = line.replacingOccurrences(of: "\"\(name)\"", with: value)
            }
            return PropositionsCLI.run(line.split(separator: " ").map(String.init), workingDirectory: place.box.url)
        }
        for call in calls {
            if call.hasPrefix("outline approve") { try Data("\"all-shown\"\nYes.\n".utf8).write(to: URL(fileURLWithPath: stage + "/approval-input.txt")) }
            if call.hasPrefix("outline place") {
                for name in [Outline.sectionFile, Outline.paragraphFile] { try FileManager.default.copyItem(atPath: directory + "/" + name, toPath: stage + "/" + name) }
            }
            let new = call.hasPrefix("outline place") || call.contains("--none")
            let result = run(call, new ? place.outer + "/fresh" : directory)
            #expect(result.exitCode == 0, "\(call): \(result)")
            // The row says which line comes last.
            let row = try #require(text.split(separator: "\n").first { $0.contains(call) })
            let last = try #require(row.split(separator: "|").last { $0.contains("`ok") }?.firstMatch(of: /`(ok [^`:]+)/)).output.1
            #expect(result.stdout.last?.hasPrefix(last) == true, "\(call): \(result)")
        }
    }
}
