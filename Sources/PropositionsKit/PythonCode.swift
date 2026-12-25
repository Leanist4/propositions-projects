import Foundation

/// The names a Python script defines, read from its tokens (issue 68, for `propositions audit code`).
///
/// `audit-code-manuscript.py` has Python's own parser. This reads the script as a Python tokenizer does
/// (strings and f-strings, brackets, line joining, indentation) and takes the names from the tokens:
/// `def` and `class` are followed by the name they define wherever they stand, and an assignment or an
/// import counts at the top level only. What can be seen to be wrong from the tokens is an error; an
/// error that needs the grammar is not seen, and the script is then read for its names.
struct PythonCode {
    struct SyntaxProblem: Error, Equatable {
        /// The line, or nil for a problem of the whole file.
        let line: Int?
        let message: String
    }

    private struct Token {
        enum Kind { case name, number, string, symbol }
        let kind: Kind
        let text: String
        let line: Int
        func symbol(_ text: String) -> Bool { kind == .symbol && self.text == text }
        var isKeyword: Bool { kind == .name && PythonCode.keywords.contains(text) }
        /// Whether the token ends a value, so that a second value cannot follow it.
        var endsValue: Bool {
            switch kind {
            case .name: !isKeyword || ["None", "True", "False"].contains(text)
            case .number, .string: true
            case .symbol: [")", "]", "}", "..."].contains(text)
            }
        }
        var startsValue: Bool {
            switch kind {
            case .name: !isKeyword || ["None", "True", "False", "lambda"].contains(text)
            case .number, .string: true
            case .symbol: ["...", "~", "{"].contains(text)
            }
        }
    }

    private static let keywords: Set<String> = [
        "False", "None", "True", "and", "as", "assert", "async", "await", "break", "class", "continue", "def", "del", "elif", "else",
        "except", "finally", "for", "from", "global", "if", "import", "in", "is", "lambda", "nonlocal", "not", "or", "pass", "raise",
        "return", "try", "while", "with", "yield"]
    /// The words that begin a statement with a body of its own: nothing on such a line is at the top level.
    private static let compound: Set<String> = ["if", "elif", "else", "for", "while", "try", "except", "finally", "with", "def", "class", "async"]
    private static let symbols: [[Unicode.Scalar]] = [
        "**=", "//=", ">>=", "<<=", "...", "!=", "->", ":=", "+=", "-=", "*=", "/=", "%=", "&=", "|=", "^=", "@=", "==", "<=", ">=", "<<", ">>",
        "**", "//", "+", "-", "*", "/", "%", "@", "&", "|", "^", "~", "<", ">", "(", ")", "[", "]", "{", "}", ",", ":", ".", ";", "="].map { Array($0.unicodeScalars) }
    /// The symbols that need a value before them.
    private static let binary: Set<String> = ["**=", "//=", ">>=", "<<=", "!=", ":=", "+=", "-=", "*=", "/=", "%=", "&=", "|=", "^=", "@=", "==",
                                              "<=", ">=", "<<", ">>", "//", "%", "&", "|", "^", "<", ">", "="]

    /// The names, each once, in the order of their characters.
    static func definitions(_ text: [Unicode.Scalar]) throws(SyntaxProblem) -> [String] {
        if text.contains("\0") { throw SyntaxProblem(line: nil, message: "source code string cannot contain null bytes") }
        var code = PythonCode(text)
        while try code.logicalLine() {}
        return code.names.map(\.scalars).sorted { $0.lexicographicallyPrecedes($1) }.map { $0.compactMap(Unicode.Scalar.init).asText }
    }

    private let text: [Unicode.Scalar]
    private var index = 0
    private var line = 1
    /// The columns of the open blocks, with tabs to the next eighth column and with tabs as one.
    private var blocks = [(column: 0, narrow: 0)]
    /// The line of a statement whose block has to follow.
    private var opensBlock: Int?
    private var names: Set<JSONKey> = []

