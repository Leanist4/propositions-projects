import Foundation

/// The entries of a BibTeX file with their fields (issue 145; specification `flow-citations`).
///
/// Braces are matched character by character: with a regular expression an entry that nests braces
/// takes the fields of the entry after it.
enum BibFile {
    struct Record {
        let key: String
        /// The fields by name in lower case, as they are written.
        let fields: [String: String]

        /// The family name of the first author or, without one, of the first editor, without markup.
        var firstFamily: String? {
            guard let names = fields["author"] ?? fields["editor"] else { return nil }
            return Self.family(BibFile.split(names, at: " and ").first ?? names)
        }

        /// The family names of all of them; `and others` names nobody.
        var families: [String] {
            guard let names = fields["author"] ?? fields["editor"] else { return [] }
            return BibFile.split(names, at: " and ").filter { $0.trimmingCharacters(in: .whitespacesAndNewlines) != "others" }
                .compactMap { Self.family($0) }.filter { !$0.isEmpty }
        }

        private static func family(_ name: String) -> String? {
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            // A name in braces of its own is one name, such as that of an organization.
            if trimmed.hasPrefix("{"), trimmed.hasSuffix("}"), BibFile.closes(trimmed) { return BibFile.plain(trimmed) }
            let parts = BibFile.split(trimmed, at: ",")
            if parts.count > 1 { return BibFile.plain(parts[0]) }
            let words = BibFile.plain(trimmed).split(separator: " ").map { String($0) }
            // `von` and its kin begin with a small letter and belong to the family name.
            let from = words.dropLast().firstIndex { $0.first?.isLowercase == true } ?? (words.count - 1)
            return words.isEmpty ? nil : words[max(0, from)...].joined(separator: " ")
        }

        var year: String? { fields["year"].flatMap(BibFile.year) ?? fields["date"].flatMap(BibFile.year) }
        var doi: String? { fields["doi"].flatMap(BibFile.doi) }
        var title: String? { fields["title"].map(BibFile.plain) }
    }

    static func records(_ text: [Character]) -> [Record] {
        AuditCitations.entries(in: text).compactMap { entry in
            var at = entry.offset + 1
            while at < text.count, text[at] != "{", text[at] != "(" { at += 1 }
            guard at < text.count, let body = AuditCitations.record(text, at: at) else { return nil }
            var index = LatexText.skipSpace(text, from: at + 1) + entry.key.count
            var fields: [String: String] = [:]
            let end = body.range.upperBound
            while index < end {
                guard text[index].isLetter else { index += 1; continue }
                var nameEnd = index
                while nameEnd < end, text[nameEnd].isLetter || text[nameEnd].isNumber || "_-".contains(text[nameEnd]) { nameEnd += 1 }
                let name = String(text[index..<nameEnd]).lowercased()
                let equals = LatexText.skipSpace(text, from: nameEnd)
                guard equals < end, text[equals] == "=" else { index = nameEnd; continue }
                let value = value(text, from: equals + 1, end: end)
                // The first field of a name counts, as BibTeX reads a repeated one.
                if fields[name] == nil { fields[name] = value.text }
                index = value.end
            }
            return Record(key: entry.key, fields: fields)
        }
    }

    /// The value of a field: pieces in braces, in quotation marks or bare, joined by `#`.
    private static func value(_ text: [Character], from start: Int, end: Int) -> (text: String, end: Int) {
        var out = ""
        var index = start
        while true {
            index = LatexText.skipSpace(text, from: index)
            guard index < end else { break }
            let open = text[index]
            if open == "{" || open == "\"" {
                var depth = 0
                var at = index + 1
                while at < end {
                    let ch = text[at]
                    if depth == 0, ch == (open == "{" ? "}" : "\"") { break }
                    if ch == "{" { depth += 1 } else if ch == "}" { depth = max(0, depth - 1) }
                    at += 1
                }
                out += String(text[(index + 1)..<min(at, end)])
                index = min(at + 1, end)
            } else {
                var at = index
                while at < end, text[at] != ",", text[at] != "#", !text[at].isWhitespace { at += 1 }
                out += String(text[index..<at])
                index = at
            }
            let next = LatexText.skipSpace(text, from: index)
            guard next < end, text[next] == "#" else { break }
            index = next + 1
        }
        return (out, index)
    }

    /// Whether the brace that opens the text closes at its end.
    static func closes(_ text: String) -> Bool {
        var depth = 0
        for (offset, ch) in text.enumerated() {
            if ch == "{" { depth += 1 } else if ch == "}" { depth -= 1 }
            if depth == 0 { return offset == text.count - 1 }
        }
        return false
    }

    /// The text cut at `mark` where it stands outside braces.
    static func split(_ text: String, at mark: String) -> [String] {
        let chars = Array(text.map { $0.isWhitespace ? " " : $0 }), mark = Array(mark)
        var parts: [String] = [], part: [Character] = []
        var depth = 0, index = 0
        while index < chars.count {
            if depth == 0, index + mark.count <= chars.count, Array(chars[index..<(index + mark.count)]) == mark {
                parts.append(String(part)); part = []
                index += mark.count
                continue
            }
            if chars[index] == "{" { depth += 1 } else if chars[index] == "}" { depth -= 1 }
            part.append(chars[index])
            index += 1
        }
        return parts + [String(part)]
    }

    private static let letters = ["ss": "ss", "o": "o", "O": "O", "ae": "ae", "AE": "AE", "oe": "oe", "OE": "OE", "aa": "a", "AA": "A", "l": "l", "L": "L", "i": "i", "j": "j"]

    /// The words of a field without its braces, its commands and the accents they set.
    static func plain(_ text: String) -> String {
        let chars = Array(text)
        var out = ""
        var index = 0
        while index < chars.count {
            let ch = chars[index]
            index += 1
            if ch == "{" || ch == "}" || ch == "$" { continue }
            guard ch == "\\", index < chars.count else { out.append(ch == "~" ? " " : ch); continue }
            if chars[index].isASCII, chars[index].isLetter {
                let start = index
                while index < chars.count, chars[index].isASCII, chars[index].isLetter { index += 1 }
                let name = String(chars[start..<index])
                if let letter = letters[name] { out += letter }
                if index < chars.count, chars[index] == " " { index += 1 }
            } else {
                // `\"u` sets an accent; `\&` is the character itself.
                if "&%$#_".contains(chars[index]) { out.append(chars[index]) }
                index += 1
            }
        }
        return out.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    private static let undecomposed: [Character: String] = ["ø": "o", "ß": "ss", "æ": "ae", "œ": "oe", "ł": "l", "đ": "d", "ı": "i"]

    /// Letters and digits in lower case without accents: what two spellings of one title share.
    static func folded(_ text: String) -> String {
        var out = ""
        for ch in text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil) {
            if let letters = undecomposed[ch] { out += letters } else if ch.isLetter || ch.isNumber { out.append(ch) }
        }
        return out
    }

    /// The first four digits that stand together.
    static func year(_ text: String) -> String? {
        text.firstMatch(of: /(?:^|[^0-9])([0-9]{4})(?:[^0-9]|$)/).map { String($0.1) }
    }

    /// A DOI without the address in front of it, in lower case: DOIs are compared so.
    static func doi(_ text: String) -> String? {
        let lower = plain(text).lowercased()
        guard let start = lower.range(of: "10.") else { return nil }
        return String(lower[start.lowerBound...])
    }
}
