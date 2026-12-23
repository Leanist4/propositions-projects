import Foundation

/// The bytes of a flow file as lines. The file is split at line feeds only and every other byte
/// stays in its line, a carriage return before the line feed included, so that the lines put back
/// together are the file that was read.
struct FlowBytes: Sendable, Equatable {
    /// The lines without their line feed.
    var lines: [Data]
    /// Whether a line feed ends the last line.
    let endsWithLineFeed: Bool

    init(_ data: Data) {
        guard !data.isEmpty else {
            lines = []
            endsWithLineFeed = false
            return
        }
        var parts = data.split(separator: 0x0A, omittingEmptySubsequences: false).map { Data($0) }
        endsWithLineFeed = data.last == 0x0A
        if endsWithLineFeed { parts.removeLast() }
        lines = parts
    }

    /// The file: the lines with a line feed between them, and after the last one when the file had it.
    var data: Data {
        var out = Data()
        for (index, line) in lines.enumerated() {
            out.append(line)
            if index < lines.count - 1 || endsWithLineFeed { out.append(0x0A) }
        }
        return out
    }

    /// The bytes of a line without the carriage return that ends it.
    static func content(_ line: Data) -> Data { line.last == 0x0D ? Data(line.dropLast()) : line }

    /// A line as text, without the carriage return that ends it; nil when it is not UTF-8. Every
    /// character of the line stays, a byte order mark included: the text has the bytes of the line.
    static func text(_ line: Data) -> String? { exact(content(line)) }

    /// Bytes as text, every one of them; nil when they are not UTF-8.
    static func exact(_ bytes: some Sequence<UInt8>) -> String? {
        let bytes = Array(bytes)
        let text = String(decoding: bytes, as: UTF8.self)
        // Decoding replaces what is not UTF-8; bytes that come back as other bytes were not UTF-8.
        return Array(text.utf8) == bytes ? text : nil
    }
}

/// The identifiers of a flow, as `plugins/flow/docs/FLOW.md` writes them. An id is read as written.
enum FlowID {
    private static func isUpper(_ s: Unicode.Scalar) -> Bool { s.value >= 0x41 && s.value <= 0x5A }
    private static func isLower(_ s: Unicode.Scalar) -> Bool { s.value >= 0x61 && s.value <= 0x7A }
    static func isDigit(_ s: Unicode.Scalar) -> Bool { s.value >= 0x30 && s.value <= 0x39 }
    static func isLetter(_ s: Unicode.Scalar) -> Bool { isUpper(s) || isLower(s) }

    /// One capital letter, digits, a period and digits.
    static func isPosition(_ text: String) -> Bool {
        let scalars = Array(text.unicodeScalars)
        guard let first = scalars.first, isUpper(first), let period = scalars.firstIndex(of: ".") else { return false }
        let prefixDigits = scalars[1..<period], number = scalars[(period + 1)...]
        return !prefixDigits.isEmpty && prefixDigits.allSatisfy(isDigit) && !number.isEmpty && number.allSatisfy(isDigit)
    }

    /// One capital letter, digits, and at most one lower-case letter.
    static func isIdea(_ text: String) -> Bool {
        var scalars = Array(text.unicodeScalars)
        guard let first = scalars.first, isUpper(first) else { return false }
        if let last = scalars.last, isLower(last) { scalars.removeLast() }
        return scalars.count >= 2 && scalars.dropFirst().allSatisfy(isDigit)
    }

    /// The part of a position id before its period.
    static func prefix(ofPosition id: String) -> String { String(id.prefix { $0 != "." }) }

    /// The digits of a position id after its period.
    static func number(ofPosition id: String) -> String { String(id.drop { $0 != "." }.dropFirst()) }

    /// An idea id without its lower-case letter: the prefix its positions take.
    static func prefix(ofIdea id: String) -> String {
        guard let last = id.unicodeScalars.last, isLower(last) else { return id }
        return String(id.dropLast())
    }