    private init(_ text: [Unicode.Scalar]) { self.text = text.first == "\u{FEFF}" ? Array(text.dropFirst()) : text }

    private func at(_ offset: Int) -> Unicode.Scalar? { index + offset < text.count ? text[index + offset] : nil }

    private func problem(_ message: String, line: Int? = nil) -> SyntaxProblem { SyntaxProblem(line: line ?? self.line, message: message) }

    // MARK: - Lines

    /// Reads one logical line and takes its names; false at the end of the file.
    private mutating func logicalLine() throws(SyntaxProblem) -> Bool {
        var column = 0, narrow = 0
        while let scalar = at(0) {
            switch scalar {
            case " ": (column, narrow) = (column + 1, narrow + 1)
            case "\t": (column, narrow) = ((column / 8 + 1) * 8, narrow + 1)
            case "\u{0C}": (column, narrow) = (0, 0)
            case "\\" where at(1) == "\n": line += 1; index += 1
            case "#": while let next = at(0), next != "\n" { index += 1 }; continue
            case "\n": (column, narrow) = (0, 0); line += 1
            default:
                try indent(column, narrow)
                try statement(tokens())
                return true
            }
            index += 1
        }
        if let opensBlock { throw problem("expected an indented block after line \(opensBlock)", line: line) }
        return false
    }

    private mutating func indent(_ column: Int, _ narrow: Int) throws(SyntaxProblem) {
        let mixed = "inconsistent use of tabs and spaces in indentation"
        let here = blocks[blocks.count - 1]
        if column > here.column {
            guard narrow > here.narrow else { throw problem(mixed) }
            guard opensBlock != nil else { throw problem("unexpected indent") }
            blocks.append((column, narrow))
        } else {
            while blocks[blocks.count - 1].column > column { blocks.removeLast() }
            guard blocks[blocks.count - 1].column == column else { throw problem("unindent does not match any outer indentation level") }
            guard blocks[blocks.count - 1].narrow == narrow else { throw problem(mixed) }
            if let opensBlock { throw problem("expected an indented block after line \(opensBlock)") }
        }
        opensBlock = nil
    }

    // MARK: - Tokens

    /// The tokens up to the line end that ends the statement.
    private mutating func tokens() throws(SyntaxProblem) -> [Token] {
        var tokens: [Token] = []
        var open: [(symbol: String, line: Int)] = []
        while let scalar = at(0) {
            if scalar == "\n" {
                index += 1
                line += 1
                if open.isEmpty { return tokens }
            } else if scalar == " " || scalar == "\t" || scalar == "\u{0C}" {
                index += 1
            } else if scalar == "#" {
                while let next = at(0), next != "\n" { index += 1 }
            } else if scalar == "\\" {
                guard at(1) == "\n" else {
                    throw problem(at(1) == nil ? "unexpected EOF while parsing" : "unexpected character after line continuation character")
                }
                index += 2
                line += 1
            } else if let quote = stringStart() {
                let start = line
                try string(prefix: quote)
                tokens.append(Token(kind: .string, text: "", line: start))
            } else if Self.isNameScalar(scalar), !("0"..."9").contains(scalar) {
                tokens.append(Token(kind: .name, text: try name(), line: line))
            } else if ("0"..."9").contains(scalar) || (scalar == "." && at(1).map { ("0"..."9").contains($0) } == true) {
                try number()
                tokens.append(Token(kind: .number, text: "", line: line))
            } else if let symbol = Self.symbols.first(where: { MappedText.holds(text, $0, at: index) != nil }) {
                let shown = symbol.asText
                switch shown {
                case "(", "[", "{": open.append((shown, line))
                case ")", "]", "}":
                    guard let last = open.popLast() else { throw problem("unmatched '\(shown)'") }
                    guard ["()", "[]", "{}"].contains(last.symbol + shown) else {
                        throw problem("closing parenthesis '\(shown)' does not match opening parenthesis '\(last.symbol)'"
                            + (last.line == line ? "" : " on line \(last.line)"))
                    }
                default: break
                }
                tokens.append(Token(kind: .symbol, text: shown, line: line))
                index += symbol.count
            } else {
                throw problem("invalid syntax")
            }
        }
        if let last = open.last { throw problem("'\(last.symbol)' was never closed", line: last.line) }
        return tokens
    }

