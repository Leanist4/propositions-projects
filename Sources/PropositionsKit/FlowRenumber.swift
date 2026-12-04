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
                // The id field itself is what the command renames; everything after it is looked at.
                // The field is `- ` and the id at the start of the line, counted in bytes.
                var bytes = Array(FlowBytes.content(line))
                if let id = idFields[index] { bytes.removeFirst(min(bytes.count, 2 + id.utf8.count)) }
                guard let text = FlowBytes.exact(bytes) else { continue }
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
