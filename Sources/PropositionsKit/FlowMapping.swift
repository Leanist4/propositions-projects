import Foundation

/// A mapping file `RENUMBER_v<M>.tsv`: for each position of the flow when version M was made by
/// renumbering, the id it had and the id it took.
struct FlowMapping: Sendable {
    let version: Int
    let name: String
    let pairs: [(old: String, new: String)]
    /// What is wrong with the lines of the file, each ready to print.
    let problems: [String]

    static func name(version: Int) -> String { "RENUMBER_v\(version).tsv" }

    /// The mapping files among the names of a directory, in the order of their versions. Only a
    /// name the command writes is one: M is a version, written as a version is, and 2 or more.
    static func names(in names: [String]) -> [(version: Int, name: String)] {
        names.compactMap { name -> (Int, String)? in
            guard name.hasPrefix("RENUMBER_v"), name.hasSuffix(".tsv"),
                  let version = FlowID.version(name.dropFirst("RENUMBER_v".count).dropLast(".tsv".count)), version >= 2 else { return nil }
            return (version, name)
        }.sorted { $0.0 < $1.0 }
    }

    /// Reads a mapping file; nil when it is not a regular file that can be read. A line is two
    /// position ids with one tab between them and nothing else, and a line feed ends it: a carriage
    /// return, a byte order mark and a byte that is not UTF-8 are each something else.
    static func read(_ directory: URL, version: Int, name: String) -> FlowMapping? {
        guard case let .data(data) = FlowDirectory.file(at: directory.appendingPathComponent(name)) else { return nil }
        var pairs: [(String, String)] = [], problems: [String] = []
        var oldLines: [String: Int] = [:], newLines: [String: Int] = [:]
        let lines = FlowBytes(data)
        for (index, line) in lines.lines.enumerated() {
            let number = index + 1
            let fields = FlowBytes.exact(line)?.split(separator: "\t", omittingEmptySubsequences: false).map(String.init) ?? []
            guard fields.count == 2, FlowID.isPosition(fields[0]), FlowID.isPosition(fields[1]) else {
                problems.append("\(name):\(number): not two position ids with a tab between them")
                continue
            }
            if let earlier = oldLines[fields[0]] {
                problems.append("\(name):\(number): the old id \(fields[0]) is already on line \(earlier)")
            } else {
                oldLines[fields[0]] = number
            }
            if let earlier = newLines[fields[1]] {
                problems.append("\(name):\(number): the new id \(fields[1]) is already on line \(earlier)")
            } else {
                newLines[fields[1]] = number
            }
            pairs.append((fields[0], fields[1]))
        }
        // Every line of a mapping file ends with a line feed, the last one too.
        if !lines.lines.isEmpty && !lines.endsWithLineFeed {
            problems.append("\(name):\(lines.lines.count): the line does not end with a line feed")
        }
        return FlowMapping(version: version, name: name, pairs: pairs, problems: problems)
    }

    /// A mapping file read for a lookup: the file, or the lines that say why it cannot be used.
    static func load(_ directory: URL, _ entry: (version: Int, name: String)) -> Result<FlowMapping, FlowDirectory.Failure> {
        guard let mapping = read(directory, version: entry.version, name: entry.name) else {
            return .failure(FlowDirectory.Failure(messages: ["cannot read \(entry.name)"]))
        }
        return mapping.problems.isEmpty ? .success(mapping) : .failure(FlowDirectory.Failure(messages: mapping.problems))
    }
}

