import Foundation

/// The rules S1 to S9 on a ledger's structure sidecars, format 2.0 (`docs/STRUCTURE.md`): the port of
/// `validate-structure.py` and of the parts of `_lib/structure_io.py` and `_lib/structure_tree.py` it uses
/// (issue 68). What it finds, the words and their order are those of the Python, except for the differences
/// that the specification `article-structure` lists.
struct StructureCheck {
    struct Failure: Error { let message: String }

    static let rules: [(id: String, name: String)] = [
        ("S1", "records-cover-ledger"), ("S2", "paragraph-trees"), ("S3", "commitments-opened-first"),
        ("S4", "commitments-kept"), ("S5", "section-and-paragraph-plan"), ("S6", "announcements-nearby"),
        ("S7", "crossing-arcs"), ("S8", "basis-cites"), ("S9", "moves-and-types"),
    ]

    // MARK: - What is read

    /// A row of the ledger. Its position is its place among the live rows, from 1; a row with a `retired` key,
    /// whatever the key holds, has none.
    struct Row {
        let line: Int
        let value: JSONValue
        let position: Int?
        var id: JSONValue { value["id"]! }
        /// The id as a text prints it.
        var name: String { StructureCheck.text(id) }
    }

    struct Ledger {
        let rows: [Row]
        /// The position of each id that is a string; the later of two live rows with one id.
        let positions: [JSONKey: Int]
        /// The ids that each row with an id of its own cites, taken from the last row with that id.
        let cites: [JSONKey: (ids: Set<JSONKey>, line: Int)]
        /// The live rows in order: the row at position p is `live[p - 1]`.
        let live: [Row]
    }

    struct Record {
        let index: Int
        let line: Int
        let data: JSONValue
        /// Nil when `prop_id` is not the id of a live proposition.
        let position: Int?

        var id: String? { data["prop_id"]?.string }
        var place: String { position.map { "#\($0) \(id ?? "")" } ?? "line \(line)" }
        var subject: Subject { position.map(Subject.position) ?? .record(index) }
    }

    /// The ledger as `load_props_jsonl` and `load_ledger` read it.
    static func ledger(_ text: String) throws -> Ledger {
        var rows: [Row] = []
        var live: [Row] = []
        for (index, raw) in universalLines(text).enumerated() {
            let line = PythonText.stripped(raw)
            if line.isEmpty || line.unicodeScalars.starts(with: "//".unicodeScalars) { continue }
            guard let value = try? JSONValue.parse(line) else { throw Failure(message: "JSONL line \(index + 1) parse error: malformed JSON") }
            guard value.isObject else { throw Failure(message: "JSONL line \(index + 1) is not a JSON object") }
            let row = Row(line: index + 1, value: value, position: value.has("retired") ? nil : live.count + 1)
            rows.append(row)
            if row.position != nil { live.append(row) }
        }
        var positions: [JSONKey: Int] = [:]
        var cites: [JSONKey: (ids: Set<JSONKey>, line: Int)] = [:]
        for (index, row) in rows.enumerated() {
            guard let id = row.value["id"] else { throw Failure(message: "prop at index \(index) missing required 'id' field") }
            if id.array != nil || id.isObject { throw Failure(message: "JSONL line \(row.line) has an `id` that is a list or an object") }
        }
        // The Python looks at every id before it looks at a `cites`.
        for row in rows {
            guard let cited = cited(row.value["cites"]) else { throw Failure(message: "JSONL line \(row.line) has a `cites` that is not a list") }
            guard let key = row.id.string.map({ JSONKey($0) }) else { continue }
            cites[key] = (cited, row.line)
            if let position = row.position { positions[key] = position }
        }
        return Ledger(rows: rows, positions: positions, cites: cites, live: live)
    }

    /// The strings that Python's loop over a `cites` gives: the items of a list, the characters of a string,
    /// the keys of an object. Nil for what it cannot loop over.
    private static func cited(_ value: JSONValue?) -> Set<JSONKey>? {
        switch value {
        case nil, .null, .bool(false): return []
        case let .number(number): return number.digits.isEmpty ? [] : nil
        case .bool: return nil
        case let .array(items): return Set(items.compactMap(\.string).map { JSONKey($0) })
        case let .string(text): return Set(text.unicodeScalars.map { JSONKey(String($0)) })
        case let .object(members): return Set(members.map { JSONKey($0.key) })
        }
    }

