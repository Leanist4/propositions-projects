import Foundation

/// Why the ledger validator cannot give a result.
struct LedgerCheckStop: Error, Equatable {
    let message: String
}

/// A value as Python compares the keys of a dictionary: `1`, `1.0` and `true` are one key.
enum PythonKey: Hashable {
    case text(JSONKey), number(JSONNumber), null

    init?(_ value: JSONValue) {
        switch value {
        case .null: self = .null
        case let .bool(truth):
            self = .number(JSONNumber(negative: false, integer: truth ? "1" : "0", fraction: "", exponent: 0))
        case let .number(number): self = .number(number)
        case let .string(text): self = .text(JSONKey(text))
        case .array, .object: return nil
        }
    }

    init(_ text: String) { self = .text(JSONKey(text)) }
}

extension JSONValue {
    /// `bool(value)` in Python.
    var isTrue: Bool {
        switch self {
        case .null: false
        case let .bool(truth): truth
        case let .number(number): !number.digits.isEmpty
        case let .string(text): !text.utf8.isEmpty
        case let .array(items): !items.isEmpty
        case let .object(members): !members.isEmpty
        }
    }

    /// `str(value)` in Python.
    var pythonText: String { string ?? PythonText.repr(self) }
}

/// One proposition as the ledger validator and the tools for verification records read it.
struct LedgerRow {
    /// Its place among the propositions, from 1.
    let entry: Int
    /// Its line in the ledger, from 1; its place among the propositions in the older layout, which is one object.
    let line: Int
    var id: JSONValue
    let key: PythonKey
    /// The name of its unit in a report (`CheckReport.names`).
    var unit = ""
    /// The object as the ledger has it.
    let value: JSONValue
    private let fields: [JSONKey: JSONValue]

    init(_ value: JSONValue, entry: Int, line: Int) throws {
        self.value = value
        fields = value.dictionary
        self.entry = entry
        self.line = line
        guard let id = fields[JSONKey("id")] else {
            throw LedgerCheckStop(message: "parse error: prop at index \(entry - 1) missing required 'id' field")
        }
        self.id = id
        guard let key = PythonKey(id) else {
            throw LedgerCheckStop(message: "entry \(entry): the id \(PythonText.repr(id)) is a list or an object")
        }
        self.key = key
    }

    subscript(_ field: String) -> JSONValue? { fields[JSONKey(field)] }

    func stop(_ problem: String) -> LedgerCheckStop {
        LedgerCheckStop(message: "entry \(entry) (\(id.pythonText)): \(problem)")
    }

    /// The text of a field, or nil when the field is missing or empty (`null`, `0` and `[]` count as empty).
    func text(_ field: String) throws -> String? {
        guard let value = self[field], value.isTrue else { return nil }
        guard let text = value.string else { throw stop("`\(field)` is not a string") }
        return text
    }

    /// What Python goes through in a field: the items of a list, the characters of a string, the keys of an object.
    func items(_ field: String) throws -> [JSONValue] {
        switch self[field] {
        case nil: return []
        case let .array(items): return items
        case let .string(text): return text.unicodeScalars.map { .string(String($0)) }
        case let .object(members):
            var seen: Set<JSONKey> = []
            return members.filter { seen.insert(JSONKey($0.key)).inserted }.map { .string($0.key) }
        default: throw stop("`\(field)` is not a list")
        }
    }

    /// The items of a list of strings.
    func strings(_ field: String) throws -> [String] {
        try items(field).map {
            guard let text = $0.string else { throw stop("an item of `\(field)` is not a string") }
            return text
        }
    }
}

/// One file of the manuscript, its line ends each one line feed.
struct LedgerTexFile {
    /// Its path as a `location` writes it, or nil for the main file.
    let key: String?
    let text: String
    let lines: [[UInt8]]

    init(key: String?, text: String) {
        self.key = key
        self.text = text
        lines = text.utf8.split(separator: UInt8(ascii: "\n"), omittingEmptySubsequences: false).map { Array($0) }
    }
}

/// What the ledger validator reads: the ledger, its metadata and the manuscript's files, each read once.
struct LedgerInput {
    let read: FilesRead
    var rows: [LedgerRow] = []
    /// `_meta.json`, or the whole file of the older layout; an empty object when there is none.
    var meta: JSONValue = .object([])
    var files: [LedgerTexFile] = []
    var inputs: [CheckReport.Input] = []
    /// The lines for standard error.
    var notes: [String] = []