    /// Whether the digits `a` are a smaller number than the digits `b`, whatever their length.
    static func isSmaller(_ a: String, than b: String) -> Bool {
        let x = a.drop { $0 == "0" }, y = b.drop { $0 == "0" }
        return x.count != y.count ? x.count < y.count : x < y
    }

    /// A version: one to eighteen digits, the first not a zero. Eighteen digits always fit an
    /// `Int`; the number after the largest of them has nineteen digits and is not a version.
    static func version(_ digits: some StringProtocol) -> Int? {
        let scalars = Array(digits.unicodeScalars)
        guard (1...18).contains(scalars.count), scalars[0] != "0", scalars.allSatisfy(isDigit) else { return nil }
        return Int(String(digits))
    }
}

/// An idea of a flow file.
struct FlowIdea: Sendable {
    let id: String
    let name: String
}

/// A position of a flow file, with where its id stands in the two files.
struct FlowPosition: Sendable {
    let id: String
    /// The index, in the lines of `FLOW.md`, of its position line.
    let line: Int
    /// The index of the idea it stands under.
    let idea: Int
    /// The index, in the lines of `SOURCES.md`, of its source line.
    let sourceLine: Int
}

/// `FLOW.md` and `SOURCES.md` of one directory, read as the format document writes them.
struct FlowDirectory: Sendable {
    static let flowFile = "FLOW.md"
    static let sourcesFile = "SOURCES.md"
    static let approvalsFile = "APPROVALS.md"
    static let roles: Set<String> = ["question", "context", "definition", "claim", "support", "example", "contrast", "scope", "transition"]
    static let notes = ["> enters with: ", "> hands on: ", "> note: ", "> displays: "]
    /// What the name of a file that `flow renumber --write` creates holds: `.<name>.renumber-<tag>`.
    static let stagedMark = ".renumber-"

    let url: URL
    let flow: FlowBytes
    let sources: FlowBytes
    /// The permission bits the two files had when they were read.
    let flowMode: mode_t
    let sourcesMode: mode_t
    /// Which files the two names led to when they were read.
    let flowIdentity: FileIdentity
    let sourcesIdentity: FileIdentity
    let ideas: [FlowIdea]
    let positions: [FlowPosition]
    let version: Int
    /// The names in the directory when it was read, sorted.
    let names: [String]

    /// Why a directory was not read: a file that cannot be read, or lines outside the format. Each
    /// message is ready to print after the name of the command.
    struct Failure: Error {
        let messages: [String]
        /// Whether both files were read and the messages are lines outside the format.
        var isFormat = false
    }

    enum FileRead {
        case data(Data)
        case absent
        case unreadable
    }

    /// Which file a name leads to: two names of one file have the same identity.
    struct FileIdentity: Equatable, Sendable {
        let inode: UInt64
        let device: Int32
    }

    /// A regular file as it was opened: its bytes, the permission bits it had once they were
    /// read, and which file it is.
    struct Opened {
        let data: Data
        let mode: mode_t
        let identity: FileIdentity
    }

    /// Opens a regular file and reads it. A symbolic link, a directory or a named pipe under the
    /// name is a file that cannot be read: a link could lead out of the directory. The name is
    /// opened without following a link and without waiting, and what was opened is then asked what
    /// it is, so that a name replaced between the two is not followed. `absent` says that there is
    /// no such name.
    static func regular(at url: URL) -> (opened: Opened?, absent: Bool) {
        let descriptor = open(url.path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        guard descriptor >= 0 else { return (nil, errno == ENOENT || errno == ENOTDIR) }
        defer { close(descriptor) }
        var info = stat()
        guard fstat(descriptor, &info) == 0, (info.st_mode & S_IFMT) == S_IFREG else { return (nil, false) }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 1 << 16)
        while true {
            let count = Darwin.read(descriptor, &buffer, buffer.count)
            if count < 0 {
                if errno == EINTR { continue }
                return (nil, false)
            }
            if count == 0 { break }
            data.append(buffer, count: count)
        }
        // The permission bits are those the file has now that its bytes are read.
        var after = stat()
        guard fstat(descriptor, &after) == 0 else { return (nil, false) }
        return (Opened(data: data, mode: after.st_mode & 0o7777, identity: FileIdentity(inode: UInt64(info.st_ino), device: Int32(info.st_dev))), false)
    }