    private static func isNameScalar(_ scalar: Unicode.Scalar) -> Bool { scalar.value >= 0x80 || MappedText.isWord(scalar) }

    private mutating func name() throws(SyntaxProblem) -> String {
        let start = index
        while let scalar = at(0), Self.isNameScalar(scalar) {
            if scalar.value >= 0x80 {
                let fits = index == start ? scalar.properties.isXIDStart : scalar.properties.isXIDContinue
                let code = String(scalar.value, radix: 16, uppercase: true)
                guard fits else { throw problem("invalid character '\(scalar)' (U+\(String(repeating: "0", count: max(0, 4 - code.count)))\(code))") }
            }
            index += 1
        }
        return text[start..<index].asText
    }

    private mutating func number() throws(SyntaxProblem) {
        func digits(_ allowed: (Unicode.Scalar) -> Bool) { while let next = at(0), allowed(next) || next == "_" { index += 1 } }
        func decimal(_ scalar: Unicode.Scalar) -> Bool { ("0"..."9").contains(scalar) }
        let start = index
        if at(0) == "0", let mark = at(1), "xXoObB".unicodeScalars.contains(mark) {
            index += 2
            digits { decimal($0) || (mark == "x" || mark == "X") && $0.properties.isASCIIHexDigit }
        } else {
            digits(decimal)
            let whole = text[start..<index]
            if at(0) == "." { index += 1; digits(decimal) }
            if at(0) == "e" || at(0) == "E", at(1).map(decimal) == true || (at(1) == "+" || at(1) == "-") && at(2).map(decimal) == true {
                index += 2
                digits(decimal)
            }
            if at(0) == "j" || at(0) == "J" { index += 1 }
            if whole.count == index - start, whole.first == "0", whole.contains(where: { $0 != "0" && $0 != "_" }) {
                throw problem("leading zeros in decimal integer literals are not permitted; use an 0o prefix for octal integers")
            }
        }
        // `1if x else y` is a number and a keyword; `10L` is not a number.
        guard let next = at(0), Self.isNameScalar(next) else { return }
        let rest = text[index...].prefix(while: Self.isNameScalar).asText
        guard ["and", "else", "for", "if", "in", "is", "not", "or"].contains(where: { rest.hasPrefix($0) }) else { throw problem("invalid decimal literal") }
    }

    /// The length of the prefix when a string starts here (`rb'…'` has 2), or nil.
    private func stringStart() -> Int? {
        for length in 0...2 {
            guard let scalar = at(length) else { return nil }
            if scalar == "'" || scalar == "\"" {
                let prefix = text[index..<(index + length)].asText.lowercased()
                return ["", "r", "u", "b", "f", "t", "br", "rb", "fr", "rf", "tr", "rt"].contains(prefix) ? length : nil
            }
            guard MappedText.isLetter(scalar) else { return nil }
        }
        return nil
    }

    private mutating func string(prefix length: Int) throws(SyntaxProblem) {
        let prefix = text[index..<(index + length)].asText.lowercased()
        index += length
        let quote = text[index], start = line
        let long = at(1) == quote && at(2) == quote
        index += long ? 3 : 1
        let hasFields = prefix.contains("f") || prefix.contains("t")
        try stringBody(quote, long: long, fields: hasFields, raw: prefix.contains("r"), start: start)
        index += long ? 3 : 1
    }

    private func closes(_ quote: Unicode.Scalar, _ long: Bool) -> Bool { at(0) == quote && (!long || at(1) == quote && at(2) == quote) }

