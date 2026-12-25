import Foundation
import Testing
@testable import PropositionsKit

/// The cases of the guard (`ObligationGuard`): the committed table and documents have no problem, and each thing
/// that the guard refuses is reported on a copy of the table with that one thing changed in memory. A case names
/// its refusal, so it fails when the guard no longer reports it, whatever else is reported for the same change.
@Suite struct ObligationGuardTests {
    typealias Guard = ObligationGuard

    static func text(_ path: String) throws -> String {
        try String(contentsOf: repositoryRoot.appendingPathComponent("plugins/propositions/" + path), encoding: .utf8)
    }

    /// The committed table, read as the command reads it.
    static let committed = Result { try CatalogFile.parse(text("catalog/obligations.yaml"), nested: true) }

    private static let unchanged = Guard.problems((try? committed.get()) ?? .null)

    private static func entry(_ id: String) throws -> JSONValue {
        try #require(try committed.get()["entries"]?.array?.first { $0["id"]?.string == id }, "no entry \(id)")
    }

    private static func entries(checkedBy check: String) throws -> [JSONValue] {
        (try committed.get()["entries"]?.array ?? []).filter { $0["check"]?.string == check }
    }

    // MARK: - What is committed

    /// So the entries of `ObligationGuard.reviewed` have the values that the specification gives.
    // spectra-scenario: article-obligations / An id outside the inventory is refused / the placement obligations
    // spectra-scenario: article-obligations / An id outside the inventory is refused / the placeholder obligation
    // spec-example: article-obligations / the obligation on verdicts
    // spec-example: article-obligations / the entries that a reading decides
    @Test func `The table has no problem`() throws {
        _ = try Self.committed.get()
        #expect(Self.unchanged.isEmpty, "\(Self.unchanged.map(\.message).joined(separator: "\n"))")
    }

    @Test func `The two documents have no problem`() throws {
        var problems: [Guard.Problem] = Guard.documentProblems(try Self.text("docs/OBLIGATIONS.md"), try Self.committed.get())
        problems += Guard.verificationProblems(try Self.text("docs/VERIFICATION.md"))
        #expect(problems.isEmpty, "\(problems.map(\.message).joined(separator: "\n"))")
    }

    /// The guard holds no list of its own of the values: a value that a validator gains has to be placed.
    @Test func `The vocabularies are those by which the validators judge`() {
        #expect(Guard.vocabulary["profile"] == ["default", "empirical"])
        #expect(Guard.vocabulary["claim_type"]?.contains("claim") == true && Guard.vocabulary["claim_type"]?.contains("result") == true)
        #expect(Guard.vocabulary["evidence_class"]?.contains("derived") == true && Guard.vocabulary["evidence_class"]?.contains("measured") == true)
        #expect(Guard.vocabulary["opens"] == StructureVocabulary.kinds && Guard.vocabulary["section_role"] == StructureVocabulary.roles)
        #expect(Set(Guard.vocabulary.keys) == Set(Guard.appliesKeys))
        #expect(LedgerVocabulary.verificationMethods.contains("cross_model"))
        // The command reads the same.
        #expect(ObligationTable.vocabulary == Guard.vocabulary && ObligationTable.keys == Guard.entryKeys)
    }

    // spec-example: article-obligations / the two entries for the citation graph
    @Test func `The citation graph has an entry on cycles and one on uncited propositions`() throws {
        let graph = try Self.entries(checkedBy: "ledger:R3")
        let cycle = graph.filter { $0["class"]?.string == "obligation" && $0["group"]?.string == "dependence" }
        #expect(graph.count >= 2 && cycle.map { $0["on_warning"]?.string } == ["judge"])
        let criterion = try #require(cycle.first?["criterion"]?.string)
        #expect(criterion.contains("cycle") || criterion.contains("path"), "\(criterion)")
        #expect(graph.filter { $0["on_warning"]?.string == "info" }.map { $0["id"]?.string } == ["index.proposition-is-cited"])
    }