    /// The bytes of a regular file.
    static func file(at url: URL) -> FileRead {
        let result = regular(at: url)
        if let opened = result.opened { return .data(opened.data) }
        return result.absent ? .absent : .unreadable
    }

    // MARK: lines

    enum FlowKind {
        case title
        case section
        case idea(id: String, name: String)
        case point
        case position(id: String, role: String)
        case continuation
        case blank
        case unknown
    }

    // The marks of a form are looked for in the bytes of a line. A `String` compares characters as
    // a reader sees them, and a combining character after a space makes one character of the two:
    // the space of a mark would then not be found.

    typealias Bytes = ArraySlice<UInt8>

    static func isBlank(_ bytes: some Sequence<UInt8>) -> Bool { bytes.allSatisfy { $0 == 0x20 || $0 == 0x09 } }

    private static func starts(_ bytes: Bytes, _ mark: String) -> Bool { bytes.starts(with: mark.utf8) }

    /// Where the bytes of `mark` first stand in `bytes`.
    static func find(_ bytes: Bytes, _ mark: String) -> Range<Int>? {
        let mark = Array(mark.utf8)
        guard !mark.isEmpty, bytes.count >= mark.count else { return nil }
        var index = bytes.startIndex
        while index <= bytes.endIndex - mark.count {
            if bytes[index..<(index + mark.count)].elementsEqual(mark) { return index..<(index + mark.count) }
            index += 1
        }
        return nil
    }

    /// Bytes of a line that is UTF-8, cut at a mark, as text.
    private static func string(_ bytes: Bytes) -> String { String(decoding: bytes, as: UTF8.self) }

    /// `# Section <digits>. <title>` or `# Appendix <capital letter>. <title>`.
    static func isSection(_ bytes: Bytes) -> Bool {
        func titled(_ rest: Bytes) -> Bool { starts(rest, ". ") && !isBlank(rest.dropFirst(2)) }
        if starts(bytes, "# Section ") {
            let rest = bytes.dropFirst("# Section ".utf8.count)
            let digits = rest.prefix { $0 >= 0x30 && $0 <= 0x39 }
            return !digits.isEmpty && titled(rest.dropFirst(digits.count))
        }
        if starts(bytes, "# Appendix ") {
            let rest = bytes.dropFirst("# Appendix ".utf8.count)
            guard let letter = rest.first, letter >= 0x41, letter <= 0x5A else { return false }
            return titled(rest.dropFirst())
        }
        return false
    }

    /// The kind of a line of `FLOW.md`, from its bytes without the carriage return at their end.
    static func kind(ofFlowLine line: [UInt8], number: Int) -> FlowKind {
        let bytes = line[...]
        // The first line is the title line or nothing: a blank first line is not the title line.
        if number == 1 {
            let tail = Array(": the flow".utf8)
            guard starts(bytes, "# "), bytes.count >= 2 + tail.count, bytes.suffix(tail.count).elementsEqual(tail) else { return .unknown }
            return isBlank(bytes.dropFirst(2).dropLast(tail.count)) ? .unknown : .title
        }
        if isBlank(bytes) { return .blank }
        if starts(bytes, "## ") {
            let rest = bytes.dropFirst(3)
            guard let space = rest.firstIndex(of: 0x20), space != rest.startIndex, !isBlank(rest[(space + 1)...]) else { return .unknown }
            return .idea(id: string(rest[..<space]), name: string(rest[(space + 1)...]))
        }
        if starts(bytes, "# ") { return isSection(bytes) ? .section : .unknown }
        if starts(bytes, "> point: ") { return isBlank(bytes.dropFirst("> point: ".utf8.count)) ? .unknown : .point }
        if starts(bytes, "- ") {
            let rest = bytes.dropFirst(2)
            // The id ends at the first ` | `, the role at the second, and the content after it is not blank.
            guard let first = find(rest, " | "), first.lowerBound != rest.startIndex,
                  let second = find(rest[first.upperBound...], " | "),
                  !isBlank(rest[second.upperBound...]) else { return .unknown }
            return .position(id: string(rest[..<first.lowerBound]), role: string(rest[first.upperBound..<second.lowerBound]))
        }
        if starts(bytes, "  ") { return .continuation }
        return .unknown
    }

