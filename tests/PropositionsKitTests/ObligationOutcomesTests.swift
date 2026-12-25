import Foundation
import Testing
@testable import PropositionsKit

/// The outcome rules of the obligations table (issue 71): the 29 worked cases of issue 47, the 19 open cases
/// of issue 71, when a report counts, and what a judgement and a reading do.
@Suite struct ObligationOutcomesTests {
    private typealias Case = ObligationCase
    private typealias Object = ObligationCase.Object

    /// The article changed, the checks run (or some of them), and the outcomes.
    private func outcomes(_ checks: [String]? = nil, changed: [String: [String]] = [:], _ edit: (inout Case) throws -> Void = { _ in }) throws -> ObligationRun.Outcomes {
        var article = Case()
        try edit(&article)
        return try article.write().check(checks, changed: changed).outcomes()
    }

    private static func retired(_ block: Any = ObligationCase.retired) -> Object {
        var row = ObligationCase.row(6, "This sentence is gone.", "L6", type: "claim", evidence: "derived")
        row["retired"] = block
        return row
    }

    // MARK: - The 29 worked cases

    /// Cases 1 to 4: the applicability of a layer of the empirical walk.
    @Test func `Worked cases 1 to 4, a layer that applies to data in an empirical ledger`() throws {
        let external = try outcomes([]) { $0.rows[3]["evidence_class"] = "external" }
        let without = try outcomes([]) { $0.rows[3]["evidence_class"] = nil }
        let byDefault = try outcomes([]) { $0.meta = ["schema_version": "1.10"]; $0.rows[3]["evidence_class"] = nil }
        #expect(try outcomes([]) { $0.meta = nil }.of("truth.numbers-match-artifact", 5) == "not_applicable")
        #expect(external.of("truth.numbers-match-artifact", 4) == "not_applicable")
        #expect(without.of("truth.numbers-match-artifact", 4) == "unverified")
        #expect(without.why("truth.numbers-match-artifact", 4) == "whether the entry applies cannot be read: evidence_class: the ledger does not give it")
        #expect(byDefault.of("truth.numbers-match-artifact", 4) == "not_applicable")
    }

    /// Cases 5 to 11. Where a report says what it examined, 5 and 9 pass, which no rule could give in issue 47.
    @Test func `Worked cases 5 to 11, citations`() throws {
        let clean = try outcomes(["cites", "ledger"])
        #expect(clean.of("dependence.cites-backward", 5) == "passed" && clean.of("dependence.cites-backward", 1) == "not_applicable")
        #expect(clean.of("index.cites-resolve", 2) == "passed")
        #expect(try outcomes(["ledger"]) { $0.rows[4]["cites"] = NSNull() }.of("index.cites-resolve", 5) == "unverified")
        #expect(try outcomes(["ledger"]) { $0.rows[4]["cites"] = ["nothing"] }.of("index.cites-resolve", 5) == "failed")
        let retired = try outcomes(["ledger"]) { article in
            var row = Self.retired()
            row["cites"] = ["nothing"]
            article.rows.append(row)
        }
        #expect(retired.of("index.cites-resolve") == "failed" && retired.of("index.cites-resolve", 2) == "passed" && retired.of("index.cites-resolve", 6) == nil)
        let alone = try outcomes(["ledger"]) { article in
            var row = Self.retired()
            row["cites"] = ["nothing"]
            for index in article.rows.indices { article.rows[index]["cites"] = [String]() }
            article.rows.append(row)
        }
        #expect(alone.of("index.cites-resolve") == "failed" && alone.of("index.cites-resolve", 2) == "not_applicable")
    }

    /// Case 12. The report names every proposition on the cycle, so the article is no unit more.
    @Test func `Worked case 12, a cycle`() throws {
        let found = try outcomes(["ledger"]) { $0.rows[0]["cites"] = [Case.id(2)] }
        #expect(found.of("dependence.cites-acyclic", 1) == "failed" && found.of("dependence.cites-acyclic", 2) == "failed")
        #expect(found.of("dependence.cites-acyclic", 4) == "passed" && found.of("dependence.cites-acyclic") == nil)
    }

    /// Case 13. The proposition is no unit, so the entry on texts has nothing to say of it.
    @Test func `Worked case 13, a retirement that does not hold`() throws {
        let found = try outcomes(["ledger"]) { article in
            var row = Self.retired()
            row["retired"] = ["since": "2026-11-01", "mechanism": "comment_env", "match": "exact", "reason": "cut"]
            article.rows.append(row)
        }
        #expect(found.of("index.retirements-hold") == "failed" && found.of("index.text-in-manuscript", 1) == "passed")
        #expect(found.of("index.text-in-manuscript") == nil && found.of("index.text-in-manuscript", 6) == nil)
        let live = try outcomes(["ledger"]) { $0.rows.append(Self.retired()); $0.tex = $0.tex.replacingOccurrences(of: "We expect", with: "This sentence is gone. We expect") }
        #expect(live.of("index.retirements-hold") == "unverified" && live.states("index.retirements-hold") == ["not_judged"])
        #expect(try outcomes(["ledger"]) { $0.rows.append(Self.retired()) }.of("index.retirements-hold") == "passed")
    }