    static func records(_ text: String, file: String, positions: [JSONKey: Int]) throws -> [Record] {
        var records: [Record] = []
        for (index, raw) in PythonText.lines(text).enumerated() where !PythonText.stripped(raw).isEmpty {
            guard let value = try? JSONValue.parse(raw) else { throw Failure(message: "\(file) line \(index + 1): invalid JSON") }
            guard value.isObject else { throw Failure(message: "\(file) line \(index + 1): not a JSON object") }
            records.append(Record(index: records.count, line: index + 1, data: value,
                                  position: value["prop_id"]?.string.flatMap { positions[JSONKey($0)] }))
        }
        return records
    }

    static func structure(_ text: String, file: String) throws -> JSONValue {
        let text = universalLines(text).joined(separator: "\n")
        guard let value = try? JSONValue.parse(text) else {
            throw Failure(message: "\(file): invalid JSON at line \(JSONValue.lineOfError(text) ?? 1)")
        }
        guard value.isObject else { throw Failure(message: "\(file): not a JSON object") }
        guard value["structure_version"]?.string == "2.0" else {
            throw Failure(message: "\(file): structure_version \(PythonText.repr(value["structure_version"])) is not '2.0'; "
                + "migrate version 1.0 sidecars with migrate-structure-v2.py")
        }
        return value
    }

    /// The lines of a text file as Python opens one: they end at LF, CRLF and CR, and nowhere else.
    private static func universalLines(_ text: String) -> [String] {
        var lines = [String.UnicodeScalarView()]
        var afterReturn = false
        for scalar in text.unicodeScalars {
            if scalar == "\n", afterReturn { afterReturn = false; continue }
            afterReturn = scalar == "\r"
            if scalar == "\n" || scalar == "\r" {
                lines.append(String.UnicodeScalarView())
            } else {
                lines[lines.count - 1].append(scalar)
            }
        }
        return lines.map { String($0) }
    }

    /// `str(value)`
    static func text(_ value: JSONValue?) -> String { value?.string ?? PythonText.repr(value) }

    // MARK: - What is found

    /// What a problem is about, for the report of what was examined. The printed text names a position, a
    /// line or `structure.json` only.
    enum Subject: Hashable {
        /// The live proposition at a position.
        case position(Int)
        /// A record that belongs to no live proposition, by its place in `records`.
        case record(Int)
        /// An entry of the list `paragraphs` or `sections`, from 0.
        case paragraph(Int)
        case section(Int)
        case article
    }

    struct Problem {
        enum Severity: String { case error, warning, info }
        let severity: Severity
        let message: String
        var position: Int?
        var id: JSONValue?
        var line: Int?
        /// Empty for a problem that only says that a rule was not evaluated.
        var subjects: [Subject]

        var place: String {
            if let position { return "#\(position) \(StructureCheck.text(id))" }
            return line.map { "line \($0)" } ?? "structure.json"
        }
    }

    /// The head of a record, when it is usable: the position of another record of its paragraph, or `pending`.
    enum Head: Equatable { case root, pending, at(Int) }

    struct Section {
        let id: String
        let first: Int
        let role: String
        /// Its place in the list `sections`.
        let entry: Int
    }

    struct Paragraph {
        let id: String
        let first: Int
        let head: Int?
        /// Whether its entry has a `head` that names no other paragraph, or one of another section.
        let headIsUnusable: Bool
        /// The section it lies in; nil when the section plan is not usable.
        let section: Int?
    }

    final class Commitment {
        let id: String
        let kind: String
        let opened: Record
        var dischargedBy: [Record] = []

        init(id: String, kind: String, opened: Record) {
            self.id = id
            self.kind = kind
            self.opened = opened
        }
    }

    let ledger: Ledger
    let records: [Record]
    let structure: JSONValue
    let partial: Bool
    private(set) var problems: [String: [Problem]] = [:]
    /// Empty when the section list is not usable; likewise the paragraphs.
    private(set) var plan: [Section] = []
    private(set) var paragraphs: [Paragraph] = []
    /// The usable heads by position, and the positions in the order in which they were first met.
    private(set) var heads: [Int: Head] = [:]
    private var headOrder: [Int] = []
    /// The last record at each position.
    private(set) var recordAt: [Int: Record] = [:]
    /// In the order opened; the first of two with one id.
    private(set) var commitments: [Commitment] = []
    /// Per record, by index: why something it opens is no commitment that S4 and S6 look at.
    private(set) var lostCommitments: [Int: [String]] = [:]

