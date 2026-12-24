import Foundation
import Testing
@testable import PropositionsKit

/// The specification `section-placement`.
struct SectionPlacementTests {
    /// The article of the examples: `p1`, `p2` in a method section, `p3`, `p4` in a discussion.
    /// A test changes a part of it; a file that is nil is not written.
    struct Article {
        var ledger = ["p1", "p2", "p3", "p4"].enumerated().map { Article.line($1, "L\($0 + 1)") }
        var meta: String? = #"{"schema_version": "1.7", "profile": "empirical"}"#
        var structure: String? = Article.structure()
        var discourse: [String]? = ["p1", "p2", "p3", "p4"].map { Article.record($0) }

        static func line(_ id: String, _ location: String, claimType: String? = #""claim""#, retired: String? = nil) -> String {
            var members = [#""id": "\#(id)""#, #""location": "\#(location)""#]
            if let claimType { members.append(#""claim_type": \#(claimType)"#) }
            if let retired { members.append(#""retired": \#(retired)"#) }
            return "{" + members.joined(separator: ", ") + "}"
        }

        static func record(_ id: String, opens: String? = nil) -> String {
            #"{"prop_id": "\#(id)"\#(opens.map { #", "opens": \#($0)"# } ?? "")}"#
        }

        static let method = #"{"id": "sec-method", "heading": "Method", "role": "method", "first_prop": "p1"}"#
        static let discussion = #"{"id": "sec-disc", "heading": "Discussion", "role": "discussion", "first_prop": "p3"}"#

        static func structure(_ sections: String = "[\(method), \(discussion)]", version: String = "2.0") -> String {
            #"{"structure_version": "\#(version)", "sections": \#(sections)}"#
        }

        func run(_ arguments: [String] = []) throws -> CommandResult {
            var files = ["manuscript/propositions/main.jsonl": ledger.joined(separator: "\n") + "\n"]
            files["manuscript/propositions/_meta.json"] = meta
            files["manuscript/propositions/structure.json"] = structure
            files["manuscript/propositions/discourse.jsonl"] = discourse.map { $0.joined(separator: "\n") + "\n" }
            let manuscript = try Manuscript(files)
            return PropositionsCLI.run(["placement"] + arguments, workingDirectory: manuscript.root)
        }
    }

    static let retired = #"{"since": "2026-12-01", "mechanism": "removed", "match": "exact", "reason": "cut"}"#

    // spectra-scenario: section-placement / A finished article is examined / a discussion opens a hypothesis
    @Test func `A discussion opens a hypothesis`() throws {
        var article = Article()
        article.discourse?[3] = Article.record("p4", opens: #"[{"id": "h-new", "kind": "hypothesis"}]"#)
        #expect(try article.run() == CommandResult(stdout: [
            "WARN placement:hypothesis: p4 (L4) in the discussion section sec-disc opens the hypothesis h-new",
            "placement: 1 warning(s); 2 proposition(s) of discussion sections and 2 of method sections checked, 0 not checked",
        ], exitCode: 0))
    }

    @Test func `One line names every hypothesis that a proposition opens`() throws {
        var article = Article()
        article.discourse?[2] = Article.record(
            "p3", opens: #"[{"id": "h-1", "kind": "hypothesis"}, {"id": "s", "kind": "setup"}, {"id": "h-2", "kind": "hypothesis"}]"#)
        #expect(try article.run().stdout.first
            == "WARN placement:hypothesis: p3 (L3) in the discussion section sec-disc opens the hypothesis h-1, h-2")
    }

    // spectra-scenario: section-placement / A finished article is examined / a method section interprets a result
    @Test func `A method section interprets a result`() throws {
        var article = Article()
        article.ledger[1] = Article.line("p2", "L2", claimType: #""interpretation""#)
        #expect(try article.run() == CommandResult(stdout: [
            "WARN placement:interpretation: p2 (L2) in the method section sec-method has the claim type interpretation",
            "placement: 1 warning(s); 2 proposition(s) of discussion sections and 2 of method sections checked, 0 not checked",
        ], exitCode: 0))
    }