    /// Cases 14 to 20: the structure rules and the order of the ledger.
    @Test func `Worked cases 14 to 20, the structure rules and the order`() throws {
        // 14: an announcement of the first section that the third one takes up.
        let late = try outcomes(["structure"]) { $0.discourse[0]["opens"] = [["id": "q1", "kind": "announcement"]] }
        #expect(late.of("commitment.announcements-kept-nearby", 1) == "unverified" && late.states("commitment.announcements-kept-nearby", 1) == ["not_judged"])
        // 15: crossing arcs are listed and nothing else.
        let crossing = try outcomes(["structure"]) { article in
            article.structure["paragraphs"] = [Case.paragraph("k1", 1)]
            article.structure["sections"] = [Case.section("all", "results", 1)]
            for (index, head) in [(1, 1), (2, 1), (3, 2), (4, 1)] { article.discourse[index]["head"] = Case.id(head); article.discourse[index]["relation"] = "continue" }
        }
        let crossed = (1...5).filter { crossing.states("index.arcs-do-not-cross", $0) == ["information"] }
        #expect(!crossed.isEmpty && (1...5).allSatisfy { crossing.of("index.arcs-do-not-cross", $0) == "passed" })
        // 16: a record of no proposition.
        let stray = try outcomes(["structure"]) { $0.discourse.append(["prop_id": "nobody"]) }
        #expect(stray.of("index.discourse-record-per-proposition") == "failed" && stray.of("index.discourse-record-per-proposition", 1) == "passed")
        // The words of a finding on a record that belongs to nobody can be those of one on a proposition.
        let twice = try outcomes(["structure"]) { $0.discourse[2]["discharges"] = 5; $0.discourse.append(["prop_id": "nobody", "discharges": 5]) }
        #expect(twice.of("index.commitments-well-formed", 3) == "failed" && twice.of("index.commitments-well-formed") == "failed")
        // A paragraph with two roots is reported on it and on its propositions, and counts for these.
        let roots = try outcomes(["structure"]) { $0.discourse[4]["head"] = nil; $0.discourse[4]["relation"] = nil }
        #expect(roots.of("index.paragraph-is-a-tree", 4) == "failed" && roots.of("index.paragraph-is-a-tree") == nil && roots.of("index.paragraph-is-a-tree", 1) == "passed")
        // 17: the abstract opens a commitment. It has an entry of its own since.
        let abstract = try outcomes(["structure"]) { $0.structure["sections"] = [Case.section("a", "abstract", 1), Case.section("m", "method", 3), Case.section("r", "results", 4)] }
        #expect(abstract.of("index.abstract-opens-nothing", 1) == "failed" && abstract.of("index.abstract-opens-nothing", 3) == "not_applicable")
        #expect(abstract.of("index.plans-well-formed") == "passed" && abstract.of("completeness.thesis-stated") == "passed")
        // 18: no thesis.
        let none = try outcomes(["structure"]) { $0.structure["thesis"] = [String]() }
        #expect(none.of("completeness.thesis-stated") == "failed" && none.of("index.plans-well-formed") == "passed")
        // 19: a run that accepts an open commitment says nothing of a finished article.
        let partial = try outcomes(["structure"], changed: ["structure": ObligationRun.commands["structure"]! + ["--partial"]]) { $0.discourse[4]["discharges"] = ["q1"] }
        #expect(partial.of("commitment.kept", 2) == "unverified")
        #expect(partial.uncounted("structure") == "it ran with `partial`, which changes what a rule asks for")
        // 20
        #expect(try outcomes(["order"]) { $0.rows.swapAt(0, 1) }.of("index.ledger-in-reading-order") == "failed")
    }

    /// Cases 21 to 24 and 26.
    @Test func `Worked cases 21 to 26, an audit, a part of the text, and records of the earlier format`() throws {
        let symbols = try outcomes(["symbols"]) { $0.tex = $0.tex.replacingOccurrences(of: "We expect", with: "See working.md. We expect") }
        #expect(symbols.of("completeness.no-working-paths") != "passed", "\(symbols.why("completeness.no-working-paths"))")
        let part = try outcomes(["coverage"], changed: ["coverage": ["validate", "coverage", "--tex", "manuscript/main.tex", "--lines", "1-10", "--jsonl", ObligationRun.ledger]])
        #expect(part.of("index.extraction-covers-text") == "unverified")
        #expect(part.why("index.extraction-covers-text") == "not checked: manuscript/main.tex, 5 line(s) of its body from L11 to L17")
        func plain(_ status: String, _ method: String = "proofread") -> Object { Case.record(method, status, on: 2) }
        #expect(try outcomes([]) { $0.records = [plain("supported"), plain("supported", "cross_model")] }.of("support.cites-imply", 2) == "unverified")
        let refuted = try outcomes(["records"]) { $0.records = [plain("refuted")] }
        #expect(refuted.of("support.cites-imply", 2) == "unverified" && refuted.of("truth.not-refuted", 2) == "failed")
        let lean = try outcomes(["records"]) { $0.records = [plain("refuted", "lean")] }
        #expect(lean.of("truth.not-refuted", 2) == "failed" && lean.why("truth.not-refuted", 2).hasPrefix("lean=refuted; against it: L1 ("))
        #expect(lean.of("truth.not-refuted", 1) == "passed")
    }

    /// Case 29; 25, 27 and 28 are in `ObligationEndToEndTests`.
    @Test func `Worked case 29, a proposition that nobody cites`() throws {
        let found = try outcomes(["ledger"])
        #expect(found.of("dependence.cites-acyclic", 5) == "passed")
        #expect(found.of("index.proposition-is-cited", 5) == "passed" && found.states("index.proposition-is-cited", 5) == ["information"])
    }

    // MARK: - The 19 open cases

    @Test func `Open cases 1, 14 and 19, verdicts that stand against each other`() throws {
        // The disagreement of two methods is part of the finding that a verdict stands against the proposition.
        let found = try outcomes(["records"]) { $0.records = [Case.record("lean", "supported", on: 2), Case.record("proofread", "partial", on: 2)] }
        #expect(found.of("truth.not-refuted", 2) == "failed" && found.why("truth.not-refuted", 2).hasPrefix("lean=supported, proofread=partial; against it: L2 ("))
        // 14: of the records of the earlier format the latest counts, and of the same day the later line.
        let later = try outcomes(["records"]) { $0.records = [Case.record("lean", "refuted", on: 2, date: "2026-12-01"), Case.record("lean", "supported", on: 2, date: "2026-12-02")] }
        #expect(later.of("truth.not-refuted", 2) == "passed")
        let sameDay = try outcomes(["records"]) { $0.records = [Case.record("lean", "supported", on: 2), Case.record("lean", "refuted", on: 2)] }
        #expect(sameDay.of("truth.not-refuted", 2) == "failed")
        // A verdict on a reading that covers something is replaced by a record that names it, and by no date.
        let read = try outcomes(["records"]) { article in
            let against = Case.record("proofread", "refuted", on: 2, model: "one", covers: Case.layers, inputs: try article.inputs(2, cited: [1]))
            var after = Case.record("proofread", "supported", on: 2, model: "one", covers: Case.layers, inputs: try article.inputs(2, cited: [1]), date: "2026-12-21")
            after["evidence_ref"] = "again"
            article.records = [against, after]
        }
        #expect(read.of("truth.not-refuted", 2) == "failed" && read.of("support.cites-imply", 2) == "failed")
        #expect(read.why("support.cites-imply", 2) == "the proofread reading of derivation is refuted: records line 1")
    }

    @Test func `Open cases 2 and 17, a finding where the applicability cannot be read`() throws {
        let found = try outcomes(["ledger"]) { $0.rows[4]["cites"] = "ab" }
        #expect(found.of("index.cites-resolve", 5) == "unverified" && found.states("index.cites-resolve", 5) == ["against", "against"])
        #expect(found.of("index.cites-resolve") == nil)
        #expect(found.why("index.cites-resolve", 5) == "whether the entry applies cannot be read: cites: it is there and is not a list")
    }