    /// Runs the rules in the order of the Python. `vocabulary` is asked for only when S9 needs it.
    init(ledger: Ledger, records: [Record], structure: JSONValue, partial: Bool, vocabulary: () throws -> MoveVocabulary) throws {
        self.ledger = ledger
        self.records = records
        self.structure = structure
        self.partial = partial
        for record in records { if let position = record.position { recordAt[position] = record } }
        checkRecords()
        checkArticle()
        checkSections()
        checkSectionParents()
        checkAbstract()
        checkParagraphs()
        readHeads()
        checkHeads()
        checkCommitments()
        checkKept()
        checkAnnouncements()
        checkCrossings()
        checkBasis()
        try checkMoves(vocabulary)
    }

    func problems(of rule: String) -> [Problem] { problems[rule] ?? [] }

    func status(of rule: String) -> String {
        let found = Set(problems(of: rule).map(\.severity))
        return found.contains(.error) ? "FAIL" : found.contains(.warning) ? "WARN" : "PASS"
    }

    func count(_ severity: Problem.Severity) -> Int {
        problems.values.joined().filter { $0.severity == severity }.count
    }

    /// A problem that is printed with the place of a record.
    private mutating func add(_ rule: String, _ severity: Problem.Severity, _ record: Record, _ message: String, also: [Subject] = []) {
        problems[rule, default: []].append(Problem(
            severity: severity, message: message, position: record.position,
            id: record.position == nil ? nil : record.data["prop_id"], line: record.line,
            subjects: [record.subject] + also.filter { $0 != record.subject }))
    }

    /// A problem that is printed as one of `structure.json`.
    private mutating func addOfPlan(_ rule: String, _ message: String, _ subjects: [Subject], _ severity: Problem.Severity = .error) {
        problems[rule, default: []].append(Problem(severity: severity, message: message, subjects: subjects))
    }

    // MARK: - S1

    private mutating func checkRecords() {
        var seen: [JSONKey: Int] = [:]
        var last = 0
        for record in records {
            guard let id = record.id else {
                problems["S1", default: []].append(Problem(severity: .error, message: "record has no string `prop_id`",
                                                           line: record.line, subjects: [record.subject]))
                continue
            }
            guard let position = record.position else {
                problems["S1", default: []].append(Problem(severity: .error, message: "extra record for \(id): not a non-retired ledger proposition",
                                                           line: record.line, subjects: [record.subject]))
                continue
            }
            if let earlier = seen[JSONKey(id)] {
                add("S1", .error, record, "duplicate record (also on line \(earlier))")
                continue
            }
            seen[JSONKey(id)] = record.line
            if position < last { add("S1", .error, record, "out of order: comes after #\(last)") }
            last = max(last, position)
        }
        for (index, row) in ledger.live.enumerated() where row.id.string.flatMap({ seen[JSONKey($0)] }) == nil {
            problems["S1", default: []].append(Problem(severity: .error, message: "missing record", position: index + 1, id: row.id,
                                                       subjects: [.position(index + 1)]))
        }
    }

    // MARK: - S2

    /// `{a, b, c}`, as a message lists a vocabulary.
    private static func list(_ values: [String]) -> String { "{" + values.joined(separator: ", ") + "}" }

    /// The relation when it is one of the ten, or what is wrong with it.
    private static func relationProblem(_ value: JSONValue?) -> String? {
        if let name = value?.string, StructureVocabulary.relations.contains(name) { return nil }
        return "relation \(PythonText.repr(value)) not in \(list(StructureVocabulary.relations))"
    }

    private func position(_ value: JSONValue?) -> Int? { value?.string.flatMap { ledger.positions[JSONKey($0)] } }

    /// The place of the unit that holds `position` in a list of units that start at `firsts`, which increase.
    static func unit(_ firsts: [Int], _ position: Int) -> Int {
        max((firsts.firstIndex { $0 > position } ?? firsts.count) - 1, 0)
    }

    private mutating func readHeads() {
        guard !paragraphs.isEmpty else { return }
        let firsts = paragraphs.map(\.first)
        for record in records {
            guard let position = record.position else { continue }
            let head: Head
            switch record.data["head"] {
            case nil: head = .root
            case let .string(text)? where text == "pending": head = .pending
            case let value?:
                guard let target = self.position(value), target != position,
                      Self.unit(firsts, target) == Self.unit(firsts, position) else { continue }
                head = .at(target)
            }
            if heads.updateValue(head, forKey: position) == nil { headOrder.append(position) }
        }
    }

