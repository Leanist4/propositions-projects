import Foundation

/// The mechanical checks of a tschema-check record file: whether every recorded statement is in the
/// checked document, and whether every quoted piece of evidence is in the external source it names.
/// How well a source supports a statement is judged by the reviewer, not here.
///
/// The port of `plugins/tschema-check/scripts/validate-tschema.py` (issue 96). What a run prints and
/// its exit code are the same, except for the differences the specification `tschema-check` lists.
enum TschemaCheck {
    static let kinds = ["claim", "relation", "logic"]
    static let sourceSupport = ["attested", "doc", "inferred", "unsupported"]
    static let semanticDistance = ["verbatim", "near", "far"]
    static let driftTypes = ["modality", "abstraction", "evaluation", "agency", "nominalization", "dangling-reference",
                             "missing-step", "tautology", "irrelevance", "overgeneralization"]
    static let locatorTypes = ["transcript", "email", "statute", "document", "dataset", "other"]
    static let relations = ["causal", "conditional", "concessive", "sequential", "elaboration", "coordinate", "none"]
    static let failurePhrases = ["未能查得", "未能確認", "因錄音不清", "無從查證"]
    /// Shorter quotes match almost any source by chance.
    static let minimumEvidence = 4
    static let maximumSourceBytes = 50 * 1024 * 1024
    static let required = [
        "claim": ["id", "text", "location", "source_support", "semantic_distance"],
        "relation": ["id", "pair", "source_relation", "rendered_relation"],
        "logic": ["id", "target", "drift_type"],
    ]

    /// One finding. The line is the record's line in the file, except for T7, which names a line of
    /// the document.
    struct Finding: Equatable {
        let code: String
        let line: Int
        let message: String
        var rendered: String { "[\(code)] L\(line): \(message)" }
    }

    /// How many claims of one source type were compared with their source, and why others were not.
    struct Coverage: Equatable {
        var checked = 0, noPath = 0, noEvidence = 0
    }

    struct Report {
        var errors: [Finding] = []
        var warnings: [Finding] = []
        var coverage: [String: Coverage] = [:]
    }

    /// The records of a file, one per line that is not blank: its line, and the object or why it is none.
    static func records(_ text: String) -> [(line: Int, record: Result<JSONValue, JSONError>)] {
        PythonText.lines(text).enumerated().compactMap { index, raw in
            guard !PythonText.stripped(raw).isEmpty else { return nil }
            guard let value = try? JSONValue.parse(raw) else {
                return (index + 1, .failure(JSONError(description: "malformed JSON")))
            }
            guard value.isObject else {
                return (index + 1, .failure(JSONError(description: "record must be a JSON object")))
            }
            return (index + 1, .success(value))
        }
    }

    static func check(records: [(line: Int, record: Result<JSONValue, JSONError>)], document: String,
                      directory: String, latex: Bool) -> Report {
        var report = Report()
        let documentLines = PythonText.lines(document)
        let whole = PythonText.normalized(document)
        var sources = Sources(directory: directory)
        var valid: [(line: Int, record: JSONValue)] = []
        var seen: [JSONKey: Int] = [:]
        for (line, outcome) in records {
            let record: JSONValue
            switch outcome {
            case let .failure(error):
                report.errors.append(Finding(code: "T1", line: line, message: error.description))
                continue
            case let .success(value): record = value
            }
            var problems = shapeProblems(record)
            let id = JSONKey(record["id"]?.string ?? "")
            if problems.isEmpty, let earlier = seen[id] {
                problems.append("id \(PythonText.repr(record["id"])) already used on line \(earlier)")
            }
            report.errors += problems.map { Finding(code: "T1", line: line, message: $0) }
            if problems.isEmpty {
                seen[id] = line
                valid.append((line, record))
            }
        }

        let claims = Set(valid.filter { $0.record["kind"]?.string == "claim" }.map { JSONKey($0.record["id"]!.string!) })
        for (line, record) in valid {
            switch record["kind"]!.string! {
            case "relation":
                let pair = record["pair"]!.array!.map { JSONKey($0.string!) }
                if pair[0] == pair[1] || !pair.allSatisfy(claims.contains) {
                    report.errors.append(Finding(code: "T6", line: line, message:
                        "pair \(PythonText.repr(record["pair"])) is not two distinct claim ids in this file"))
                }
            case "logic":
                if !claims.contains(JSONKey(record["target"]!.string!)) {
                    report.errors.append(Finding(code: "T6", line: line, message:
                        "target \(PythonText.repr(record["target"])) is not a claim id in this file"))
                }
            default:
                checkStatement(record, line: line, documentLines: documentLines, whole: whole, into: &report)
                checkEvidence(record, line: line, sources: &sources, into: &report)
            }
        }

        for (index, line) in documentLines.enumerated() {
            let body = latex ? withoutComment(line) : line
            let hits = failurePhrases.filter { PythonText.contains(body, $0) }
            if !hits.isEmpty {
                report.warnings.append(Finding(code: "T7", line: index + 1, message:
                    "verification-failure phrase in the document text (\(hits.joined(separator: ", "))); say what the reader should do instead"))
            }
        }
        return report
    }

