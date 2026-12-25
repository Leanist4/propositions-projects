import Foundation

/// The moves and paragraph types that `catalog/vocabulary.yaml` defines: the port of `_lib/move_vocabulary.py`.
///
/// The package has no YAML library, so the file is read by `parse`, a strict reader of the form the file has.
/// Anything else is refused with its line, also where YAML would read it: a vocabulary is never guessed at.
struct MoveVocabulary {
    struct Failure: Error { let message: String }

    let moves: Set<JSONKey>
    let paragraphTypes: Set<JSONKey>

    /// Reads and checks the text of a vocabulary; `name` is the file as a message names it.
    init(_ text: String, name: String) throws {
        let data: JSONValue
        do {
            data = try MoveVocabulary.parse(text)
        } catch let failure as Failure {
            throw Failure(message: "\(name): invalid vocabulary (\(failure.message))")
        }
        guard let members = data.members else { throw Failure(message: "\(name): not a mapping") }
        let unknown = members.map(\.key).filter { !["moves", "paragraph_types"].contains($0) }.sorted(by: MoveVocabulary.precedes)
        guard unknown.isEmpty else {
            throw Failure(message: "\(name): unknown top-level key(s) \(unknown.joined(separator: ", "))")
        }
        moves = try MoveVocabulary.entries("moves", data["moves"], name)
        paragraphTypes = try MoveVocabulary.entries("paragraph_types", data["paragraph_types"], name)
    }

    private static func precedes(_ a: String, _ b: String) -> Bool {
        a.unicodeScalars.map(\.value).lexicographicallyPrecedes(b.unicodeScalars.map(\.value))
    }

    private static func entries(_ list: String, _ value: JSONValue?, _ source: String) throws -> Set<JSONKey> {
        guard let items = value?.array else { throw Failure(message: "\(source): `\(list)` must be a list") }
        var ids: Set<JSONKey> = []
        for (index, item) in items.enumerated() {
            guard let id = item["id"]?.string, isID(id) else {
                throw Failure(message: "\(source): \(list) entry \(index + 1) has an invalid id \(PythonText.repr(item["id"]))")
            }
            let label = "\(source): \(list) `\(id)`"
            let unknown = (item.members ?? []).map(\.key).filter { !["id", "does", "zh", "not"].contains($0) }.sorted(by: precedes)
            guard unknown.isEmpty else { throw Failure(message: "\(label) has unknown key(s) \(unknown.joined(separator: ", "))") }
            guard ids.insert(JSONKey(id)).inserted else { throw Failure(message: "\(label) is repeated") }
            for key in ["does", "zh"] {
                guard let text = item[key]?.string, !PythonText.stripped(text).isEmpty else {
                    throw Failure(message: "\(label) needs a non-empty `\(key)`")
                }
            }
        }
        return ids
    }

    /// `[a-z0-9]+(-[a-z0-9]+)*`
    private static func isID(_ text: String) -> Bool {
        text.utf8.split(separator: UInt8(ascii: "-"), omittingEmptySubsequences: false).allSatisfy { part in
            !part.isEmpty && part.allSatisfy { (0x61...0x7A).contains($0) || (0x30...0x39).contains($0) }
        }
    }

    // MARK: - The form of the file