    /// The bytes as text with each line end one line feed, a byte-order mark kept; nil when they are not UTF-8.
    static func text(_ data: Data) -> String? {
        guard let text = PythonText.decoded(data) else { return nil }
        let marked = data.starts(with: [0xEF, 0xBB, 0xBF]) ? "\u{FEFF}" + text : text
        guard marked.utf8.contains(0x0D) else { return marked }
        var out: [UInt8] = []
        out.reserveCapacity(marked.utf8.count)
        var afterReturn = false
        for byte in marked.utf8 {
            if byte == 0x0A, afterReturn { afterReturn = false; continue }
            afterReturn = byte == 0x0D
            out.append(afterReturn ? 0x0A : byte)
        }
        return String(decoding: out, as: UTF8.self)
    }

    /// The objects of a ledger with one to a line. `fails` words the error for a line that is none; it is
    /// given the number of the line and, when the line is not JSON, why.
    static func objects(_ text: String, fails: (Int, String?) -> String) throws -> [(line: Int, value: JSONValue)] {
        try text.utf8.split(separator: UInt8(ascii: "\n"), omittingEmptySubsequences: false).enumerated().compactMap { index, raw in
            let line = PythonText.stripped(String(decoding: raw, as: UTF8.self))
            if line.utf8.isEmpty || line.utf8.starts(with: "//".utf8) { return nil }
            let value: JSONValue
            do { value = try JSONValue.parse(line) } catch { throw LedgerCheckStop(message: fails(index + 1, "\(error)")) }
            guard value.isObject else { throw LedgerCheckStop(message: fails(index + 1, nil)) }
            return (index + 1, value)
        }
    }

    private mutating func read(_ path: String, _ workingDirectory: URL) throws -> String {
        guard let data = read.data(LedgerInput.resolve(path, workingDirectory)) else {
            throw LedgerCheckStop(message: "cannot read \(path)")
        }
        guard let text = LedgerInput.text(data) else { throw LedgerCheckStop(message: "parse error: \(path) is not UTF-8") }
        inputs.append(CheckReport.Input(path: path, bytes: data))
        return text
    }

    static func resolve(_ path: String, _ workingDirectory: URL) -> URL {
        PythonText.isAbsolute(path) ? URL(fileURLWithPath: path) : workingDirectory.appendingPathComponent(path)
    }

    static func exists(_ path: String, _ workingDirectory: URL) -> Bool {
        FileManager.default.fileExists(atPath: resolve(path, workingDirectory).path)
    }

    /// Reads a ledger with one proposition to a line, and its metadata when that file is there.
    mutating func readLedger(jsonl: String, meta path: String?, _ workingDirectory: URL) throws {
        if let path, LedgerInput.exists(path, workingDirectory) {
            let text = try read(path, workingDirectory)
            do { meta = try JSONValue.parse(text) } catch { throw LedgerCheckStop(message: "parse error: \(path): \(error)") }
            guard meta.isObject else {
                throw LedgerCheckStop(message: "parse error: \(path) is not a JSON object (top level is \(PythonText.type(meta)))")
            }
        }
        let text = try read(jsonl, workingDirectory)
        try take(LedgerInput.objects(text) { line, error in
            "parse error: JSONL line \(line) " + (error.map { "parse error: \($0)" } ?? "is not a JSON object")
        })
    }

    /// Reads a ledger of the older layout: one object, its propositions a list in it.
    mutating func readLedger(json: String, _ workingDirectory: URL) throws {
        let text = try read(json, workingDirectory)
        do { meta = try JSONValue.parse(text) } catch { throw LedgerCheckStop(message: "parse error: \(json): \(error)") }
        guard meta.isObject else { throw LedgerCheckStop(message: "\(json) is not a JSON object") }
        let values: [JSONValue]
        switch meta["propositions"] {
        case nil: values = []
        case let .array(items): values = items
        case let other? where !other.isTrue && (other.string != nil || other.isObject): values = []
        // The Python validator goes through the characters or the keys, and none of them is a proposition.
        case .string, .object: throw LedgerCheckStop(message: "parse error: prop at index 0 is not a JSON object")
        default: throw LedgerCheckStop(message: "`propositions` of \(json) is not a list")
        }
        // The first entry that is no proposition is named, as in the Python validator; `LedgerRow` names one without an id.
        if let index = values.firstIndex(where: { !$0.isObject || $0["id"] == nil }), !values[index].isObject {
            throw LedgerCheckStop(message: "parse error: prop at index \(index) is not a JSON object")
        }
        try take(values.enumerated().map { ($0 + 1, $1) }, word: "entry")
    }

