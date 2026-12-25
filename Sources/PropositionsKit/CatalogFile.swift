import Foundation

/// The strict reader of the data files in the plugin's `catalog` directory (`vocabulary.yaml`, `obligations.yaml`).
///
/// The package has no YAML library. This reads the form that the files have and refuses anything else with
/// its line, also where YAML would read it.
enum CatalogFile {
    struct Failure: Error { let message: String }

    /// Reads these lines and no other: an empty line; a comment on a line of its own; `<key>:` at the start of
    /// a line, alone or with `[]`; and below it the entries, whose first key stands after `  - ` and whose
    /// other keys stand after four spaces. A value is one line of text without quotes, or in quotes.
    ///
    /// With `nested`, a value may also be a list of words, `[a, b]`, a whole number or `true`, and an entry's
    /// key without a value may have keys of its own below it, after six spaces.
    static func parse(_ text: String, nested: Bool = false) throws -> JSONValue {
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
            if nested, indent == 6 {
                let last = lists.count - 1
                guard last >= 0, !lists[last].closed, var entry = lists[last].items?.popLast() else { throw fail("a key that is in no entry") }
                let owner = entry.removeLast()
                guard owner.value == .null || owner.value.isObject else { throw fail("`\(owner.key)` has a value, so it holds no keys") }
                let (key, rest) = try pair(line.dropFirst(6), fail)
                guard let rest else { throw fail("`\(key)` has no value") }
                guard !owner.value.has(key) else { throw fail("`\(key)` is written twice in `\(owner.key)`") }
                let member = JSONMember(key: key, value: try value(rest, nested, fail))
                entry.append(JSONMember(key: owner.key, value: .object((owner.value.members ?? []) + [member])))
                lists[last].items?.append(entry)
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
            let member = JSONMember(key: key, value: try rest.map { try value($0, nested, fail) } ?? .null)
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

    private static func value(_ text: String, _ nested: Bool, _ fail: (String) -> Failure) throws -> JSONValue {
        guard nested else { return .string(try scalar(text, fail)) }
        if text == "true" { return .bool(true) }
        let digits = text.utf8.allSatisfy { (0x30...0x39).contains($0) }
        if digits, text.utf8.count < 10, text.utf8.first != UInt8(ascii: "0"), let number = Int(text) { return PythonFiles.number(number) }
        guard text.utf8.first == UInt8(ascii: "[") else { return .string(try scalar(text, fail)) }
        guard text.utf8.last == UInt8(ascii: "]") else { throw fail("a list ends on its own line, with nothing after it") }
        let items = text.dropFirst().dropLast().components(separatedBy: ",").map { $0.trimmingCharacters(in: CharacterSet(charactersIn: " ")) }
        guard items.allSatisfy({ item in
            !item.isEmpty && !words.contains(item.lowercased()) && item.utf8.allSatisfy { (0x61...0x7A).contains($0) || $0 == UInt8(ascii: "_") || $0 == UInt8(ascii: "-") }
        }) else { throw fail("a list holds words in small letters, separated by commas") }
        return .array(items.map { .string($0) })
    }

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