    /// T2 and T3: the statement is in the document, and within the lines its location names.
    private static func checkStatement(_ record: JSONValue, line: Int, documentLines: [String], whole: String,
                                       into report: inout Report) {
        let text = PythonText.normalized(record["text"]!.string!)
        let written = record["location"]!.string!
        let (start, end) = range(written)!
        if !PythonText.contains(whole, text) {
            report.errors.append(Finding(code: "T2", line: line, message: "text not found in the checked document"))
        } else if end > documentLines.count {
            report.warnings.append(Finding(code: "T3", line: line, message:
                "\(written) is beyond the end of the checked document (\(documentLines.count) lines)"))
        } else if !PythonText.contains(PythonText.normalized(documentLines[(start - 1)..<end].joined(separator: "\n")), text) {
            report.warnings.append(Finding(code: "T3", line: line, message:
                "text is not within \(written) of the checked document (location drift)"))
        }
    }

    /// T4 and T5: an attested claim carries evidence, and the evidence is in the source it names.
    private static func checkEvidence(_ record: JSONValue, line: Int, sources: inout Sources, into report: inout Report) {
        func error(_ code: String, _ message: String) {
            report.errors.append(Finding(code: code, line: line, message: message))
        }
        let evidence = record["evidence"]?.string ?? ""
        let blank = PythonText.stripped(evidence).isEmpty
        let attested = record["source_support"]!.string! == "attested"
        let locator = record["source_locator"].flatMap { $0.isObject ? $0 : nil }
        if attested, blank || locator == nil {
            error("T5", "attested claim needs non-empty evidence and a source_locator")
        }
        guard let locator else {
            report.coverage["(no source named)", default: Coverage()].noPath += 1
            return
        }
        let type = locator["type"]!.string!
        report.coverage[type, default: Coverage()].checked += 0
        guard let path = locator["path"] else {
            report.coverage[type]!.noPath += 1
            if attested {
                report.warnings.append(Finding(code: "T5", line: line, message:
                    "attested, but its source has no local path, so the evidence was never compared with the source"))
            }
            return
        }
        if blank {
            report.coverage[type]!.noEvidence += 1
            error("T4", "names source file \(PythonText.repr(path)) but quotes no evidence to check")
            return
        }
        let quoted = PythonText.normalized(evidence)
        if quoted.unicodeScalars.count < minimumEvidence {
            error("T4", "evidence is shorter than \(minimumEvidence) characters, too short to show it came from the source")
            return
        }
        guard let source = sources.text(path.string!) else {
            error("T4", "source file \(PythonText.repr(path)) cannot be read (missing, outside the records directory, not a regular file, or over the size limit)")
            return
        }
        report.coverage[type]!.checked += 1
        if !PythonText.contains(source, quoted) {
            error("T4", "evidence not found in source \(PythonText.repr(path))")
        }
    }

    // MARK: - Shape (T1)