    // spec-example: article-obligations / the forward-citation obligation
    @Test func `The forward-citation entry names what may point forward, and the document quotes it`() throws {
        let criterion = try #require(try Self.entry("dependence.cites-backward")["criterion"]?.string)
        for exception in ["roadmap", "promissory note", "abstract"] { #expect(criterion.contains(exception), "\(criterion)") }
        #expect(try Self.text("docs/OBLIGATIONS.md").contains("criterion: \"\(criterion)\""))
    }

    /// The other entries of the review are pinned by `ObligationGuard.reviewed`; these two are told by their check.
    // spec-example: article-obligations / the entries the maintainer reviewed
    @Test(arguments: [("structure:S6", "obligation"), ("ledger:R1.5", "precondition")])
    func `A reviewed check without a pinned entry has one entry, and its warning is judged`(check: String, kind: String) throws {
        let found = try Self.entries(checkedBy: check)
        #expect(found.map { [$0["class"]?.string, $0["on_warning"]?.string] } == [[kind, "judge"]])
    }

    // MARK: - The refusals

    /// One change of the table, and what has to be reported of it.
    struct Case: Sendable, CustomTestStringConvertible {
        let name: String
        let refusal: Guard.Refusal
        /// What the message holds: the entry and the value or key concerned.
        let words: [String]
        var vocabulary = Guard.vocabulary
        let change: @Sendable (inout JSONValue) -> Void
        var testDescription: String { name }

        init(_ name: String, _ refusal: Guard.Refusal, _ words: [String], vocabulary: [String: [String]] = Guard.vocabulary, _ change: @escaping @Sendable (inout JSONValue) -> Void) {
            (self.name, self.refusal, self.words, self.vocabulary, self.change) = (name, refusal, words, vocabulary, change)
        }
    }

    /// A precondition decided by a script, a gap, and an obligation decided by a reading.
    static let index: String = "index.text-in-manuscript", gap: String = "dependence.symbols-introduced", model: String = "support.cites-imply"

    // The cases stand in lists of one kind, each with its type written: the compiler gives up on a long
    // expression that mixes literals and closures.
    static let ofTheTopLevel: [Case] = ofTheKeysAndGroups + ofTheEntryList

    private static let ofTheKeysAndGroups: [Case] = [
        Case("unknown top-level key", .topLevelKeyUnknown, ["'notes'"]) { $0["notes"] = .array([]) },
        Case("no unconstrained", .topLevelKeyMissing, ["'unconstrained'"]) { $0["unconstrained"] = nil },
        Case("no groups", .groupsAreNoList, ["groups is not a list"]) { $0["groups"] = .null },
        Case("a group that is text", .groupIsNoMapping, ["group 4 is not a mapping"]) { $0.editGroup(3) { $0 = .string("support") } },
        // spec-example: article-obligations / a ninth group
        Case("ninth group", .groupUnknown, ["'style'"]) { $0.append("groups", #"{"id": "style", "zh": "文", "does": "Protects style."}"#) },
        Case("groups in another order", .groupsOutOfOrder, ["not the eight in order"]) { $0["groups"] = .array($0["groups"]!.array!.reversed()) },
        Case("unknown group key", .groupKeyUnknown, ["'support'", "'note'"]) { $0.editGroup(3) { $0["note"] = .string("x") } },
        Case("group without its Chinese label", .groupTextMissing, ["'support'", "zh"]) { $0.editGroup(3) { $0["zh"] = nil } },
        Case("group that does not say what it does", .groupTextMissing, ["'support'", "does"]) { $0.editGroup(3) { $0["does"] = .string(" ") } },
        Case("axiom given as null", .axiomMalformed, ["'support'", "axiom None"]) { $0.editGroup(3) { $0["axiom"] = .null } },
        Case("axiom without its domain", .axiomMalformed, ["'support'", "'A4'"]) { $0.editGroup(3) { $0["axiom"] = .string("A4") } },
        Case("dependence names another axiom", .axiomOfGroupChanged, ["'dependence'", "A1_no_forward_dependence"]) {
            $0.editGroup(0) { $0["axiom"] = .string("academic-writing/A2_other") }
        },
        Case("motivation names another axiom", .axiomOfGroupChanged, ["'motivation'", "A2_motivated_by_prefix"]) {
            $0.editGroup(1) { $0["axiom"] = .string("academic-writing/A1_no_forward_dependence") }
        },
        Case("motivation names no axiom", .axiomOfGroupChanged, ["'motivation'", "A2_motivated_by_prefix"]) { $0.editGroup(1) { $0["axiom"] = nil } },
    ]

    private static let ofTheEntryList: [Case] = [
        Case("entries is a number", .entriesAreNoList, ["entries is not a list"]) { $0["entries"] = Guard.json("1") },
        Case("an entry that is text", .entryIsNoMapping, ["entry 1 is not a mapping"]) { $0["entries"] = .array([.string("x")] + $0["entries"]!.array!) },
    ]

    static let ofAnEntry: [Case] = {
        var all: [Case] = ofTheEntryKeys
        all += ofTheApplicability
        all += ofTheCheck
        all += ofTheVerification
        all += Guard.requiredKeys.map { (key: String) -> Case in
            Case.set("no \(key)", .entryKeyMissing, [key == "id" ? "entry 1" : index, "\(key) is missing"], index, key, nil)
        }
        return all
    }()

    private static let ofTheEntryKeys: [Case] = [
        Case("repeated id", .idRepeated, [gap]) { $0.append("entries", $0.entry(gap)) },
        // spec-example: article-obligations / an entry key outside the closed set
        .set("unknown entry key", .entryKeyUnknown, [index, "'example'"], index, "example", "\"x\""),
        .set("external_source that is not true", .externalSourceNotTrue, [index, "'yes'"], index, "external_source", "\"yes\""),
        .set("external_source set to false", .externalSourceNotTrue, [index, "False"], index, "external_source", "false"),
        .set("id with a capital letter", .idMalformed, ["index.Text", "id is not"], index, "id", "\"index.Text\""),
        .set("id is a list", .idMalformed, ["entry 1", "id is not"], index, "id", #"["a"]"#),
        .set("third class", .classUnknown, [index, "'information'"], index, "class", "\"information\""),
        .set("class is a mapping", .classUnknown, [index, "class {'a': 1}"], index, "class", #"{"a": 1}"#),
        .set("precondition with a group", .preconditionWithGroup, [index], index, "group", "\"support\""),
        .set("precondition without the index prefix", .preconditionPrefix, ["info.text", "index."], index, "id", "\"info.text\""),
        .set("obligation without a group", .obligationWithoutGroup, [model, "None"], model, "group", nil),
        .set("obligation of a ninth group", .obligationWithoutGroup, [model, "'style'"], model, "group", "\"style\""),
        .set("obligation without its group prefix", .obligationPrefix, ["truth.cites-imply", "support."], model, "id", "\"truth.cites-imply\""),
        .set("third unit", .unitUnknown, [index, "'section'"], index, "unit", "\"section\""),
        .set("two-line criterion", .criterionNotOneLine, [index], index, "criterion", #""One thing.\nAnother.""#),
        .set("criterion over 200 characters", .criterionNotOneLine, [index], index, "criterion", "\"\(String(repeating: "x", count: 201))\""),
        .set("blank criterion", .criterionNotOneLine, [index], index, "criterion", "\" \""),
    ]

    private static let ofTheApplicability: [Case] = [
        .set("applies given as null", .appliesIsNoMapping, [index], index, "applies", "null"),
        .set("optional sidecar field as a key", .appliesKeyUnknown, [index, "'move'"], index, "applies", #"{"move": ["define"]}"#),
        .set("empty value list", .appliesValuesAreNoList, [index, "claim_type"], index, "applies", #"{"claim_type": []}"#),
        // spec-example: article-obligations / a claim type that no profile accepts
        .set("value outside the vocabulary", .valueOutsideVocabulary, [index, "'lemma'"], index, "applies", #"{"claim_type": ["lemma"]}"#),
        .set("mixed types in applies", .valueOutsideVocabulary, [model, "profile value 1"], model, "applies", #"{"profile": [1, "empirical"]}"#),
        Case("article unit keyed on a proposition field", .articleAppliesByMore, [index, "claim_type"]) {
            $0.edit(index) { $0["unit"] = .string("article"); $0["applies"] = Guard.json(#"{"claim_type": ["claim"]}"#) }
        },
    ]

    private static let ofTheCheck: [Case] = [
        .set("check outside the inventory", .checkUnknown, [index, "'ledger:R6'"], index, "check", "\"ledger:R6\""),
        .set("gap without an owner", .gapWithoutOwner, [gap], gap, "owner", nil),
        .set("gap whose owner is no issue number", .gapWithoutOwner, [gap], gap, "owner", "0"),
        .set("gap whose owner is true", .gapWithoutOwner, [gap], gap, "owner", "true"),
        .set("owner on an implemented check", .ownerWithoutGap, [index], index, "owner", "46"),
        Case("empirical layer without the profile limit", .empiricalLayerApplies, [model, "profile [empirical]"]) {
            $0.edit(model) { $0["check"] = .string("proofread:E3"); $0["applies"] = nil }
        },
        Case("empirical layer that reaches a proposition without data", .empiricalLayerApplies, [model, "evidence_class"]) {
            $0.edit(model) { $0["check"] = .string("proofread:E3"); $0["applies"] = Guard.json(#"{"profile": ["empirical"]}"#) }
        },
        .set("unwalked layer without the profile limit", .empiricalLayerApplies, ["support.exposures-separable"], "support.exposures-separable", "applies", nil),
    ]

    private static let ofTheVerification: [Case] = [
        .set("verified_by is text", .verifiedByIsNoList, [model], model, "verified_by", "\"proofread\""),
        .set("unknown method", .methodUnknown, [model, "'oracle'"], model, "verified_by", #"["proofread", "cross_model", "oracle"]"#),
        .set("proofread without cross_model", .proofreadAlone, [model], model, "verified_by", #"["proofread"]"#),
        .set("mechanical source verified by a method", .mechanicalSourceByMethod, [index, "ledger"], index, "verified_by", #"["human"]"#),
        .set("article unit verified by a method", .articleByMethod, [model], model, "unit", "\"article\""),
        .set("reading that no reader makes", .readingWithoutProofread, [model], model, "verified_by", #"["human"]"#),
        .set("mechanical entry without a warning rule", .warningRuleUnknown, [index, "None"], index, "on_warning", nil),
        .set("third warning value", .warningRuleUnknown, [index, "'none'"], index, "on_warning", "\"none\""),
        .set("warning rule on an entry that a reading decides", .warningRuleWithoutScript, [model], model, "on_warning", "\"judge\""),
        .set("entry passing on a warning nobody reviewed", .informationNotReviewed, ["index.sections-have-propositions"], "index.sections-have-propositions", "on_warning", "\"info\""),
        .set("another entry of a reviewed check passing on a warning", .informationNotReviewed, ["dependence.cites-acyclic"], "dependence.cites-acyclic", "on_warning", "\"info\""),
        .set("reviewed entry pointed at another check", .informationNotReviewed, ["index.arcs-do-not-cross"], "index.arcs-do-not-cross", "check", "\"structure:S8\""),
        Case("info on an entry with no id", .informationNotReviewed, ["entry 1"]) { $0.edit(index) { $0["on_warning"] = .string("info"); $0["id"] = .array([.string("a")]) } },
    ]

    static let ofTheAccount: [Case] = {
        var all: [Case] = ofEachCheck
        all += ofEachField
        all += ofTheUnconstrained
        return all
    }()

    /// The table without the entries that name a check.
    private static func without(_ check: String, _ table: inout JSONValue) {
        table["entries"] = .array(table["entries"]!.array!.filter { (entry: JSONValue) -> Bool in entry["check"]?.string != check })
    }

    /// Every check that is implemented, one at a time.
    private static let ofEachCheck: [Case] = Guard.inventory.map { (check: String) -> Case in
        Case("no entry for \(check)", .checkNamedByNoEntry, ["'\(check)'"]) { without(check, &$0) }
    }

    private static let ofEachField: [Case] = Guard.accountedFields.map { (field: String) -> Case in
        // spec-example: article-obligations / a claim type added to the ledger validator
        // spec-example: article-obligations / a section role added to the structure validator
        let word: String = ["claim_type": "conjecture", "section_role": "afterword"][field] ?? "new_value"
        var more: [String: [String]] = Guard.vocabulary
        more[field]!.append(word)
        return Case("new value of \(field)", .valueNotPlaced, [field, "'\(word)'"], vocabulary: more) { _ in }
    }

    private static let ofTheUnconstrained: [Case] = [
        Case("value named and listed", .valuePlacedTwice, ["section_role", "'appendix'", "both"]) { $0.edit(index) { $0["applies"] = Guard.json(#"{"section_role": ["appendix"]}"#) } },
        Case("value no longer listed", .valueNotPlaced, ["section_role", "'appendix'"]) { table in
            table["unconstrained"] = .array(table["unconstrained"]!.array!.filter { $0["value"]?.string != "appendix" })
        },
        Case("unconstrained is a number", .unconstrainedIsNoList, ["unconstrained is not a list"]) { $0["unconstrained"] = Guard.json("3") },
        .listed("item without a reason", .unconstrainedKeys, ["why"], #"{"field": "section_role", "value": "appendix"}"#),
        .listed("item with a fourth key", .unconstrainedKeys, ["why"], #"{"field": "section_role", "value": "appendix", "why": "x", "note": "y"}"#),
        .listed("item that is text", .unconstrainedKeys, ["why"], "\"appendix\""),
        .listed("field not accounted", .unconstrainedField, ["'move'"], #"{"field": "move", "value": "define", "why": "Not a field."}"#),
        .listed("listed value outside the vocabulary", .unconstrainedValue, ["'afterword'"], #"{"field": "section_role", "value": "afterword", "why": "Not a role."}"#),
        .listed("reason of two lines", .unconstrainedReason, ["why is not one line"], #"{"field": "section_role", "value": "appendix", "why": "One.\nTwo."}"#),
        .listed("blank reason", .unconstrainedReason, ["why is not one line"], #"{"field": "section_role", "value": "appendix", "why": ""}"#),
    ]

    /// Every pinned entry, gone and with each of its pinned keys changed. The two that are still gaps are among them
    /// by name: `truth.cited-work-agrees` (#50) and `motivation.called-for-by-prefix` (#141).
    static let ofTheReview: [Case] = {
        var all: [Case] = Guard.reviewed.sorted { $0.key < $1.key }.flatMap { (row) -> [Case] in ofAPinnedEntry(row.key, row.value) }
        all += Guard.externalSourceEntries.map { (id: String) -> Case in
            Case.set("\(id) without its mark", .externalSourceMissing, ["'\(id)'"], id, "external_source", nil)
        }
        all += Guard.unwalkedLayers.keys.sorted().flatMap { (id: String) -> [Case] in ofAnUnwalkedLayer(id) }
        all += Guard.requiredOwners.map { (number: Int) -> Case in ofAnOwner(number) }
        all += ofSinglePins
        all += ofTheReviewedChecks
        return all
    }()

    private static func ofAPinnedEntry(_ id: String, _ pinned: JSONValue) -> [Case] {
        var all: [Case] = [Case("\(id) is gone", .reviewedEntryMissing, ["'\(id)'"]) { $0.remove(id) }]
        for member in pinned.members! {
            all.append(.set("\(id), another \(member.key)", .reviewedEntryChanged, ["'\(id)'", "\(member.key) is 'other'"], id, member.key, "\"other\""))
        }
        return all
    }

    private static func ofAnUnwalkedLayer(_ id: String) -> [Case] {
        [
            Case("\(id) is gone", .unwalkedLayers, [id, "57"]) { $0.remove(id) },
            .set("\(id) names a check", .unwalkedLayerIsNoGap, ["'\(id)'"], id, "check", "\"proofread:L1\""),
            .set("\(id) read by one model", .unwalkedLayerIsNoGap, ["'\(id)'"], id, "verified_by", #"["proofread"]"#),
            .set("\(id) without a reading", .unwalkedLayerIsNoGap, ["'\(id)'"], id, "verified_by", #"["cross_model"]"#),
        ]
    }

    private static func ofAnOwner(_ number: Int) -> Case {
        Case("no gap owned by \(number)", .ownerNamedByNoEntry, ["owner \(number) "]) { table in
            let owner = Guard.json("\(number)")
            table["entries"] = .array(table["entries"]!.array!.filter { (entry: JSONValue) -> Bool in entry["owner"] != owner })
        }
    }

    private static let ofSinglePins: [Case] = [
        // The round-1 regression of #139: `claim` added to the motivation entry.
        .set("motivation asked of every claim", .reviewedEntryChanged, ["'motivation.called-for-by-prefix'", "applies"], "motivation.called-for-by-prefix", "applies",
             #"{"claim_type": ["definition", "example", "result", "claim"]}"#),
        .set("cited works asked of external propositions only", .reviewedEntryChanged, ["'truth.cited-work-agrees'", "applies"], "truth.cited-work-agrees", "applies", #"{"evidence_class": ["external"]}"#),
        .set("cited works owned by another issue", .reviewedEntryChanged, ["'truth.cited-work-agrees'", "owner is 49", "50"], "truth.cited-work-agrees", "owner", "49"),
        .set("a fourth entry owned by 57", .unwalkedLayers, ["57", "E8", "E9", "E10"], gap, "owner", "57"),
        .set("a mark that the specification does not name", .externalSourceNotNamed, ["'\(index)'"], index, "external_source", "true"),
    ]

    private static let ofTheReviewedChecks: [Case] = [
        Case("no entry on announcements", .announcementRule, ["structure:S6"]) { without("structure:S6", &$0) },
        .check("announcements that are information", .announcementRule, ["structure:S6"], "structure:S6", "on_warning", "\"info\""),
        .check("announcements as a precondition", .announcementRule, ["structure:S6"], "structure:S6", "class", "\"precondition\""),
        .set("a cycle that is information", .cycleEntry, ["ledger:R3"], "dependence.cites-acyclic", "on_warning", "\"info\""),
        .set("a cycle in another group", .cycleEntry, ["ledger:R3"], "dependence.cites-acyclic", "group", "\"support\""),
        .set("a cycle as a precondition", .cycleEntry, ["ledger:R3"], "dependence.cites-acyclic", "class", "\"precondition\""),
        .set("the thesis as a precondition", .sectionPlanEntries, ["structure:S5"], "completeness.thesis-stated", "class", "\"precondition\""),
    ]

    static let cases: [Case] = {
        var all: [Case] = ofTheTopLevel
        all += ofAnEntry
        all += ofTheAccount
        all += ofTheReview
        return all
    }()

    /// The unchanged table gives no such message, and the changed one exactly one.
    // spec-example: article-obligations / a value of the wrong type
    @Test(arguments: cases) func `A change of the table is refused, and the message names it`(one: Case) throws {
        func isOfTheCase(_ problem: Guard.Problem) -> Bool { problem.refusal == one.refusal && one.words.allSatisfy(problem.message.contains) }
        #expect(!Self.unchanged.contains(where: isOfTheCase))
        var table = try Self.committed.get()
        one.change(&table)
        let problems = Guard.problems(table, vocabulary: one.vocabulary)
        #expect(problems.filter(isOfTheCase).count == 1, "\(problems)")
    }

    /// A refusal that is added to the guard needs a case that fails without it.
    // spec-example: article-obligations / a refusal without a case
    @Test func `Every refusal of the guard has a case`() {
        var tried: Set<Guard.Refusal> = [.tableIsNoMapping]
        for one in Self.cases { tried.insert(one.refusal) }
        for one in Self.ofTheDocuments { tried.insert(one.refusal) }
        #expect(Set(Guard.Refusal.allCases).subtracting(tried).map(\.rawValue) == [])
        #expect(Set(Self.cases.map(\.name)).count == Self.cases.count)
    }

    /// Each message is asserted whole: "not a list" alone would be met by any of the three.
    // spec-example: article-obligations / a table that is not a mapping
    @Test(arguments: [
        ("null", ["the table is not a mapping"]),
        ("[]", ["the table is not a mapping"]),
        (#"{"groups": null, "entries": "x", "unconstrained": 3}"#, ["groups is not a list", "entries is not a list", "unconstrained is not a list"]),
        (#"{"groups": [], "entries": 1, "unconstrained": []}"#, ["entries is not a list"]),
        (#"{"groups": [], "entries": true, "unconstrained": []}"#, ["entries is not a list"]),
        ("{}", ["top-level key 'groups' is missing", "top-level key 'entries' is missing", "top-level key 'unconstrained' is missing"]),
    ])
    func `A table that is no table is named as one`(table: String, messages: [String]) {
        let problems = Guard.problems(Guard.json(table))
        for message in messages { #expect(problems.contains { $0.message == message }, "\(message): \(problems)") }
    }

    /// A reader that keeps the last value of a repeated key drops the first without a message, so a leftover from a
    /// merge would replace a reviewed value unseen.
    // spec-example: article-obligations / an entry with the same key twice
    @Test(arguments: [
        ("  - id: index.text-in-manuscript\n    check: ledger:R1\n    check: ledger:R2\n", "line 6: `check` is written twice in one entry"),
        ("  - id: index.text-in-manuscript\n    applies:\n      cites: [present]\n      cites: [absent]\n", "line 7: `cites` is written twice in `applies`"),
        ("  - id: index.text-in-manuscript\nentries:\n", "line 5: `entries` is written twice"),
    ])
    func `A data file that holds a key twice is not read`(entries: String, words: String) {
        #expect { _ = try CatalogFile.parse("groups: []\nunconstrained: []\nentries:\n" + entries, nested: true) } throws: { ($0 as? CatalogFile.Failure)?.message == words }
    }

    /// The file that holds nothing is read, and the guard refuses what comes of it.
    @Test func `An empty data file is refused`() throws {
        let problems = Guard.problems(try CatalogFile.parse("# nothing\n", nested: true))
        #expect(problems.contains { $0.refusal == .tableIsNoMapping })
    }

    // MARK: - The documents

    struct DocumentCase: Sendable, CustomTestStringConvertible {
        let refusal: Guard.Refusal
        /// What is taken out of the document, wherever it stands.
        let without: String
        let words: [String]
        var testDescription: String { "\(refusal.rawValue): \(without)" }
    }

    static let ofTheDocuments: [DocumentCase] = {
        var all: [DocumentCase] = Guard.outcomes.map { (word: String) -> DocumentCase in DocumentCase(refusal: .documentLacksOutcome, without: word, words: [word]) }
        for issue in Guard.documentIssues { all.append(DocumentCase(refusal: .documentLacksIssue, without: issue, words: ["issue " + issue])) }
        for word in Guard.documentWords { all.append(DocumentCase(refusal: .documentLacksWord, without: word, words: [word])) }
        for (statement, phrases) in Guard.documentStatements {
            for phrase in phrases { all.append(DocumentCase(refusal: .documentLacksStatement, without: phrase, words: [statement, "'\(phrase)'"])) }
        }
        for phrase in Guard.verificationPhrases { all.append(DocumentCase(refusal: .verificationDocumentLacksPhrase, without: phrase, words: ["'\(phrase)'"])) }
        all.append(DocumentCase(refusal: .documentCopiesTheTable, without: "", words: ["3 entry ids"]))
        return all
    }()

    /// The committed document without the thing gives exactly one message that names it.
    @Test(arguments: ofTheDocuments) func `A document that lacks what it has to say is refused`(one: DocumentCase) throws {
        let table = try Self.committed.get(), isVerification = one.refusal == .verificationDocumentLacksPhrase
        var text = try Self.text(isVerification ? "docs/VERIFICATION.md" : "docs/OBLIGATIONS.md")
        if one.refusal == .documentCopiesTheTable {
            text += " \(Self.gap) "
        } else {
            if one.refusal == .documentLacksStatement { text = text.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
            #expect(text.contains(one.without))
            text = text.replacingOccurrences(of: one.without, with: "")
        }
        let problems = isVerification ? Guard.verificationProblems(text) : Guard.documentProblems(text, table)
        #expect(problems.filter { problem in problem.refusal == one.refusal && one.words.allSatisfy(problem.message.contains) }.count == 1, "\(problems)")
    }

    // spec-example: article-obligations / a document that names three entries
    @Test func `A document may name two entries and no third`() throws {
        let table = Guard.json(#"{"entries": [{"id": "index.a"}, {"id": "truth.b"}, {"id": "truth.c"}]}"#)
        func copies(_ text: String) -> [String] { Guard.documentProblems(text, table).filter { $0.refusal == .documentCopiesTheTable }.map(\.message) }
        #expect(copies("index.a truth.b") == [])
        #expect(copies("index.a truth.b truth.c") == ["the document mentions 3 entry ids, more than the 2 allowed as examples: index.a, truth.b, truth.c"])
        // An entry id counts when it stands alone, not as part of a longer id.
        #expect(copies("index.a-more truth.b-more truth.c-more") == [])
    }

    // spec-example: article-obligations / an issue number inside a longer one
    @Test func `A term of the document is matched whole`() throws {
        let text = "See #210 and #5000. The layers E1-E8 are walked. The owner of a gap is someone. "
            + "An entry passed, failed or went unverified, or was not_applicable. external_source is a key."
        let problems = Guard.documentProblems(text, try Self.committed.get()).map(\.message)
        for words in ["issue #21", "issue #50", "E8, E9 and E10", "`owner`", "outcome `passed`", "`external_source`"] {
            #expect(problems.contains { $0.contains(words) }, "\(words): \(problems)")
        }
        // A statement is not made by a phrase that runs on into a longer term, and is made by one that runs over a line.
        let layers = "why the layers E8, E9 and E10 are gaps"
        func lacksLayers(_ text: String) -> Bool { Guard.documentProblems(text, .null).contains { $0.message.contains(layers) } }
        #expect(lacksLayers("The proofread layers E8, E9 and E100: the walk does not list them."))
        #expect(!lacksLayers("The proofread layers E8, E9\nand E10: the walk does\n  not list them."))
    }

    // spec-example: article-obligations / a verification document without the pointer
    @Test func `A verification document without the pointer lacks each phrase`() {
        let problems = Guard.verificationProblems("A record is supported when the reading found nothing.").map(\.message)
        #expect(problems == ["OBLIGATIONS.md", "derivation walk", "for this warning only"].map { "docs/VERIFICATION.md does not say '\($0)'" })
    }

    // MARK: - The readings

    /// Every check of a reading has a row in docs/READINGS.md, and every reading says all that a session needs.
    @Test func `The document of the readings has every reading`() throws {
        let text = try Self.text("docs/READINGS.md")
        for check in Reading.ofTheTable { #expect(text.contains("| `\(check)` |"), "\(check)") }
        let sections = text.components(separatedBy: "\n## ").dropFirst().filter { $0.contains("\n**Task**") }
        #expect(sections.count == 4, "\(sections.map { $0.prefix { $0 != "\n" } })")
        for section in sections {
            for part in ["**The reader is given**", "**The reader is not told**", "\n> ", "**`inputs`**", "`supported`", "`partial`", "`refuted`", "`unresolved`"] {
                #expect(section.contains(part), "\(section.prefix { $0 != "\n" }): \(part)")
            }
        }
    }

    /// The released tools do not know the fields; a record that has them is valid all the same.
    // spec-example: verification-records / the records of a reading, written by hand
    @Test(.enabled(if: ParityTests.interpreter != nil, "there is no Python 3.10 or later"))
    func `The records in the document pass the validator that the skills run`() throws {
        let block = try #require(try Self.text("docs/READINGS.md").components(separatedBy: "```json\n").dropFirst().first?.components(separatedBy: "```").first)
        let records = try block.split(separator: "\n").map { try JSONValue.parse(String($0)) }
        #expect(Set(records.compactMap { $0["method"]?.string }) == ["proofread", "cross_model"])
        var ids: Set<String> = []
        for record in records {
            if let id = record["prop_id"]?.string { ids.insert(id) }
            for other in record["concerns"]?.array ?? [] { if let id = other.string { ids.insert(id) } }
        }
        let box = try Manuscript(["main.jsonl": ids.sorted().map { "{\"id\": \"\($0)\"}\n" }.joined(), "verification.jsonl": block])
        let run = try #require(try VerificationParityTests.python("validate-verification.py", ["--records", "verification.jsonl", "--ledger", "main.jsonl"], in: [box.root.path]).first)
        #expect(run.code == 0 && run.err.isEmpty, "\(run)")
        #expect(run.out.firstMatch(of: /\bV[1-6]\b/) == nil, "\(run.out)")
    }
}

// MARK: - Changing a table in memory

extension ObligationGuardTests.Case {
    /// One key of an entry with another value, given as JSON, or without the key.
    static func set(_ name: String, _ refusal: ObligationGuard.Refusal, _ words: [String], _ id: String, _ key: String, _ value: String?) -> Self {
        Self(name, refusal, words) { $0.edit(id) { $0[key] = value.map(ObligationGuard.json) } }
    }

    /// The same for every entry that names a check.
    static func check(_ name: String, _ refusal: ObligationGuard.Refusal, _ words: [String], _ check: String, _ key: String, _ value: String) -> Self {
        Self(name, refusal, words) { table in
            table["entries"] = .array(table["entries"]!.array!.map { entry in
                var entry = entry
                if entry["check"]?.string == check { entry[key] = ObligationGuard.json(value) }
                return entry
            })
        }
    }

    /// One more item under `unconstrained`.
    static func listed(_ name: String, _ refusal: ObligationGuard.Refusal, _ words: [String], _ item: String) -> Self {
        Self(name, refusal, ["unconstrained item"] + words) { $0.append("unconstrained", item) }
    }
}

extension JSONValue {
    /// A member of an object; nil takes it away.
    fileprivate subscript(key: String) -> JSONValue? {
        get { members?.last { $0.key == key }?.value }
        set {
            var members = members ?? []
            let place = members.firstIndex { $0.key == key } ?? members.count
            members.removeAll { $0.key == key }
            if let newValue { members.insert(JSONMember(key: key, value: newValue), at: min(place, members.count)) }
            self = .object(members)
        }
    }

    fileprivate mutating func append(_ key: String, _ item: String) { append(key, ObligationGuard.json(item)) }
    fileprivate mutating func append(_ key: String, _ item: JSONValue) { self[key] = .array(self[key]!.array! + [item]) }

    fileprivate func entry(_ id: String) -> JSONValue { self["entries"]!.array!.first { $0["id"]?.string == id } ?? .null }

    fileprivate mutating func edit(_ id: String, _ change: (inout JSONValue) -> Void) {
        var entries = self["entries"]!.array!
        guard let place = entries.firstIndex(where: { $0["id"]?.string == id }) else { return }  // and so nothing is reported
        change(&entries[place])
        self["entries"] = .array(entries)
    }

    fileprivate mutating func editGroup(_ place: Int, _ change: (inout JSONValue) -> Void) {
        var groups = self["groups"]!.array!
        guard groups.indices.contains(place) else { return }
        change(&groups[place])
        self["groups"] = .array(groups)
    }

    fileprivate mutating func remove(_ id: String) { self["entries"] = .array(self["entries"]!.array!.filter { $0["id"]?.string != id }) }
}
