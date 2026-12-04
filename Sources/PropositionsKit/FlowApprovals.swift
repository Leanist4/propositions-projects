import CryptoKit
import Foundation

/// One entry of `APPROVALS.md`: a line whose bytes begin `## approval ` and the lines after it, up
/// to the next such line.
struct FlowApproval: Sendable {
    /// What an entry holds for one of its three lines: one line with a value of the right form, or
    /// anything else (no line, two lines, or a value of another form).
    enum Field<Value: Sendable & Equatable>: Sendable, Equatable {
        case one(Value)
        case unreadable
    }

    /// What follows `## approval ` on the first line; nil when that line is not UTF-8.
    let time: String?
    let version: Field<Int>
    let flow: Field<String>
    let sources: Field<String>

    /// The time, the version and the two values, when the entry can be read.
    var record: (time: String, version: Int, flow: String, sources: String)? {
        guard let time, case let .one(version) = version, case let .one(flow) = flow, case let .one(sources) = sources else { return nil }
        return (time, version, flow, sources)
    }
}

enum FlowApprovals {
    /// The entries of an approval record, in the order of the file. The lines are looked at as
    /// bytes, so that a line that is not UTF-8 still begins an entry or still counts as a line of
    /// one: an entry such a line damages is an entry that cannot be read, not an entry that is
    /// passed over.
    static func entries(_ data: Data) -> [FlowApproval] {
        struct Open {
            let time: String?
            var versions: [Int?] = []
            var flows: [String?] = []
            var sources: [String?] = []
        }
        func field<Value>(_ values: [Value?]) -> FlowApproval.Field<Value> {
            if values.count == 1, let value = values[0] { return .one(value) }
            return .unreadable
        }
        /// What follows `mark` on the line: nil when the line does not begin with it, and an empty
        /// optional inside when what follows is not UTF-8.
        func value(_ bytes: [UInt8], after mark: String) -> String?? {
            let mark = Array(mark.utf8)
            guard bytes.starts(with: mark) else { return nil }
            return .some(FlowBytes.exact(bytes.dropFirst(mark.count)))
        }
        /// 64 hexadecimal digits, in either case of the letters, written in lower case.
        func hash(_ text: String?) -> String? {
            guard let text else { return nil }
            let scalars = Array(text.unicodeScalars)
            let hexadecimal = scalars.allSatisfy { FlowID.isDigit($0) || ($0.value >= 0x61 && $0.value <= 0x66) || ($0.value >= 0x41 && $0.value <= 0x46) }
            return scalars.count == 64 && hexadecimal ? text.lowercased() : nil
        }

        var entries: [FlowApproval] = []
        var open: Open?
        func close() {
            guard let entry = open else { return }
            entries.append(FlowApproval(time: entry.time, version: field(entry.versions), flow: field(entry.flows), sources: field(entry.sources)))
        }
        for line in FlowBytes(data).lines {
            let bytes = Array(FlowBytes.content(line))
            if let time = value(bytes, after: "## approval ") {
                close()
                open = Open(time: time?.trimmingCharacters(in: .whitespaces))
            } else if open != nil {
                if let version = value(bytes, after: "- version: ") {
                    open?.versions.append(version.flatMap { FlowID.version($0) })
                } else if let flow = value(bytes, after: "- \(FlowDirectory.flowFile): ") {
                    open?.flows.append(hash(flow))
                } else if let sources = value(bytes, after: "- \(FlowDirectory.sourcesFile): ") {
                    open?.sources.append(hash(sources))
                }
            }
        }
        close()
        return entries
    }

    static func sha256(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    /// Whether the flow stands as approved, and the line of the report that says so. Nil when
    /// `APPROVALS.md` is there and cannot be read.
    static func state(of directory: FlowDirectory) -> (approved: Bool, line: String)? {
        let data: Data
        switch FlowDirectory.file(at: directory.url.appendingPathComponent(FlowDirectory.approvalsFile)) {
        case .unreadable: return nil
        case .absent: return (false, "approval: none (no \(FlowDirectory.approvalsFile))")
        case let .data(found): data = found
        }
        guard let last = entries(data).last else { return (false, "approval: none (\(FlowDirectory.approvalsFile) has no entry)") }
        // An entry that cannot be read approves nothing, and the entry before it is not asked.
        guard let record = last.record else {
            return (false, "approval: none (the last entry of \(FlowDirectory.approvalsFile) cannot be read)")
        }
        let time = CiteOrder.visible(record.time)
        guard record.version == directory.version else {
            return (false, "approval: none (the last approval, \(time), is of version \(record.version))")
        }
        let flowAsApproved = record.flow == sha256(directory.flow.data), sourcesAsApproved = record.sources == sha256(directory.sources.data)
        switch (flowAsApproved, sourcesAsApproved) {
        case (true, true): return (true, "approval: version \(record.version) as approved on \(time)")
        case (false, true): return (false, "approval: none (\(FlowDirectory.flowFile) is not as approved on \(time))")
        case (true, false): return (false, "approval: none (\(FlowDirectory.sourcesFile) is not as approved on \(time))")
        case (false, false): return (false, "approval: none (\(FlowDirectory.flowFile) and \(FlowDirectory.sourcesFile) are not as approved on \(time))")
        }
    }
}