    static func shapeProblems(_ record: JSONValue) -> [String] {
        guard let kind = record["kind"]?.string, let keys = required[kind], kinds.contains(kind) else {
            return ["kind \(PythonText.repr(record["kind"])) not in \(kinds.joined(separator: "/"))"]
        }
        let missing = keys.filter { !record.has($0) }
        guard missing.isEmpty else {
            return ["\(kind) record missing required key(s): \(missing.joined(separator: ", "))"]
        }
        var problems: [String] = []
        func vocabulary(_ value: JSONValue?, _ allowed: [String], _ name: String) {
            if let text = value?.string, allowed.contains(where: { JSONKey($0) == JSONKey(text) }) { return }
            problems.append("\(name) \(PythonText.repr(value)) not in \(allowed.joined(separator: "/"))")
        }
        if record["id"]?.string.map(isUUID7) != true {
            problems.append("id \(PythonText.repr(record["id"])) is not a UUID v7")
        }
        switch kind {
        case "claim":
            if record["text"]?.string.map({ PythonText.normalized($0).isEmpty }) != false {
                problems.append("text must be a non-empty string")
            }
            if record["location"]?.string.flatMap(range) == nil {
                problems.append("location \(PythonText.repr(record["location"])) is not L<a> or L<a>-L<b> with 1 <= a <= b")
            }
            vocabulary(record["source_support"], sourceSupport, "source_support")
            vocabulary(record["semantic_distance"], semanticDistance, "semantic_distance")
            if record.has("drift_type") { vocabulary(record["drift_type"], driftTypes, "drift_type") }
            if let evidence = record["evidence"], evidence.string == nil { problems.append("evidence must be a string") }
            if let locator = record["source_locator"], locator != .null {
                if locator.isObject {
                    vocabulary(locator["type"], locatorTypes, "source_locator.type")
                    problems += locatorProblems(locator)
                } else {
                    problems.append("source_locator must be an object")
                }
            }
        case "relation":
            let pair = record["pair"]?.array
            if pair?.count != 2 || pair?.allSatisfy({ $0.string != nil }) != true {
                problems.append("pair must be a list of two claim-id strings")
            }
            vocabulary(record["source_relation"], relations, "source_relation")
            vocabulary(record["rendered_relation"], relations, "rendered_relation")
        default:
            if record["target"]?.string == nil { problems.append("target must be a claim-id string") }
            vocabulary(record["drift_type"], driftTypes, "drift_type")
        }
        return problems
    }

    private static func locatorProblems(_ locator: JSONValue) -> [String] {
        var problems: [String] = []
        func filled(_ value: JSONValue?) -> Bool { value?.string.map { !PythonText.stripped($0).isEmpty } == true }
        if !filled(locator["ref"]) { problems.append("source_locator.ref must be a non-empty string") }
        guard let path = locator["path"] else { return problems }
        if !filled(path) {
            problems.append("source_locator.path must be a non-empty string")
        } else if PythonText.isAbsolute(path.string!) || PythonText.parts(path.string!).contains("..") {
            problems.append("source_locator.path \(PythonText.repr(path)) must be relative to tschema.jsonl and stay inside its directory")
        }
        return problems
    }

    private static func isUUID7(_ text: String) -> Bool {
        let bytes = Array(text.utf8)
        guard bytes.count == 36 else { return false }
        return bytes.enumerated().allSatisfy { index, byte in
            switch index {
            case 8, 13, 18, 23: return byte == UInt8(ascii: "-")
            case 14: return byte == UInt8(ascii: "7")
            case 19: return Array("89ab".utf8).contains(byte)
            default: return Array("0123456789abcdef".utf8).contains(byte)
            }
        }
    }

