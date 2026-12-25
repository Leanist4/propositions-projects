import Foundation

/// The one form of a JSON object that its digest is taken of, so that the same object gives the same
/// digest whatever the order of its keys and the space between them: keys sorted by code point, no white
/// space outside strings, strings escaped as `Revise.quoted` does, numbers as they are written, UTF-8.
enum CanonicalJSON {
    /// What a reading of a proposition does not read: where the text stands, the notes, and a field that
    /// other propositions fill. A change of any other key of the row is a change of the proposition.
    static let notRead = ["location", "notes", "cited_by_inferred"]

    static func text(_ value: JSONValue) -> String {
        switch value {
        case let .array(items): return "[" + items.map(text).joined(separator: ",") + "]"
        case let .object(members):
            let sorted = Revise.deduplicated(members).sorted { $0.key.utf8.lexicographicallyPrecedes($1.key.utf8) }
            return "{" + sorted.map { Revise.quoted($0.key) + ":" + text($0.value) }.joined(separator: ",") + "}"
        default: return Revise.dumps(value)
        }
    }

    static func digest(_ value: JSONValue) -> String { CheckReport.digest(Data(text(value).utf8)) }

    /// The digest of a proposition: of its row without the keys of `notRead`.
    static func digest(ofRow row: JSONValue) -> String {
        digest(.object((row.members ?? []).filter { member in !notRead.contains { JSONKey($0) == JSONKey(member.key) } }))
    }
}

/// The ledger as the tools for verification records read it: the port of `load_props_jsonl` of
/// `validate-propositions.py`, and the file each run judges.
struct VerificationLedger {
    struct Failure: Error, Equatable { let message: String }

    struct Row {
        let line: Int
        let id: JSONValue
        let value: JSONValue

        /// Whether a well-formed `retired` block takes it out of the propositions that are judged.
        var isRetired: Bool {
            let members = value["retired"]?.members ?? []
            return Ledger.isRetired(members.reduce(into: [String: Any]()) { $0[$1.key] = $1.value.string })
        }
    }

    let rows: [Row]
    /// How many ids there are, as a Python dict counts them: `1`, `1.0` and `true` are one key.
    let idCount: Int
    /// The last row with each string id.
    private let byID: [JSONKey: Row]

    init(_ data: Data) throws {
        // The Python tool keeps a byte-order mark, and its JSON reader refuses it.
        if data.starts(with: [0xEF, 0xBB, 0xBF]) { throw Failure(message: "JSONL line 1 parse error") }
        guard let text = PythonText.decoded(data) else { throw Failure(message: "the ledger is not UTF-8") }
        var rows: [Row] = []
        for (index, raw) in LatexLine.splitLines(text).enumerated() {
            let line = PythonText.stripped(raw)
            if line.isEmpty || line.utf8.starts(with: "//".utf8) { continue }
            guard let value = try? JSONValue.parse(line) else { throw Failure(message: "JSONL line \(index + 1) parse error") }
            guard value.isObject else { throw Failure(message: "JSONL line \(index + 1) is not a JSON object") }
            rows.append(Row(line: index + 1, id: value["id"] ?? .null, value: value))
        }
        var strings: [JSONKey: Row] = [:], others: [JSONValue] = []
        for (index, row) in rows.enumerated() {
            guard row.value.has("id") else { throw Failure(message: "prop at index \(index) missing required 'id' field") }
            switch row.id {
            case let .string(id): strings[JSONKey(id)] = row
            case .array, .object: throw Failure(message: "prop at index \(index) has an id that is a list or an object")
            case let .bool(flag):
                let number = try JSONValue.parse(flag ? "1" : "0")
                if !others.contains(number) { others.append(number) }
            default: if !others.contains(row.id) { others.append(row.id) }
            }
        }
        self.rows = rows
        byID = strings
        idCount = strings.count + others.count
    }

    subscript(id: String) -> Row? { byID[JSONKey(id)] }
}

/// One line of a `verification.jsonl` that holds a JSON object (`docs/VERIFICATION.md`). The fields from
/// `readAt` on are those of issue 62; all are optional, and a record of the earlier format has none.
public struct VerificationRecord: Sendable {
    /// One thing that was read, and the SHA-256 of the version that was read.
    public struct Input: Equatable, Sendable {
        public let kind: String
        /// A proposition's id, or a file's path from the ledger's directory.
        public let ref: String
        public let sha256: String
        var isFile: Bool { VerificationRecord.fileKinds.contains(kind) }
    }