    /// Up to the closing quotes, which are left. `inFormat` is a format after a colon, which `}` ends.
    private mutating func stringBody(_ quote: Unicode.Scalar, long: Bool, fields: Bool, raw: Bool, start: Int, inFormat: Bool = false) throws(SyntaxProblem) {
        while !closes(quote, long) {
            guard let scalar = at(0), long || scalar != "\n" else {
                throw problem("unterminated \(long ? "triple-quoted " : "")\(fields ? "f-" : "")string literal (detected at line \(line))", line: start)
            }
            if scalar == "\n" { line += 1 }
            if scalar == "\\" {
                if fields, at(1) == "{" || at(1) == "}" { index += 1; continue }
                if fields, !raw, at(1) == "N", at(2) == "{" {
                    while let next = at(0), next != "}", next != "\n" { index += 1 }
                    if at(0) == "}" { index += 1 }
                    continue
                }
                if at(1) == "\n" { line += 1 }
                index += at(1) == nil ? 1 : 2
            } else if fields, scalar == "{" {
                index += 1
                if at(0) == "{", !inFormat { index += 1 } else { try field(quote, long: long, raw: raw, start: start) }
            } else if inFormat, scalar == "}" {
                return
            } else if fields, scalar == "}" {
                guard at(1) == "}" else { throw problem("f-string: single '}' is not allowed") }
                index += 2
            } else {
                index += 1
            }
        }
    }

    /// The expression of an f-string after its `{`, with its `}`.
    private mutating func field(_ quote: Unicode.Scalar, long: Bool, raw: Bool, start: Int) throws(SyntaxProblem) {
        var depth = 0
        while let scalar = at(0) {
            if let length = stringStart() {
                // A quote of the string itself inside its expression ends it before Python 3.12.
                try string(prefix: length)
                continue
            }
            switch scalar {
            case "\n": line += 1
            case "#": while let next = at(1), next != "\n" { index += 1 }
            case "(", "[", "{": depth += 1
            case ")", "]": depth -= 1
            case "}":
                if depth == 0 { index += 1; return }
                depth -= 1
            case "!" where depth == 0 && at(1) == "=": index += 1
            case ":" where depth == 0:
                index += 1
                try stringBody(quote, long: long, fields: true, raw: raw, start: start, inFormat: true)
                guard at(0) == "}" else { throw problem("f-string: expecting '}'") }
                index += 1
                return
            case _ where MappedText.isWord(scalar) || scalar.value >= 0x80:
                // A whole word, so that the `f` of `prefix` does not start a string.
                while let next = at(1), Self.isNameScalar(next) { index += 1 }
            default: break
            }
            index += 1
        }
        throw problem("f-string: expecting '}'", line: start)
    }

    // MARK: - Statements

    private mutating func statement(_ tokens: [Token]) throws(SyntaxProblem) {
        guard let first = tokens.first, let last = tokens.last else { return }
        try checkValues(tokens)
        if last.symbol(":") { opensBlock = last.line }
        for (token, next) in zip(tokens, tokens.dropFirst()) where token.kind == .name && (token.text == "def" || token.text == "class") {
            guard next.kind == .name, !next.isKeyword else { throw problem("invalid syntax", line: next.line) }
            add(next.text)
        }
        guard blocks.count == 1, !(first.kind == .name && Self.compound.contains(first.text)), !first.symbol("@") else { return }
        for part in tokens.split(whereSeparator: { $0.symbol(";") }) { topLevel(Array(part)) }
    }

    /// `lazy import a` and `lazy from a import b`, which Python has from 3.15 on; elsewhere `lazy` is a name.
    private static func isLazyImport(_ tokens: [Token]) -> Bool {
        tokens.count > 1 && tokens[0].kind == .name && tokens[0].text == "lazy" && tokens[1].kind == .name && ["import", "from"].contains(tokens[1].text)
    }