    /// The lines `L<a>` or `L<a>-L<b>` names, or nil when it names none. The two numbers are compared by
    /// their digits, of any count; one too large to hold is past the end of every document, so it is
    /// held as the largest one.
    static func range(_ location: String) -> (start: Int, end: Int)? {
        let parts = location.split(separator: "-", maxSplits: 1, omittingEmptySubsequences: false)
        let numbers = parts.map { part -> [UInt8]? in
            let digits = part.utf8.dropFirst()
            guard part.utf8.first == UInt8(ascii: "L"), !digits.isEmpty,
                  digits.allSatisfy({ (0x30...0x39).contains($0) }) else { return nil }
            return Array(digits.drop { $0 == 0x30 })
        }
        guard let start = numbers[0], let end = numbers[numbers.count - 1], !start.isEmpty,
              start.count < end.count || (start.count == end.count && !end.lexicographicallyPrecedes(start)) else { return nil }
        func held(_ digits: [UInt8]) -> Int { Int(String(decoding: digits, as: UTF8.self)) ?? Int.max }
        return (held(start), held(end))
    }

    // MARK: - Text

    /// A LaTeX line up to its comment: an odd run of backslashes before `%` makes it a percent sign.
    private static func withoutComment(_ line: String) -> String {
        var run = 0
        var kept = String.UnicodeScalarView()
        for scalar in line.unicodeScalars {
            if scalar == "%" && run % 2 == 0 { break }
            run = scalar == "\\" ? run + 1 : 0
            kept.append(scalar)
        }
        return String(kept)
    }

    /// Subtitle text only: the timing lines, and the cue number directly above each, are left out. A
    /// line of digits with no timing line below it is something that was said, and stays.
    static func withoutCues(_ text: String) -> String {
        let lines = PythonText.lines(text)
        return lines.indices.filter { index in
            if isTiming(lines[index]) { return false }
            let next = index + 1 < lines.count ? lines[index + 1] : ""
            return !(PythonText.isDigits(PythonText.stripped(lines[index])) && isTiming(next))
        }.map { lines[$0] }.joined(separator: "\n")
    }

    /// `00:05:30,000 -->`, with one or two digits of hours, a comma or a point, and one to three digits after it.
    private static func isTiming(_ line: String) -> Bool {
        var rest = Array(line.unicodeScalars).drop(while: PythonText.isSpace)
        func digits(_ allowed: ClosedRange<Int>) -> Bool {
            let count = rest.prefix { $0.properties.numericType == .decimal }.count
            guard allowed.contains(count) else { return false }
            rest = rest.dropFirst(count)
            return true
        }
        func one(of scalars: [Unicode.Scalar]) -> Bool {
            guard let first = rest.first, scalars.contains(first) else { return false }
            rest = rest.dropFirst()
            return true
        }
        guard digits(1...2), one(of: [":"]), digits(2...2), one(of: [":"]), digits(2...2), one(of: [",", "."]), digits(1...3)
        else { return false }
        rest = rest.drop(while: PythonText.isSpace)
        return rest.starts(with: Array("-->".unicodeScalars))
    }

    /// The source files under the directory of the records, each read once.
    private struct Sources {
        let directory: String
        private var read: [JSONKey: String?] = [:]

        init(directory: String) { self.directory = directory }

        mutating func text(_ path: String) -> String? {
            let key = JSONKey(path)
            if let known = read[key] { return known }
            let text = load(path)
            read[key] = .some(text)
            return text
        }

        private func load(_ path: String) -> String? {
            guard let text = TschemaCheck.sourceText(path, in: directory) else { return nil }
            return PythonText.normalized(PythonText.suffix(path) == ".srt" ? withoutCues(text) : text)
        }
    }

    /// The text of a source file inside a directory, links followed: a regular file of at most
    /// `maximumSourceBytes` in UTF-8, or nil.
    static func sourceText(_ path: String, in directory: String) -> String? {
        guard let base = real(directory), let file = real(directory + "/" + path),
              file == base || file.utf8.starts(with: (base == "/" ? base : base + "/").utf8) else { return nil }
        var info = stat()
        guard stat(file, &info) == 0, info.st_mode & S_IFMT == S_IFREG, info.st_size <= maximumSourceBytes else { return nil }
        return PythonText.decoded(FileManager.default.contents(atPath: file))
    }

    /// Nil too for a path that holds a NUL, where the C library would stop and name another file.
    private static func real(_ path: String) -> String? {
        guard !path.utf8.contains(0), let resolved = realpath(path, nil) else { return nil }
        defer { free(resolved) }
        return String(cString: resolved)
    }
}
