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

    /// The mapping files of a directory, in the order of their versions. The version is the digits
    /// of the name read as a number.
    static func names(in directory: URL) -> [(version: Int, name: String)] {
        let all = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
        return all.compactMap { name -> (Int, String)? in
            guard name.hasPrefix("RENUMBER_v"), name.hasSuffix(".tsv") else { return nil }
            let digits = name.dropFirst("RENUMBER_v".count).dropLast(".tsv".count)
            // Only the name the command writes: `RENUMBER_v04.tsv` is not the mapping of version 4.
            guard !digits.isEmpty, digits.unicodeScalars.allSatisfy(FlowID.isDigit), let version = Int(digits),
                  name == self.name(version: version) else { return nil }
            return (version, name)
        }.sorted { ($0.0, $0.1) < ($1.0, $1.1) }
    }

    /// Reads a mapping file; nil when it is not a regular file that can be read.
    static func read(_ directory: URL, version: Int, name: String) -> FlowMapping? {
        guard case let .data(data) = FlowDirectory.file(at: directory.appendingPathComponent(name)) else { return nil }
        var pairs: [(String, String)] = [], problems: [String] = []
        var oldLines: [String: Int] = [:], newLines: [String: Int] = [:]
        for (index, line) in FlowBytes(data).lines.enumerated() {
            let number = index + 1
            let fields = String(data: line, encoding: .utf8)?.split(separator: "\t", omittingEmptySubsequences: false).map(String.init) ?? []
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
        return FlowMapping(version: version, name: name, pairs: pairs, problems: problems)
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
        if findings.isEmpty, FlowRenumbering(directory).changed > 0 {
            findings.append("\(FlowDirectory.flowFile): the ids are not in order")
        }
        guard findings.isEmpty else { return (findings, false) }

        let earlier = mapping.version - 1
        let places = directory.positions.map {
            FlowRenumberWrite.Place(line: $0.line, sourceLine: $0.sourceLine, from: $0.id, to: oldOf[$0.id]!)
        }
        let before = FlowRenumberWrite.rewrite(flow: directory.flow, sources: directory.sources, places: places, version: earlier)
        let flowHash = FlowApprovals.sha256(before.flow.data), sourcesHash = FlowApprovals.sha256(before.sources.data)
        let ofVersion = approvals.filter { $0.version == earlier }
        if let entry = ofVersion.last(where: { $0.flow == flowHash && $0.sources == sourcesHash }) {
            let renamed = mapping.pairs.filter { $0.old != $0.new }.count
            return (["ok renumber-check: \(FlowDirectory.flowFile) and \(FlowDirectory.sourcesFile) are version \(earlier) as approved on \(CiteOrder.visible(entry.time)), with \(renamed) position ids renamed by \(mapping.name)"], true)
        }
        let flowKnown = ofVersion.contains { $0.flow == flowHash }, sourcesKnown = ofVersion.contains { $0.sources == sourcesHash }
        var lines: [String] = []
        if !flowKnown {
            lines.append("\(FlowDirectory.flowFile), with its ids put back, is not the \(FlowDirectory.flowFile) of an approval of version \(earlier)")
        }
        if !sourcesKnown {
            lines.append("\(FlowDirectory.sourcesFile), with its ids put back, is not the \(FlowDirectory.sourcesFile) of an approval of version \(earlier)")
        }
        if flowKnown && sourcesKnown { lines.append("no single approval of version \(earlier) records both files") }
        return (lines, false)
    }
}

/// `propositions flow id`: an id of an earlier version is taken through the mapping files to the id
/// the position has now, and the id of a position now is taken back to the ids it had.
enum FlowIDLookup {
    /// The id that version `version` wrote as `id`, now. The mappings are in the order of their versions.
    static func forward(_ id: String, fromVersion version: Int, mappings: [FlowMapping], now: Set<String>) -> (line: String, found: Bool) {
        var current = id
        for mapping in mappings where mapping.version > version {
            guard let pair = mapping.pairs.first(where: { $0.old == current }) else {
                return ("\(id) of version \(version) left the flow before version \(mapping.version)", false)
            }
            current = pair.new
        }
        if now.contains(current) { return ("\(id) of version \(version) is \(current)", true) }
        return ("\(id) of version \(version) is \(current), which \(FlowDirectory.flowFile) does not hold", false)
    }

    /// The ids a position of the flow had, newest first.
    static func history(_ id: String, mappings: [FlowMapping]) -> [String] {
        guard !mappings.isEmpty else { return ["\(id) in every version"] }
        var lines: [String] = []
        var current = id
        var upper: Int?
        for mapping in mappings.reversed() {
            guard let pair = mapping.pairs.first(where: { $0.new == current }) else {
                let absent = "not in the flow when version \(mapping.version) was made"
                lines.append(upper.map { "\(current) to version \($0 - 1), \(absent)" } ?? "\(current), \(absent)")
                return lines
            }
            lines.append(upper.map { "\(current) from version \(mapping.version) to version \($0 - 1)" } ?? "\(current) from version \(mapping.version)")
            current = pair.old
            upper = mapping.version
        }
        if let upper { lines.append("\(current) to version \(upper - 1)") }
        return lines
    }
}