    private mutating func take(_ values: [(line: Int, value: JSONValue)], word: String = "line") throws {
        rows = try values.enumerated().map { try LedgerRow($1.value, entry: $0 + 1, line: $1.line) }
        let names = CheckReport.names(of: rows.map { ($0.line, $0.id.string, Ledger.retires($0["retired"])) }, word: word)
        for index in rows.indices { rows[index].unit = names[index] }
    }

    /// Reads the main file and every file of its input tree, in document order.
    mutating func readManuscript(tex: String, _ workingDirectory: URL) throws {
        final class Box { var read: [Data] = [] }
        let box = Box(), files = read
        var source = TreeSource.disk
        source.read = { url in
            guard let data = files.data(url), let text = LedgerInput.text(data) else { return nil }
            box.read.append(data)
            return text
        }
        let main = LedgerInput.resolve(tex, workingDirectory)
        // Links followed as `Path.resolve` of the Python tools follows them: the parts are named from here.
        let resolved = ReadingOrder.following(main.path)
        let order: ReadingOrder
        do {
            order = try ReadingOrder(mainFile: main, source: source)
        } catch let error as InputTreeError {
            throw LedgerCheckStop(message: LedgerInput.message(error, tex: tex, main: resolved))
        }
        // The Python tools name a file by its last part.
        notes += order.skippedImports.map {
            "[warn] non-standard import macro skipped at \(LedgerInput.lastPart($0)) (\\subimport/\\subfile unsupported)"
        }
        // `ReadingOrder` reads each file once, in the order in which it lists them.
        func shown(_ name: String) -> String {
            let beside = PythonText.parent(tex) + name
            return LedgerInput.exists(beside, workingDirectory) ? beside : PythonText.parent(resolved) + name
        }
        for (index, (name, data)) in zip(order.files, box.read).enumerated() {
            self.files.append(LedgerTexFile(key: index == 0 ? nil : name, text: LedgerInput.text(data)!))
            inputs.append(CheckReport.Input(path: index == 0 ? tex : shown(name), bytes: data))
        }
    }

    private static func lastPart(_ path: String) -> String { PythonText.parts(path).last ?? path }

    private static func message(_ error: InputTreeError, tex: String, main: String) -> String {
        let failed = "input-tree resolution failed: "
        switch error {
        case let .missing(target, file, line):
            return failed + "\\input target not found: \(target) (referenced at \(lastPart(file)):\(line))"
        case let .absolute(target, file, line):
            return failed + "absolute \\input path refused at \(lastPart(file)):\(line): \(target)"
        case .cycle: return failed + "\(error)"
        case let .tooDeep(file, limit):
            return failed + "\\input nesting exceeds max depth \(limit) at \(PythonText.parent(main) + file)"
        case let .unreadable(file):
            return failed + "cannot read \(file == lastPart(main) ? tex : file) as UTF-8 text"
        }
    }

    /// Whether the schema version of the ledger is at least the one given: compared number by number, and
    /// false for a version that is missing or is not written as numbers with periods between them.
    static func version(_ version: String, isAtLeast threshold: [Int]) -> Bool {
        var numbers: [Int] = []
        for part in version.unicodeScalars.split(separator: ".", omittingEmptySubsequences: false) {
            guard let number = PythonText.integer(String(String.UnicodeScalarView(part))) else { return false }
            numbers.append(number)
        }
        for (a, b) in zip(numbers, threshold) where a != b { return a > b }
        return numbers.count >= threshold.count
    }
}

extension PythonText {
    /// `int(text)`: a sign, decimal digits of any script with single underscores between them, and white
    /// space around it. A number too large to hold is held as the largest one.
    static func integer(_ text: String) -> Int? {
        var scalars = Array(stripped(text).unicodeScalars)[...]
        let negative = scalars.first == "-"
        if negative || scalars.first == "+" { scalars = scalars.dropFirst() }
        var value = 0
        var afterDigit = false
        for scalar in scalars {
            if scalar == "_", afterDigit { afterDigit = false; continue }
            guard scalar.properties.numericType == .decimal, let digit = scalar.properties.numericValue else { return nil }
            let (times, tooLarge) = value.multipliedReportingOverflow(by: 10)
            value = tooLarge || times > Int.max - 9 ? Int.max : times + Int(digit)
            afterDigit = true
        }
        return afterDigit ? (negative ? -value : value) : nil
    }

    /// `type(value).__name__` of a value read from JSON.
    static func type(_ value: JSONValue) -> String {
        switch value {
        case .null: "NoneType"
        case .bool: "bool"
        case let .number(number): number.literal.contains { ".eE".contains($0) } ? "float" : "int"
        case .string: "str"
        case .array: "list"
        case .object: "dict"
        }
    }
}
