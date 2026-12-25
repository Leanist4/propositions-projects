import Foundation

/// Text read and written the way the Python validator of tschema-check does it, so that its port
/// answers alike: which characters are white space, where a line ends, and how a value is quoted.
enum PythonText {
    /// The characters `str.strip()` and `\s` take for white space.
    static func isSpace(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x09...0x0D, 0x1C...0x20, 0x85, 0xA0, 0x1680, 0x2000...0x200A, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000: true
        default: false
        }
    }

    static func stripped(_ text: String) -> String {
        let scalars = Array(text.unicodeScalars)
        guard let first = scalars.firstIndex(where: { !isSpace($0) }),
              let last = scalars.lastIndex(where: { !isSpace($0) }) else { return "" }
        return string(scalars[first...last])
    }

    /// NFKC, then every white-space character removed. The transform is ICU's: Foundation's
    /// `precomposedStringWithCompatibilityMapping` leaves some marks uncomposed, as in half-width `ｶﾞ`.
    static func normalized(_ text: String) -> String {
        string(composed(text).unicodeScalars.filter { !isSpace($0) })
    }

    /// NFKC, with the white space left in.
    static func composed(_ text: String) -> String {
        text.applyingTransform(StringTransform("NFKC"), reverse: false) ?? text.precomposedStringWithCompatibilityMapping
    }

    /// `str.splitlines()`, which also ends a line at a form feed and at the separators of Unicode.
    static func lines(_ text: String) -> [String] {
        var lines: [String] = []
        var current: [Unicode.Scalar] = []
        var afterReturn = false
        var open = false
        for scalar in text.unicodeScalars {
            if scalar == "\n", afterReturn { afterReturn = false; continue }
            afterReturn = scalar == "\r"
            switch scalar.value {
            case 0x0A...0x0D, 0x1C...0x1E, 0x85, 0x2028, 0x2029:
                lines.append(string(current))
                current = []
                open = false
            default:
                current.append(scalar)
                open = true
            }
        }
        if open { lines.append(string(current)) }
        return lines
    }

    /// `str.isdigit()`.
    static func isDigits(_ text: String) -> Bool {
        !text.isEmpty && text.unicodeScalars.allSatisfy { [.decimal, .digit].contains($0.properties.numericType) }
    }

    /// Whether `text` holds `part`, code point by code point: Swift's own search also asks that a match
    /// begin and end where a character does, so a letter before a combining mark is not found.
    static func contains(_ text: String, _ part: String) -> Bool {
        part.isEmpty || Data(text.utf8).range(of: Data(part.utf8)) != nil
    }

    /// Strict UTF-8 without a byte-order mark at the start, or nil.
    static func decoded(_ data: Data?) -> String? {
        guard var bytes = data else { return nil }
        if bytes.starts(with: [0xEF, 0xBB, 0xBF]) { bytes = bytes.dropFirst(3) }
        var scalars = String.UnicodeScalarView()
        var decoder = UTF8()
        var input = bytes.makeIterator()
        while true {
            switch decoder.decode(&input) {
            case let .scalarValue(scalar): scalars.append(scalar)
            case .emptyInput: return String(scalars)
            case .error: return nil
            }
        }
    }

    // Paths are cut at the slash itself: in a `String`, a slash and a combining mark after it are one character.

    static func isAbsolute(_ path: String) -> Bool { path.utf8.first == UInt8(ascii: "/") }

    /// The names of a path, without the empty ones and `.`.
    static func parts(_ path: String) -> [String] {
        path.unicodeScalars.split(separator: "/").map { string($0) }.filter { $0 != "." }
    }

    /// `Path(path).suffix.lower()`.
    static func suffix(_ path: String) -> String {
        let name = Array((parts(path).last ?? "").unicodeScalars)
        guard let dot = name.lastIndex(of: "."), dot != 0, dot != name.count - 1 else { return "" }
        return string(name[dot...]).lowercased()
    }

    /// The directory an absolute path of a file names, up to its last slash.
    static func parent(_ path: String) -> String {
        string(path.unicodeScalars.reversed().drop { $0 != "/" }.reversed())
    }

    /// `str(Path(path))`: no `.` parts and no doubled slash, except that two slashes at the start stay two.
    static func path(_ path: String) -> String {
        let slashes = path.utf8.prefix { $0 == UInt8(ascii: "/") }.count
        let names = parts(path).joined(separator: "/")
        return String(repeating: "/", count: slashes == 2 ? 2 : min(slashes, 1)) + (slashes == 0 && names.isEmpty ? "." : names)
    }

    /// `repr()` of a value read from JSON; a key that is not there reads as `None`.
    static func repr(_ value: JSONValue?) -> String {
        switch value {
        case nil, .null: return "None"
        case let .bool(truth): return truth ? "True" : "False"
        case let .number(number):
            let whole = number.literal.utf8.allSatisfy { (0x30...0x39).contains($0) || $0 == UInt8(ascii: "-") }
            if whole { return number.digits.isEmpty ? "0" : number.literal }
            guard let value = Double(number.literal) else { return number.literal }
            // From 2 to the 53, where Swift turns to an exponent, up to 1e16, where Python does.
            if abs(value) >= 9_007_199_254_740_992, abs(value) < 1e16 { return "\(Int64(value)).0" }
            return "\(value)"
        case let .string(text): return repr(text)
        case let .array(items): return "[" + items.map { repr($0) }.joined(separator: ", ") + "]"
        case let .object(members):
            // A key written twice keeps its first place and takes its last value.
            var order: [String] = []
            var values: [JSONKey: JSONValue] = [:]
            for member in members {
                if values.updateValue(member.value, forKey: JSONKey(member.key)) == nil { order.append(member.key) }
            }
            return "{" + order.map { repr($0) + ": " + repr(values[JSONKey($0)]) }.joined(separator: ", ") + "}"
        }
    }

    private static func repr(_ text: String) -> String {
        let scalars = text.unicodeScalars
        let quote: Unicode.Scalar = scalars.contains("'") && !scalars.contains("\"") ? "\"" : "'"
        var out = String(quote)
        for scalar in scalars {
            switch scalar {
            case "\\", quote: out += "\\" + String(scalar)
            case "\n": out += "\\n"
            case "\r": out += "\\r"
            case "\t": out += "\\t"
            default:
                if isPrintable(scalar) {
                    out.unicodeScalars.append(scalar)
                } else {
                    let hex = String(scalar.value, radix: 16)
                    let (mark, width) = scalar.value < 0x100 ? ("x", 2) : scalar.value < 0x10000 ? ("u", 4) : ("U", 8)
                    out += "\\" + mark + String(repeating: "0", count: width - hex.count) + hex
                }
            }
        }
        return out + String(quote)
    }

    /// `str.isprintable()` of one character.
    static func isPrintable(_ scalar: Unicode.Scalar) -> Bool {
        if scalar == " " { return true }
        switch scalar.properties.generalCategory {
        case .control, .format, .surrogate, .privateUse, .unassigned, .lineSeparator, .paragraphSeparator, .spaceSeparator: return false
        default: return true
        }
    }

    static func string(_ scalars: some Sequence<Unicode.Scalar>) -> String {
        var view = String.UnicodeScalarView()
        view.append(contentsOf: scalars)
        return String(view)
    }
}