    /// The warning that a record judges: the check that reported it, and its message.
    public struct Judged: Equatable, Sendable {
        public let check: String
        public let finding: String
    }

    static let methods = ["proofread", "lean", "exact_certificate", "cas", "cross_model", "human"]
    static let statuses = ["supported", "refuted", "partial", "unresolved", "not_attempted"]
    static let required = ["prop_id", "method", "status", "checked_at"]
    static let fileKinds = ["manuscript", "artifact", "sidecar"]
    static let inputKinds = ["proposition", "cited_proposition"] + fileKinds
    /// A status that says nothing for or against the proposition, and so replaces no verdict.
    static let withoutVerdict = ["unresolved", "not_attempted"]

    /// The line of the file, from 1.
    public let line: Int
    public let propID: String
    public let method: String
    public let status: String
    public let checkedAt: String
    public let evidenceRef: String?
    public let readAt: String?
    /// The model that read, and the run it read in.
    public let model: String?
    public let run: String?
    /// The checks the reading did, sorted.
    public let covers: [String]
    public let inputs: [Input]
    public let judges: Judged?
    /// The digests of the records this one replaces.
    public let supersedes: [String]
    /// Further propositions the verdict is about.
    public let concerns: [String]
    /// What a later record names this one by: the digest of its canonical form.
    public let digest: String

    public var hasVerdict: Bool { !VerificationRecord.withoutVerdict.contains(status) }
    public var isAgainst: Bool { status == "refuted" || status == "partial" }
    /// Whether the record has none of the fields that say what it counts for, as one of the earlier format.
    public var isPlain: Bool { covers.isEmpty && inputs.isEmpty && supersedes.isEmpty && judges == nil }

