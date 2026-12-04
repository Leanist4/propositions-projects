import CryptoKit
import Foundation

/// The new ids of a flow: each position takes the prefix of the idea it stands under and the next
/// number of that prefix, in the order of the file. Idea ids do not change.
struct FlowRenumbering: Sendable {
    struct Entry: Sendable {
        let old: String
        let new: String
        /// The index of the idea the position stands under.
        let idea: Int
        /// Why the position is out of order, or nil when it is not.
        let reason: String?
    }

    let entries: [Entry]
    /// The lines that say where an id is named outside an id field, ready to print.
    let mentions: [String]

    /// How many positions take another id.
    var changed: Int { entries.filter { $0.old != $0.new }.count }

    /// The positions whose id changes without being out of order.
    var renamedInOrder: [Entry] { entries.filter { $0.reason == nil && $0.old != $0.new } }

    init(_ directory: FlowDirectory) {
        var next: [String: Int] = [:]
        // The nearest earlier position of each prefix as written: its number and its id.
        var last: [String: (number: String, id: String)] = [:]
        var entries: [Entry] = []
        for position in directory.positions {
            let prefix = FlowID.prefix(ofIdea: directory.ideas[position.idea].id)
            let number = (next[prefix] ?? 0) + 1
            next[prefix] = number
            let written = FlowID.prefix(ofPosition: position.id), writtenNumber = FlowID.number(ofPosition: position.id)
            var reason: String?
            if written != prefix {
                reason = "created under \(written)"
            } else if let earlier = last[written], FlowID.isSmaller(writtenNumber, than: earlier.number) {
                reason = "steps back after \(earlier.id)"
            }
            last[written] = (writtenNumber, position.id)
            entries.append(Entry(old: position.id, new: "\(prefix).\(number)", idea: position.idea, reason: reason))
        }
        self.entries = entries
        mentions = FlowRenumbering.mentions(directory, entries)
    }

    /// The position ids in `text`: a capital letter, digits, a period and digits, with no letter A
    /// to Z or a to z, digit or period before, and no such letter, digit, or period and digit after.
    static func ids(in text: String) -> [String] {
        let scalars = Array(text.unicodeScalars)
        var found: [String] = []
        var index = 0
        while index < scalars.count {
            let start = index
            index += 1
            guard scalars[start].value >= 0x41, scalars[start].value <= 0x5A else { continue }
            if start > 0 {
                let before = scalars[start - 1]
                if FlowID.isLetter(before) || FlowID.isDigit(before) || before == "." { continue }
            }
            var end = start + 1
            while end < scalars.count, FlowID.isDigit(scalars[end]) { end += 1 }
            guard end > start + 1, end < scalars.count, scalars[end] == "." else { continue }
            let period = end
            end += 1
            while end < scalars.count, FlowID.isDigit(scalars[end]) { end += 1 }
            guard end > period + 1 else { continue }
            index = end
            if end < scalars.count {
                let after = scalars[end]
                if FlowID.isLetter(after) { continue }
                if after == ".", end + 1 < scalars.count, FlowID.isDigit(scalars[end + 1]) { continue }
            }
            var id = String.UnicodeScalarView()
            id.append(contentsOf: scalars[start..<end])
            found.append(String(id))
        }
        return found
    }

    private static func mentions(_ directory: FlowDirectory, _ entries: [Entry]) -> [String] {
        var becomes: [String: String] = [:], takenBy: [String: String] = [:]
        for entry in entries {
            becomes[entry.old] = entry.new
            if entry.old != entry.new { takenBy[entry.new] = entry.old }
        }
        var idFieldOfFlow: [Int: String] = [:], idFieldOfSources: [Int: String] = [:]
        for position in directory.positions {
            idFieldOfFlow[position.line] = position.id
            idFieldOfSources[position.sourceLine] = position.id
        }
        var lines: [String] = []
        func scan(_ bytes: FlowBytes, _ idFields: [Int: String], _ file: String) {
            for (index, line) in bytes.lines.enumerated() {
                guard var text = FlowBytes.text(line) else { continue }
                // The id field itself is what the command renames; everything after it is looked at.
                if let id = idFields[index] { text = String(text.dropFirst(2 + id.count)) }
                var seen: Set<String> = []
                for id in ids(in: text) where seen.insert(id).inserted {
                    if let new = becomes[id] {
                        if new != id { lines.append("  \(file):\(index + 1) names \(id), which becomes \(new)") }
                    } else if let old = takenBy[id] {
                        lines.append("  \(file):\(index + 1) names \(id), which no position has now and \(old) would take")
                    }
                }
            }
        }
        scan(directory.flow, idFieldOfFlow, FlowDirectory.flowFile)
        scan(directory.sources, idFieldOfSources, FlowDirectory.sourcesFile)
        return lines
    }
}

