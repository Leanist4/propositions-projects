import Foundation

/// Files and paths the way the Python tools take them.
enum PythonFiles {
    enum Kind { case file, directory, other }

    struct Unreadable: Error { let reason: String }

    static func url(_ path: String, _ workingDirectory: URL) -> URL {
        URL(fileURLWithPath: PythonText.isAbsolute(path) ? path : workingDirectory.path + "/" + path)
    }

    /// What stands at a path, links followed; nil when nothing does, or a link leads nowhere.
    static func kind(_ path: String) -> Kind? {
        var info = stat()
        guard !path.utf8.contains(0), stat(path, &info) == 0 else { return nil }
        return kind(info)
    }

    /// The same for a path that was found in a directory: one that the system does not let us look at is an error.
    static func kind(_ path: String, shown: String) throws(Unreadable) -> Kind? {
        var info = stat()
        if stat(path, &info) == 0 { return kind(info) }
        if [ENOENT, ENOTDIR, ELOOP].contains(errno) { return nil }
        throw refused(shown)
    }

    private static func kind(_ info: stat) -> Kind {
        switch info.st_mode & S_IFMT {
        case S_IFREG: .file
        case S_IFDIR: .directory
        default: .other
        }
    }

    /// The error the system gave last, as Python writes it.
    private static func refused(_ shown: String) -> Unreadable {
        Unreadable(reason: "[Errno \(errno)] \(String(cString: strerror(errno))): \(PythonText.repr(.string(shown)))")
    }

    /// The bytes of a file, or the system's words as Python writes them. A file that was read before in the
    /// run has the bytes it had then.
    static func bytes(_ path: String, shown: String, _ files: FilesRead) throws(Unreadable) -> Data {
        let url = URL(fileURLWithPath: path)
        if let known = files.known(url) { return known }
        let handle = open(path, O_RDONLY)
        guard handle >= 0 else { throw refused(shown) }
        defer { close(handle) }
        do {
            let data = try FileHandle(fileDescriptor: handle, closeOnDealloc: false).readToEnd() ?? Data()
            files.take(data, from: url)
            return data
        } catch {
            throw Unreadable(reason: "the system could not read it")
        }
    }

    /// `path.read_text(encoding="utf-8")`: a byte-order mark is kept, and each line end is a line feed.
    static func text(_ data: Data) throws(Unreadable) -> [Unicode.Scalar] {
        if let reason = utf8Problem(data) { throw Unreadable(reason: reason) }
        return withLineFeeds(String(decoding: data, as: UTF8.self))
    }

    static func withLineFeeds(_ text: String) -> [Unicode.Scalar] {
        var out: [Unicode.Scalar] = []
        out.reserveCapacity(text.utf8.count)
        var afterReturn = false
        for scalar in text.unicodeScalars {
            if scalar == "\r" { out.append("\n") } else if scalar != "\n" || !afterReturn { out.append(scalar) }
            afterReturn = scalar == "\r"
        }
        return out
    }

    /// What Python's decoder says of the first bytes that are not UTF-8, or nil.
    static func utf8Problem(_ data: Data) -> String? {
        let bytes = [UInt8](data)
        func says(_ start: Int, _ end: Int, _ why: String) -> String {
            end - start == 1 ? "'utf-8' codec can't decode byte 0x\(hex(bytes[start])) in position \(start): \(why)"
                : "'utf-8' codec can't decode bytes in position \(start)-\(end - 1): \(why)"
        }
        var index = 0
        while index < bytes.count {
            let lead = bytes[index]
            if lead < 0x80 { index += 1; continue }
            let length: Int, second: ClosedRange<UInt8>
            switch lead {
            case 0xC2...0xDF: (length, second) = (2, 0x80...0xBF)
            case 0xE0: (length, second) = (3, 0xA0...0xBF)
            case 0xED: (length, second) = (3, 0x80...0x9F)
            case 0xE1...0xEF: (length, second) = (3, 0x80...0xBF)
            case 0xF0: (length, second) = (4, 0x90...0xBF)
            case 0xF1...0xF3: (length, second) = (4, 0x80...0xBF)
            case 0xF4: (length, second) = (4, 0x80...0x8F)
            default: return says(index, index + 1, "invalid start byte")
            }
            for offset in 1..<length {
                guard index + offset < bytes.count else { return says(index, bytes.count, "unexpected end of data") }
                guard (offset == 1 ? second : 0x80...0xBF).contains(bytes[index + offset]) else {
                    return says(index, index + offset, "invalid continuation byte")
                }
            }
            index += length
        }
        return nil
    }

    static func hex(_ byte: UInt8) -> String { (byte < 16 ? "0" : "") + String(byte, radix: 16) }

    /// `json.dumps(value, indent=indent, ensure_ascii=False)`, as lines. A key written twice in one object
    /// stands once, as in the dictionary that Python makes of it.
    static func dumps(_ value: JSONValue, indent: Int) -> [String] {
        func write(_ value: JSONValue, _ level: Int) -> String {
            let inner = "\n" + String(repeating: " ", count: indent * (level + 1)), outer = "\n" + String(repeating: " ", count: indent * level)
            switch value {
            case let .array(items) where !items.isEmpty:
                return "[" + inner + items.map { write($0, level + 1) }.joined(separator: "," + inner) + outer + "]"
            case let .object(members) where !members.isEmpty:
                return "{" + inner + Revise.deduplicated(members).map { Revise.quoted($0.key) + ": " + write($0.value, level + 1) }.joined(separator: "," + inner) + outer + "}"
            default: return Revise.dumps(value)
            }
        }
        return write(value, 0).components(separatedBy: "\n")
    }

    static func number(_ value: Int) -> JSONValue {
        .number(JSONNumber(negative: value < 0, integer: Substring(String(abs(value))), fraction: "", exponent: 0, literal: String(value)))
    }

    static func object(_ members: KeyValuePairs<String, JSONValue>) -> JSONValue {
        .object(members.map { JSONMember(key: $0.key, value: $0.value) })
    }
}