    init(line: Int, value: JSONValue) {
        func strings(_ value: JSONValue?) -> [String] { value?.array?.compactMap(\.string) ?? [] }
        self.line = line
        propID = value["prop_id"]?.string ?? ""
        method = value["method"]?.string ?? ""
        status = value["status"]?.string ?? ""
        checkedAt = value["checked_at"]?.string ?? ""
        evidenceRef = value["evidence_ref"]?.string
        readAt = value["read_at"]?.string
        model = value["reader"]?["model"]?.string
        run = value["reader"]?["run"]?.string
        covers = strings(value["covers"]).sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) }
        inputs = value["inputs"]?.array?.map {
            Input(kind: $0["kind"]?.string ?? "", ref: $0["ref"]?.string ?? "", sha256: $0["sha256"]?.string ?? "")
        } ?? []
        judges = value["judges"].map { Judged(check: $0["check"]?.string ?? "", finding: $0["finding"]?.string ?? "") }
        supersedes = strings(value["supersedes"])
        concerns = strings(value["concerns"])
        digest = CanonicalJSON.digest(value)
    }

    // MARK: - The fields of issue 62

    static func isDate(_ text: String) -> Bool { Ledger.isCalendarDate(text) }

    static func isDigest(_ text: String) -> Bool {
        text.utf8.count == 64 && text.utf8.allSatisfy { (0x30...0x39).contains($0) || (0x61...0x66).contains($0) }
    }

    private static func isCheck(_ text: String) -> Bool {
        let parts = text.utf8.split(separator: UInt8(ascii: ":"), omittingEmptySubsequences: false)
        func word(_ part: Substring.UTF8View.SubSequence, _ more: String) -> Bool {
            !part.isEmpty && part.allSatisfy { (0x61...0x7A).contains($0) || (0x30...0x39).contains($0) || more.utf8.contains($0) }
        }
        return parts.count == 2 && word(parts[0], "-") && word(parts[1], "-.ABCDEFGHIJKLMNOPQRSTUVWXYZ")
    }

    /// Why the id is no check that a reading can cover, or nil.
    private static func problem(ofCheck id: String) -> String? {
        if !isCheck(id) { return "\(PythonText.repr(.string(id))) is not a check id such as 'proofread:L1'" }
        if id.hasPrefix("proofread:"), !Reading.everyLayer.contains(id) { return "\(PythonText.repr(.string(id))) is no layer of the proofread walk" }
        return nil
    }

    /// What is wrong with the shape of the optional fields of issue 62, as V1.
    static func shapeProblems(_ value: JSONValue) -> [String] {
        var problems: [String] = []
        func filled(_ value: JSONValue?) -> String? {
            value?.string.flatMap { PythonText.stripped($0).isEmpty ? nil : $0 }
        }
        /// The strings of a list that is not empty and names nothing twice, or nil with the problem noted.
        func list(_ key: String, of what: String) -> [String]? {
            guard let field = value[key] else { return nil }
            let items = field.array?.map(filled) ?? []
            guard !items.isEmpty, items.allSatisfy({ $0 != nil }), Set(items.map { JSONKey($0!) }).count == items.count else {
                problems.append("\(key) must be a list of \(what), at least one and each once")
                return nil
            }
            return items.map { $0! }
        }
        if let checks = list("covers", of: "check ids") {
            problems += checks.compactMap(problem(ofCheck:)).map { "covers: \($0)" }
        }
        if let digests = list("supersedes", of: "record digests"), !digests.allSatisfy(isDigest) {
            problems.append("supersedes must hold SHA-256 digests, 64 characters of 0-9 and a-f")
        }
        let concerned = list("concerns", of: "proposition ids") ?? []
        if let id = value["prop_id"]?.string, concerned.contains(where: { JSONKey($0) == JSONKey(id) }) {
            problems.append("concerns names the proposition of prop_id")
        }
        if let date = value["read_at"], date.string == nil { problems.append("read_at must be a string") }
        if let reader = value["reader"] {
            if filled(reader["model"]) == nil { problems.append("reader must be an object with a model that is a non-empty string") }
            if let run = reader["run"], filled(run) == nil { problems.append("reader.run must be a non-empty string") }
        }
        if let judged = value["judges"] {
            if let check = filled(judged["check"]), filled(judged["finding"]) != nil {
                if !isCheck(check) { problems.append("judges.check \(PythonText.repr(.string(check))) is not a check id such as 'ledger:R4'") }
            } else {
                problems.append("judges must be an object with a check and a finding that are non-empty strings")
            }
            if value.has("covers") { problems.append("a record covers checks or judges one finding, not both") }
        }
        if let field = value["inputs"] { problems += inputProblems(field, propID: value["prop_id"]?.string ?? "", concerned: concerned) }
        return problems
    }

    private static func inputProblems(_ field: JSONValue, propID: String, concerned: [String]) -> [String] {
        guard let items = field.array, !items.isEmpty else { return ["inputs must be a list of objects, at least one"] }
        var problems: [String] = []
        var seen: Set<[JSONKey]> = []
        for (index, item) in items.enumerated() {
            let name = "inputs[\(index)]"
            guard let kind = item["kind"]?.string, let ref = item["ref"]?.string, let sha256 = item["sha256"]?.string else {
                problems.append("\(name) must be an object with kind, ref and sha256 that are strings")
                continue
            }
            if !inputKinds.contains(kind) { problems.append("\(name).kind \(PythonText.repr(item["kind"])) not in \(inputKinds.joined(separator: "/"))") }
            if !isDigest(sha256) { problems.append("\(name).sha256 is not 64 characters of 0-9 and a-f") }
            if kind == "proposition", !([propID] + concerned).contains(where: { JSONKey($0) == JSONKey(ref) }) {
                problems.append("\(name) is a proposition that is neither prop_id nor in concerns; one that is cited is a cited_proposition")
            }
            if fileKinds.contains(kind), ref.isEmpty || PythonText.isAbsolute(ref) || ref.utf8.contains(0) {
                problems.append("\(name).ref \(PythonText.repr(item["ref"])) is not a path from the ledger's directory")
            }
            if !seen.insert([JSONKey(kind), JSONKey(ref)]).inserted { problems.append("\(name) is listed twice") }
        }
        return problems
    }
}

/// The three walks of the proofread skill, by the checks they do. A record does not name its walk: its
/// `covers` tells the walks apart.
enum Reading: String, CaseIterable {
    /// Mode A.
    case derivation
    /// Mode B.
    case empirical
    /// The second walk of a Mode B section, which asks whether the ledger states the sentences rightly.
    case ledger

    var checks: [String] {
        switch self {
        case .derivation: return (1...5).map { "proofread:L\($0)" }
        case .empirical: return (1...10).map { "proofread:E\($0)" }
        case .ledger: return [1, 2, 3, 5].map { "proofread:L\($0)" }
        }
    }

    static let everyLayer = Set(Reading.derivation.checks + Reading.empirical.checks)

    /// Covered checks as a message names them.
    static func name(of covers: [String]) -> String {
        allCases.first { $0.checks.count == covers.count && Set($0.checks) == Set(covers) }?.rawValue ?? covers.joined(separator: " ")
    }
}
