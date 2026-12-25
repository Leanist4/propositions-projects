import Foundation

extension CheckReport {
    /// Writes the report to `path`, taken from `workingDirectory`, and gives nil, or what kept it from
    /// being written. It takes the place of an earlier report and of nothing else, so that a
    /// mistyped path cannot cost a ledger, a manuscript or a script, an empty one included.
    func save(to path: String, workingDirectory: URL) -> String? {
        let shown = CiteOrder.visible(path)
        guard !path.isEmpty else { return "--report names no file" }
        let target = PythonFiles.url(path, workingDirectory)
        switch PythonFiles.kind(target.path) {
        case nil: break
        case .file?:
            guard let old = try? Data(contentsOf: target), old.starts(with: Data("{\n  \"report\": ".utf8)) else {
                return "the report \(shown) is there and is not a report"
            }
        default: return "the report \(shown) is there and is not a regular file"
        }
        do {
            // Links followed, so that a report named through one is replaced and not the link.
            try Data((json.joined(separator: "\n") + "\n").utf8).write(to: target.resolvingSymlinksInPath(), options: .atomic)
            return nil
        } catch {
            return "the report \(shown) cannot be written"
        }
    }

    /// The report of a run that stopped before its rules judged anything.
    static func halted(_ command: String, mode: [String: String], rules: [(id: String, unit: Unit)], reason: String) -> CheckReport {
        CheckReport(command: command, mode: mode, rules: rules.map { item in
            var rule = Rule(item.id, unit: item.unit)
            rule.notRun = reason
            return rule
        })
    }
}

extension CommandResult {
    /// The result with the report saved beside it when `path` is given. When it cannot be saved, the
    /// reason is added on standard error and the exit code is 2.
    func saving(_ report: CheckReport, to path: String?, workingDirectory: URL) -> CommandResult {
        guard let path, let problem = report.save(to: path, workingDirectory: workingDirectory) else { return self }
        return CommandResult(stdout: stdout, stderr: stderr + ["error: \(problem)"], exitCode: 2)
    }
}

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
        switch info.st_mode & S_IFMT {
        case S_IFREG: return .file
        case S_IFDIR: return .directory
        default: return .other
        }
    }

    /// The bytes of a file, or the system's words as Python writes them.
    static func bytes(_ path: String, shown: String) throws(Unreadable) -> Data {
        let handle = open(path, O_RDONLY)
        guard handle >= 0 else { throw Unreadable(reason: "[Errno \(errno)] \(String(cString: strerror(errno))): \(PythonText.repr(.string(shown)))") }
        defer { close(handle) }
        do {
            return try FileHandle(fileDescriptor: handle, closeOnDealloc: false).readToEnd() ?? Data()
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

    /// `json.dumps(value, indent=indent, ensure_ascii=False)`, as lines.
    static func dumps(_ value: JSONValue, indent: Int) -> [String] {
        func write(_ value: JSONValue, _ level: Int) -> String {
            let inner = "\n" + String(repeating: " ", count: indent * (level + 1)), outer = "\n" + String(repeating: " ", count: indent * level)
            switch value {
            case let .array(items) where !items.isEmpty:
                return "[" + inner + items.map { write($0, level + 1) }.joined(separator: "," + inner) + outer + "]"
            case let .object(members) where !members.isEmpty:
                return "{" + inner + members.map { Revise.quoted($0.key) + ": " + write($0.value, level + 1) }.joined(separator: "," + inner) + outer + "}"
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