    enum SourcesKind {
        case version(Int)
        case section
        case note
        case source(id: String)
        case blank
        case unknown
    }

    /// The kind of a line of `SOURCES.md`, from its bytes without the carriage return at their end.
    static func kind(ofSourcesLine line: [UInt8], number: Int) -> SourcesKind {
        let bytes = line[...]
        if number == 1 {
            guard starts(bytes, "> version: "), let version = FlowID.version(string(bytes.dropFirst("> version: ".utf8.count))) else { return .unknown }
            return .version(version)
        }
        if isBlank(bytes) { return .blank }
        if starts(bytes, "# ") { return isSection(bytes) ? .section : .unknown }
        if let note = notes.first(where: { starts(bytes, $0) }) { return isBlank(bytes.dropFirst(note.utf8.count)) ? .unknown : .note }
        if starts(bytes, "- ") {
            let rest = bytes.dropFirst(2)
            guard let bar = find(rest, " | "), bar.lowerBound != rest.startIndex, !isBlank(rest[bar.upperBound...]) else { return .unknown }
            return .source(id: string(rest[..<bar.lowerBound]))
        }
        return .unknown
    }

    // MARK: reading

    /// What stands in a flow file in the order `SOURCES.md` has to follow. A section line is
    /// compared by its bytes: two lines that only look alike are two lines.
    private enum Item: Equatable {
        case section([UInt8])
        case position(String)
    }

    private struct Problem {
        let line: Int?
        let text: String
    }