    /// Two values side by side, or an operator with no value before it, as `print "x"` of Python 2, a mark
    /// that a merge left behind, or a word of prose.
    private func checkValues(_ tokens: [Token]) throws(SyntaxProblem) {
        if (Self.isLazyImport(tokens) ? tokens[1] : tokens[0]).text == "from" { return }  // `from ...a import b`
        var before: Token?
        for (index, token) in tokens.enumerated() {
            let previous = before
            before = token
            guard let previous, !previous.symbol(";") else {
                if token.kind == .symbol, Self.binary.contains(token.text) { throw problem("invalid syntax", line: token.line) }
                continue
            }
            // `match x:`, `case x:` and `type X = int` begin with a word that is a name elsewhere.
            let begins = index == 1 && previous.kind == .name && ["match", "case", "type"].contains(previous.text)
            if previous.endsValue, token.startsValue, !begins, !(previous.kind == .string && token.kind == .string) {
                throw problem("invalid syntax", line: token.line)
            }
            // `a, = b` takes the one item of `b`.
            if !previous.endsValue, token.kind == .symbol, Self.binary.contains(token.text), !(previous.symbol(",") && token.symbol("=")) { throw problem("invalid syntax", line: token.line) }
        }
    }

    private mutating func topLevel(_ statement: [Token]) {
        let tokens = Self.isLazyImport(statement) ? Array(statement.dropFirst()) : statement
        guard let first = tokens.first else { return }
        if first.kind == .name, first.text == "import" || first.text == "from" { imports(tokens); return }
        var depth = 0, start = 0
        for (index, token) in tokens.enumerated() {
            if token.kind == .name, token.text == "lambda", depth == 0 { return }
            guard token.kind == .symbol else { continue }
            switch token.text {
            case "(", "[", "{": depth += 1
            case ")", "]", "}": depth -= 1
            case "=" where depth == 0:
                assign(tokens[start..<index])
                start = index + 1
            case ":" where depth == 0:  // an annotation, with a value or without
                if start == 0 { assign(tokens[..<index]) }
                return
            default: break
            }
        }
    }

    /// A target that is one name, in parentheses or not.
    private mutating func assign(_ target: ArraySlice<Token>) {
        var target = target
        while target.count > 2, target.first!.symbol("("), target.last!.symbol(")") { target = target.dropFirst().dropLast() }
        if target.count == 1, let name = target.first, name.kind == .name, !name.isKeyword { add(name.text) }
    }

    private mutating func imports(_ tokens: [Token]) {
        var listed = tokens[...]
        let isFrom = tokens[0].text == "from"
        if isFrom {
            guard let word = tokens.firstIndex(where: { $0.kind == .name && $0.text == "import" }) else { return }
            listed = tokens[(word + 1)...]
        } else {
            listed = listed.dropFirst()
        }
        for item in listed.filter({ !$0.symbol("(") && !$0.symbol(")") }).split(whereSeparator: { $0.symbol(",") }) {
            if let word = item.firstIndex(where: { $0.kind == .name && $0.text == "as" }), word + 1 < item.endIndex {
                add(item[word + 1].text)
            } else if let name = item.first {
                add(name.text)  // `import a.b` binds `a`; `from a import *` is kept as `*`
            }
        }
    }

    /// A name as Python compares it: in the compatibility form.
    private mutating func add(_ name: String) {
        names.insert(JSONKey(name.utf8.allSatisfy { $0 < 0x80 } ? name : PythonText.normalized(name)))
    }
}