/// One entry of `APPROVALS.md`: the lines after a line `## approval <time>`.
struct FlowApproval: Sendable {
    let time: String
    var version: Int?
    var flow: String?
    var sources: String?
}

enum FlowApprovals {
    /// The entries of an approval record, in the order of the file.
    static func entries(_ data: Data) -> [FlowApproval] {
        var entries: [FlowApproval] = []
        func hash(_ text: Substring) -> String? {
            let value = text.lowercased()
            return value.count == 64 && value.unicodeScalars.allSatisfy { FlowID.isDigit($0) || ($0.value >= 0x61 && $0.value <= 0x66) } ? value : nil
        }
        for line in FlowBytes(data).lines {
            guard let text = FlowBytes.text(line) else { continue }
            if text.hasPrefix("## approval ") {
                entries.append(FlowApproval(time: String(text.dropFirst("## approval ".count)).trimmingCharacters(in: .whitespaces)))
            } else if !entries.isEmpty {
                let last = entries.count - 1
                if text.hasPrefix("- version: "), entries[last].version == nil {
                    let digits = text.dropFirst("- version: ".count)
                    if !digits.isEmpty, digits.unicodeScalars.allSatisfy(FlowID.isDigit) { entries[last].version = Int(digits) }
                } else if text.hasPrefix("- FLOW.md: "), entries[last].flow == nil {
                    entries[last].flow = hash(text.dropFirst("- FLOW.md: ".count))
                } else if text.hasPrefix("- SOURCES.md: "), entries[last].sources == nil {
                    entries[last].sources = hash(text.dropFirst("- SOURCES.md: ".count))
                }
            }
        }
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
        guard let version = last.version, let flow = last.flow, let sources = last.sources else {
            return (false, "approval: none (the last entry of \(FlowDirectory.approvalsFile) cannot be read)")
        }
        let time = CiteOrder.visible(last.time)
        guard version == directory.version else {
            return (false, "approval: none (the last approval, \(time), is of version \(version))")
        }
        let flowAsApproved = flow == sha256(directory.flow.data), sourcesAsApproved = sources == sha256(directory.sources.data)
        switch (flowAsApproved, sourcesAsApproved) {
        case (true, true): return (true, "approval: version \(version) as approved on \(time)")
        case (false, true): return (false, "approval: none (\(FlowDirectory.flowFile) is not as approved on \(time))")
        case (true, false): return (false, "approval: none (\(FlowDirectory.sourcesFile) is not as approved on \(time))")
        case (false, false): return (false, "approval: none (\(FlowDirectory.flowFile) and \(FlowDirectory.sourcesFile) are not as approved on \(time))")
        }
    }
}

/// Writing a renumbering: the id fields and the digits of the version line are replaced, and
/// every other byte of the two files stays.
enum FlowRenumberWrite {
    /// One id field to replace: the position line, its source line, the id that stands there and
    /// the id to put.
    struct Place {
        let line: Int
        let sourceLine: Int
        let from: String
        let to: String
    }

