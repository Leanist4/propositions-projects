import Foundation

/// One line of an outline file that is not empty.
public struct OutlineLine: Sendable {
    /// The number of the line in the file, from 1.
    public let number: Int
    /// The JSON value of the line, or nil when the line is not written as JSON.
    public let value: JSONValue?
}

/// The files of an outline, read line by line: three, and a fourth when it has paragraphs of which
/// only some will stay. Nothing here judges them.
public struct Outline: Sendable {
    public static let sectionFile = "outline-sections.jsonl"
    public static let paragraphFile = "outline-paragraphs.jsonl"
    public static let approvalFile = "outline-approvals.jsonl"
    public static let choiceFile = "outline-choices.jsonl"

    public let sections: [OutlineLine]
    public let paragraphs: [OutlineLine]
    /// Nil when the directory has no approvals file: an outline that was never approved.
    public let approvals: [OutlineLine]?
    /// Nil when the directory has no file of choices, as most outlines (`OutlineChoices`).
    public let choices: [OutlineLine]?

    public enum ReadError: Error, CustomStringConvertible {
        case missing(String)
        public var description: String {
            switch self { case let .missing(name): return "cannot read \(name)" }
        }
    }

    public init(sections: String, paragraphs: String, approvals: String?, choices: String? = nil) {
        self.sections = Outline.lines(of: sections)
        self.paragraphs = Outline.lines(of: paragraphs)
        self.approvals = approvals.map(Outline.lines(of:))
        self.choices = choices.map(Outline.lines(of:))
    }

    /// Reads the outline in `directory`. The section file and the paragraph file have to be
    /// there; the approvals file and the file of choices do not.
    public init(directory: URL) throws {
        try self.init(sections: directory.appendingPathComponent(Outline.sectionFile),
                      paragraphs: directory.appendingPathComponent(Outline.paragraphFile),
                      choices: directory.appendingPathComponent(Outline.choiceFile), approvalsOf: directory)
    }

    /// Reads the copies the approve action keeps of what it shows, with the approvals of the
    /// outline they were made from.
    init(shownIn stage: URL, approvalsOf directory: URL) throws {
        try self.init(sections: stage.appendingPathComponent("shown-sections.jsonl"),
                      paragraphs: stage.appendingPathComponent("shown-paragraphs.jsonl"),
                      choices: stage.appendingPathComponent("shown-choices.jsonl"), approvalsOf: directory)
    }

    private init(sections sectionURL: URL, paragraphs paragraphURL: URL, choices choiceURL: URL, approvalsOf directory: URL) throws {
        func text(_ url: URL) -> Data? {
            // A regular file only: a symbolic link could lead out of the directory, and a FIFO
            // would hold the command.
            let path = url.path
            guard (try? FileManager.default.attributesOfItem(atPath: path))?[.type] as? FileAttributeType == .typeRegular else { return nil }
            return FileManager.default.contents(atPath: path)
        }
        guard let sections = text(sectionURL) else { throw ReadError.missing(sectionURL.lastPathComponent) }
        guard let paragraphs = text(paragraphURL) else { throw ReadError.missing(paragraphURL.lastPathComponent) }
        // An approvals file that is there and cannot be read is not an outline that was never
        // approved: only a file that does not exist is. The same holds for the file of choices.
        func optional(_ url: URL) throws -> Data? {
            if let data = text(url) { return data }
            // Absent only when the system says there is no such file; any other failure to look
            // at it is a file that cannot be read.
            var info = stat()
            if lstat(url.path, &info) == 0 || errno != ENOENT { throw ReadError.missing(url.lastPathComponent) }
            return nil
        }
        let approvals = try optional(directory.appendingPathComponent(Outline.approvalFile))
        let choices = try optional(choiceURL)
        self.sections = Outline.lines(of: sections)
        self.paragraphs = Outline.lines(of: paragraphs)
        self.approvals = approvals.map(Outline.lines(of:))
        self.choices = choices.map(Outline.lines(of:))
    }

    /// The outline of files read as bytes, in the order of `WriteFromOutline.files`; the file of
    /// choices, which is last, is there only when the outline has one.
    init(files bytes: [Data]) {
        let text = bytes.map { String(decoding: $0, as: UTF8.self) }
        self.init(sections: text[0], paragraphs: text[1], approvals: text[2], choices: text.count > 3 ? text[3] : nil)
    }

    static func lines(of text: String) -> [OutlineLine] { lines(of: Data(text.utf8)) }

    /// The lines of a file that are not empty, each read as JSON. Lines end at a line feed
    /// byte, so a file with CRLF line ends reads the same (the carriage return is white space
    /// to JSON, and a line that holds only one is empty). An empty line is passed over, as the
    /// format says: every line that is not empty is one record. A line that is not valid UTF-8
    /// is not JSON.
    static func lines(of data: Data) -> [OutlineLine] {
        var result: [OutlineLine] = []
        for (offset, line) in data.split(separator: 0x0A, omittingEmptySubsequences: false).enumerated()
        where !(line.isEmpty || Array(line) == [0x0D]) {
            let text = line.contains(0) ? nil : String(validatingUTF8: Array(line).map { CChar(bitPattern: $0) } + [0])
            result.append(OutlineLine(number: offset + 1, value: text.flatMap { try? JSONValue.parse($0) }))
        }
        return result
    }
}

/// The characters a locator's `file`, and the name of an outline directory, are not allowed to
/// hold: control characters, and the ones that break a line or turn the direction of text.
enum OutlineText {
    static func isClean(_ text: String) -> Bool {
        text.unicodeScalars.allSatisfy { scalar in
            let v = scalar.value
            return v >= 0x20 && !(0x7F...0x9F).contains(v) && !(0x2028...0x202E).contains(v)
                && !(0x2066...0x2069).contains(v)
        }
    }

    static func hasControl(_ text: String) -> Bool { text.unicodeScalars.contains { $0.value < 0x20 } }
}