    private mutating func checkHeads() {
        let firsts = paragraphs.map(\.first)
        for record in records {
            if record.data.has("refers_to") {
                add("S2", .error, record, "`refers_to` is not a version 2.0 field; use `head` (and `also`)")
            }
            let head = record.data["head"], relation = record.data["relation"]
            let here = firsts.isEmpty ? nil : record.position.map { Self.unit(firsts, $0) }
            if head == nil {
                if relation != nil { add("S2", .error, record, "a root (no head) carries no relation") }
            } else if head?.string == "pending" {
                if !partial {
                    add("S2", .error, record, "`head` is `pending`, which is allowed only with --partial")
                } else if let here, here != paragraphs.count - 1 {
                    add("S2", .error, record, "`head: pending` is allowed only in the last paragraph")
                }
                if relation != nil, let problem = Self.relationProblem(relation) { add("S2", .error, record, problem) }
            } else {
                if let target = position(head) {
                    if target == record.position {
                        add("S2", .error, record, "the record names itself as its head")
                    } else if let here, Self.unit(firsts, target) != here {
                        add("S2", .error, record, "head #\(target) is in paragraph `\(paragraphs[Self.unit(firsts, target)].id)`, "
                            + "not in this record's paragraph `\(paragraphs[here].id)`")
                    }
                } else {
                    add("S2", .error, record, "head \(PythonText.repr(head)) is not a non-retired ledger proposition or `pending`")
                }
                if relation == nil {
                    add("S2", .error, record, "a record with a head needs a relation")
                } else if let problem = Self.relationProblem(relation) {
                    add("S2", .error, record, problem)
                }
            }
            checkAlso(record, head: head)
        }
        guard !paragraphs.isEmpty else {
            addOfPlan("S2", "paragraph trees not evaluated: the paragraph plan is invalid (see S5)", [], .warning)
            return
        }
        checkTrees(firsts)
    }

    private mutating func checkAlso(_ record: Record, head: JSONValue?) {
        guard let also = record.data["also"], also != .null else { return }
        guard let entries = also.array else {
            add("S2", .error, record, "`also` must be a list of {to, relation}")
            return
        }
        for entry in entries {
            let to = entry["to"]
            if position(to) == nil {
                add("S2", .error, record, "also target \(PythonText.repr(to)) is not a non-retired ledger proposition")
            } else if to == record.data["prop_id"] {
                add("S2", .error, record, "an `also` entry names the record itself")
            } else if to == head {
                add("S2", .error, record, "an `also` entry repeats the record's head")
            }
            if let problem = Self.relationProblem(entry["relation"]) { add("S2", .error, record, "also: \(problem)") }
        }
    }

    private mutating func checkTrees(_ firsts: [Int]) {
        var roots: [[Int]] = Array(repeating: [], count: paragraphs.count)
        for position in headOrder where heads[position] == .root { roots[Self.unit(firsts, position)].append(position) }
        for (index, found) in roots.enumerated() {
            if found.count == 1 || (partial && index == paragraphs.count - 1 && found.isEmpty) { continue }
            let listed = found.isEmpty ? "none" : found.map { "#\($0)" }.joined(separator: ", ")
            let message = "paragraph `\(paragraphs[index].id)` has \(found.count) roots (\(listed)); exactly one record per paragraph has no head"
            if let first = found.first, let record = recordAt[first] {
                add("S2", .error, record, message, also: [.paragraph(index)])
            } else {
                addOfPlan("S2", message, [.paragraph(index)])
            }
        }
        var reported: Set<[Int]> = []
        for start in headOrder {
            guard let cycle = Self.cycle(from: start, { if case let .at(next)? = heads[$0] { next } else { nil } }),
                  reported.insert(cycle).inserted, let record = recordAt[cycle[0]] else { continue }
            add("S2", .error, record, "heads form a cycle: " + (cycle + [cycle[0]]).map { "#\($0)" }.joined(separator: " -> "),
                also: [.paragraph(Self.unit(firsts, cycle[0]))])
        }
    }