    @Test func `Open cases 3 and 15, a check that only warns`() throws {
        func late(_ judgements: [Object]) throws -> ObligationRun.Outcomes {
            try outcomes(["structure"]) { $0.discourse[0]["opens"] = [["id": "q1", "kind": "announcement"]]; $0.records = judgements }
        }
        let open = try late([]), entry = "commitment.announcements-kept-nearby"
        let message = String(open.why(entry, 1).dropFirst("to be judged: ".count))
        #expect(open.of(entry, 1) == "unverified" && !message.isEmpty)
        func judged(_ status: String, _ method: String = "human", on n: Int = 1, model: String? = nil, current: Bool = true, finding: String? = nil) throws -> Object {
            Case.record(method, status, on: n, model: model, judges: ("structure:S6", finding ?? message), inputs: current ? try Case().inputs(n) : nil)
        }
        let allowed = try late([try judged("supported")])
        #expect(allowed.of(entry, 1) == "passed" && allowed.states(entry, 1) == ["judged_allowed"])
        for status in ["refuted", "partial"] {
            let against = try late([try judged(status)])
            #expect(against.of(entry, 1) == "failed" && against.why(entry, 1) == message + " (judged against it: records line 1)")
        }
        // The unfavourable one stands, whoever judged and whether or not it shows what was read.
        #expect(try late([try judged("supported"), try judged("refuted", "proofread", current: false)]).of(entry, 1) == "failed")
        // What does not settle it: a judgement that shows no version, one on another proposition or another finding,
        // one that could not decide, one by a single model, by the same model twice, and by a method that does not judge.
        for records in [
            [try judged("supported", current: false)], [try judged("supported", on: 2)], [try judged("supported", finding: message + ".")], [try judged("unresolved")],
            [try judged("supported", "proofread", model: "one")], [try judged("supported", "lean")],
            [try judged("supported", "proofread", model: "one"), try judged("supported", "cross_model", model: "one")],
            [try judged("supported", "proofread", model: "one"), try judged("supported", "cross_model")],
        ] { #expect(try late(records).of(entry, 1) == "unverified", "\(records)") }
        #expect(try late([try judged("supported", "proofread", model: "one"), try judged("supported", "cross_model", model: "two")]).of(entry, 1) == "passed")
    }

    @Test func `Open case 3, the other checks that only warn`() throws {
        let section = try outcomes(["ledger"]) { $0.tex = $0.tex.replacingOccurrences(of: "\n\\bibliography", with: "\n\\section{Notes}\n\\bibliography") }
        #expect(section.of("index.sections-have-propositions") == "unverified" && section.states("index.sections-have-propositions") == ["not_judged"])
        let block = try outcomes(["ledger"]) { $0.rows[0]["containing_block"] = "def:threshold" }
        #expect(block.of("index.block-within-environment", 1) == "unverified" && block.of("index.block-within-environment", 2) == "passed")
        let drift = try outcomes(["ledger"]) { $0.rows[0]["location"] = "main.tex:L14" }
        #expect(drift.of("index.location-anchored", 1) == "unverified" && drift.states("index.location-anchored", 1) == ["not_judged"])
        // The coverage check calls an uncovered run an error, and a finished ledger has some.
        let text = try outcomes(["coverage"])
        #expect(text.of("index.extraction-covers-text") == "unverified" && text.states("index.extraction-covers-text") == ["not_judged"])
    }

    @Test func `Open case 4, a missing text and a malformed retirement`() throws {
        let gone = try outcomes(["ledger"]) { $0.rows.append(Self.retired(["since": "2026-11-01"])) }
        #expect(gone.of("index.text-in-manuscript", 6) == "failed" && gone.of("index.retirements-hold") == "failed")
        // The text is there: only the block is wrong, and R1 warns of it.
        let there = try outcomes(["ledger"]) { $0.rows[4]["retired"] = ["since": "2026-11-01"] }
        #expect(there.of("index.text-in-manuscript", 5) == "passed" && there.of("index.retirements-hold") == "unverified")
        // `null` is no retirement.
        let null = try outcomes(["ledger"]) { $0.rows.append(Self.retired(NSNull())) }
        #expect(null.of("index.text-in-manuscript", 6) == "failed" && null.of("index.retirements-hold") == "passed")
    }

    @Test func `Open case 5, a malformed retirement is a unit that the structure rules pass over`() throws {
        let found = try outcomes(["ledger", "structure"]) { $0.rows[3]["retired"] = ["since": "2026-11-01"]; $0.discourse[4]["head"] = nil; $0.discourse[4]["relation"] = nil }
        #expect(found.of("index.discourse-record-per-proposition", 4) == "unverified" && found.of("index.discourse-record-per-proposition") == "failed")
        #expect(found.why("index.discourse-record-per-proposition", 4).contains("`retired` key, though not a well-formed one"))
        #expect(found.of("commitment.kept", 4) == "unverified" && found.why("commitment.kept", 4).contains("opens: its ledger entry has a `retired` key"))
        #expect(found.of("index.retirements-hold") == "unverified")
    }

    @Test func `Open cases 6 and 18, propositions that share an id or have none`() throws {
        let shared = try outcomes(["ledger"]) { article in
            var row = Case.row(3, "Practice lowers the threshold.", "L15", cites: [], type: "claim", evidence: "derived")
            row["cites"] = ["nothing"]
            article.rows[4] = row
        }
        // Each is named by its line, and the dangling citation is that of line 5 alone.
        #expect(shared.of("index.cites-resolve", line: 5) == "failed" && shared.of("index.cites-resolve", line: 3) == "not_applicable")
        #expect(shared.of("index.id-is-unique", line: 5) == "failed" && shared.of("index.id-is-unique", 1) == "passed")
        // Nothing that the sidecars say can be read for any proposition.
        for n in [1, 2] { #expect(shared.of("commitment.kept", n) == "unverified" && shared.of("placement.method-does-not-interpret", n) == "unverified") }
        #expect(shared.why("commitment.kept", 1).hasPrefix("whether the entry applies cannot be read: opens: the ids of the ledger are not usable: "))

        // One without an id stops every validator; it is a unit all the same.
        let nameless = try outcomes(["ledger", "structure"]) { $0.rows[4]["id"] = nil }
        #expect(nameless.of("index.text-in-manuscript", line: 5) == "unverified" && nameless.of("index.text-in-manuscript", 1) == "unverified")
        #expect(nameless.of("commitment.kept", 1) == "unverified")
    }

    @Test func `Open case 7, a run that stopped before any rule`() throws {
        let found = try outcomes(["ledger"]) { $0.rawLedger = "{oops\n" }
        #expect(found.of("index.text-in-manuscript", 1) == "unverified" && found.of("index.id-is-unique", 1) == "unverified")
        #expect(found.uncounted("ledger")?.hasPrefix("the run stopped before it judged anything: ") == true)
        #expect(found.json["unread_ledger_lines"] == .array([PythonFiles.number(6)]))
    }

    /// Case 9 with R13, and the same for a part that a rule could not compare.
    @Test func `Open case 9, what a rule passes over is not checked`() throws {
        let found = try outcomes(["ledger", "cites"]) { $0.rows[0]["location"] = "somewhere" }
        #expect(found.of("index.location-anchored", 1) == "unverified" && found.states("index.location-anchored", 1) == [])
        #expect(found.why("index.location-anchored", 1).hasPrefix("not checked: location missing or malformed"))
        // Of two citations one could not be compared: the report warns of it, and someone has to look.
        #expect(try outcomes(["cites"]) { $0.rows[1]["location"] = "somewhere" }.of("dependence.cites-backward", 5) == "unverified")
    }

    @Test func `Open cases 10 and 16, several entries of one check`() throws {
        func citations(_ change: (inout Case) -> Void) throws -> [String?] {
            let found = try outcomes(["citations"], change)
            return ["completeness.no-leaked-labels", "truth.cited-keys-have-entries", "completeness.bibliography-entries-cited"].map { found.of($0) }
        }
        #expect(try citations { _ in } == ["passed", "passed", "passed"])
        // A label in the option of a citation, and one in a parenthesis behind it.
        #expect(try citations { $0.tex = $0.tex.replacingOccurrences(of: #"\cite{smith}"#, with: #"\cite[\texttt{my_own_label}]{smith}"#) } == ["unverified", "passed", "passed"])
        #expect(try citations { $0.tex = $0.tex.replacingOccurrences(of: #"\cite{smith}"#, with: #"\cite{smith} (\texttt{my_own_label})"#) } == ["unverified", "passed", "passed"])
        #expect(try citations { $0.tex = $0.tex.replacingOccurrences(of: #"\cite{smith}"#, with: #"\cite{smith,jones}"#) } == ["passed", "failed", "passed"])
        // An entry that nobody cites is listed, and its entry passes.
        let unused = try outcomes(["citations"]) { $0.files["manuscript/refs.bib"]! += "@article{jones,\n title = {B}\n}\n" }
        #expect(unused.of("completeness.bibliography-entries-cited") == "passed" && unused.states("completeness.bibliography-entries-cited") == ["information"])
        #expect(unused.of("truth.cited-keys-have-entries") == "passed" && unused.states("truth.cited-keys-have-entries") == [])
        // A file that was not read could hold a citation of either kind, so it counts for both entries of the rule.
        let unread = try outcomes(["citations"]) { $0.tex = $0.tex.replacingOccurrences(of: "We expect", with: #"\import{x/}{y} We expect"#) }
        #expect(unread.of("truth.cited-keys-have-entries") == "unverified" && unread.of("completeness.bibliography-entries-cited") == "unverified")

        // The code pass has a third kind of FYI: a document that names a label of the manuscript.
        func code(_ document: String, _ script: String = "") throws -> ObligationRun.Outcomes {
            try outcomes(["code"]) { $0.files["manuscript/docs/notes.md"]! += document; $0.files["code/fit.py"]! += script }
        }
        let references = "consistency.code-references-defined", symbols = "consistency.code-symbols-mentioned"
        #expect(try code("").of(references) == "passed")
        let missing = try code("Also `fit_other`.\n"), unnamed = try code("", "\ndef plot_everything():\n    pass\n")
        #expect(missing.of(references) == "failed" && missing.of(symbols) == "passed")
        #expect(unnamed.of(references) == "passed" && unnamed.of(symbols) == "passed" && unnamed.states(symbols) == ["information"])
        // No name is taken from a script with a syntax error: what it defines is not known to either entry.
        let broken = try code("", "\ndef broken(:\n")
        #expect(broken.of(references) == "failed" && broken.of(symbols) == "unverified" && broken.states(symbols) == ["not_judged"])
        let label = try outcomes(["code"]) { $0.tex = $0.tex.replacingOccurrences(of: "def:threshold", with: "def_threshold"); $0.files["manuscript/docs/notes.md"]! += "`def_threshold`\n" }
        #expect(label.of(references) == "unverified" && label.states(references) == ["not_judged"] && label.of(symbols) == "passed")
    }

    @Test func `Open case 11, what S5 says of the thesis, the abstract and the plans`() throws {
        let dangling = try outcomes(["structure"]) { $0.structure["thesis"] = ["nobody"] }
        #expect(dangling.of("completeness.thesis-stated") == "failed" && dangling.of("index.plans-well-formed") == "passed")
        let parent = try outcomes(["structure"]) { article in
            var sections = article.structure["sections"] as! [Object]
            sections[1]["parent"] = "results"
            article.structure["sections"] = sections
        }
        #expect(parent.of("index.plans-well-formed") == "failed" && parent.of("completeness.thesis-stated") == "passed")
        #expect(parent.states("index.plans-well-formed") == ["against"], "once, though the report has it on the section too")
        #expect(parent.of("index.abstract-opens-nothing", 1) == "not_applicable")
    }

    @Test func `Open case 12, V1 on a field that may be left out`() throws {
        let found = try outcomes(["records"]) { $0.records = [Case.record("lean", "supported", on: 1)]; $0.records[0]["evidence_ref"] = 5 }
        #expect(found.of("index.records-well-formed") == "failed")
        #expect(found.of("index.records-name-propositions") == "unverified", "V1 stopped the other rules on the line")
    }

    @Test func `Open case 13, the article as one unit more is one of mechanical entries only`() throws {
        // A verdict on a retired proposition and one on a proposition to which the entry does not apply.
        let found = try outcomes([]) { article in
            article.rows.append(Self.retired())
            article.records = [Case.record("proofread", "refuted", on: 6, covers: Case.layers), Case.record("proofread", "refuted", on: 1, covers: Case.empirical)]
        }
        #expect(found.of("index.asserts-faithful") == nil && found.of("index.asserts-faithful", 6) == nil)
        #expect(found.of("truth.numbers-match-artifact") == nil && found.of("truth.numbers-match-artifact", 1) == "not_applicable")
        let table = try ObligationTable(String(contentsOfFile: Case.table, encoding: .utf8), name: "t")
        #expect(table.entries.allSatisfy { $0.unit == .proposition || $0.methods == nil })
    }

    // MARK: - When a report counts

    @Test func `A report that asked for less, or that is about other files, does not count`() throws {
        var article = Case()
        article.files["manuscript/propositions/other.jsonl"] = article.rows.dropLast().map { Case.json($0) + "\n" }.joined()
        article.files["old/main.tex"] = article.tex + "% old\n"
        let directory = Case.directory, commands = ObligationRun.commands
        func reason(_ name: String, _ arguments: [String]) throws -> String? {
            try article.write().check([name], changed: [name: arguments]).outcomes().uncounted(name)
        }
        for (name, arguments, words) in [
            ("structure", commands["structure"]! + ["--partial"], "it ran with `partial`, which changes what a rule asks for"),
            // Without the metadata the rules on the vocabularies do not run.
            ("ledger", ["validate", "ledger", "--jsonl", ObligationRun.ledger], "it did not judge \(directory)/_meta.json, the ledger's metadata"),
            ("order", ["ledger-order", "--jsonl", ObligationRun.ledger], "it did not judge manuscript/main.tex, a file of the manuscript"),
            ("order", ["ledger-order", "--jsonl", directory + "/other.jsonl", "--tex", "manuscript/main.tex"], "it did not judge \(ObligationRun.ledger), the ledger"),
            ("placeholders", ["placeholders", "--tex", "old/main.tex"], "it did not judge manuscript/main.tex, a file of the manuscript"),
            ("code", commands["code"]! + ["--fyi-min-length", "30"], "it ran with `fyi-min-length`, which changes what a rule asks for"),
            ("replaced", commands["replaced"]! + ["--ledger-dir", "old"], "it ran with `ledger-dir`, which changes what a rule asks for"),
        ] as [(String, [String], String)] { #expect(try reason(name, arguments) == words, "\(arguments)") }
        #expect(try reason("ledger", commands["ledger"]! + ["--strict"]) == nil)
        #expect(try reason("cites", ["cite-order"]) == nil)

        // The discourse file of another article says which citations are announced.
        article.files["old/discourse.jsonl"] = Case.json(["prop_id": Case.id(1), "opens": [["id": "a", "kind": "plan"]]] as Object) + "\n"
        #expect(try reason("cites", ["cite-order", "--discourse", "old/discourse.jsonl"]) == "it judged old/discourse.jsonl, which is no file of this article")
        // An included file without --main: the locations would be taken from the directory of that file.
        article.tex = article.tex.replacingOccurrences(of: "\n\\bibliography", with: "\n\\input{parts/more}\n\\bibliography")
        article.files["manuscript/parts/more.tex"] = "Practice lowers it again.\n"
        let part = ["validate", "coverage", "--tex", "manuscript/parts/more.tex", "--lines", "1-1", "--jsonl", ObligationRun.ledger]
        #expect(try reason("coverage", part) == "it did not take manuscript/main.tex for the main file, which --main names")
        #expect(try reason("coverage", part + ["--main", "manuscript/main.tex"]) == nil)
        // A report of a command that decides no entry.
        #expect(try reason("overlap", ["overlap", "--jsonl", ObligationRun.ledger, "--tex", "manuscript/main.tex"]) == nil)
    }

    /// A copy with the same bytes has another bibliography beside it, and other artifacts.
    @Test func `A report on a copy of the article does not count`() throws {
        var article = Case()
        article.files["old/main.tex"] = article.tex
        article.files["old/refs.bib"] = article.files["manuscript/refs.bib"]
        let run = try article.write().check(["citations"], changed: ["citations": ["audit", "citations", "--manuscript-root", "old"]])
        try run.write("manuscript/refs.bib", "@article{jones,\n  title = {Hearing}\n}\n")
        let copy = try run.outcomes()
        #expect(copy.uncounted("citations") == "it judged a copy of manuscript/main.tex, a file of the manuscript, and not the file itself")
        #expect(copy.of("truth.cited-keys-have-entries") == "unverified")
        // The run on the article itself finds the key without an entry.
        run.check(["citations"])
        #expect(try run.outcomes().of("truth.cited-keys-have-entries") == "failed")
    }

    @Test func `A report by another version of the tool does not count`() throws {
        let run = try Case().write().check(["placeholders"]), path = "r/placeholders.json"
        #expect(try run.outcomes().of("completeness.no-placeholder") == "passed")
        let text = try String(contentsOf: run.box.root.appendingPathComponent(path), encoding: .utf8)
        let own = "\"version\": \"\(PropositionsVersion.current)\""
        #expect(text.contains(own))
        try run.write(path, text.replacingOccurrences(of: own, with: "\"version\": \"0.0.1\""))
        let found = try run.outcomes()
        #expect(found.uncounted("placeholders") == "version 0.0.1 of the tool wrote it, and this is \(PropositionsVersion.current): run the check again")
        #expect(found.of("completeness.no-placeholder") == "unverified")
    }

    /// `\subfile` and `\import` bring in text that no check reads.
    @Test func `A file outside the input tree keeps the two entries on the whole text open`() throws {
        let found = try outcomes(["ledger", "coverage"], changed: ["coverage": ["validate", "coverage", "--tex", "manuscript/main.tex", "--lines", "3-18", "--jsonl", ObligationRun.ledger]]) {
            $0.tex = $0.tex.replacingOccurrences(of: "\n\\bibliography", with: "\n\\subfile{two}\n\\bibliography")
        }
        let why = #"not checked: what \subfile{two} names at main.tex:L17"#
        for entry in ["index.extraction-covers-text", "index.sections-have-propositions"] {
            #expect(found.of(entry) == "unverified" && found.why(entry).contains(why), "\(entry): \(found.why(entry))")
        }
    }

    @Test func `Metadata that is a link to nothing is a file that cannot be read`() throws {
        var article = Case()
        article.meta = nil
        let run = try article.write(), path = ObligationCase.directory + "/_meta.json"
        try FileManager.default.createSymbolicLink(at: run.box.root.appendingPathComponent(path), withDestinationURL: run.box.root.appendingPathComponent("nowhere.json"))
        #expect(run.command() == CommandResult(stderr: ["error: cannot read the metadata \(path)"], exitCode: 2))
    }

    /// The record has to name the file that the finding is in, so that a change of it opens the question again.
    @Test func `A judgement on the text names the file that it judges`() throws {
        let entry = "index.extraction-covers-text"
        func judged(_ files: [String: String]) throws -> ObligationRun.Outcomes {
            try outcomes(["coverage"]) { article in
                article.records = [Case.record("human", "supported", on: 1, judges: ("coverage:text", Case.bibliography), inputs: try article.inputs(1, files: files))]
            }
        }
        #expect(try judged(["../main.tex": "manuscript"]).of(entry) == "passed")
        #expect(try judged(["../../manuscript/refs.bib": "manuscript"]).states(entry) == ["not_judged"])
    }

    @Test func `A script or a document that is new takes the report of the code pass away`() throws {
        let run = try Case().write().check(["code"]), entry = "consistency.code-references-defined"
        #expect(try run.outcomes().of(entry) == "passed")
        #expect(try run.outcomes(code: false).uncounted("code") == "whether it read all the code can only be told with --code-root")
        try run.write("code/new.py", "x = 1\n")
        #expect(try (run.outcomes().uncounted("code") ?? "").hasSuffix("/code/new.py, which is there now"))
        run.check(["code"])
        #expect(try run.outcomes().uncounted("code") == nil)
        try run.write("manuscript/docs/more.md", "`gone_symbol`\n")
        #expect(try run.outcomes().of(entry) == "unverified")
        // The directory of the option is not the one that the pass read.
        let other = run.cli(["obligations", "--table", Case.table, "--code-root", "r", "--report", "r/code.json"])
        #expect(other.stdout.contains { $0.contains("NOT COUNTED r/code.json") })
    }

    @Test func `Two runs on parts of the text cover it together, and every file has to be covered`() throws {
        var article = Case()
        func coverage(_ file: String, _ lines: String) -> [String] { ["validate", "coverage", "--tex", "manuscript/" + file, "--main", "manuscript/main.tex", "--lines", lines, "--jsonl", ObligationRun.ledger] }
        article.records = [Case.record("human", "supported", on: 1, judges: ("coverage:text", Case.bibliography), inputs: try article.inputs(1, files: ["../main.tex": "manuscript"]))]
        let run = try article.write(), entry = "index.extraction-covers-text"
        // The names of other reports are free here.
        run.check(["placement", "cites"], changed: ["placement": coverage("main.tex", "3-7"), "cites": coverage("main.tex", "8-17")])
        #expect(try run.outcomes().why(entry) == "")
        #expect(try run.outcomes().states(entry) == ["judged_allowed"])

        article.tex = article.tex.replacingOccurrences(of: "\n\\bibliography", with: "\n\\input{more}\n\\bibliography")
        article.files["manuscript/more.tex"] = "Practice lowers it again.\n"
        let two = try article.write().check(["coverage"], changed: ["coverage": coverage("main.tex", "3-18")])
        #expect(try two.outcomes().why(entry).hasSuffix("not checked: manuscript/more.tex, 1 line(s) of its body from L1 to L1"))
        // What stands before \begin{document} is not the body.
        let whole = try Case().write().check(["coverage"], changed: ["coverage": coverage("main.tex", "1-18")])
        #expect(try whole.outcomes().why(entry) == "to be judged: \(Case.bibliography)")
    }

    /// What S9 accepts is written in the vocabulary, a file of the plugin like the table.
    @Test func `A vocabulary other than the one beside the table takes the report of the structure rules away`() throws {
        var article = Case()
        article.discourse[0]["move"] = "invented"
        article.files["catalog/vocabulary.yaml"] = "moves:\n  - id: invented\n    zh: some\n    does: some\nparagraph_types: []\n"
        article.files["catalog/obligations.yaml"] = try String(contentsOfFile: Case.table, encoding: .utf8)
        let run = try article.write().check(["structure"], changed: ["structure": ObligationRun.commands["structure"]! + ["--vocabulary", "catalog/vocabulary.yaml"]])
        #expect(try run.outcomes().uncounted("structure") == "it judged catalog/vocabulary.yaml, which is not the vocabulary beside the table")
        #expect(run.command(table: "catalog/obligations.yaml").stdout.allSatisfy { !$0.contains("NOT COUNTED") })
    }

    /// A finding of any report that counts stands, and a unit that one of them examined is examined.
    @Test func `Two reports of one command count together`() throws {
        var article = Case()
        article.rows[0]["cites"] = [Case.id(3)]
        article.discourse[0]["opens"] = [["id": "q1", "kind": "plan"]]
        let run = try article.write().check(["cites"]), entry = "dependence.cites-backward"
        let one = try run.outcomes()
        #expect(one.of(entry, 1) == "passed" && one.states(entry, 1) == ["allowed"], "announced")
        run.check(["order"], changed: ["order": ["cite-order"]])
        let two = try run.outcomes()
        #expect(two.of(entry, 1) == "unverified" && two.states(entry, 1).sorted() == ["allowed", "not_judged"])
    }

    // MARK: - Entries verified by methods

    @Test func `A check passes by a reading and a second one that show what they read`() throws {
        func run(_ edit: (inout Case, [String: Object]) throws -> [Object]) throws -> ObligationRun.Outcomes {
            try outcomes([]) { article in
                var good: [String: Object] = [:]
                for (key, method, model, covers, n) in [("one", "proofread", "one", Case.layers, 2), ("two", "cross_model", "two", Case.layers, 2),
                                                        ("data", "proofread", "one", Case.empirical, 4), ("data two", "cross_model", "two", Case.empirical, 4)] {
                    good[key] = Case.record(method, "supported", on: n, model: model, covers: covers,
                                            inputs: n == 2 ? try article.inputs(2, cited: [1]) : try article.inputs(4, files: ["../../code/fit.py": "artifact"]))
                }
                article.records = try edit(&article, good)
            }
        }
        func changed(_ record: Object?, _ key: String, _ value: Any?) -> Object { var record = record!; record[key] = value; return record }
        let imply = "support.cites-imply", faithful = "index.asserts-faithful", numbers = "truth.numbers-match-artifact"
        let good = try run { [$1["one"]!, $1["two"]!, $1["data"]!, $1["data two"]!] }
        #expect(good.of(imply, 2) == "passed" && good.of(faithful, 2) == "passed" && good.of(numbers, 4) == "passed")
        #expect(good.of(faithful, 4) == "unverified", "the empirical walk does not cover the layers of the other")
        #expect(good.why(faithful, 4) == "no proofread record that counts supports proofread:L1; no cross_model record that counts supports proofread:L1")

        for (records, entry, n, words) in [
            ({ [$1["one"]!] }, imply, 2, "no cross_model record that counts supports proofread:L4"),
            ({ [$1["one"]!, changed($1["two"], "inputs", nil)] }, imply, 2, "the cross_model record on line 2 does not show that it read the present version"),
            ({ [$1["one"]!, changed($1["two"], "reader", ["model": "one"])] }, imply, 2, "the cross_model record on line 2 is by the model of the first reading"),
            ({ [changed($1["one"], "reader", nil), $1["two"]!] }, imply, 2, "the proofread record on line 1 does not name its model"),
            ({ [changed($1["one"], "inputs", try $0.inputs(2)), $1["two"]!] }, imply, 2, "the proofread record on line 1 does not name the cited \(Case.id(1)) among what it read"),
            ({ [changed($1["data"], "inputs", try $0.inputs(4)), $1["data two"]!] }, numbers, 4, "the proofread record on line 1 names no artifact among what it read"),
            ({ [$1["one"]!, $1["two"]!, ["prop_id": Case.id(2)]] }, imply, 2, "line 3 of the records has an error and may hold a verdict on it"),
            ({ [$1["one"]!, changed($1["two"], "status", "partial")] }, imply, 2, "the cross_model reading of derivation is partial: records line 2"),
            // The proposition was changed after the reading.
            ({ let old = [$1["one"]!, $1["two"]!]; $0.rows[1]["asserts"] = ["other"]; return old }, imply, 2,
             "no proofread record that counts supports proofread:L4; no cross_model record that counts supports proofread:L4"),
        ] as [((inout Case, [String: Object]) throws -> [Object], String, Int, String)] {
            #expect(try run(records).why(entry, n) == words)
        }
        // Each artifact that the proposition names has to be among what was read, whatever directory the ledger writes it from.
        for (paths, words) in [(["code/fit.py"], ""), (["fit.py"], ""), (["../code/fit.py"], ""),
                               (["code/fit.py", "table.csv"], "the proofread record on line 1 does not name the artifact table.csv among what it read")] as [([String], String)] {
            let found = try outcomes([]) { article in
                article.rows[3]["artifacts"] = paths.map { ["path": $0] }
                let inputs = try article.inputs(4, files: ["../../code/fit.py": "artifact"])
                article.records = [("proofread", "one"), ("cross_model", "two")].map { method, model in
                    Case.record(method, "supported", on: 4, model: model, covers: Case.empirical, inputs: inputs)
                }
            }
            #expect(found.of(numbers, 4) == (words.isEmpty ? "passed" : "unverified") && found.why(numbers, 4).hasPrefix(words), "\(paths): \(found.why(numbers, 4))")
        }
        // Two ways of writing one model are one model.
        let named = try run { [changed($1["one"], "reader", ["model": "claude-opus-5-6"]), changed($1["two"], "reader", ["model": "Claude Opus 5.6"])] }
        #expect(named.why(imply, 2) == "the cross_model record is not by another model than the proofread record")
        // L1 compares the asserts with the text of the proposition, and needs no cited one.
        #expect(try run { [changed($1["one"], "inputs", try $0.inputs(2)), $1["two"]!] }.of(faithful, 2) == "passed")
        // The walk of the ledger alone covers L1 and not L4.
        let ledger = try run { [changed($1["one"], "covers", Reading.ledger.checks), changed($1["two"], "covers", Reading.ledger.checks)] }
        #expect(ledger.of(faithful, 2) == "passed" && ledger.of(imply, 2) == "unverified")
    }

    // spec-example: obligation-outcomes / a layer that is read across the manuscript
    @Test func `The layers read across the manuscript need its files among what was read`() throws {
        let across = ["support.strength-matches-test", "consistency.variable-roles", "support.exposures-separable"]
        func run(_ files: [String: String]) throws -> ObligationRun.Outcomes {
            try outcomes([]) { article in
                let inputs = try article.inputs(4, files: files)
                article.records = [("proofread", "one"), ("cross_model", "two")].map { method, model in
                    Case.record(method, "supported", on: 4, model: model, covers: Case.empirical, inputs: inputs)
                }
            }
        }
        let script = ["../../code/fit.py": "artifact"]
        let alone = try run(script), both = try run(script.merging(["../main.tex": "manuscript"]) { $1 })
        for entry in across {
            #expect(alone.of(entry, 4) == "unverified" && both.of(entry, 4) == "passed", "\(entry): \(both.why(entry, 4))")
            #expect(alone.why(entry, 4).contains("main.tex, "), "\(alone.why(entry, 4))")
        }
        #expect(alone.of("truth.numbers-match-artifact", 4) == "passed", "E1 asks for the artifact alone")
    }

    /// A verdict against the proposition that is out of date fails nothing, and nothing passes until it is answered.
    @Test func `An outdated verdict against a proposition is answered by what read the same things`() throws {
        let numbers = "truth.numbers-match-artifact", script = "../../code/fit.py"
        func run(_ first: (method: String, covers: [String]), listing file: String? = nil, naming: Bool = false) throws -> ObligationRun.Outcomes {
            try outcomes(["records"]) { article in
                var old = try article.inputs(4, files: [script: "artifact"])
                old[1]["sha256"] = String(repeating: "0", count: 64)
                article.records = [Case.record(first.method, "refuted", on: 4, model: "one", covers: first.covers, inputs: old)]
                guard let file else { return }
                for (method, model) in [("proofread", "one"), ("cross_model", "two")] {
                    var record = Case.record(method, "supported", on: 4, model: model, covers: Case.empirical, inputs: try article.inputs(4, files: [file: "artifact"]), date: "2026-12-21")
                    record["evidence_ref"] = "again"
                    if naming, method == first.method { record["supersedes"] = [CanonicalJSON.digest(try JSONValue.parse(Case.json(article.records[0])))] }
                    article.records.append(record)
                }
            }
        }
        let other = "../../manuscript/refs.bib", walk = Case.empirical
        for method in ["proofread", "cross_model"] {
            // The later readings leave out the script that was found wrong.
            let left = try run((method, walk), listing: other)
            #expect(left.of(numbers, 4) == "unverified" && left.of("truth.not-refuted", 4) == "unverified")
            #expect(left.why(numbers, 4) == "the \(method) reading of empirical was against an earlier version, and no verdict on the present one that read the same things stands instead: records line 1")
            #expect(left.why("truth.not-refuted", 4).hasPrefix("not checked: the verdict against it on line(s) 1 is about an earlier version"))
            // They list it as it is now, or one names the earlier record.
            for answered in [try run((method, walk), listing: script), try run((method, walk), listing: other, naming: true)] {
                #expect(answered.of(numbers, 4) == "passed" && answered.of("truth.not-refuted", 4) == "passed", "\(answered.why(numbers, 4))")
            }
        }
        // Alone it does not fail the entry either.
        let alone = try run(("proofread", walk))
        #expect(alone.of(numbers, 4) == "unverified" && alone.of("truth.not-refuted", 4) == "unverified")
        // It keeps the checks that its reading covered from passing, and no others.
        let layer = try run(("proofread", ["proofread:E1"]), listing: script)
        #expect(layer.of(numbers, 4) == "unverified" && layer.of("truth.quantity-computable", 4) == "passed")
        // Of a method that the entry does not list it counts under the entry on verdicts alone.
        let person = try run(("human", walk), listing: script)
        #expect(person.of(numbers, 4) == "passed" && person.of("truth.not-refuted", 4) == "unverified")
    }

    @Test func `An outdated judgement that a warning is right is answered before the warning is set aside`() throws {
        let entry = "commitment.announcements-kept-nearby"
        func late(_ judgements: (String) throws -> [Object]) throws -> ObligationRun.Outcomes {
            func edit(_ records: [Object]) -> (inout Case) -> Void { { $0.discourse[0]["opens"] = [["id": "q1", "kind": "announcement"]]; $0.records = records } }
            let message = String(try outcomes(["structure"], edit([])).why(entry, 1).dropFirst("to be judged: ".count))
            return try outcomes(["structure"], edit(try judgements(message)))
        }
        func judged(_ method: String, _ status: String, _ message: String, _ inputs: [Object]) -> Object {
            Case.record(method, status, on: 1, judges: ("structure:S6", message), inputs: inputs)
        }
        let present = try Case().inputs(1), both = try Case().inputs(1, files: ["../../manuscript/refs.bib": "manuscript"])
        var old = both
        old[1]["sha256"] = String(repeating: "0", count: 64)
        let left = try late { [judged("human", "refuted", $0, old), judged("human", "supported", $0, present)] }
        #expect(left.of(entry, 1) == "unverified" && left.states(entry, 1) == ["not_judged"])
        #expect(left.why(entry, 1).hasSuffix(" (judged against it in an earlier version, and not answered: records line 1)"))
        #expect(try late { [judged("human", "refuted", $0, old), judged("human", "supported", $0, both)] }.of(entry, 1) == "passed")
        // One of another method is not answered by it, as with the verdicts on a proposition.
        #expect(try late { [judged("proofread", "refuted", $0, old), judged("human", "supported", $0, both)] }.of(entry, 1) == "unverified")
        #expect(try late { [judged("human", "partial", $0, old)] }.of(entry, 1) == "unverified")
    }

    @Test func `Nothing to compare settles no unit where the rule left something unread`() throws {
        func labels(_ citation: String) throws -> ObligationRun.Outcomes { try outcomes(["citations"]) { $0.tex = $0.tex.replacingOccurrences(of: #"\cite{smith}"#, with: citation) } }
        let entry = "completeness.no-leaked-labels"
        #expect(try labels("as others say").of(entry) == "passed")
        let unread = try labels(#"as \cite , says"#)
        #expect(unread.of(entry) == "unverified")
        #expect(unread.why(entry).hasPrefix("not checked: nothing to compare in what was read; not read as a citation, because no keys follow: "))
        // Beside a citation that was read, what the rule could not read of the article is no reason.
        #expect(try labels(#"\cite{smith}, as \cite , says"#).of(entry) == "passed")
    }

    /// The readings of docs/READINGS.md, each with what its section lists under `inputs`.
    // spec-example: obligation-outcomes / what a reading has to name
    @Test func `A reading for the table passes when it names everything that it read`() throws {
        let contradiction = "proofread:contradiction", structure = "proofread:structure", profile = "proofread:profile"
        let dataClass = "proofread:data-class", interpretation = "proofread:interpretation"
        let entries = [contradiction: "consistency.no-contradiction", structure: "index.structure-faithful", profile: "index.profile-fits-manuscript",
                       dataClass: "index.data-claims-carry-data-class", interpretation: "placement.method-does-not-interpret-default"]
        #expect(Set(entries.keys) == Set(Reading.ofTheTable))
        /// The outcome with both records, and the reason when the first one leaves out one input.
        func check(_ check: String, on n: Int, without ref: String? = nil, _ edit: (inout Case) throws -> Void = { _ in }) throws -> (String?, String) {
            let found = try outcomes([]) { article in
                if [profile, interpretation].contains(check) { article.meta = ["schema_version": "1.10"] }
                try edit(&article)
                article.records = try article.reading(check, on: n)
                if let ref {
                    let inputs = article.records[0]["inputs"] as! [Object]
                    article.records[0]["inputs"] = inputs.filter { $0["ref"] as? String != ref }
                    #expect((article.records[0]["inputs"] as! [Object]).count == inputs.count - 1, "\(ref)")
                }
            }
            return (found.of(entries[check]!, n), found.why(entries[check]!, n))
        }
        for (name, n) in [(contradiction, 4), (structure, 4), (profile, 4), (dataClass, 4), (interpretation, 3)] {
            #expect(try check(name, on: n) == ("passed", ""), "\(name)")
        }
        let directory = Case.directory
        let left: [(String, Int, String, String)] = [
            (contradiction, 4, Case.id(5), "\(Case.id(5)) among what it read, which is in a comparison group with the proposition"),
            (contradiction, 4, "../main.tex", "manuscript/main.tex, a file of the manuscript, among what it read"),
            (structure, 4, "structure.json", "\(directory)/structure.json, the structure file, among what it read"),
            (structure, 4, "discourse.jsonl", "\(directory)/discourse.jsonl, the discourse file, among what it read"),
            (structure, 4, "../main.tex", "manuscript/main.tex, a file of the manuscript, among what it read"),
            (profile, 4, "_meta.json", "\(directory)/_meta.json, the ledger's metadata, among what it read"),
            (profile, 4, "../main.tex", "manuscript/main.tex, a file of the manuscript, among what it read"),
            (dataClass, 4, "../main.tex", "manuscript/main.tex, a file of the manuscript, among what it read"),
            (interpretation, 3, "structure.json", "\(directory)/structure.json, the structure file, among what it read"),
            (interpretation, 3, "../main.tex", "manuscript/main.tex, a file of the manuscript, among what it read"),
        ]
        for (name, n, ref, words) in left {
            #expect(try check(name, on: n, without: ref) == ("unverified", "the proofread record on line 1 does not name \(words)"), "\(name) \(ref)")
        }
        // A ledger without metadata has the default profile, and there is no such file to name.
        #expect(try check(profile, on: 4) { $0.meta = nil }.0 == "passed")
        // Every file of the manuscript has to be named, not only the main one.
        let part = try check(dataClass, on: 4) { article in
            article.tex = article.tex.replacingOccurrences(of: "\\section{Results}", with: "\\input{part}\n\\section{Results}")
            article.files["manuscript/part.tex"] = "More.\n"
        }
        #expect(part == ("unverified", ["proofread", "cross_model"].enumerated().map {
            "the \($1) record on line \($0 + 1) does not name manuscript/part.tex, a file of the manuscript, among what it read"
        }.joined(separator: "; ")))
    }

    /// `supported` says that a proposition was compared with all it shares something with.
    // spec-example: obligation-outcomes / a contradiction that was not looked for everywhere
    @Test func `A favourable reading of contradictions needs the whole of each comparison group`() throws {
        let entry = "consistency.no-contradiction"
        func why(on n: Int = 4, _ edit: @escaping (inout Case) throws -> Void) throws -> [String] {
            let found = try outcomes([]) { try edit(&$0); $0.records = try $0.reading("proofread:contradiction", on: n) }
            #expect(found.of(entry, n) == (found.why(entry, n).isEmpty ? "passed" : "unverified"))
            return found.why(entry, n).components(separatedBy: "; the cross_model ")
        }
        #expect(try why { _ in } == [""])
        // A proposition that is new and shares an object with it: the records are of the present version, and lack it.
        let new = Case.row(6, "New.", "L15", type: "claim", evidence: "derived")
        #expect(try why { article in
            article.rows[3]["mathematical_objects"] = ["t"]
            article.rows.append(new.merging(["mathematical_objects": ["t"]]) { $1 })
        }.first == "the proofread record on line 1 does not name \(Case.id(6)) among what it read, which is in a comparison group with the proposition")
        // So does one of a group that the command leaves out for its size.
        #expect(try why { article in
            for n in 0..<25 {
                var row = new
                row["id"] = "p\(n)"
                row["mathematical_objects"] = ["s"]
                article.rows.append(row)
            }
            article.rows[3]["mathematical_objects"] = ["s"]
        }.first == "the proofread record on line 1 does not name p0 among what it read, which is in a comparison group with the proposition")
        // It is in no group, or a field of it cannot be read.
        #expect(try why { $0.rows[1]["cites"] = []; $0.rows[3]["cites"] = []; $0.rows[4]["cites"] = [Case.id(2)] }.first
            == "the proofread record on line 1 cannot show what the proposition was compared with: it shares no object, no citation and no artifact with another proposition")
        #expect(try why { $0.rows[3]["introduces"] = "t" }.first
            == "the proofread record on line 1 cannot show what the proposition was compared with: not read: its introduces is not a list of strings")
        // What asserts nothing can be denied by nothing.
        #expect(try why(on: 3) { article in
            article.rows[2]["claim_type"] = "connective"
            article.rows[2]["asserts"] = nil
        } == [""])
    }
}