/// `propositions flow renumber-check`: the two files with their ids put back by the newest mapping
/// file are compared with the approval record.
enum FlowRenumberCheck {
    /// The lines the check prints and whether it holds.
    static func check(_ directory: FlowDirectory, mapping: FlowMapping, approvals: [FlowApproval]) -> (lines: [String], holds: Bool) {
        // A mapping file whose lines cannot be used is reported by itself: what follows needs its ids.
        guard mapping.problems.isEmpty else { return (mapping.problems, false) }
        var findings: [String] = []
        if directory.version != mapping.version {
            findings.append("\(FlowDirectory.sourcesFile) is at version \(directory.version); \(mapping.name) made version \(mapping.version)")
        }
        var oldOf: [String: String] = [:]
        for pair in mapping.pairs where oldOf[pair.new] == nil { oldOf[pair.new] = pair.old }
        let ids = Set(directory.positions.map(\.id))
        for position in directory.positions where oldOf[position.id] == nil {
            findings.append("\(FlowDirectory.flowFile): \(position.id) is not a new id of \(mapping.name)")
        }
        for pair in mapping.pairs where !ids.contains(pair.new) {
            findings.append("\(mapping.name) names \(pair.new), which \(FlowDirectory.flowFile) lacks")
        }
        if FlowRenumbering(directory).changed > 0 {
            findings.append("\(FlowDirectory.flowFile): the ids are not in order")
        }
        guard findings.isEmpty else { return (findings, false) }

        let earlier = mapping.version - 1
        let places = directory.positions.map {
            FlowRenumberWrite.Place(line: $0.line, sourceLine: $0.sourceLine, from: $0.id, to: oldOf[$0.id]!)
        }
        let before = FlowRenumberWrite.rewrite(flow: directory.flow, sources: directory.sources, places: places, version: earlier)
        let flowHash = FlowApprovals.sha256(before.flow.data), sourcesHash = FlowApprovals.sha256(before.sources.data)
        // The approval the renumbering started from is the last one of the earlier version. An
        // entry whose version cannot be read could be that one, so it is taken too, and it then
        // stops the check: no entry before it is used in its place.
        guard let entry = approvals.last(where: { $0.version == .one(earlier) || $0.version == .unreadable }) else {
            return (["\(FlowDirectory.approvalsFile) has no approval of version \(earlier)"], false)
        }
        guard let record = entry.record else {
            return (["\(FlowDirectory.approvalsFile): the last entry that could be the approval of version \(earlier) cannot be read"], false)
        }
        if record.flow == flowHash && record.sources == sourcesHash {
            let renamed = mapping.pairs.filter { $0.old != $0.new }.count
            return (["ok renumber-check: \(FlowDirectory.flowFile) and \(FlowDirectory.sourcesFile) are version \(earlier) as approved on \(CiteOrder.visible(record.time)), with \(renamed) position ids renamed by \(mapping.name)"], true)
        }
        var lines: [String] = []
        for (file, differs) in [(FlowDirectory.flowFile, record.flow != flowHash), (FlowDirectory.sourcesFile, record.sources != sourcesHash)] where differs {
            lines.append("\(file), with its ids put back, is not the \(file) of the last approval of version \(earlier)")
        }
        return (lines, false)
    }
}

/// `propositions flow id`: an id of an earlier version is taken through the mapping files to the id
/// the position has now, and the id of a position now is taken back to the ids it had. A mapping
/// file is read when the lookup comes to it, and not before: a file the lookup does not come to
/// is not opened, whatever it holds.
enum FlowIDLookup {
    enum Answer {
        /// The lines to print, and whether the id was found.
        case lines([String], found: Bool)
        /// A mapping file the lookup came to cannot be used: the lines that say why.
        case stopped([String])
    }

    typealias Load = ((version: Int, name: String)) -> Result<FlowMapping, FlowDirectory.Failure>

    /// The id that version `version` wrote as `id`, now. `names` are the mapping files of the
    /// directory in the order of their versions.
    static func forward(_ id: String, fromVersion version: Int, names: [(version: Int, name: String)], now: Set<String>, load: Load) -> Answer {
        var current = id
        for entry in names where entry.version > version {
            let mapping: FlowMapping
            switch load(entry) {
            case let .failure(failure): return .stopped(failure.messages)
            case let .success(found): mapping = found
            }
            guard let pair = mapping.pairs.first(where: { $0.old == current }) else {
                return .lines(["\(id) of version \(version) left the flow before version \(mapping.version)"], found: false)
            }
            current = pair.new
        }
        if now.contains(current) { return .lines(["\(id) of version \(version) is \(current)"], found: true) }
        return .lines(["\(id) of version \(version) is \(current), which \(FlowDirectory.flowFile) does not hold"], found: false)
    }

    /// The ids a position of the flow had, newest first.
    static func history(_ id: String, names: [(version: Int, name: String)], load: Load) -> Answer {
        guard !names.isEmpty else { return .lines(["\(id) in every version"], found: true) }
        var lines: [String] = []
        var current = id
        var upper: Int?
        for entry in names.reversed() {
            let mapping: FlowMapping
            switch load(entry) {
            case let .failure(failure): return .stopped(failure.messages)
            case let .success(found): mapping = found
            }
            guard let pair = mapping.pairs.first(where: { $0.new == current }) else {
                let absent = "not in the flow when version \(mapping.version) was made"
                lines.append(upper.map { "\(current) to version \($0 - 1), \(absent)" } ?? "\(current), \(absent)")
                return .lines(lines, found: true)
            }
            lines.append(upper.map { "\(current) from version \(mapping.version) to version \($0 - 1)" } ?? "\(current) from version \(mapping.version)")
            current = pair.old
            upper = mapping.version
        }
        if let upper { lines.append("\(current) to version \(upper - 1)") }
        return .lines(lines, found: true)
    }
}