    /// The members, in ascending order, of the cycle that the walk from `start` runs into, or nil.
    private static func cycle(from start: Int, _ next: (Int) -> Int?) -> [Int]? {
        var path: [Int] = []
        var current: Int? = start
        while let here = current, !path.contains(here) {
            path.append(here)
            current = next(here)
        }
        return current.map { again in path[path.firstIndex(of: again)!...].sorted() }
    }

    // MARK: - S3 and S4

    private mutating func opened(by record: Record) -> [(id: String, kind: String)] {
        guard let value = record.data["opens"] else { return [] }
        guard let items = value.array else {
            add("S3", .error, record, "`opens` must be a list")
            lostCommitments[record.index, default: []].append("its `opens` is not a list")
            return []
        }
        var found: [(id: String, kind: String)] = []
        for item in items {
            let id = item["id"]?.string, kind = item["kind"]?.string
            if let id, OutlineCommitments.isID(id) {
                if let kind, StructureVocabulary.kinds.contains(kind) {
                    found.append((id, kind))
                    continue
                }
                add("S3", .error, record, "commitment `\(id)` kind \(PythonText.repr(item["kind"])) not in \(Self.list(StructureVocabulary.kinds))")
            } else {
                add("S3", .error, record, "commitment id \(PythonText.repr(item["id"])) does not match ^[a-z0-9][a-z0-9-]{0,63}$")
            }
            lostCommitments[record.index, default: []].append("an item of its `opens` has no valid id and kind")
        }
        return found
    }

    private mutating func discharged(by record: Record) -> [String] {
        guard let value = record.data["discharges"] else { return [] }
        let ids = value.array?.map(\.string)
        guard let ids, !ids.contains(nil) else {
            add("S3", .error, record, "`discharges` must be a list of commitment ids")
            return []
        }
        return ids.compactMap { $0 }
    }

    private mutating func checkCommitments() {
        var planned: [(record: Record, items: [(id: String, kind: String)])] = []
        for record in records { planned.append((record, opened(by: record))) }
        var firstOpening: [JSONKey: Record] = [:]
        for (record, items) in planned {
            for item in items where firstOpening[JSONKey(item.id)] == nil { firstOpening[JSONKey(item.id)] = record }
        }
        var known: [JSONKey: Commitment] = [:]
        for (record, items) in planned {
            for id in discharged(by: record) {
                if items.contains(where: { JSONKey($0.id) == JSONKey(id) }) {
                    add("S3", .error, record, "a proposition cannot discharge its own commitment `\(id)`")
                } else if let commitment = known[JSONKey(id)] {
                    if commitment.kind == "future_work" {
                        add("S3", .error, record, "`\(id)` is future_work and must never be discharged")
                    } else {
                        commitment.dischargedBy.append(record)
                    }
                } else if let later = firstOpening[JSONKey(id)] {
                    add("S3", .error, record, "discharges `\(id)` before it is opened (opened at \(later.place))")
                } else {
                    add("S3", .error, record, "discharges `\(id)`, which no record opens")
                }
            }
            for item in items {
                if known[JSONKey(item.id)] != nil {
                    add("S3", .error, record, "duplicate commitment id `\(item.id)`")
                    lostCommitments[record.index, default: []].append("the id of its commitment `\(item.id)` is used before")
                } else {
                    let commitment = Commitment(id: item.id, kind: item.kind, opened: record)
                    known[JSONKey(item.id)] = commitment
                    commitments.append(commitment)
                }
            }
        }
    }

    private mutating func checkKept() {
        for commitment in commitments where commitment.dischargedBy.isEmpty && commitment.kind != "future_work" {
            let message = "`\(commitment.id)` (\(commitment.kind)) opened here was never discharged"
            if partial {
                add("S4", .info, commitment.opened, "open: `\(commitment.id)` (\(commitment.kind))")
            } else {
                add("S4", StructureVocabulary.mustKeep.contains(commitment.kind) ? .error : .warning, commitment.opened, message)
            }
        }
    }

    // MARK: - S5

    private mutating func checkArticle() {
        let thesis = structure["thesis"]
        if partial, thesis?.array?.isEmpty == true {
            addOfPlan("S5", "thesis not stated yet (empty list)", [.article], .info)
            return
        }
        guard let entries = thesis?.array, !entries.isEmpty else {
            addOfPlan("S5", "thesis must be a non-empty list of proposition ids", [.article])
            return
        }
        for entry in entries where position(entry) == nil {
            addOfPlan("S5", "thesis entry \(PythonText.repr(entry)) is not a non-retired ledger proposition", [.article])
        }
    }

