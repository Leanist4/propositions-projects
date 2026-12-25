import Foundation
@testable import PropositionsKit

/// The guard of the article obligations table (issues 47 and 95, specification `article-obligations`,
/// "A guard checks the table"): what `catalog/obligations.yaml` and the two documents about it have to keep.
///
/// Each check is a function from a value held in memory to a list of problems. So every refusal is tried on a
/// changed copy of the committed table (`ObligationGuardTests`), and the committed table has no problem.
/// The command `propositions obligations` refuses a table that it could read in a wrong way (`ObligationTable`);
/// the guard asks more: that the table is complete, and that what the maintainer reviewed keeps its values.
enum ObligationGuard {
    /// What the guard refuses. Each is reported in one place, and has a case that fails when it is not.
    enum Refusal: String, CaseIterable, Sendable {
        // The top level and the groups.
        case tableIsNoMapping, topLevelKeyUnknown, topLevelKeyMissing, groupsAreNoList, groupIsNoMapping, groupUnknown, groupsOutOfOrder
        case groupKeyUnknown, groupTextMissing, axiomMalformed, axiomOfGroupChanged
        // One entry.
        case entriesAreNoList, entryIsNoMapping, idRepeated, entryKeyUnknown, entryKeyMissing, externalSourceNotTrue, idMalformed, classUnknown
        case preconditionWithGroup, preconditionPrefix, obligationWithoutGroup, obligationPrefix, unitUnknown, criterionNotOneLine
        case appliesIsNoMapping, appliesKeyUnknown, articleAppliesByMore, appliesValuesAreNoList, valueOutsideVocabulary
        case checkUnknown, gapWithoutOwner, ownerWithoutGap, empiricalLayerApplies
        case verifiedByIsNoList, methodUnknown, proofreadAlone, mechanicalSourceByMethod, articleByMethod, readingWithoutProofread
        case warningRuleUnknown, informationNotReviewed, warningRuleWithoutScript
        // Every check and every value has its place.
        case checkNamedByNoEntry, unconstrainedIsNoList, unconstrainedKeys, unconstrainedField, unconstrainedValue, unconstrainedReason
        case valuePlacedTwice, valueNotPlaced
        // What the maintainer reviewed.
        case reviewedEntryMissing, reviewedEntryChanged, announcementRule, cycleEntry, sectionPlanEntries, unwalkedLayers, unwalkedLayerIsNoGap
        case ownerNamedByNoEntry, externalSourceMissing, externalSourceNotNamed
        // The two documents.
        case documentCopiesTheTable, documentLacksOutcome, documentLacksIssue, documentLacksWord, documentLacksStatement, verificationDocumentLacksPhrase
    }

    struct Problem: CustomStringConvertible {
        let refusal: Refusal
        let message: String
        var description: String { message }
    }

    // MARK: - The closed lists

    static let topKeys = ["groups", "entries", "unconstrained"]
    static let entryKeys = ["id", "class", "group", "unit", "applies", "criterion", "check", "owner", "verified_by", "on_warning", "external_source"]
    static let requiredKeys = ["id", "class", "unit", "criterion", "check", "verified_by"]
    static let groupKeys = ["id", "zh", "does", "axiom"]
    static let groups = ["dependence", "motivation", "commitment", "support", "consistency", "truth", "placement", "completeness"]
    static let axioms = ["dependence": "academic-writing/A1_no_forward_dependence", "motivation": "academic-writing/A2_motivated_by_prefix"]
    static let appliesKeys = ["profile", "claim_type", "evidence_class", "cites", "opens", "section_role"]
    static let accountedFields = ["claim_type", "evidence_class", "opens", "section_role"]
    static let mechanicalSources = ["ledger", "structure", "records", "coverage", "order", "placement", "placeholder", "audit"]