    /// The two files with each id field of `places` replaced and the digits of the version line
    /// set to `version`. An id field begins after the two bytes `- ` of its line.
    static func rewrite(flow: FlowBytes, sources: FlowBytes, places: [Place], version: Int) -> (flow: FlowBytes, sources: FlowBytes) {
        func replaced(_ line: Data, _ place: Place) -> Data {
            var out = Data(line.prefix(2))
            out.append(Data(place.to.utf8))
            out.append(line.dropFirst(2 + place.from.utf8.count))
            return out
        }
        var flow = flow, sources = sources
        for place in places {
            flow.lines[place.line] = replaced(flow.lines[place.line], place)
            sources.lines[place.sourceLine] = replaced(sources.lines[place.sourceLine], place)
        }
        if let first = sources.lines.first {
            let head = Data("> version: ".utf8)
            let digits = first.dropFirst(head.count).prefix { $0 >= 0x30 && $0 <= 0x39 }
            var line = head
            line.append(Data(String(version).utf8))
            line.append(first.dropFirst(head.count + digits.count))
            sources.lines[0] = line
        }
        return (flow, sources)
    }

    /// The mapping file: one line for each position, the id as it was written, a tab and the new id.
    static func mapping(_ entries: [FlowRenumbering.Entry]) -> Data {
        Data(entries.map { "\($0.old)\t\($0.new)\n" }.joined().utf8)
    }

    /// Writes the three files: each is first written beside its place under another name, and only
    /// when all three are there are they put in place, the mapping file, then `SOURCES.md`, then
    /// `FLOW.md`. When one cannot be put in place, what was put before it is undone. Returns nil
    /// when all three are in place, and otherwise what went wrong, ready to print.
    static func write(directory: URL, flow: Data, sources: Data, mappingName: String, mapping: Data, originalSources: Data) -> String? {
        let manager = FileManager.default
        let mappingURL = directory.appendingPathComponent(mappingName)
        let sourcesURL = directory.appendingPathComponent(FlowDirectory.sourcesFile)
        let flowURL = directory.appendingPathComponent(FlowDirectory.flowFile)
        let tag = UUID().uuidString
        func staged(_ name: String) -> URL { directory.appendingPathComponent(".\(name).renumber-\(tag)") }
        /// Writes `data` beside `url` under another name, with the mode of the file at `url` when there is one.
        func stage(_ data: Data, for url: URL) -> URL? {
            let copy = staged(url.lastPathComponent)
            guard (try? data.write(to: copy, options: .withoutOverwriting)) != nil else { return nil }
            if let mode = (try? manager.attributesOfItem(atPath: url.path))?[.posixPermissions] {
                try? manager.setAttributes([.posixPermissions: mode], ofItemAtPath: copy.path)
            }
            return copy
        }
        /// Puts a staged file in the place of `url`: a reader sees the old file or the new one.
        func replace(_ url: URL, with copy: URL) -> Bool { rename(copy.path, url.path) == 0 }

        var copies: [URL] = []
        func discard() { for copy in copies { try? manager.removeItem(at: copy) } }
        for (data, url) in [(mapping, mappingURL), (sources, sourcesURL), (flow, flowURL)] {
            guard let copy = stage(data, for: url) else {
                discard()
                return "the directory cannot be written to; no file was changed"
            }
            copies.append(copy)
        }
        // The mapping file is not to replace a file that appeared in the meantime.
        do { try manager.moveItem(at: copies[0], to: mappingURL) } catch {
            discard()
            return "\(mappingName) cannot be written; no file was changed"
        }
        guard replace(sourcesURL, with: copies[1]) else {
            let removed = (try? manager.removeItem(at: mappingURL)) != nil
            discard()
            return "\(FlowDirectory.sourcesFile) cannot be written; " + (removed ? "\(mappingName) was removed and no file was changed" : "\(mappingName) is left in the directory and could not be removed")
        }
        guard replace(flowURL, with: copies[2]) else {
            let restored = stage(originalSources, for: sourcesURL).map { replace(sourcesURL, with: $0) } ?? false
            let removed = (try? manager.removeItem(at: mappingURL)) != nil
            discard()
            if restored && removed {
                return "\(FlowDirectory.flowFile) cannot be written; \(FlowDirectory.sourcesFile) was put back and \(mappingName) removed"
            }
            return "\(FlowDirectory.flowFile) cannot be written, and the directory could not be put back: "
                + (restored ? "" : "\(FlowDirectory.sourcesFile) holds the new ids; ") + (removed ? "" : "\(mappingName) is left in the directory")
        }
        return nil
    }
}