    /// Reads the two files of `directory`, or says why they cannot be used. `list` gives the names
    /// of a directory, or nil when they cannot be listed; a test gives its own.
    static func read(_ directory: URL, list: (String) -> [String]? = { try? FileManager.default.contentsOfDirectory(atPath: $0) }) -> Result<FlowDirectory, Failure> {
        guard let flowOpened = regular(at: directory.appendingPathComponent(flowFile)).opened else {
            return .failure(Failure(messages: ["cannot read \(flowFile)"]))
        }
        guard let sourcesOpened = regular(at: directory.appendingPathComponent(sourcesFile)).opened else {
            return .failure(Failure(messages: ["cannot read \(sourcesFile)"]))
        }
        // The names of the directory are read once, here: the mapping files are found among them,
        // and a directory that cannot be listed is not a directory without mapping files.
        guard let names = list(directory.path)?.sorted() else {
            return .failure(Failure(messages: ["cannot list the directory"]))
        }
        // A file a write created and did not remove: that write did not finish, and what the two
        // files hold then says nothing about the flow. Such a directory is named and not read.
        // The period and the mark are looked for in the bytes of the name, as the marks of a line are.
        let left = names.filter { name in
            let bytes = Array(name.utf8)
            return bytes.first == UInt8(ascii: ".") && find(bytes[...], stagedMark) != nil
        }
        guard left.isEmpty else {
            return .failure(Failure(messages: left.map { "\(CiteOrder.visible($0)) is left by a flow renumber --write that did not finish" }))
        }
        let flow = FlowBytes(flowOpened.data), sources = FlowBytes(sourcesOpened.data)

        // FLOW.md
        var flowProblems: [Problem] = []
        var kinds: [FlowKind] = []
        var ideas: [FlowIdea] = []
        // Ids are compared as written, so by their bytes: two `String`s that are canonically
        // equivalent are equal, and an id outside the form can hold any character.
        var ideaLines: [[UInt8]: Int] = [:], positionLines: [[UInt8]: Int] = [:]
        var found: [(id: String, line: Int, idea: Int)] = []
        var expected: [Item] = []
        // Whether the nearest earlier line that is not blank is a position line or a continuation line.
        var continues = false
        for (index, bytes) in flow.lines.enumerated() {
            let number = index + 1
            let content = Array(FlowBytes.content(bytes))
            // A line that is not UTF-8 is a line of no kind.
            let kind = FlowBytes.exact(content) == nil ? FlowKind.unknown : kind(ofFlowLine: content, number: number)
            kinds.append(kind)
            switch kind {
            case .blank: break
            case .title, .point: continues = false
            case .section:
                expected.append(.section(content))
                continues = false
            case let .idea(id, name):
                if !FlowID.isIdea(id) {
                    flowProblems.append(Problem(line: number, text: "\(CiteOrder.visible(id)) is not an idea id"))
                }
                // An id carried twice is reported whether or not it is well formed: ids are compared as written.
                if let earlier = ideaLines[Array(id.utf8)] {
                    flowProblems.append(Problem(line: number, text: "the idea id \(CiteOrder.visible(id)) is already on line \(earlier)"))
                } else {
                    ideaLines[Array(id.utf8)] = number
                }
                ideas.append(FlowIdea(id: id, name: name))
                continues = false
            case let .position(id, role):
                if find(content[...], " || ") != nil {
                    flowProblems.append(Problem(line: number, text: "a source is written after || on the position line; sources are kept in \(sourcesFile)"))
                }
                // Each problem of the line is reported, also when the line has another.
                if !FlowID.isPosition(id) {
                    flowProblems.append(Problem(line: number, text: "\(CiteOrder.visible(id)) is not a position id"))
                }
                if ideas.isEmpty {
                    flowProblems.append(Problem(line: number, text: "the position \(CiteOrder.visible(id)) stands under no idea"))
                }
                if let earlier = positionLines[Array(id.utf8)] {
                    flowProblems.append(Problem(line: number, text: "the position id \(CiteOrder.visible(id)) is already on line \(earlier)"))
                } else {
                    positionLines[Array(id.utf8)] = number
                }
                if !roles.contains(role) {
                    flowProblems.append(Problem(line: number, text: "\(CiteOrder.visible(role)) is not one of the nine roles"))
                }
                found.append((id, index, ideas.count - 1))
                expected.append(.position(id))
                continues = true
            case .continuation:
                if !continues {
                    flowProblems.append(Problem(line: number, text: "a continuation line that follows no position"))
                }
                // The line after it follows a continuation line, whatever this one follows.
                continues = true
            case .unknown:
                flowProblems.append(Problem(line: number, text: number == 1 ? "the first line is not the title line" : "not a line of the format"))
                continues = false
            }
        }
        if flow.lines.isEmpty { flowProblems.append(Problem(line: 1, text: "the first line is not the title line")) }
        for (index, kind) in kinds.enumerated() {
            if case let .idea(id, _) = kind {
                let next = index + 1 < kinds.count ? kinds[index + 1] : .blank
                if case .point = next {} else {
                    flowProblems.append(Problem(line: index + 1, text: "the idea \(CiteOrder.visible(id)) has no point"))
                }
            }
            if case .point = kind {
                let previous = index > 0 ? kinds[index - 1] : .blank
                if case .idea = previous {} else {
                    flowProblems.append(Problem(line: index + 1, text: "a point line that follows no idea line"))
                }
            }
        }

        // SOURCES.md, line by line
        var sourcesProblems: [Problem] = []
        var version = 0
        var actual: [(item: Item, number: Int)] = []
        var sectionSeen = false, sourceSinceSection = false
        for (index, bytes) in sources.lines.enumerated() {
            let number = index + 1
            let content = Array(FlowBytes.content(bytes))
            let kind = FlowBytes.exact(content) == nil ? SourcesKind.unknown : kind(ofSourcesLine: content, number: number)
            switch kind {
            case let .version(value): version = value
            case .blank: break
            case .section:
                actual.append((.section(content), number))
                sectionSeen = true
                sourceSinceSection = false
            case .note:
                if !sectionSeen || sourceSinceSection {
                    sourcesProblems.append(Problem(line: number, text: "the section note is not directly under a section line"))
                }
            case let .source(id):
                if FlowID.isPosition(id) {
                    actual.append((.position(id), number))
                } else {
                    sourcesProblems.append(Problem(line: number, text: "\(CiteOrder.visible(id)) is not a position id"))
                }
                sourceSinceSection = true
            case .unknown:
                sourcesProblems.append(Problem(line: number, text: number == 1 ? "the first line is not the version line" : "not a line of the format"))
            }
        }
        if sources.lines.isEmpty { sourcesProblems.append(Problem(line: 1, text: "the first line is not the version line")) }

        // SOURCES.md against FLOW.md, once each file is in the format by itself
        var sourceLines: [String: Int] = [:]
        if flowProblems.isEmpty && sourcesProblems.isEmpty {
            sourcesProblems = against(expected: expected, actual: actual, positions: Set(found.map(\.id)), sourceLines: &sourceLines)
        }

        // In the order of the lines; a problem without a line number, a missing source line, comes last.
        func lines(_ problems: [Problem], _ file: String) -> [String] {
            problems.enumerated()
                .sorted { ($0.element.line ?? Int.max, $0.offset) < ($1.element.line ?? Int.max, $1.offset) }
                .map { ($0.element.line.map { "\(file):\($0): " } ?? "\(file): ") + $0.element.text }
        }
        let messages = lines(flowProblems, flowFile) + lines(sourcesProblems, sourcesFile)
        guard messages.isEmpty else { return .failure(Failure(messages: messages, isFormat: true)) }

        let positions = found.map { FlowPosition(id: $0.id, line: $0.line, idea: $0.idea, sourceLine: sourceLines[$0.id]! - 1) }
        return .success(FlowDirectory(
            url: directory, flow: flow, sources: sources, flowMode: flowOpened.mode, sourcesMode: sourcesOpened.mode,
            flowIdentity: flowOpened.identity, sourcesIdentity: sourcesOpened.identity,
            ideas: ideas, positions: positions, version: version, names: names))
    }