    /// Reads these lines and no other: an empty line; a comment on a line of its own; `<key>:` at the start of
    /// a line, alone or with `[]`; and below it the entries, whose first key stands after `  - ` and whose
    /// other keys stand after four spaces. A value is one line of text without quotes, or in quotes.
    static func parse(_ text: String) throws -> JSONValue {
        var lists: [(key: String, items: [[JSONMember]]?, closed: Bool)] = []
        let lines = text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        for (index, line) in lines.enumerated() {
            func fail(_ what: String) -> Failure { Failure(message: "line \(index + 1): \(what)") }
            let scalars = line.unicodeScalars
            guard scalars.allSatisfy({ $0.value >= 0x20 && !(0x7F...0x9F).contains($0.value) && ![0x2028, 0x2029, 0xFEFF, 0xFFFE, 0xFFFF].contains($0.value) }) else {
                throw fail("a tab or another control character")
            }
            let indent = scalars.prefix { $0 == " " }.count
            if indent == scalars.count || scalars.dropFirst(indent).first == "#" { continue }
            if indent == 0 {
                let (key, rest) = try pair(line[...], fail)
                guard rest == nil || rest == "[]" else { throw fail("a list of entries is expected below `\(key):`") }
                guard !lists.contains(where: { $0.key == key }) else { throw fail("`\(key)` is written twice") }
                lists.append((key, rest == nil ? nil : [], rest != nil))
                continue
            }
            let starts = line.hasPrefix("  - ")
            let body = line.dropFirst(4)
            guard starts || line.hasPrefix("    "), let first = body.unicodeScalars.first, first != " " else {
                throw fail("neither an entry after `  - ` nor a key after four spaces")
            }
            guard let list = lists.last, !list.closed else { throw fail("an entry that is in no list") }
            let last = lists.count - 1
            let (key, rest) = try pair(body, fail)
            let member = JSONMember(key: key, value: try rest.map { .string(try scalar($0, fail)) } ?? .null)
            if starts {
                lists[last].items = (lists[last].items ?? []) + [[member]]
            } else {
                guard var entry = lists[last].items?.popLast() else { throw fail("a key that is in no entry") }
                guard !entry.contains(where: { $0.key == key }) else { throw fail("`\(key)` is written twice in one entry") }
                entry.append(member)
                lists[last].items?.append(entry)
            }
        }
        if lists.isEmpty { return .null }
        return .object(lists.map { list in
            JSONMember(key: list.key, value: list.items.map { .array($0.map { .object($0) }) } ?? .null)
        })
    }

    /// `<key>:` or `<key>: <value>`, the value without the spaces around it.
    private static func pair(_ text: Substring, _ fail: (String) -> Failure) throws -> (key: String, value: String?) {
        guard let colon = text.utf8.firstIndex(of: UInt8(ascii: ":")) else { throw fail("no `key: value`") }
        let key = text[..<colon], rest = text[text.utf8.index(after: colon)...]
        guard let first = key.utf8.first, (0x61...0x7A).contains(first), !words.contains(key.lowercased()),
              key.utf8.allSatisfy({ (0x61...0x7A).contains($0) || (0x30...0x39).contains($0) || $0 == UInt8(ascii: "_") || $0 == UInt8(ascii: "-") }) else {
            throw fail("a key is written in small letters, digits, `_` and `-`")
        }
        guard rest.isEmpty || rest.utf8.first == UInt8(ascii: " ") else { throw fail("no space after the colon of `\(key)`") }
        let value = rest.trimmingCharacters(in: CharacterSet(charactersIn: " "))
        return (String(key), value.isEmpty ? nil : value)
    }

    /// The words that YAML 1.1 reads as true, false or nothing when they are not in quotes.
    private static let words: Set<String> = ["y", "n", "yes", "no", "on", "off", "true", "false", "null"]

    private static func scalar(_ text: String, _ fail: (String) -> Failure) throws -> String {
        let bytes = Array(text.utf8)
        if let quote = bytes.first, quote == UInt8(ascii: "'") || quote == UInt8(ascii: "\"") {
            guard bytes.count >= 2, bytes.last == quote else { throw fail("a quoted value ends on its own line, with nothing after it") }
            let inner = String(decoding: bytes[1..<(bytes.count - 1)], as: UTF8.self)
            let single = quote == UInt8(ascii: "'")
            let rest = single ? inner.replacingOccurrences(of: "''", with: "") : inner
            guard !rest.utf8.contains(quote), single || !inner.utf8.contains(UInt8(ascii: "\\")) else {
                throw fail("a quote or a backslash inside a quoted value; in single quotes, write a single quote twice")
            }
            return single ? inner.replacingOccurrences(of: "''", with: "'") : inner
        }
        guard !"-?:,[]{}#&*!|>%@`+.=<~0123456789".utf8.contains(bytes[0]), !words.contains(text.lowercased()) else {
            throw fail("put the value in quotes: YAML gives its beginning, or the word, another meaning")
        }
        guard !PythonText.contains(text, ": "), !PythonText.contains(text, " #"), bytes.last != UInt8(ascii: ":") else {
            throw fail("put the value in quotes: it holds a colon before a space, or a space before `#`")
        }
        return text
    }
}