    /// The closed inventory of implemented checks (requirement "A check is named only when it is implemented"). A
    /// change that implements a check adds its id here.
    /// It is put together from lists with a type of their own: the compiler gives up on one literal of them all.
    static let inventory: [String] = {
        var all: [String] = ledgerChecks
        all += structureChecks
        all += recordChecks
        all += otherChecks
        all += auditChecks
        all += derivationLayers
        all += empiricalLayers
        all += readings
        return all
    }()

    private static func numbered(_ prefix: String, _ numbers: ClosedRange<Int>) -> [String] {
        numbers.map { (number: Int) -> String in "\(prefix)\(number)" }
    }

    private static let ledgerRules: [String] = ["1", "1.5", "2", "3", "4", "7", "8", "9", "10", "11", "12", "13"]
    private static let ledgerChecks: [String] = ledgerRules.map { (rule: String) -> String in "ledger:R\(rule)" }
    private static let structureChecks: [String] = numbered("structure:S", 1...9)
    private static let recordChecks: [String] = numbered("records:V", 1...6)
    private static let otherChecks: [String] = [
        "ledger:profile", "records:not-refuted", "coverage:text", "order:ledger", "order:cites", "ledger:replaced-by",
        "placement:hypothesis", "placement:interpretation", "placeholder:left",
    ]
    private static let auditChecks: [String] = numbered("audit:R", 1...3)
    private static let derivationLayers: [String] = numbered("proofread:L", 1...5)
    static let empiricalLayers: [String] = numbered("proofread:E", 1...7)
    private static let readings: [String] = [
        "proofread:contradiction", "proofread:structure", "proofread:profile", "proofread:data-class", "proofread:interpretation",
    ]

