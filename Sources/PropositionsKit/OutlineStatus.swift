import Foundation

/// Whether each section still stands as approved, and whether the order of sections does.
///
/// The lines are those of the status command of the outline skill, so that the skill can call
/// this in its place: a name and an answer separated by a tab, and `ok status` last.
public enum OutlineStatus {
    public struct Failure: Error, CustomStringConvertible {
        public let description: String
    }

    /// The three files read as records: what both `outline status` and `outline show` go by.
    struct Reading {
        struct Entry {
            let section: JSONValue
            let paragraphs: [JSONValue]
            /// The groups of the approval that name one of the paragraphs.
            let choices: [JSONValue]
        }
        let sections: [JSONValue]
        let paragraphs: [JSONValue]
        let approvals: [JSONValue]
        /// The entries of each approval record, in the order of the file.
        let entries: [[Entry]]
        /// The groups of paragraphs of which only some will stay.
        let choices: [JSONValue]

        init(_ outline: Outline) throws {
            func records(_ lines: [OutlineLine], _ name: String) throws -> [JSONValue] {
                try lines.map { line in
                    guard let value = line.value, value.isObject else {
                        throw Failure(description: "\(name) line \(line.number) is not a JSON object")
                    }
                    return value
                }
            }
            sections = try records(outline.sections, Outline.sectionFile)
            paragraphs = try records(outline.paragraphs, Outline.paragraphFile)
            approvals = try records(outline.approvals ?? [], Outline.approvalFile)

            choices = try records(outline.choices ?? [], Outline.choiceFile)

            var entries: [[Entry]] = []
            for approval in approvals {
                guard let list = approval["sections"]?.array else {
                    throw Failure(description: "a record of the approvals file does not hold a list of sections, each with its section and its paragraphs")
                }
                entries.append(try list.map { item in
                    guard let section = item["section"], section.isObject, let copies = item["paragraphs"]?.array,
                          copies.allSatisfy(\.isObject) else {
                        throw Failure(description: "a record of the approvals file does not hold a list of sections, each with its section and its paragraphs")
                    }
                    return Entry(section: section, paragraphs: copies,
                                 choices: OutlineChoices.records(approval["choices"]?.array ?? [], naming: copies.map(Self.id)))
                })
            }
            self.entries = entries
        }

        static func id(_ record: JSONValue) -> JSONValue { record["id"] ?? .null }

        func records(of section: JSONValue) -> [JSONValue] { paragraphs.filter { ($0["section"] ?? .null) == Self.id(section) } }

        /// The groups that name one of `records`.
        func choices(of records: [JSONValue]) -> [JSONValue] { OutlineChoices.records(choices, naming: records.map(Self.id)) }

        /// Whether a section, its records and the groups that name them are as in the approved copy.
        func stands(_ section: JSONValue, _ entry: Entry) -> Bool {
            let records = records(of: section)
            return entry.section == section && entry.paragraphs == records
                && OutlineChoices.stand(approved: entry.choices, now: choices(of: records))
        }

        /// The latest approved copy of a section.
        func latest(_ id: JSONValue) -> Entry? { entries.joined().last { Self.id($0.section) == id } }

        /// The last approval of the whole outline.
        var whole: Int? { approvals.indices.last { approvals[$0]["whole"] == .bool(true) } }

        var order: [JSONValue] { sections.map(Self.id) }

        /// The paragraph records that name no section.
        var orphans: [JSONValue] { paragraphs.filter { record in !sections.contains { Self.id($0) == (record["section"] ?? .null) } } }

        /// The ids of the sections removed since their approval.
        var removed: [JSONValue] {
            let whole = whole, currentOrder = order
            func id(_ record: JSONValue) -> JSONValue { Self.id(record) }
            // A section removed since its approval: its latest approved copy is in the last approval
            // of the whole outline or in a record after it, and it is no longer in the section file.
            var latestIndex: [(id: JSONValue, index: Int)] = []
            for (index, list) in entries.enumerated() {
                for entry in list {
                    if let at = latestIndex.firstIndex(where: { $0.id == id(entry.section) }) {
                        latestIndex[at].index = index
                    } else {
                        latestIndex.append((id(entry.section), index))
                    }
                }
            }
            var removed = latestIndex.filter { $0.index >= (whole ?? -1) && !currentOrder.contains($0.id) }.map(\.id)
            if let whole, entries[whole].map({ id($0.section) }) == currentOrder { removed = [] }
            removed.sort { ($0.string ?? "").unicodeScalars.lexicographicallyPrecedes(($1.string ?? "").unicodeScalars) }
            return removed
        }
    }

    public static func lines(_ outline: Outline) throws -> [String] {
        let reading = try Reading(outline)
        let sections = reading.sections, paragraphs = reading.paragraphs
        let id = Reading.id
        func shown(_ value: JSONValue) -> String {
            if let text = value.string { return JSONValue.quoted(text) }
            return "null"
        }

        var out: [String] = []
        for section in sections {
            if let latest = reading.latest(id(section)) {
                out.append("\(shown(id(section)))\t\(reading.stands(section, latest) ? "stands as approved" : "differs from its latest approved copy")")
            } else {
                out.append("\(shown(id(section)))\tnever approved")
            }
        }

        if let whole = reading.whole {
            let same = reading.entries[whole].map { id($0.section) } == reading.order
            out.append("order of sections\t\(same ? "stands as approved" : "differs from the last approval of the whole outline")")
        } else {
            out.append("order of sections\tno approval of the whole outline is on record")
        }

        let removed = reading.removed
        out.append("sections removed since their approval\t\(removed.count)" + (removed.isEmpty ? "" : "\t[" + removed.map(shown).joined(separator: ",") + "]"))

        let orphans = reading.orphans.map(id)
        out.append("paragraph records that name no section\t\(orphans.count)" + (orphans.isEmpty ? "" : "\t[" + orphans.map(shown).joined(separator: ",") + "]"))

        let pending = paragraphs.reduce(0) { count, record in
            count + (record["points"]?.array ?? []).filter { $0.isObject && $0.has("pending") }.count
        }
        out.append("points that carry pending\t\(pending)")
        out.append("records that carry dropped\t\((sections + paragraphs).filter { $0.has("dropped") }.count)")
        let unread = sections.filter { $0.has("unread") && !$0.has("dropped") }.map(id)
        out.append("sections that carry unread\t\(unread.count)" + (unread.isEmpty ? "" : "\t[" + unread.map(shown).joined(separator: ",") + "]"))
        let waiting = reading.choices.filter { !$0.has("chosen") }.map(id)
        out.append("groups that wait for a choice\t\(waiting.count)" + (waiting.isEmpty ? "" : "\t[" + waiting.map(shown).joined(separator: ",") + "]"))
        out.append("ok status")
        return out
    }
}
