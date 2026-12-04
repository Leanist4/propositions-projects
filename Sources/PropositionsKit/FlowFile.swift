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

    /// A line as text, without the carriage return that ends it; nil when it is not UTF-8.
    static func text(_ line: Data) -> String? {
        String(data: line.last == 0x0D ? line.dropLast() : line, encoding: .utf8)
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

    let url: URL
    let flow: FlowBytes
    let sources: FlowBytes
    let ideas: [FlowIdea]
    let positions: [FlowPosition]
    let version: Int

    /// Why a directory was not read: a file that cannot be read, or lines outside the format. Each
    /// message is ready to print after the name of the command.
    struct Failure: Error {
        let messages: [String]
    }

    enum FileRead {
        case data(Data)
        case absent
        case unreadable
    }

    /// The bytes of a regular file. A symbolic link, a directory or a FIFO under the name is a
    /// file that cannot be read: a link could lead out of the directory.
    static func file(at url: URL) -> FileRead {
        var info = stat()
        guard lstat(url.path, &info) == 0 else { return errno == ENOENT || errno == ENOTDIR ? .absent : .unreadable }
        guard (info.st_mode & S_IFMT) == S_IFREG, let data = FileManager.default.contents(atPath: url.path) else { return .unreadable }
        return .data(data)
    }

    // MARK: lines

    enum FlowKind {
        case title
        case section(String)
        case idea(id: String, name: String)
        case point
        case position(id: String, role: String)
        case continuation
        case blank
        case unknown
    }

    static func isBlank(_ text: String) -> Bool { text.unicodeScalars.allSatisfy { $0 == " " || $0 == "\t" } }

    /// `# Section <digits>. <title>` or `# Appendix <capital letter>. <title>`.
    static func isSection(_ text: String) -> Bool {
        func titled(_ rest: Substring) -> Bool { rest.hasPrefix(". ") && rest.count > 2 }
        if text.hasPrefix("# Section ") {
            let rest = text.dropFirst("# Section ".count)
            let digits = rest.prefix { $0.unicodeScalars.count == 1 && FlowID.isDigit($0.unicodeScalars.first!) }
            return !digits.isEmpty && titled(rest.dropFirst(digits.count))
        }
        if text.hasPrefix("# Appendix ") {
            let rest = text.dropFirst("# Appendix ".count)
            guard let letter = rest.unicodeScalars.first, letter.value >= 0x41, letter.value <= 0x5A else { return false }
            return titled(rest.dropFirst())
        }
        return false
    }

    static func kind(ofFlowLine text: String, number: Int) -> FlowKind {
        // The first line is the title line or nothing: a blank first line is not the title line.
        if number > 1, isBlank(text) { return .blank }
        if number == 1 {
            let title = text.hasPrefix("# ") && text.hasSuffix(": the flow") && text.count > "# : the flow".count
            return title ? .title : .unknown
        }
        if text.hasPrefix("## ") {
            let rest = text.dropFirst(3)
            guard let space = rest.firstIndex(of: " "), space != rest.startIndex, !isBlank(String(rest[rest.index(after: space)...])) else { return .unknown }
            return .idea(id: String(rest[..<space]), name: String(rest[rest.index(after: space)...]))
        }
        if text.hasPrefix("# ") { return isSection(text) ? .section(text) : .unknown }
        if text.hasPrefix("> point: ") { return text.count > "> point: ".count ? .point : .unknown }
        if text.hasPrefix("- ") {
            let rest = text.dropFirst(2)
            guard let first = rest.range(of: " | "), first.lowerBound != rest.startIndex,
                  let second = rest[first.upperBound...].range(of: " | ") else { return .unknown }
            return .position(id: String(rest[..<first.lowerBound]), role: String(rest[first.upperBound..<second.lowerBound]))
        }
        if text.hasPrefix("  ") { return .continuation }
        return .unknown
    }

    enum SourcesKind {
        case version(Int)
        case section(String)
        case note
        case source(id: String)
        case blank
        case unknown
    }

    static func kind(ofSourcesLine text: String, number: Int) -> SourcesKind {
        if number > 1, isBlank(text) { return .blank }
        if number == 1 {
            let digits = text.dropFirst("> version: ".count)
            guard text.hasPrefix("> version: "), !digits.isEmpty, digits.unicodeScalars.allSatisfy(FlowID.isDigit), let version = Int(digits) else { return .unknown }
            return .version(version)
        }
        if text.hasPrefix("# ") { return isSection(text) ? .section(text) : .unknown }
        if let note = notes.first(where: text.hasPrefix) { return text.count > note.count ? .note : .unknown }
        if text.hasPrefix("- ") {
            let rest = text.dropFirst(2)
            guard let bar = rest.range(of: " | "), bar.lowerBound != rest.startIndex else { return .unknown }
            return .source(id: String(rest[..<bar.lowerBound]))
        }
        return .unknown
    }

    // MARK: reading

    /// What stands in a flow file in the order `SOURCES.md` has to follow.
    private enum Item: Equatable {
        case section(String)
        case position(String)
    }

    private struct Problem {
        let line: Int?
        let text: String
    }

    /// Reads the two files of `directory`, or says why they cannot be used.
    static func read(_ directory: URL) -> Result<FlowDirectory, Failure> {
        guard case let .data(flowData) = file(at: directory.appendingPathComponent(flowFile)) else {
            return .failure(Failure(messages: ["cannot read \(flowFile)"]))
        }
        guard case let .data(sourcesData) = file(at: directory.appendingPathComponent(sourcesFile)) else {
            return .failure(Failure(messages: ["cannot read \(sourcesFile)"]))
        }
        let flow = FlowBytes(flowData), sources = FlowBytes(sourcesData)

        // FLOW.md
        var flowProblems: [Problem] = []
        var kinds: [FlowKind] = []
        var ideas: [FlowIdea] = []
        var ideaLines: [String: Int] = [:], positionLines: [String: Int] = [:]
        var found: [(id: String, line: Int, idea: Int)] = []
        var expected: [Item] = []
        var positionSinceIdea = false
        for (index, bytes) in flow.lines.enumerated() {
            let number = index + 1
            guard let text = FlowBytes.text(bytes) else {
                kinds.append(.unknown)
                flowProblems.append(Problem(line: number, text: "not a line of the format"))
                continue
            }
            let kind = kind(ofFlowLine: text, number: number)
            kinds.append(kind)
            switch kind {
            case .title, .blank, .point: break
            case let .section(line): expected.append(.section(line))
            case let .idea(id, name):
                if !FlowID.isIdea(id) {
                    flowProblems.append(Problem(line: number, text: "\(CiteOrder.visible(id)) is not an idea id"))
                } else if let earlier = ideaLines[id] {
                    flowProblems.append(Problem(line: number, text: "the idea id \(id) is already on line \(earlier)"))
                } else {
                    ideaLines[id] = number
                }
                ideas.append(FlowIdea(id: id, name: name))
                positionSinceIdea = false
            case let .position(id, role):
                if text.contains(" || ") {
                    flowProblems.append(Problem(line: number, text: "a source is written after || on the position line; sources are kept in \(sourcesFile)"))
                }
                if !FlowID.isPosition(id) {
                    flowProblems.append(Problem(line: number, text: "\(CiteOrder.visible(id)) is not a position id"))
                } else {
                    if ideas.isEmpty {
                        flowProblems.append(Problem(line: number, text: "the position \(id) stands under no idea"))
                    }
                    if let earlier = positionLines[id] {
                        flowProblems.append(Problem(line: number, text: "the position id \(id) is already on line \(earlier)"))
                    } else {
                        positionLines[id] = number
                    }
                }
                if !roles.contains(role) {
                    flowProblems.append(Problem(line: number, text: "\(CiteOrder.visible(role)) is not one of the nine roles"))
                }
                found.append((id, index, ideas.count - 1))
                expected.append(.position(id))
                positionSinceIdea = true
            case .continuation:
                if !positionSinceIdea {
                    flowProblems.append(Problem(line: number, text: "a continuation line that follows no position"))
                }
            case .unknown:
                flowProblems.append(Problem(line: number, text: number == 1 ? "the first line is not the title line" : "not a line of the format"))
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
            guard let text = FlowBytes.text(bytes) else {
                sourcesProblems.append(Problem(line: number, text: "not a line of the format"))
                continue
            }
            switch kind(ofSourcesLine: text, number: number) {
            case let .version(value): version = value
            case .blank: break
            case let .section(line):
                actual.append((.section(line), number))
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
            sourcesProblems = against(expected: expected, actual: actual, positions: Set(positionLines.keys), sourceLines: &sourceLines)
        }

        // In the order of the lines; a problem without a line number, a missing source line, comes last.
        func lines(_ problems: [Problem], _ file: String) -> [String] {
            problems.enumerated()
                .sorted { ($0.element.line ?? Int.max, $0.offset) < ($1.element.line ?? Int.max, $1.offset) }
                .map { ($0.element.line.map { "\(file):\($0): " } ?? "\(file): ") + $0.element.text }
        }
        let messages = lines(flowProblems, flowFile) + lines(sourcesProblems, sourcesFile)
        guard messages.isEmpty else { return .failure(Failure(messages: messages)) }

        let positions = found.map { FlowPosition(id: $0.id, line: $0.line, idea: $0.idea, sourceLine: sourceLines[$0.id]! - 1) }
        return .success(FlowDirectory(url: directory, flow: flow, sources: sources, ideas: ideas, positions: positions, version: version))
    }

    /// The problems of the source lines and section lines of `SOURCES.md` against `FLOW.md`: first
    /// the ids that do not match (a second source line, an id the flow lacks, a position without a
    /// source line), and only when those match, the first place where the order differs.
    private static func against(expected: [Item], actual: [(item: Item, number: Int)], positions: Set<String>,
                                sourceLines: inout [String: Int]) -> [Problem] {
        var problems: [Problem] = []
        for (item, number) in actual {
            guard case let .position(id) = item else { continue }
            if !positions.contains(id) {
                problems.append(Problem(line: number, text: "a source line for \(id), which \(flowFile) lacks"))
            } else if sourceLines[id] != nil {
                problems.append(Problem(line: number, text: "\(id) has more than one source line"))
            } else {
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
            return [Problem(line: nil, text: "the section line \(CiteOrder.visible(line)) of \(flowFile) is missing")]
        }
        return []
    }
}