    /// The empirical layers apply where a claim rests on data: these classes, in an empirical ledger. Anything wider
    /// reaches propositions the walk cannot check (an `external` one, or one with no artifact), which then stay unverified.
    static let empiricalApplies = json(#"{"profile": ["empirical"], "evidence_class": ["measured", "tested", "descriptive", "not_computable"]}"#)

    /// The three proofread layers that are defined but not walked, by entry. The data file has no field for the layer,
    /// so the guard pins which entry stands for which.
    static let unwalkedLayers = ["consistency.variable-roles": "E8", "truth.composite-holds-per-component": "E9", "support.exposures-separable": "E10"]
    static let unwalkedLayersOwner = 57
    static let requiredOwners = [50, 55, 141]

    /// `info` is the one setting that sets a warning aside without a judgment, so it is allowed only on the entries the
    /// maintainer reviewed for it. Each is named by its id together with its check: a list of checks alone would let
    /// another entry of the same check set its warning aside, and a list of ids alone would let a reviewed entry be
    /// pointed at another check. Extend this in the same change in which the maintainer approves another entry.
    static let reviewedForInformation = [
        "index.proposition-is-cited": "ledger:R3", "index.arcs-do-not-cross": "structure:S7",
        "consistency.code-symbols-mentioned": "audit:R3", "completeness.bibliography-entries-cited": "audit:R2",
    ]

    /// The entries whose check has to consult a source outside the manuscript's repository. The mark is a key of its
    /// own, not a value of verified_by: two of the four are decided by a reading, and the mark has to outlive the gap.
    static let externalSourceEntries = ["truth.references-exist", "truth.external-support-found", "truth.external-support-agrees", "truth.cited-work-agrees"]

    /// The entries that the specification pins, with the keys that it pins; `null` is a key that the entry does not have.
    static let reviewed: [String: JSONValue] = {
        func row(_ parts: String...) -> JSONValue { json("{" + parts.joined() + "}") }
        let judge: String = #""owner": null, "verified_by": ["mechanical"], "on_warning": "judge", "external_source": null"#
        let read: String = #""owner": null, "verified_by": ["proofread", "cross_model"], "on_warning": null, "external_source": null"#
        func obligation(_ group: String, _ unit: String = "proposition") -> String { #""class": "obligation", "group": "\#(group)", "unit": "\#(unit)", "# }
        let precondition: String = #""class": "precondition", "group": null, "unit": "proposition", "#
        var rows: [String: JSONValue] = [:]
        rows["dependence.cites-backward"] = row(obligation("dependence"), #""applies": {"cites": ["present"]}, "check": "order:cites", "#, judge)
        rows["placement.discussion-opens-no-hypothesis"] = row(obligation("placement"), #""applies": {"section_role": ["discussion"]}, "check": "placement:hypothesis", "#, judge)
        rows["placement.method-does-not-interpret"] = row(obligation("placement"), #""applies": {"profile": ["empirical"], "section_role": ["method"]}, "check": "placement:interpretation", "#, judge)
        rows["completeness.no-placeholder"] = row(obligation("completeness", "article"), #""applies": null, "check": "placeholder:left", "#, judge)
        // A verdict against a proposition from a method that no entry lists (a Lean refutation, a human review)
        // counts through this entry, so that soundness stays "every entry passes" with no condition outside the table.
        rows["truth.not-refuted"] = row(obligation("truth"), #""applies": null, "check": "records:not-refuted", "#, judge)
        // The entries that a reading of docs/READINGS.md decides, each for one proposition, because its record names one.
        rows["consistency.no-contradiction"] = row(obligation("consistency"), #""applies": null, "check": "proofread:contradiction", "#, read)
        rows["index.structure-faithful"] = row(precondition, #""applies": null, "check": "proofread:structure", "#, read)
        rows["index.profile-fits-manuscript"] = row(precondition, #""applies": {"profile": ["default"]}, "check": "proofread:profile", "#, read)
        rows["index.data-claims-carry-data-class"] = row(precondition, #""applies": {"profile": ["empirical"]}, "check": "proofread:data-class", "#, read)
        rows["placement.method-does-not-interpret-default"] = row(obligation("placement"), #""applies": {"profile": ["default"], "section_role": ["method"]}, "check": "proofread:interpretation", "#, read)
        // The two gaps that the specification pins by name. The entry on cited works is decided for every proposition:
        // only the empirical profile has an evidence class for support outside the paper, so `applies` would leave
        // the propositions of a default ledger out.
        rows["truth.cited-work-agrees"] = row(obligation("truth"), #""applies": null, "check": "gap", "owner": 50, "external_source": true"#)
        rows["motivation.called-for-by-prefix"] = row(obligation("motivation"), #""applies": {"claim_type": ["definition", "example", "result"]}, "check": "gap", "owner": 141"#)
        for (id, check) in reviewedForInformation {
            rows[id] = row(#""class": "\#(id.hasPrefix("index.") ? "precondition" : "obligation")", "check": "\#(check)", "on_warning": "info""#)
        }
        return rows
    }()

    // MARK: - The vocabularies

    /// The values that `applies` draws on, from the lists by which the validators judge a ledger and its sidecars.
    static let vocabulary: [String: [String]] = {
        func union(_ lists: [[String]]) -> [String] { lists.joined().reduce(into: []) { if !$0.contains($1) { $0.append($1) } } }
        return [
            "profile": LedgerVocabulary.profiles.map(\.name),
            "claim_type": union(LedgerVocabulary.profiles.map(\.claimTypes)),
            "evidence_class": union(LedgerVocabulary.profiles.map(\.evidenceClasses)),
            "cites": ["present", "absent"],
            "opens": StructureVocabulary.kinds,
            "section_role": StructureVocabulary.roles,
        ]
    }()

    static func json(_ text: String) -> JSONValue { try! JSONValue.parse(text) }

    // MARK: - The table

    /// Every problem of a table.
    static func problems(_ table: JSONValue, vocabulary: [String: [String]] = vocabulary) -> [Problem] {
        var all: [Problem] = format(table, vocabulary)
        all += accounting(table, vocabulary)
        all += reviewedProblems(table)
        return all
    }

    private struct List {
        var items: [Problem] = []
        mutating func add(_ refusal: Refusal, _ message: String) { items.append(Problem(refusal: refusal, message: message)) }
    }

    /// The members of an entry by key, the later of two with one key.
    private typealias Row = [String: JSONValue]

    private static func row(_ value: JSONValue) -> Row { Row((value.members ?? []).map { ($0.key, $0.value) }) { $1 } }

    private static func isText(_ value: JSONValue?) -> Bool { value?.string.map { !PythonText.stripped($0).isEmpty } ?? false }

    private static func isOneLine(_ value: JSONValue?) -> Bool { isText(value) && !PythonText.stripped(value!.string!).contains("\n") }

    /// What can be told from the top level, one group or one entry at a time.
    private static func format(_ table: JSONValue, _ vocabulary: [String: [String]]) -> [Problem] {
        var list = List()
        guard let members = table.members else {
            list.add(.tableIsNoMapping, "the table is not a mapping")
            return list.items
        }
        for member in members where !topKeys.contains(member.key) { list.add(.topLevelKeyUnknown, "top-level key '\(member.key)' is not allowed") }
        for key in topKeys where !table.has(key) { list.add(.topLevelKeyMissing, "top-level key '\(key)' is missing") }
        groupProblems(table["groups"], &list)
        guard let entries = table["entries"]?.array else {
            list.add(.entriesAreNoList, "entries is not a list")
            return list.items
        }
        var seen: Set<String> = []
        for (index, entry) in entries.enumerated() {
            guard entry.isObject else { list.add(.entryIsNoMapping, "entry \(index + 1) is not a mapping"); continue }
            let label = entry["id"]?.string.map { "entry '\($0)'" } ?? "entry \(index + 1)"
            if let id = entry["id"]?.string, !seen.insert(id).inserted { list.add(.idRepeated, "\(label): id is repeated") }
            var own = List()
            entryProblems(entry, vocabulary, &own)
            for problem in own.items { list.add(problem.refusal, "\(label): \(problem.message)") }
        }
        return list.items
    }

    private static func groupProblems(_ value: JSONValue?, _ list: inout List) {
        guard let items = value?.array else { list.add(.groupsAreNoList, "groups is not a list"); return }
        let ids = items.map { $0["id"] }
        for id in ids where !groups.contains(id?.string ?? "") { list.add(.groupUnknown, "group \(PythonText.repr(id)) is not one of the eight groups") }
        if ids.map({ $0?.string }) != groups { list.add(.groupsOutOfOrder, "groups are not the eight in order: \(groups.joined(separator: ", "))") }
        for (index, group) in items.enumerated() {
            guard let members = group.members else { list.add(.groupIsNoMapping, "group \(index + 1) is not a mapping"); continue }
            let id = PythonText.repr(group["id"])
            for member in members where !groupKeys.contains(member.key) { list.add(.groupKeyUnknown, "group \(id): key '\(member.key)' is not allowed") }
            for key in ["zh", "does"] where !isText(group[key]) { list.add(.groupTextMissing, "group \(id): \(key) is missing") }
            // `axiom: null` is a key that is present and names no axiom, not a missing key.
            if let axiom = group["axiom"], axiom.string?.wholeMatch(of: /[a-z0-9\-]+\/[A-Za-z0-9_]+/) == nil {
                list.add(.axiomMalformed, "group \(id): axiom \(PythonText.repr(axiom)) is not <domain>/<axiom id>")
            }
            if let axiom = axioms[group["id"]?.string ?? ""], group["axiom"]?.string != axiom {
                list.add(.axiomOfGroupChanged, "group \(id): axiom is not \(axiom)")
            }
        }
    }

    private static func entryProblems(_ value: JSONValue, _ vocabulary: [String: [String]], _ list: inout List) {
        let entry = row(value)
        for member in value.members ?? [] where !entryKeys.contains(member.key) { list.add(.entryKeyUnknown, "key '\(member.key)' is not allowed") }
        for key in requiredKeys where entry[key] == nil { list.add(.entryKeyMissing, "\(key) is missing") }
        if let mark = entry["external_source"], mark != .bool(true) {
            list.add(.externalSourceNotTrue, "external_source is \(PythonText.repr(mark)); when present it is true")
        }

        let id = entry["id"]?.string.flatMap { $0.wholeMatch(of: /[a-z0-9\-]+\.[a-z0-9\-]+/) == nil ? nil : $0 }
        if id == nil { list.add(.idMalformed, "id is not <prefix>.<name> in lowercase letters, digits and hyphens") }
        let prefix = id?.split(separator: ".").first.map(String.init), group = entry["group"]?.string ?? ""
        switch entry["class"]?.string {
        case "precondition":
            if entry["group"] != nil { list.add(.preconditionWithGroup, "a precondition has no group") }
            if prefix != "index" { list.add(.preconditionPrefix, "the id of a precondition starts with index.") }
        case "obligation":
            if !groups.contains(group) {
                list.add(.obligationWithoutGroup, "an obligation needs a group among the eight, found \(PythonText.repr(entry["group"]))")
            } else if prefix != group {
                list.add(.obligationPrefix, "the id of an obligation starts with its group, \(group).")
            }
        default: list.add(.classUnknown, "class \(PythonText.repr(entry["class"])) is not one of precondition, obligation")
        }

        let isArticle = entry["unit"]?.string == "article"
        if !isArticle, entry["unit"]?.string != "proposition" { list.add(.unitUnknown, "unit \(PythonText.repr(entry["unit"])) is not one of proposition, article") }
        if !isOneLine(entry["criterion"]) || entry["criterion"]!.string!.unicodeScalars.count > 200 {
            list.add(.criterionNotOneLine, "criterion is not one line of at most 200 characters")
        }

        let applies = entry["applies"]?.members ?? []
        // `applies: null` is a key that is present and states nothing, not a missing key.
        if entry["applies"] != nil, applies.isEmpty { list.add(.appliesIsNoMapping, "applies is not a non-empty mapping") }
        for member in applies {
            let key = member.key
            guard appliesKeys.contains(key) else { list.add(.appliesKeyUnknown, "applies key '\(key)' is not allowed"); continue }
            if isArticle, key != "profile" { list.add(.articleAppliesByMore, "an entry whose unit is article applies by profile only, found \(key)") }
            guard let values = member.value.array, !values.isEmpty else { list.add(.appliesValuesAreNoList, "applies \(key) is not a non-empty list"); continue }
            for value in values where !(value.string.map { vocabulary[key]!.contains($0) } ?? false) {
                list.add(.valueOutsideVocabulary, "\(key) value \(PythonText.repr(value)) is not in the vocabulary")
            }
        }

        let check = entry["check"]?.string ?? "", isGap = check == "gap"
        if !isGap, !inventory.contains(check) { list.add(.checkUnknown, "check \(PythonText.repr(entry["check"])) is neither gap nor an id of the inventory") }
        if isGap, owner(entry) == nil { list.add(.gapWithoutOwner, "a gap needs an owner, the number of the issue that will supply the check") }
        if !isGap, entry["owner"] != nil { list.add(.ownerWithoutGap, "owner is allowed only when check is gap") }
        if empiricalLayers.contains(check) || owner(entry) == unwalkedLayersOwner {
            func sorted(_ value: JSONValue?) -> [String: [String]] {
                var lists: [String: [String]] = [:]
                for item in value?.members ?? [] {
                    if let values = item.value.array { lists[item.key] = values.map { (value: JSONValue) -> String in PythonText.repr(value) }.sorted() }
                }
                return lists
            }
            if sorted(entry["applies"]) != sorted(empiricalApplies) {
                let classes = empiricalApplies["evidence_class"]!.array!.compactMap(\.string).joined(separator: ", ")
                list.add(.empiricalLayerApplies, "an empirical proofread layer applies with exactly profile [empirical] and evidence_class [\(classes)]")
            }
        }

        let methods = entry["verified_by"]?.array ?? [], names = methods.map(\.string), isMechanical = names == ["mechanical"]
        let source = check.contains(":") ? String(check.prefix { $0 != ":" }) : nil
        if methods.isEmpty {
            list.add(.verifiedByIsNoList, "verified_by is not a non-empty list")
        } else if !isMechanical {
            for method in methods where !LedgerVocabulary.verificationMethods.contains(method.string ?? "") {
                list.add(.methodUnknown, "verified_by value \(PythonText.repr(method)) is neither mechanical alone nor a verification method")
            }
            if names.contains("proofread"), !names.contains("cross_model") { list.add(.proofreadAlone, "verified_by lists proofread without cross_model") }
            if let source, mechanicalSources.contains(source) { list.add(.mechanicalSourceByMethod, "a check from \(source) is verified_by [mechanical]") }
            if isArticle { list.add(.articleByMethod, "an entry whose unit is article is verified_by [mechanical]") }
        }
        if source == "proofread", !names.contains("proofread") { list.add(.readingWithoutProofread, "a check from proofread lists proofread in verified_by") }

        if isMechanical {
            let rule = entry["on_warning"]?.string
            if rule != "judge", rule != "info" { list.add(.warningRuleUnknown, "on_warning \(PythonText.repr(entry["on_warning"])) is not one of judge, info") }
            if rule == "info", reviewedForInformation[entry["id"]?.string ?? ""] != check {
                list.add(.informationNotReviewed, "on_warning info is allowed only on an entry the maintainer reviewed for it, with its check")
            }
        } else if entry["on_warning"] != nil {
            list.add(.warningRuleWithoutScript, "on_warning is allowed only when verified_by is [mechanical]")
        }
    }

    /// The number of the issue that owns a gap, or nil when it is no positive whole number.
    private static func owner(_ entry: Row) -> Int? {
        guard case let .number(number)? = entry["owner"], number.isPositiveInteger else { return nil }
        return Int(number.literal)
    }

    private static func entries(_ table: JSONValue) -> [Row] { (table["entries"]?.array ?? []).filter(\.isObject).map(row) }

    /// Every implemented check has an entry, and every value of a vocabulary is placed exactly once.
    private static func accounting(_ table: JSONValue, _ vocabulary: [String: [String]]) -> [Problem] {
        var list = List()
        let entries = entries(table), checks = Set(entries.compactMap { $0["check"]?.string })
        for check in inventory where !checks.contains(check) { list.add(.checkNamedByNoEntry, "inventory check '\(check)' is not named by any entry") }

        var listed: [String: Set<String>] = [:]
        let items = table["unconstrained"]?.array
        if items == nil { list.add(.unconstrainedIsNoList, "unconstrained is not a list") }
        for (index, item) in (items ?? []).enumerated() {
            let label = "unconstrained item \(index + 1)"
            if item.members.map({ $0.map(\.key).sorted() }) != ["field", "value", "why"] { list.add(.unconstrainedKeys, "\(label) needs exactly field, value and why") }
            guard item.isObject else { continue }
            guard let field = item["field"]?.string, accountedFields.contains(field) else {
                list.add(.unconstrainedField, "\(label): field \(PythonText.repr(item["field"])) is not one of \(accountedFields.joined(separator: ", "))")
                continue
            }
            guard let value = item["value"]?.string, vocabulary[field]!.contains(value) else {
                list.add(.unconstrainedValue, "\(label): \(field) value \(PythonText.repr(item["value"])) is not in the vocabulary")
                continue
            }
            if item.has("why"), !isOneLine(item["why"]) { list.add(.unconstrainedReason, "\(label): why is not one line") }
            listed[field, default: []].insert(value)
        }

        for field in accountedFields {
            let named = Set(entries.flatMap { $0["applies"]?[field]?.array ?? [] }.compactMap(\.string))
            for value in vocabulary[field]! {
                switch (named.contains(value), listed[field, default: []].contains(value)) {
                case (true, true): list.add(.valuePlacedTwice, "\(field) value '\(value)' is both named by an entry and listed in unconstrained")
                case (false, false): list.add(.valueNotPlaced, "\(field) value '\(value)' is neither named by an entry nor listed in unconstrained")
                default: break
                }
            }
        }
        return list.items
    }

    /// The entries the maintainer reviewed keep their values, and the known gaps their owners.
    private static func reviewedProblems(_ table: JSONValue) -> [Problem] {
        var list = List()
        let entries = entries(table)
        func with(_ check: String) -> [Row] { entries.filter { $0["check"]?.string == check } }
        func isObligation(_ entry: Row) -> Bool { entry["class"]?.string == "obligation" && entry["on_warning"]?.string == "judge" }

        for (id, pinned) in reviewed.sorted(by: { $0.key < $1.key }) {
            guard let entry = entries.first(where: { $0["id"]?.string == id }) else {
                list.add(.reviewedEntryMissing, "entry '\(id)' is missing, and the specification names it")
                continue
            }
            for member in pinned.members ?? [] where (entry[member.key] ?? .null) != member.value {
                list.add(.reviewedEntryChanged, "entry '\(id)': \(member.key) is \(PythonText.repr(entry[member.key])), reviewed as \(PythonText.repr(member.value))")
            }
        }
        // Each of these is one entry today; another one beside it has to keep the same.
        if with("structure:S6").isEmpty || !with("structure:S6").allSatisfy(isObligation) {
            list.add(.announcementRule, "the entries whose check is structure:S6 are obligations with on_warning judge, at least one")
        }
        if !with("ledger:R3").contains(where: { isObligation($0) && $0["group"]?.string == "dependence" }) {
            list.add(.cycleEntry, "no entry whose check is ledger:R3 is a dependence obligation with on_warning judge")
        }
        if Set(with("structure:S5").compactMap { $0["class"]?.string }) != ["obligation", "precondition"] {
            list.add(.sectionPlanEntries, "the entries whose check is structure:S5 include an obligation and a precondition")
        }

        let unwalked = entries.filter { owner($0) == unwalkedLayersOwner }
        if Set(unwalked.map { PythonText.repr($0["id"]) }) != Set(unwalkedLayers.keys.map { "'\($0)'" }) {
            let inOrder = unwalkedLayers.sorted { (one, other) -> Bool in
                one.value.count == other.value.count ? one.value < other.value : one.value.count < other.value.count
            }
            let expected: [String] = inOrder.map { (id, layer) -> String in "\(id) (\(layer))" }
            list.add(.unwalkedLayers, "the entries owned by issue \(unwalkedLayersOwner) are not exactly: \(expected.joined(separator: ", "))")
        }
        for entry in unwalked {
            let methods = (entry["verified_by"]?.array ?? []).compactMap(\.string)
            if entry["check"]?.string != "gap" || !methods.contains("proofread") || !methods.contains("cross_model") {
                list.add(.unwalkedLayerIsNoGap, "entry \(PythonText.repr(entry["id"])): an entry owned by issue \(unwalkedLayersOwner) is a gap verified by proofread and cross_model")
            }
        }
        for number in requiredOwners where !entries.contains(where: { owner($0) == number }) { list.add(.ownerNamedByNoEntry, "owner \(number) is named by no entry") }
        let marked = entries.filter { $0["external_source"] != nil }.map { PythonText.repr($0["id"]) }
        for id in externalSourceEntries where !marked.contains("'\(id)'") {
            list.add(.externalSourceMissing, "entry '\(id)' needs an outside source and has no external_source")
        }
        for id in marked where !externalSourceEntries.contains(where: { "'\($0)'" == id }) {
            list.add(.externalSourceNotNamed, "entry \(id) has external_source and is not one the specification names for it")
        }
        return list.items
    }

    // MARK: - The documents

    static let outcomes = ["`not_applicable`", "`unverified`", "`failed`", "`passed`"]
    static let documentIssues = ["#21", "#50", "#62", "#63", "#68", "#71"]
    /// The key the document has to explain besides the ones its own table lists.
    static let documentWords = ["`external_source`"]
    /// Four statements the document has to make, each by the phrases that carry it. A layer name or the word "owner"
    /// somewhere in the text does not make them.
    static let documentStatements: [(String, [String])] = [
        ("why the layers E8, E9 and E10 are gaps", ["layers E8, E9 and E10", "walk does not list them"]),
        ("that a gap is owned by the issue in its `owner`", ["Its `owner` is the issue that will supply the check"]),
        ("how the code pass runs without analysis code", ["no analysis code the audit's code pass runs on an empty directory"]),
        ("what the code pass does not read", ["reads only `.py` files", "analysis code in other files those entries are unverified"]),
    ]
    static let entryIDsAllowed = 2
    /// What docs/VERIFICATION.md has to say about records and the obligations table.
    static let verificationPhrases = ["OBLIGATIONS.md", "derivation walk", "for this warning only"]

    /// Whether the text holds the term whole, not as part of a longer id, number or word.
    static func mentions(_ text: String, _ term: String) -> Bool {
        func isWord(_ byte: UInt8, _ more: String) -> Bool {
            let isDigit: Bool = (0x30...0x39).contains(byte), isCapital: Bool = (0x41...0x5A).contains(byte), isSmall: Bool = (0x61...0x7A).contains(byte)
            return isDigit || isCapital || isSmall || more.utf8.contains(byte)
        }
        let bytes = text.utf8
        return text.ranges(of: term).contains { range in
            (range.lowerBound == bytes.startIndex || !isWord(bytes[bytes.index(before: range.lowerBound)], "_#.-"))
                && (range.upperBound == bytes.endIndex || !isWord(bytes[range.upperBound], "_-"))
        }
    }

    /// `docs/OBLIGATIONS.md` explains the table without holding a second copy of it.
    static func documentProblems(_ text: String, _ table: JSONValue) -> [Problem] {
        var list = List()
        let mentioned = Set(entries(table).compactMap { $0["id"]?.string }).sorted().filter { mentions(text, $0) }
        if mentioned.count > entryIDsAllowed {
            list.add(.documentCopiesTheTable, "the document mentions \(mentioned.count) entry ids, more than the \(entryIDsAllowed) allowed as examples: \(mentioned.joined(separator: ", "))")
        }
        for outcome in outcomes where !mentions(text, outcome) { list.add(.documentLacksOutcome, "the document does not name the outcome \(outcome)") }
        for issue in documentIssues where !mentions(text, issue) { list.add(.documentLacksIssue, "the document does not name issue \(issue)") }
        for word in documentWords where !mentions(text, word) { list.add(.documentLacksWord, "the document does not mention \(word)") }
        let flat = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")  // a phrase may run over a line break
        for (statement, phrases) in documentStatements {
            let missing = phrases.filter { !mentions(flat, $0) }
            if !missing.isEmpty { list.add(.documentLacksStatement, "the document does not say \(statement): it lacks \(missing.map { "'\($0)'" }.joined(separator: ", "))") }
        }
        return list.items
    }

    /// `docs/VERIFICATION.md` sends the reader to the obligations document and keeps its own rule narrow.
    static func verificationProblems(_ text: String) -> [Problem] {
        var list = List()
        for phrase in verificationPhrases where !text.contains(phrase) { list.add(.verificationDocumentLacksPhrase, "docs/VERIFICATION.md does not say '\(phrase)'") }
        return list.items
    }
}
