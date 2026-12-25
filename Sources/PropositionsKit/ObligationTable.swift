import Foundation

/// The article obligations table, `catalog/obligations.yaml`, as the command that computes outcomes reads it
/// (issue 71). A table that this command could read in a wrong way is refused: an entry's key, value or check
/// that it does not know would otherwise change what "sound" means without a word.
struct ObligationTable {
    typealias Failure = CatalogFile.Failure

    enum Unit: String { case proposition, article }

    struct Entry {
        let id: String
        let isPrecondition: Bool
        let group: String?
        let unit: Unit
        /// The keys of `applies` with the values that admit a unit, in the order of the file.
        let applies: [(key: String, values: [String])]
        let criterion: String
        /// The id of the check, or nil for a gap.
        let check: String?
        /// The issue that will supply the check of a gap.
        let owner: Int?
        /// The methods, or nil for an entry that a script decides.
        let methods: [String]?
        /// `on_warning: info`.
        let isInformation: Bool
    }

    let entries: [Entry]

    static let keys = ["id", "class", "group", "unit", "applies", "criterion", "check", "owner", "verified_by", "on_warning", "external_source"]

    /// The keys of `applies` with every value each can have.
    static let vocabulary: [String: [String]] = [
        "profile": LedgerVocabulary.profiles.map(\.name),
        "claim_type": union(LedgerVocabulary.profiles.map(\.claimTypes)),
        "evidence_class": union(LedgerVocabulary.profiles.map(\.evidenceClasses)),
        "cites": ["present", "absent"],
        "opens": StructureVocabulary.kinds,
        "section_role": StructureVocabulary.roles,
    ]

    private static func union(_ lists: [[String]]) -> [String] {
        lists.joined().reduce(into: []) { if !$0.contains($1) { $0.append($1) } }
    }

    /// `name` is the file as a message names it.
    init(_ text: String, name: String) throws {
        let data: JSONValue
        do {
            data = try CatalogFile.parse(text, nested: true)
        } catch let failure as Failure {
            throw Failure(message: "\(name): \(failure.message)")
        }
        let top = data.members?.map(\.key) ?? []
        guard top.sorted() == ["entries", "groups", "unconstrained"] else {
            throw Failure(message: "\(name): the keys are not exactly groups, entries and unconstrained")
        }
        guard let items = data["entries"]?.array, !items.isEmpty else { throw Failure(message: "\(name): it has no entries") }
        var ids: Set<String> = []
        entries = try items.map { item in
            let entry: Entry
            do {
                entry = try ObligationTable.entry(item)
            } catch let failure as Failure {
                throw Failure(message: "\(name): entry \(PythonText.repr(item["id"])): \(failure.message)")
            }
            guard ids.insert(entry.id).inserted else { throw Failure(message: "\(name): entry '\(entry.id)' is there twice") }
            return entry
        }
        if let problem = ObligationChecks.problem(of: entries) { throw Failure(message: "\(name): \(problem)") }
    }

    private static func entry(_ item: JSONValue) throws -> Entry {
        func fail(_ message: String) -> Failure { Failure(message: message) }
        func one(_ key: String, of values: [String]) throws -> String {
            guard let value = item[key]?.string, values.contains(value) else {
                throw fail("\(key) \(PythonText.repr(item[key])) is not one of \(values.joined(separator: ", "))")
            }
            return value
        }
        func words(_ value: JSONValue?, _ key: String) throws -> [String] {
            guard let words = value?.array?.compactMap(\.string), !words.isEmpty, Set(words).count == words.count else {
                throw fail("\(key) is not a list of words, each once")
            }
            return words
        }
        if let key = item.members?.map(\.key).first(where: { !keys.contains($0) }) { throw fail("the key \(key) is not known") }
        guard let id = item["id"]?.string, id.split(separator: ".", omittingEmptySubsequences: false).count == 2 else {
            throw fail("the id is not <prefix>.<name>")
        }
        guard let criterion = item["criterion"]?.nonEmptyString else { throw fail("it has no criterion") }
        let isPrecondition = try one("class", of: ["precondition", "obligation"]) == "precondition"
        let unit = Unit(rawValue: try one("unit", of: ["proposition", "article"]))!
        guard isPrecondition == !item.has("group"), item["group"].map({ $0.nonEmptyString != nil }) ?? true else {
            throw fail("an obligation has a group, and a precondition has none")
        }
        if let mark = item["external_source"], mark != .bool(true) { throw fail("external_source is true when it is there") }

        var applies: [(key: String, values: [String])] = []
        if let mapping = item["applies"] {
            guard let members = mapping.members, !members.isEmpty else { throw fail("applies is not a mapping with a key") }
            for member in members {
                guard let known = vocabulary[member.key], unit == .proposition || member.key == "profile" else {
                    throw fail("applies has the key \(member.key), which is not one for this unit")
                }
                let values = try words(member.value, "applies.\(member.key)")
                if let other = values.first(where: { !known.contains($0) }) { throw fail("\(other) is not a value of \(member.key)") }
                applies.append((member.key, values))
            }
        }

        let written = try words(item["verified_by"], "verified_by")
        let methods = written == ["mechanical"] ? nil : written
        if let methods {
            if let other = methods.first(where: { !LedgerVocabulary.verificationMethods.contains($0) }) { throw fail("\(other) is no verification method") }
            if methods.contains("proofread"), !methods.contains("cross_model") { throw fail("it lists proofread without cross_model") }
        }
        guard (methods == nil) == item.has("on_warning") else { throw fail("on_warning is on the entries verified by [mechanical], and on no other") }
        let isInformation = try methods == nil && one("on_warning", of: ["judge", "info"]) == "info"

        guard let check = item["check"]?.nonEmptyString else { throw fail("it has no check") }
        let owner = item["owner"].flatMap { value -> Int? in if case let .number(number) = value { Int(number.literal) } else { nil } }
        guard check == "gap" ? owner != nil : !item.has("owner") else { throw fail("a gap has an owner, the number of an issue, and no other entry has one") }
        return Entry(id: id, isPrecondition: isPrecondition, group: item["group"]?.string, unit: unit, applies: applies, criterion: criterion,
                     check: check == "gap" ? nil : check, owner: owner, methods: methods, isInformation: isInformation)
    }
}