    // spectra-scenario: section-placement / A finished article is examined / what neither obligation forbids
    @Test func `What neither obligation forbids`() throws {
        var article = Article()
        article.discourse?[0] = Article.record("p1", opens: #"[{"id": "h", "kind": "hypothesis"}]"#)
        article.discourse?[2] = Article.record("p3", opens: #"[{"id": "later", "kind": "future_work"}]"#)
        article.ledger[3] = Article.line("p4", "L4", claimType: #""interpretation""#)
        #expect(try article.run() == CommandResult(stdout: [
            "placement: 0 warning(s); 2 proposition(s) of discussion sections and 2 of method sections checked, 0 not checked",
        ], exitCode: 0))
    }

    // spectra-scenario: section-placement / A finished article is examined / a retired proposition is passed over
    @Test func `A retired proposition is passed over`() throws {
        var article = Article()
        article.ledger[1] = Article.line("p2", "L2", claimType: #""interpretation""#, retired: Self.retired)
        #expect(try article.run() == CommandResult(stdout: [
            "placement: 0 warning(s); 2 proposition(s) of discussion sections and 1 of method sections checked, 0 not checked",
        ], exitCode: 0))
    }

    @Test func `Warnings come in the order of the ledger and control characters are escaped`() throws {
        var article = Article()
        article.ledger[0] = #"{"id": "p1", "claim_type": "interpretation"}"#
        article.ledger[1] = Article.line("p2", #"L2\u001b[31m"#, claimType: #""interpretation""#)
        article.discourse?[2] = Article.record("p3", opens: #"[{"id": "h", "kind": "hypothesis"}]"#)
        let lines = try article.run().stdout
        #expect(lines.count == 4)
        #expect(lines[0].hasPrefix("WARN placement:interpretation: p1 (no location) "))
        #expect(lines[1].hasPrefix("WARN placement:interpretation: p2 (L2"))
        #expect(!lines[1].unicodeScalars.contains("\u{1B}"))
        #expect(lines[2].hasPrefix("WARN placement:hypothesis: p3 (L3) "))
    }

    @Test func `The files can be named`() throws {
        let manuscript = try Manuscript([
            "a/ledger.jsonl": Article().ledger.joined(separator: "\n"), "a/_meta.json": #"{"schema_version": "1.7", "profile": "empirical"}"#,
            "b/s.json": Article.structure(), "b/d.jsonl": Article().discourse!.joined(separator: "\n"),
        ])
        let result = PropositionsCLI.run(
            ["placement", "--jsonl", "a/ledger.jsonl", "--structure", "b/s.json", "--discourse", "b/d.jsonl"],
            workingDirectory: manuscript.root)
        #expect(result.exitCode == 0)
        #expect(result.stderr.isEmpty)
    }

    // MARK: - What could not be read is not passed

    // spectra-scenario: section-placement / A field is missing / the default profile has no value for an interpretation
    @Test func `The default profile has no value for an interpretation`() throws {
        var article = Article()
        article.meta = nil
        #expect(try article.run() == CommandResult(stdout: [
            "NOT CHECKED placement:interpretation: 2 proposition(s) of method sections: the ledger's profile is default, which has no claim type for an interpretation; read them: p1 (L1), p2 (L2)",
            "placement: 0 warning(s); 2 proposition(s) of discussion sections and 0 of method sections checked, 2 not checked",
        ], exitCode: 1))
    }

    // spectra-scenario: section-placement / A field is missing / a profile that cannot be read
    @Test(arguments: [
        #"{"schema_version": "1.7", "profile": "emprical"}"#, #"{"schema_version": "1.6", "profile": "empirical"}"#,
        "[]", "{", #"{"schema_version": "1.7", "profile": null}"#, #"{"profile": "empirical"}"#,
    ])
    func `A profile that cannot be read`(meta: String) throws {
        var article = Article()
        article.meta = meta
        let result = try article.run()
        #expect(result.exitCode == 1)
        #expect(result.stdout.first?.hasPrefix(
            "NOT CHECKED placement:interpretation: 2 proposition(s) of method sections: the ledger's profile cannot be read (") == true)
        #expect(result.stdout.first?.hasSuffix("; read them: p1 (L1), p2 (L2)") == true)
        #expect(result.stdout.last?.hasSuffix("0 of method sections checked, 2 not checked") == true)
    }

    // spectra-scenario: section-placement / A field is missing / an interpretation under a profile that cannot be read
    @Test func `An interpretation under a profile that cannot be read`() throws {
        var article = Article()
        article.meta = #"{"schema_version": "1.6", "profile": "empirical"}"#
        article.ledger[1] = Article.line("p2", "L2", claimType: #""interpretation""#)
        let result = try article.run()
        #expect(result.exitCode == 1)
        #expect(result.stdout.count == 3)
        #expect(result.stdout[0]
            == "WARN placement:interpretation: p2 (L2) in the method section sec-method has the claim type interpretation")
        #expect(result.stdout[1].hasPrefix("NOT CHECKED placement:interpretation: 1 proposition(s) of method sections: "))
        #expect(result.stdout[1].hasSuffix("; read them: p1 (L1)"))
        #expect(result.stdout[2].hasSuffix("1 of method sections checked, 1 not checked"))
    }

    // spectra-scenario: section-placement / A field is missing / a schema version is read as the ledger validator reads it
    @Test(arguments: [
        (#""1.7""#, true), (#""1.10""#, true), (#""2""#, true), (#"" 1.7 ""#, true), ("1.7", true),
        (#""1.6""#, false), (#""1""#, false), (#""next""#, false), ("1.10", false), ("1", false),
    ])
    func `A schema version is read as the ledger validator reads it`(version: String, isRead: Bool) throws {
        var article = Article()
        article.meta = #"{"schema_version": \#(version), "profile": "empirical"}"#
        #expect(try article.run().exitCode == (isRead ? 0 : 1))
    }

    @Test func `A profile that is declared as default is the default one`() throws {
        var article = Article()
        article.meta = #"{"schema_version": "1.7", "profile": "default"}"#
        #expect(try article.run().stdout.first?.contains("the ledger's profile is default, which") == true)
    }

    // spectra-scenario: section-placement / A field is missing / claim types outside the vocabulary
    @Test func `Claim types outside the vocabulary`() throws {
        var article = Article()
        article.ledger[0] = Article.line("p1", "L1", claimType: nil)
        article.ledger[1] = Article.line("p2", "L2", claimType: #""Interpretation""#)
        #expect(try article.run() == CommandResult(stdout: [
            "NOT CHECKED placement:interpretation: p1 (L1): its claim_type is not a value of the empirical profile",
            "NOT CHECKED placement:interpretation: p2 (L2): its claim_type is not a value of the empirical profile",
            "placement: 0 warning(s); 2 proposition(s) of discussion sections and 0 of method sections checked, 2 not checked",
        ], exitCode: 1))
    }

    // spectra-scenario: section-placement / A field is missing / records that do not say what a proposition opens
    @Test(arguments: [
        "null", #""h-new""#, #"[{"id": "h-new", "kind": "Hypothesis"}]"#, #"[{"id": "H 1", "kind": "hypothesis"}]"#,
        #"[{"id": "h", "kind": "hypothesis"}, "x"]"#,
    ])
    func `Records that do not say what a proposition opens`(opens: String) throws {
        var article = Article()
        article.discourse = [Article.record("p1"), Article.record("p2"), Article.record("p4", opens: opens)]
        let result = try article.run()
        #expect(result.exitCode == 1)
        #expect(result.stdout.count == 3)
        #expect(result.stdout[0].hasPrefix("NOT CHECKED placement:hypothesis: p3 (L3): "))
        #expect(result.stdout[1].hasPrefix("NOT CHECKED placement:hypothesis: p4 (L4): "))
        #expect(result.stdout[2].hasPrefix("placement: 0 warning(s); 0 proposition(s) of discussion sections and 2 of"))
    }

    @Test func `A proposition with two records is not checked`() throws {
        var article = Article()
        article.discourse?.append(Article.record("p3"))
        let result = try article.run()
        #expect(result.exitCode == 1)
        #expect(result.stdout.first?.hasPrefix("NOT CHECKED placement:hypothesis: p3 (L3): ") == true)
    }

    // spectra-scenario: section-placement / A field is missing / a missing discourse sidecar leaves the method check standing
    @Test(arguments: [nil, ["{"], ["[]"]])
    func `A missing discourse sidecar leaves the method check standing`(discourse: [String]?) throws {
        var article = Article()
        article.ledger[1] = Article.line("p2", "L2", claimType: #""interpretation""#)
        article.discourse = discourse
        let result = try article.run()
        #expect(result.exitCode == 1)
        #expect(result.stdout.count == 3)
        #expect(result.stdout.contains(
            "WARN placement:interpretation: p2 (L2) in the method section sec-method has the claim type interpretation"))
        #expect(result.stdout.contains {
            $0.hasPrefix("NOT CHECKED placement:hypothesis: 2 proposition(s) of discussion sections: ")
                && $0.hasSuffix(": p3 (L3), p4 (L4)")
        })
    }

    @Test func `Two sections of one role are counted together`() throws {
        var article = Article()
        article.meta = nil
        article.discourse = nil
        article.structure = Article.structure("[" + ["method", "discussion", "method", "discussion"].enumerated().map {
            #"{"id": "s\#($0)", "heading": "H", "role": "\#($1)", "first_prop": "p\#($0 + 1)"}"#
        }.joined(separator: ", ") + "]")
        let result = try article.run()
        #expect(result.exitCode == 1)
        #expect(result.stdout.count == 3)
        #expect(result.stdout.contains { $0.hasPrefix("NOT CHECKED placement:interpretation: 2 proposition(s) of ") })
        #expect(result.stdout.contains { $0.hasPrefix("NOT CHECKED placement:hypothesis: 2 proposition(s) of ") })
    }

    // spectra-scenario: section-placement / A field is missing / only the files a section needs are read
    @Test func `Only the files a section needs are read`() throws {
        var article = Article()
        article.meta = nil
        article.discourse = nil
        article.structure = Article.structure(
            "[\(Article.method), \(Article.discussion)]"
                .replacingOccurrences(of: #""role": "method""#, with: #""role": "results""#)
                .replacingOccurrences(of: #""role": "discussion""#, with: #""role": "conclusion""#))
        #expect(try article.run() == CommandResult(stdout: [
            "placement: 0 warning(s); 0 proposition(s) of discussion sections and 0 of method sections checked, 0 not checked",
        ], exitCode: 0))
    }

    // spectra-scenario: section-placement / A field is missing / a malformed retired block
    @Test func `A malformed retired block`() throws {
        var article = Article()
        article.ledger[1] = Article.line("p2", "L2", retired: "null")
        #expect(try article.run() == CommandResult(stdout: [
            "NOT CHECKED placement: p2 (L2): its retired block is not well formed, so its section cannot be read",
            "placement: 0 warning(s); 2 proposition(s) of discussion sections and 1 of method sections checked, 1 not checked",
        ], exitCode: 1))
    }

    // MARK: - Nothing is checked when the sections cannot be read

    /// The eleven cases that `docs/OBLIGATIONS.md` lists, by their numbers there.
    static let unusable: [(Int, String)] = [
        (1, "[]"), (1, "{}"), (1, "null"),
        (2, "[\(Article.method), 3]"),
        (3, "[\(Article.method), \(Article.discussion.replacingOccurrences(of: #""sec-disc""#, with: #""""#))]"),
        (4, "[\(Article.method), \(Article.discussion.replacingOccurrences(of: "sec-disc", with: "sec-method"))]"),
        (5, "[\(Article.method), \(Article.discussion.replacingOccurrences(of: #""Discussion""#, with: #"" ""#))]"),
        (6, "[\(Article.method), \(Article.discussion.replacingOccurrences(of: #""discussion""#, with: #""Discussion""#))]"),
        (7, "[\(Article.method), \(Article.discussion.replacingOccurrences(of: "p3", with: "p9"))]"),
        (8, "[\(Article.method), \(Article.discussion.replacingOccurrences(of: #""discussion""#, with: #""abstract""#))]"),
        (9, "[\(Article.method), \(Article.discussion.replacingOccurrences(of: "p3", with: "p1"))]"),
        (11, "[\(Article.discussion)]"),
    ]

    // spectra-scenario: section-placement / The sections are not known / section lists that are not usable
    @Test(arguments: SectionPlacementTests.unusable)
    func `Section lists that are not usable`(number: Int, sections: String) throws {
        var article = Article()
        article.structure = Article.structure(sections)
        try expectRefusal(article.run())
    }

    // spectra-scenario: section-placement / The sections are not known / section lists that are not usable
    @Test func `A ledger without a live proposition has no usable section list`() throws {
        // The tenth case.
        var article = Article()
        article.ledger = [Article.line("p1", "L1", retired: Self.retired)]
        try expectRefusal(article.run())
    }

    // spectra-scenario: section-placement / The sections are not known / ledgers whose ids are not usable
    @Test(arguments: ["{", "[]", #"{"id": ""}"#, #"{"id": 7}"#, Article.line("p1", "L9")])
    func `Ledgers whose ids are not usable`(line: String) throws {
        var article = Article()
        article.ledger.append(line)
        let result = try article.run()
        expectRefusal(result)
        #expect(result.stderr.first?.contains("line 5") == true)
    }

    @Test func `An id that a retired proposition shares is usable`() throws {
        var article = Article()
        article.ledger += ["", "// a note", Article.line("p1", "L9", retired: Self.retired)]
        #expect(try article.run().exitCode == 0)
    }

    // spectra-scenario: section-placement / The sections are not known / files and arguments that are not there
    @Test func `Files and arguments that are not there`() throws {
        expectRefusal(try Article().run(["--jsonl", "none.jsonl"]))
        for structure in [nil, "{", "[]", Article.structure(version: "1.0"), "\u{FEFF}" + Article.structure()] {
            var article = Article()
            article.structure = structure
            expectRefusal(try article.run())
        }
        var marked = Article()
        marked.ledger[0] = "\u{FEFF}" + marked.ledger[0]
        expectRefusal(try marked.run())
        #expect(try Article().run(["--tex", "main.tex"]).exitCode == 2)
    }

    func expectRefusal(_ result: CommandResult) {
        #expect(result.exitCode == 2)
        #expect(result.stdout.isEmpty)
        #expect(result.stderr.count == 1)
        #expect(result.stderr.first?.hasPrefix("error: ") == true)
    }

    // MARK: - The vocabularies

    // spectra-scenario: section-placement / A vocabulary changes in a validator / the three vocabularies agree
    @Test(.enabled(if: ParityTests.interpreter != nil))
    func `The three vocabularies agree`() throws {
        let answer = try ParityTests().python("""
            import importlib.util
            def load(name):
                spec = importlib.util.spec_from_file_location(name.replace('-', '_'), 'plugins/propositions/scripts/' + name + '.py')
                module = importlib.util.module_from_spec(spec)
                sys.modules[spec.name] = module
                spec.loader.exec_module(module)
                return module
            ledger, structure = load('validate-propositions'), load('validate-structure')
            print(json.dumps([ledger.PROFILE_VOCABULARIES['empirical']['claim_type'], structure.KINDS, structure.ROLES]))
            """, input: [String]())
        let lists = try #require(answer as? [[String]])
        #expect(lists.map(Set.init) == [
            SectionPlacement.empiricalClaimTypes, SectionPlacement.commitmentKinds, SectionPlacement.sectionRoles,
        ])
    }
}