    private mutating func checkSections() {
        guard let entries = structure["sections"]?.array, !entries.isEmpty else {
            addOfPlan("S5", "sections must be a non-empty list", [.article])
            return
        }
        var found: [Section] = []
        var ids: Set<JSONKey> = []
        var usable = true
        func fail(_ message: String, _ sections: [Int], _ check: inout StructureCheck) {
            usable = false
            check.addOfPlan("S5", message, sections.isEmpty ? [.article] : sections.map(Subject.section))
        }
        for (index, entry) in entries.enumerated() {
            guard entry.isObject else { fail("section \(index + 1) is not an object", [index], &self); continue }
            guard let id = entry["id"]?.nonEmptyString else { fail("section \(index + 1) has no string `id`", [index], &self); continue }
            if !ids.insert(JSONKey(id)).inserted { fail("duplicate section id `\(id)`", [index], &self) }
            if PythonText.stripped(entry["heading"]?.string ?? "").isEmpty { fail("section `\(id)` has no heading", [index], &self) }
            let role = entry["role"]?.string ?? ""
            if !StructureVocabulary.roles.contains(role) {
                fail("section `\(id)` role \(PythonText.repr(entry["role"])) not in \(Self.list(StructureVocabulary.roles))", [index], &self)
            }
            guard let first = position(entry["first_prop"]) else {
                fail("section `\(id)` first_prop \(PythonText.repr(entry["first_prop"])) is not a non-retired ledger proposition", [index], &self)
                continue
            }
            found.append(Section(id: id, first: first, role: role, entry: index))
            if role == "abstract", index != 0 {
                fail("section `\(id)` has role `abstract` but is not the first section", [index], &self)
            }
        }
        for (before, after) in zip(found, found.dropFirst()) where after.first <= before.first {
            fail("sections `\(before.id)` (#\(before.first)) and `\(after.id)` (#\(after.first)) are out of ledger order",
                 [before.entry, after.entry], &self)
        }
        if ledger.live.isEmpty {
            fail("the ledger has no non-retired propositions", [], &self)
        } else if let first = found.first, first.first != 1 {
            fail("the first section `\(first.id)` starts at #\(first.first), not at the first proposition", [first.entry], &self)
        }
        if usable { plan = found }
    }

    private mutating func checkSectionParents() {
        let places = Dictionary(uniqueKeysWithValues: plan.enumerated().map { (JSONKey($1.id), $0) })
        for (index, section) in plan.enumerated() {
            guard let parent = structure["sections"]?.array?[section.entry]["parent"] else { continue }
            if let place = parent.string.flatMap({ places[JSONKey($0)] }), place < index { continue }
            addOfPlan("S5", "section `\(section.id)` parent \(PythonText.repr(parent)) does not name an earlier section", [.section(section.entry)])
        }
    }

    /// The first position after the abstract, nil when the plan has no abstract.
    var endOfAbstract: Int? {
        guard plan.first?.role == "abstract" else { return nil }
        return plan.count > 1 ? plan[1].first : Int.max
    }

    private mutating func checkAbstract() {
        guard let end = endOfAbstract else { return }
        for record in records {
            guard let position = record.position, position < end else { continue }
            let ids = (record.data["opens"]?.array ?? []).filter(\.isObject).map { $0["id"] }
            if ids.isEmpty { continue }
            add("S5", .error, record, "opens \(ids.map { "`\(Self.text($0))`" }.joined(separator: ", ")) inside the abstract; the abstract opens no commitments")
        }
    }