    /// The problems of the source lines and section lines of `SOURCES.md` against `FLOW.md`: first
    /// the ids that do not match (an id the flow lacks, a second source line for one id, a position
    /// without a source line), and only when those match, the first place where the order differs.
    private static func against(expected: [Item], actual: [(item: Item, number: Int)], positions: Set<String>,
                                sourceLines: inout [String: Int]) -> [Problem] {
        var problems: [Problem] = []
        var seen: Set<String> = []
        for (item, number) in actual {
            guard case let .position(id) = item else { continue }
            if !positions.contains(id) {
                problems.append(Problem(line: number, text: "a source line for \(id), which \(flowFile) lacks"))
            }
            // A second line for one id is reported whether or not the flow holds the id.
            if !seen.insert(id).inserted {
                problems.append(Problem(line: number, text: "\(id) has more than one source line"))
            } else if positions.contains(id) {
                sourceLines[id] = number
            }
        }
        for case let .position(id) in expected where sourceLines[id] == nil {
            problems.append(Problem(line: nil, text: "no source line for \(id)"))
        }
        guard problems.isEmpty else { return problems }
        for (index, entry) in actual.enumerated() {
            if index < expected.count && expected[index] == entry.item { continue }
            switch entry.item {
            case let .position(id): return [Problem(line: entry.number, text: "the source line of \(id) is not where \(flowFile) has the position")]
            case .section: return [Problem(line: entry.number, text: "not the section line \(flowFile) has here")]
            }
        }
        if actual.count < expected.count, case let .section(line) = expected[actual.count] {
            return [Problem(line: nil, text: "the section line \(CiteOrder.visible(String(decoding: line, as: UTF8.self))) of \(flowFile) is missing")]
        }
        return []
    }
}