/// The text of a Python script, in the encoding it declares, as `tokenize.open` gives it.
enum PythonScript {
    static func text(_ data: Data, shown: String) throws(PythonFiles.Unreadable) -> [Unicode.Scalar] {
        let hasMark = data.starts(with: [0xEF, 0xBB, 0xBF])
        let body = hasMark ? Data(data.dropFirst(3)) : data
        let quoted = PythonText.repr(.string(shown))
        var written: String?
        var rest = body[...]
        for number in 0..<2 where written == nil && !rest.isEmpty {
            let end = rest.firstIndex(of: 0x0A).map { $0 + 1 } ?? rest.endIndex
            let line = Data(rest[..<end])
            guard PythonFiles.utf8Problem(line) == nil else {
                throw .init(reason: "invalid or missing encoding declaration for \(quoted)")
            }
            let scalars = Array(String(decoding: line, as: UTF8.self).unicodeScalars)
            written = declared(scalars)
            // The second line counts only below a line that is blank or a comment.
            let first = scalars.first { !" \t\u{0C}".unicodeScalars.contains($0) }
            if number == 0, written == nil, let first, !"#\r\n".unicodeScalars.contains(first) { break }
            rest = rest[end...]
        }
        guard let written, case let name = normal(written), name != "utf-8" else {
            return try PythonFiles.text(body)
        }
        if hasMark { throw .init(reason: "encoding problem for \(quoted): utf-8") }
        return PythonFiles.withLineFeeds(try decode(body, name, shown: quoted))
    }

    /// The encoding a comment line declares: `# -*- coding: latin-1 -*-`.
    private static func declared(_ line: [Unicode.Scalar]) -> String? {
        let start = line.prefix { " \t\u{0C}".unicodeScalars.contains($0) }.count
        guard start < line.count, line[start] == "#" else { return nil }
        let word = Array("coding".unicodeScalars)
        for index in line.indices.dropFirst(start) {
            guard let end = MappedText.holds(line, word, at: index), end < line.count, line[end] == ":" || line[end] == "=" else { continue }
            let from = end + 1 + line[(end + 1)...].prefix { $0 == " " || $0 == "\t" }.count
            let name = line[from...].prefix { $0.value < 0x80 && (MappedText.isWord($0) || $0 == "-" || $0 == ".") }
            if !name.isEmpty { return Array(name).asText }
        }
        return nil
    }

    private static func normal(_ name: String) -> String {
        let short = String(name.prefix(12)).lowercased().replacingOccurrences(of: "_", with: "-")
        if short == "utf-8" || short.hasPrefix("utf-8-") { return "utf-8" }
        for latin in ["latin-1", "iso-8859-1", "iso-latin-1"] where short == latin || short.hasPrefix(latin + "-") { return "iso-8859-1" }
        return name
    }

    private static let encodings: [String: String.Encoding] = [
        "iso88592": .isoLatin2, "latin2": .isoLatin2, "cp1250": .windowsCP1250, "windows1250": .windowsCP1250, "cp1251": .windowsCP1251,
        "windows1251": .windowsCP1251, "cp1252": .windowsCP1252, "windows1252": .windowsCP1252, "cp1253": .windowsCP1253, "windows1253": .windowsCP1253,
        "cp1254": .windowsCP1254, "windows1254": .windowsCP1254, "shiftjis": .shiftJIS, "sjis": .shiftJIS, "eucjp": .japaneseEUC,
        "ujis": .japaneseEUC, "iso2022jp": .iso2022JP, "macroman": .macOSRoman,
    ]

    private static func decode(_ data: Data, _ name: String, shown: String) throws(PythonFiles.Unreadable) -> String {
        let key = name.lowercased().filter { $0.isLetter || $0.isNumber }
        switch key {
        case "utf8", "u8": return try PythonFiles.text(data).asText
        case "iso88591", "latin1", "latin", "l1", "cp819", "88591", "isoir100": return data.map { Unicode.Scalar($0) }.asText
        case "ascii", "usascii", "646":
            if let at = data.firstIndex(where: { $0 >= 0x80 }) {
                let reason = "'ascii' codec can't decode byte 0x\(PythonFiles.hex(data[at])) in position \(at - data.startIndex): ordinal not in range(128)"
                throw .init(reason: reason)
            }
            return String(decoding: data, as: UTF8.self)
        default:
            guard let encoding = encodings[key] else { throw .init(reason: "unknown encoding for \(shown): \(name)") }
            guard let text = String(data: data, encoding: encoding) else { throw .init(reason: "the bytes are not in the encoding \(name)") }
            return text
        }
    }
}