    private mutating func checkParagraphs() {
        guard let entries = structure["paragraphs"]?.array, !entries.isEmpty else {
            addOfPlan("S5", "paragraphs must be a non-empty list", [.article])
            return
        }
        var found: [(id: String, first: Int, entry: Int)] = []
        var ids: Set<JSONKey> = []
        var usable = true
        func fail(_ message: String, _ paragraphs: [Int], _ check: inout StructureCheck) {
            usable = false
            check.addOfPlan("S5", message, paragraphs.map(Subject.paragraph))
        }
        for (index, entry) in entries.enumerated() {
            guard let id = entry["id"]?.nonEmptyString else { fail("paragraph \(index + 1) has no string `id`", [index], &self); continue }
            if !ids.insert(JSONKey(id)).inserted { fail("duplicate paragraph id `\(id)`", [index], &self) }
            guard let first = position(entry["first_prop"]) else {
                fail("paragraph `\(id)` first_prop \(PythonText.repr(entry["first_prop"])) is not a non-retired ledger proposition", [index], &self)
                continue
            }
            found.append((id, first, index))
        }
        for (before, after) in zip(found, found.dropFirst()) where after.first <= before.first {
            fail("paragraphs `\(before.id)` (#\(before.first)) and `\(after.id)` (#\(after.first)) are out of ledger order",
                 [before.entry, after.entry], &self)
        }
        if let first = found.first, first.first != 1 {
            fail("the first paragraph `\(first.id)` starts at #\(first.first), not at the first proposition", [first.entry], &self)
        }
        guard usable else { return }
        // Every entry is usable from here on, so its place in the list is also its place in `found`.
        let firsts = found.map(\.first), sectionFirsts = plan.map(\.first)
        for section in plan where !firsts.contains(section.first) {
            let inside = Self.unit(firsts, section.first)
            addOfPlan("S5", "section `\(section.id)` starts at #\(section.first), inside paragraph `\(found[inside].id)`; "
                + "no paragraph may cross a section boundary", [.section(section.entry), .paragraph(inside)])
        }
        let places = Dictionary(uniqueKeysWithValues: found.enumerated().map { (JSONKey($1.id), $0) })
        for (index, item) in found.enumerated() {
            let entry = entries[index], relation = entry["relation"]
            let section = plan.isEmpty ? nil : Self.unit(sectionFirsts, item.first)
            var headPlace: Int?
            var unusable = false
            if let head = entry["head"] {
                if let place = head.string.flatMap({ places[JSONKey($0)] }), place != index {
                    headPlace = place
                    if !plan.isEmpty, Self.unit(sectionFirsts, found[place].first) != section {
                        unusable = true
                        addOfPlan("S5", "paragraph `\(item.id)` head `\(found[place].id)` is in another section", [.paragraph(index)])
                    }
                } else {
                    unusable = true
                    addOfPlan("S5", "paragraph `\(item.id)` head \(PythonText.repr(head)) does not name another paragraph", [.paragraph(index)])
                }
                if relation == nil {
                    addOfPlan("S5", "paragraph `\(item.id)` has a head but no relation", [.paragraph(index)])
                } else if let problem = Self.relationProblem(relation) {
                    addOfPlan("S5", "paragraph `\(item.id)`: \(problem)", [.paragraph(index)])
                }
            } else if relation != nil {
                addOfPlan("S5", "root paragraph `\(item.id)` carries a relation; a root has neither head nor relation", [.paragraph(index)])
            }
            paragraphs.append(Paragraph(id: item.id, first: item.first, head: headPlace, headIsUnusable: unusable, section: section))
        }
        checkParagraphTrees()
    }

    /// The section at `place` of the plan, and its paragraphs: a problem of its tree is about each of them.
    private func tree(ofSection place: Int?) -> [Subject] {
        guard let place else { return [] }
        return [.section(plan[place].entry)] + paragraphs.indices.filter { paragraphs[$0].section == place }.map(Subject.paragraph)
    }

    private mutating func checkParagraphTrees() {
        for (place, section) in plan.enumerated() {
            let roots = paragraphs.filter { $0.section == place && $0.head == nil }.map(\.id)
            if roots.count == 1 { continue }
            addOfPlan("S5", "section `\(section.id)` has \(roots.count) root paragraphs (\(roots.isEmpty ? "none" : roots.joined(separator: ", "))); "
                + "exactly one paragraph per section has no head", tree(ofSection: place))
        }
        var reported: Set<[Int]> = []
        for start in paragraphs.indices {
            guard let cycle = Self.cycle(from: start, { paragraphs[$0].head }), reported.insert(cycle).inserted else { continue }
            var subjects = cycle.map(Subject.paragraph)
            for member in cycle { subjects += tree(ofSection: paragraphs[member].section).filter { !subjects.contains($0) } }
            addOfPlan("S5", "paragraph heads form a cycle: " + (cycle + [cycle[0]]).map { paragraphs[$0].id }.joined(separator: " -> "), subjects)
        }
    }

    // MARK: - S6 to S8

    private mutating func checkAnnouncements() {
        guard !plan.isEmpty else {
            addOfPlan("S6", "not evaluated: the section plan is invalid (see S5)", [], .warning)
            return
        }
        let firsts = plan.map(\.first)
        for commitment in commitments where commitment.kind == "announcement" {
            guard let kept = commitment.dischargedBy.first?.position, let opened = commitment.opened.position else { continue }
            let from = Self.unit(firsts, opened), to = Self.unit(firsts, kept)
            if to == from || to == from + 1 { continue }
            add("S6", .warning, commitment.opened, "announcement `\(commitment.id)` opened in `\(plan[from].id)` is first kept in `\(plan[to].id)` (#\(kept))")
        }
    }

    private struct Arc {
        let low: Int
        let high: Int
        let owner: Int

        init(_ a: Int, _ b: Int, owner: Int) {
            (low, high) = (min(a, b), max(a, b))
            self.owner = owner
        }

        func crosses(_ other: Arc) -> Bool {
            (low < other.low && other.low < high && high < other.high) || (other.low < low && low < other.high && other.high < high)
        }
    }

    /// The pairs of arcs that cross, within each group, the groups in the order in which they were first met.
    private static func crossings(_ arcs: [(group: Int, arc: Arc)]) -> [(Arc, Arc)] {
        var order: [Int] = []
        var groups: [Int: [Arc]] = [:]
        for (group, arc) in arcs {
            if groups[group] == nil { order.append(group) }
            groups[group, default: []].append(arc)
        }
        return order.flatMap { group -> [(Arc, Arc)] in
            let arcs = groups[group]!
            return arcs.indices.flatMap { i in arcs[(i + 1)...].filter { arcs[i].crosses($0) }.map { (arcs[i], $0) } }
        }
    }

    private mutating func checkCrossings() {
        guard !paragraphs.isEmpty else { return }
        let firsts = paragraphs.map(\.first)
        let sentences: [(Int, Arc)] = headOrder.compactMap { position in
            guard case let .at(head)? = heads[position] else { return nil }
            return (Self.unit(firsts, position), Arc(position, head, owner: position))
        }
        for (a, b) in Self.crossings(sentences) {
            guard let record = recordAt[a.owner] else { continue }
            add("S7", .warning, record, "arc (\(a.low), \(a.high)) crosses arc (\(b.low), \(b.high))", also: [.position(b.owner)])
        }
        let between: [(Int, Arc)] = paragraphs.enumerated().compactMap { index, paragraph in
            paragraph.head.map { (paragraph.section ?? -1, Arc(index, $0, owner: index)) }
        }
        for (a, b) in Self.crossings(between) {
            addOfPlan("S7", "paragraph arc (\(paragraphs[a.low].id), \(paragraphs[a.high].id)) crosses (\(paragraphs[b.low].id), \(paragraphs[b.high].id))",
                [.paragraph(a.owner), .paragraph(b.owner)], .warning)
        }
    }

    private mutating func checkBasis() {
        for record in records {
            guard record.position != nil, let id = record.id else { continue }
            var targets: [String] = []
            if record.data["relation"]?.string == "basis", let head = record.data["head"]?.string { targets.append(head) }
            for entry in record.data["also"]?.array ?? [] where entry["relation"]?.string == "basis" {
                if let to = entry["to"]?.string { targets.append(to) }
            }
            for target in targets {
                guard let position = ledger.positions[JSONKey(target)], ledger.cites[JSONKey(id)]?.ids.contains(JSONKey(target)) != true else { continue }
                add("S8", .warning, record, "basis edge to #\(position) \(target), which this proposition does not cite in main.jsonl")
            }
        }
    }

    // MARK: - S9

    private mutating func checkMoves(_ load: () throws -> MoveVocabulary) throws {
        let marked = records.filter { $0.data.has("move") }
        let typed = (structure["paragraphs"]?.array ?? []).enumerated().filter { $1.has("type") }
        guard !marked.isEmpty || !typed.isEmpty else { return }
        let vocabulary = try load()
        for record in marked {
            let move = record.data["move"]
            if move?.string.map({ vocabulary.moves.contains(JSONKey($0)) }) != true {
                add("S9", .error, record, "move \(PythonText.repr(move)) is not in the vocabulary")
            }
        }
        for (index, entry) in typed where entry["type"]?.string.map({ vocabulary.paragraphTypes.contains(JSONKey($0)) }) != true {
            addOfPlan("S9", "paragraph `\(Self.text(entry["id"]))` type \(PythonText.repr(entry["type"])) is not in the vocabulary", [.paragraph(index)])
        }
    }
}
