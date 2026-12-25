import Foundation

/// `propositions outline show`: the outline as a page to read before it is approved (issues 128,
/// 129). Every word of a record comes from the files, and none from whoever runs the command.
///
/// The words of a record stand inside a fenced block, or, in a heading, inside a code span; the
/// fence is longer than any run of backticks in them, so that nothing in a record is rendered as
/// markup. A control character, and one that turns the direction of text, is written as its code
/// point. Every other sentence is this command's.
enum OutlineShow {
    typealias Reading = OutlineStatus.Reading

    struct Page {
        let text: String
        /// The counts, for the reply that names the page.
        let summary: [String]
    }

    // MARK: words of a record

    /// The text with control characters as `U+202E`; line breaks are kept.
    static func inert(_ text: String) -> String {
        var out = ""
        for scalar in text.unicodeScalars {
            let v = scalar.value
            if (v < 0x20 && v != 0x0A) || (0x7F...0x9F).contains(v) || (0x2028...0x202E).contains(v) || (0x2066...0x2069).contains(v) {
                let hex = String(v, radix: 16, uppercase: true)
                out += "U+" + String(repeating: "0", count: max(0, 4 - hex.count)) + hex
            } else {
                out.unicodeScalars.append(scalar)
            }
        }
        return out
    }

    private static func longestRun(_ text: String) -> Int {
        var longest = 0, run = 0
        for scalar in text.unicodeScalars { run = scalar == "`" ? run + 1 : 0; longest = max(longest, run) }
        return longest
    }

    static func fenced(_ lines: [String]) -> [String] {
        let fence = String(repeating: "`", count: max(3, longestRun(lines.joined(separator: "\n")) + 1))
        return [fence + "text"] + lines + [fence, ""]
    }

    /// The text on one line inside a code span.
    static func span(_ text: String) -> String {
        let line = inert(text).split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let ticks = String(repeating: "`", count: longestRun(line) + 1)
        return line.isEmpty ? "(empty)" : "\(ticks) \(line) \(ticks)"
    }

    private static func name(_ value: JSONValue?) -> String { value.map { $0.string ?? Revise.dumps($0) } ?? "(none)" }

    /// `label: value`, the later lines of the value indented under it.
    private static func field(_ label: String, _ value: JSONValue, indent: String = "") -> [String] {
        let lines = inert(name(value)).components(separatedBy: "\n")
        return ["\(indent)\(inert(label)): \(lines[0])"] + lines.dropFirst().map { "\(indent)    \($0)" }
    }

    private static func list(_ label: String, _ value: JSONValue, indent: String = "") -> [String] {
        guard let items = value.array else { return field(label, value, indent: indent) }
        return ["\(indent)\(label):"] + items.flatMap { item -> [String] in
            let lines = inert(name(item)).components(separatedBy: "\n")
            return ["\(indent)  - \(lines[0])"] + lines.dropFirst().map { "\(indent)    \($0)" }
        }
    }

    // MARK: records

    /// What has been printed so far: a note that many records share is printed once.
    struct Notes { var first: [(note: JSONValue, id: String)] = [] }

    static func section(_ record: JSONValue) -> [String] {
        let members = Revise.deduplicated(record.members ?? [])
        return fenced(members.flatMap { list($0.key, $0.value) })
    }

    /// What the choices say of a paragraph record, one sentence, or nothing.
    private static func standing(_ record: JSONValue, _ groups: OutlineChoices) -> [String] {
        guard let place = groups.place(record["id"]?.string), let group = groups.groups.first(where: { JSONKey($0.id) == JSONKey(place.group) }) else { return [] }
        let option = "option \(place.option) of \(group.options.count) in the group \(span(place.group))"
        guard let chosen = place.chosen else {
            return ["This record is in \(option). The author has not chosen yet: the paragraphs of one option only will stay.", ""]
        }
        return [chosen == place.option ? "This record is in \(option), which was chosen." : "This record is in \(option), which was not chosen: it is not in the article.", ""]
    }

    static func paragraph(_ record: JSONValue, _ notes: inout Notes, _ groups: OutlineChoices? = nil) -> [String] {
        let members = Revise.deduplicated(record.members ?? [])
        let id = name(record["id"])
        var block: [String] = []
        for member in members where !["points", "edits", "replaces"].contains(member.key) {
            if member.key == "note", let earlier = notes.first.first(where: { $0.note == member.value }) {
                block.append("note: (the same note as that of \(inert(earlier.id)), printed there)")
                continue
            }
            if member.key == "note" { notes.first.append((member.value, id)) }
            block += list(member.key, member.value)
        }
        if let points = record["points"] {
            guard let items = points.array else { return fenced(block + field("points", points)) }
            block.append("points:")
            for point in items {
                guard let inner = point.members else { block += ["  - \(inert(name(point)))"]; continue }
                block += field(name(point["id"]), point["text"] ?? .null, indent: "  ")
                for member in Revise.deduplicated(inner) where !["id", "text"].contains(member.key) {
                    block += list(member.key, member.value, indent: "      ")
                }
            }
        }
        var out = groups.map { standing(record, $0) } ?? []
        if record["carry"] == .bool(true) {
            out += [record.has("edits") ? "This record is a block that is moved. It is moved with the changes below, not unchanged." : "This record is a block that is moved unchanged.", ""]
        }
        out += fenced(block)
        if let edits = record["edits"] {
            out += ["The block is moved with these changes, not unchanged:", ""] + fenced(field("edits", edits))
        }
        if let replaces = record["replaces"] {
            out += ["The record takes the place of these passages:", ""] + fenced(list("replaces", replaces))
        }
        let elsewhere = references(record)
        if !elsewhere.isEmpty {
            out += ["The record names these in another outline. Whether each is there is not checked here:", ""]
                + fenced(elsewhere.map { "\(inert(name($0["outline"]))): \(inert(name($0["id"])))" })
        }
        return out
    }

    /// The references to another outline in `uses` and in the `basis` of a point.
    private static func references(_ record: JSONValue) -> [JSONValue] {
        let bases = (record["points"]?.array ?? []).flatMap { $0["basis"]?.array ?? [] }
        return ((record["uses"]?.array ?? []) + bases).filter { $0.has("outline") }
    }

    // MARK: sections

    private static func whole(_ section: JSONValue, _ records: [JSONValue], _ notes: inout Notes, _ groups: OutlineChoices? = nil) -> [String] {
        var out = self.section(section)
        if records.isEmpty { out += ["No paragraph record names this section.", ""] }
        for (index, record) in records.enumerated() {
            out += ["### Paragraph record \(index + 1) of \(records.count): \(span(name(record["id"])))", ""] + paragraph(record, &notes, groups)
        }
        return out
    }

    /// The groups as they are written, for a difference between the approved ones and those of now.
    private static func written(_ groups: [JSONValue]) -> [String] {
        groups.isEmpty ? ["No group names a paragraph of this section.", ""] : fenced(groups.map { inert(Revise.dumps($0)) })
    }

    /// What differs between the approved copy of a section and the section now.
    private static func difference(_ old: Reading.Entry, _ section: JSONValue, _ records: [JSONValue], _ choices: [JSONValue], _ groups: OutlineChoices) -> [String] {
        // The two copies of a record are printed whole, a repeated note included. Only the copy of now
        // says which option it is in: the approved groups are printed as they are written.
        func copy(_ record: JSONValue, _ groups: OutlineChoices? = nil) -> [String] { var notes = Notes(); return paragraph(record, &notes, groups) }
        var out = ["What is not listed here is as it was approved.", ""]
        if old.section != section {
            out += ["### The section record was changed", "", "As approved:", ""] + self.section(old.section) + ["Now:", ""] + self.section(section)
        }
        let regrouped = !OutlineChoices.stand(approved: old.choices, now: choices)
        if regrouped {
            out += ["### The groups of paragraphs of which only some will stay were changed", "", "As approved:", ""] + written(old.choices) + ["Now:", ""] + written(choices)
        }
        var left = old.paragraphs
        var pairs: [(old: JSONValue?, new: JSONValue)] = []
        for record in records {
            let at = left.firstIndex { Reading.id($0) == Reading.id(record) }
            pairs.append((at.map { left.remove(at: $0) }, record))
        }
        for (before, now) in pairs where before != now {
            let id = span(name(now["id"]))
            if let before {
                out += ["### Changed: \(id)", "", "As approved:", ""] + copy(before) + ["Now:", ""] + copy(now, groups)
            } else {
                out += ["### Added: \(id)", ""] + copy(now, groups)
            }
        }
        if regrouped {
            for (before, now) in pairs where before == now && groups.place(now["id"]?.string) != nil {
                out += ["### Not changed, and in a group now: \(span(name(now["id"])))", ""] + copy(now, groups)
            }
        }
        for record in left { out += ["### Removed: \(span(name(record["id"])))", "", "As approved:", ""] + copy(record) }
        let now = pairs.compactMap { $0.old == nil ? nil : name($0.new["id"]) }
        let gone = left.map(Reading.id)
        let before = old.paragraphs.filter { !gone.contains(Reading.id($0)) }.map { name($0["id"]) }
        if now != before {
            out += ["### The records that stay are in another order", "", "As approved:", ""] + fenced(before.map(inert))
                + ["Now:", ""] + fenced(now.map(inert))
        }
        if pairs.contains(where: { $0.old == nil }) {
            out += ["### Where the added records stand", "", "The records of the section, in their order now:", ""]
                + fenced(records.map { inert(name($0["id"])) })
        }
        return out
    }

    // MARK: the page

    /// The page for the sections named by `ids`, or for every section when it is nil.
    static func page(_ outline: Outline, ids: [String]?) throws -> Page {
        let reading = try Reading(outline)
        let sections = reading.sections
        let groups = outline.groups
        if let ids {
            for id in ids where !reading.order.contains(.string(id)) {
                throw OutlineStatus.Failure(description: "the section file has no section \(JSONValue.quoted(id))")
            }
        }
        let chosen = sections.indices.filter { index in ids.map { ids in ids.contains { .string($0) == Reading.id(sections[index]) } } ?? true }
        let everything = chosen.count == sections.count
        let approvedOrder = reading.whole.map { reading.entries[$0].map { Reading.id($0.section) } }
        let removed = reading.removed

        var never = 0, differs = 0, stands = 0
        var notes = Notes()
        var body: [String] = []
        for index in chosen {
            let section = sections[index], records = reading.records(of: section)
            let title = "## Section \(index + 1) of \(sections.count): \(span(name(section["heading"]))) (\(span(name(section["id"]))))"
            let latest = reading.latest(Reading.id(section))
            let same = latest.map { reading.stands(section, $0) } ?? false
            // A section that is not in the outline as it was last approved is shown whole, also when it stands.
            let added = everything && approvedOrder.map { !$0.contains(Reading.id(section)) } ?? false
            body += [title, ""]
            if added { body += ["This section was not in the outline as it was last approved as a whole.", ""] }
            if let latest, !same {
                differs += 1
                body += ["This section differs from its latest approved copy.", ""]
                body += added ? whole(section, records, &notes, groups) : difference(latest, section, records, reading.choices(of: records), groups)
            } else if latest != nil {
                stands += 1
                body += ["This section is unchanged since its approval.", ""]
                if added { body += whole(section, records, &notes, groups) }
            } else {
                never += 1
                body += ["This section was never approved.", ""] + whole(section, records, &notes, groups)
            }
        }

        let shownRecords = chosen.flatMap { reading.records(of: sections[$0]) }
        let pending = shownRecords.flatMap { $0["points"]?.array ?? [] }.filter { $0.has("pending") }.count
        var summary = ["\(chosen.count) of \(sections.count) section(s): \(never) never approved, \(differs) changed since the approval, \(stands) as approved",
                       "\(shownRecords.count) paragraph record(s), \(pending) point(s) that carry pending"]
        var head = ["# The outline, to be read before it is approved", "",
                    "This page was made by a program from the files of the outline. What stands in a block is the text of a record.", ""]
        head += summary.map { "- \($0)" } + [""]

        if !reading.orphans.isEmpty {
            head += ["## Records that belong to no section", "",
                     "No approval can be recorded while these are here: they are corrected first, and the outline is shown again.", ""]
            for record in reading.orphans { head += ["### \(span(name(record["id"])))", ""] + paragraph(record, &notes) }
            summary.append("\(reading.orphans.count) paragraph record(s) that name no section")
        }
        // The groups with an option in a section shown: they are approved with these sections.
        let shownChoices = reading.choices(of: shownRecords)
        if !shownChoices.isEmpty {
            head += ["## Paragraphs of which only some will stay", "",
                     "Each group holds options, and the paragraphs of one option only will be in the article.", ""]
            head += fenced(shownChoices.flatMap { group -> [String] in
                let options = group["options"]?.array ?? []
                let chosen = OutlineLength.count(group["chosen"])
                return ["\(inert(name(group["id"]))): \(chosen.map { "option \($0) was chosen" } ?? "the author has not chosen yet")"]
                    + options.enumerated().map { "  option \($0.offset + 1): " + ($0.element.array ?? []).map { inert(name($0)) }.joined(separator: ", ") }
            })
            let shownIDs = shownRecords.map(Reading.id)
            let elsewhere = shownChoices.filter { group in
                !group.has("chosen") && !(group["options"]?.array ?? []).allSatisfy { ($0.array ?? []).allSatisfy(shownIDs.contains) }
            }
            if !elsewhere.isEmpty {
                head += ["These groups wait for a choice and have a paragraph in a section that is not on this page. No approval can be recorded without that section:", ""]
                    + fenced(elsewhere.map { inert(name($0["id"])) })
            }
            summary.append("\(shownChoices.count) group(s) of paragraphs of which only some will stay, \(shownChoices.filter { !$0.has("chosen") }.count) waiting for a choice")
        }
        let orderStands = approvedOrder == reading.order
        if everything {
            if !orderStands {
                func listed(_ order: [JSONValue], _ heading: (JSONValue) -> JSONValue?) -> [String] {
                    fenced(order.enumerated().map { "\($0.offset + 1). \(inert(name($0.element))): \(inert(name(heading($0.element))))" })
                }
                head += ["## The order of the sections", ""]
                head += [approvedOrder == nil ? "No approval of the whole outline is on record. The sections are in this order:"
                    : "The order has changed since the last approval of the whole outline. Now:", ""]
                head += listed(reading.order) { id in sections.first { Reading.id($0) == id }?["heading"] }
                if let index = reading.whole {
                    head += ["As approved:", ""] + listed(approvedOrder ?? []) { id in reading.entries[index].first { Reading.id($0.section) == id }?.section["heading"] }
                }
                summary.append("the order of the sections waits for approval")
            }
            for id in removed {
                guard let entry = reading.latest(id) else { continue }
                head += ["## Removed since its approval: \(span(name(entry.section["heading"]))) (\(span(name(id))))", "",
                         "This section was approved and is no longer in the outline. As it was last approved:", ""]
                head += whole(entry.section, entry.paragraphs, &notes)
            }
            if !removed.isEmpty { summary.append("\(removed.count) section(s) removed since their approval") }
        } else if !orderStands || !removed.isEmpty {
            head += ["The order of the sections, the sections added to it and the removal of a section are not part of this approval. They take an approval of the whole outline.", ""]
            summary.append("the order of the sections, or the removal of one, is not part of this page")
        }
        return Page(text: (head + body).joined(separator: "\n"), summary: summary)
    }
}

/// `propositions outline reorder`: the lines of the two files put in the order of a list of
/// section ids (issue 128). Lines are moved whole; none is written anew.
enum OutlineReorder {
    /// The lines of a file, each without its line feed.
    private static func lines(_ data: Data, _ name: String) throws -> [Data] {
        var lines = data.split(separator: 0x0A, omittingEmptySubsequences: false).map { Data($0) }
        if lines.last?.isEmpty == true { lines.removeLast() }
        for (index, line) in lines.enumerated() where line.isEmpty || line == Data([0x0D]) {
            throw OutlineStatus.Failure(description: "\(name) line \(index + 1) is empty")
        }
        return lines
    }

    static func reorder(sections: Data, paragraphs: Data, order: [String]) throws -> (sections: Data, paragraphs: Data) {
        func keyed(_ data: Data, _ name: String, _ key: String) throws -> [(line: Data, key: String)] {
            let raw = try lines(data, name), read = Outline.lines(of: data)
            guard raw.count == read.count else { throw OutlineStatus.Failure(description: "\(name) cannot be read line by line") }
            return try zip(raw, read).map { line, record in
                guard let value = record.value?[key]?.string else {
                    throw OutlineStatus.Failure(description: "\(name) line \(record.number) is not a record with a \(key)")
                }
                return (line, value)
            }
        }
        func same(_ a: String, _ b: String) -> Bool { ReviseLedger.key(a) == ReviseLedger.key(b) }
        let heads = try keyed(sections, Outline.sectionFile, "id"), records = try keyed(paragraphs, Outline.paragraphFile, "section")
        guard Set(order.map(ReviseLedger.key)).count == order.count else { throw OutlineStatus.Failure(description: "the order names a section twice") }
        guard heads.count == order.count, Set(heads.map { ReviseLedger.key($0.key) }) == Set(order.map(ReviseLedger.key)) else {
            throw OutlineStatus.Failure(description: "the order does not name every section of the section file once, and nothing else")
        }
        if let stray = records.first(where: { record in !order.contains { same($0, record.key) } }) {
            throw OutlineStatus.Failure(description: "a paragraph record names the section \(JSONValue.quoted(stray.key)), which is not in the order")
        }
        func joined(_ parts: [(line: Data, key: String)]) -> Data {
            order.reduce(into: Data()) { out, id in
                for part in parts where same(part.key, id) { out.append(part.line); out.append(0x0A) }
            }
        }
        return (joined(heads), joined(records))
    }
}

extension OutlineRun {
    private static func failure(_ name: String, _ message: String) -> CommandResult {
        CommandResult(stderr: ["outline \(name): \(message)"], exitCode: 2)
    }

    /// A JSON list of ids, read from a file.
    private static func ids(_ path: String, _ workingDirectory: URL) -> [String]? {
        guard let data = LedgerOrder.read(ReviseRun.resolve(path, workingDirectory))?.data, let text = String(data: data, encoding: .utf8),
              let items = (try? JSONValue.parse(text))?.array, items.allSatisfy({ $0.string != nil }) else { return nil }
        return items.compactMap(\.string)
    }

    /// Exit codes: 0 printed or written; 2 a file cannot be read or written, or an argument is wrong.
    public static func show(directory: String, copies: String?, sections: String?, out: String?, workingDirectory: URL) -> CommandResult {
        let place = ReviseRun.resolve(directory, workingDirectory)
        let outline: Outline
        do {
            outline = try copies.map { try Outline(shownIn: ReviseRun.resolve($0, workingDirectory), approvalsOf: place) } ?? Outline(directory: place)
        } catch {
            return failure("show", CiteOrder.visible("\(error) in \(copies ?? directory)"))
        }
        var chosen: [String]?
        if let sections {
            guard let ids = ids(sections, workingDirectory), !ids.isEmpty else {
                return failure("show", "\(CiteOrder.visible(sections)) is not a JSON list of one or more section ids")
            }
            chosen = ids
        }
        let page: OutlineShow.Page
        do { page = try OutlineShow.page(outline, ids: chosen) } catch { return failure("show", "\(error)") }
        guard let out else { return CommandResult(stdout: page.text.components(separatedBy: "\n"), exitCode: 0) }

        let target = ReviseRun.resolve(out, workingDirectory)
        guard target.pathExtension == "md" else { return failure("show", "--out has to name a .md file") }
        guard target.deletingLastPathComponent().resolvingSymlinksInPath().standardizedFileURL.path != place.resolvingSymlinksInPath().standardizedFileURL.path else {
            return failure("show", "--out is in the directory of the outline, which holds its own files only")
        }
        let content = Data((page.text + "\n").utf8)
        do {
            if let type = (try? FileManager.default.attributesOfItem(atPath: target.path))?[.type] as? FileAttributeType {
                guard type == .typeRegular else { return failure("show", "\(CiteOrder.visible(out)) is there and is not a regular file") }
                // A page made earlier is written anew; any other file is left alone.
                let start = FileManager.default.contents(atPath: target.path)?.prefix(OutlineShow.mark.count)
                guard start.map({ Data($0) }) == OutlineShow.mark else {
                    return failure("show", "\(CiteOrder.visible(out)) is there and was not made by this command")
                }
            }
            try content.write(to: target, options: .atomic)
        } catch {
            return failure("show", "cannot write \(CiteOrder.visible(out))")
        }
        return CommandResult(stdout: page.summary + ["ok outline written to \(CiteOrder.visible(out))"], exitCode: 0)
    }

    /// Exit codes: 0 written, or nothing to change; 1 a dry run; 2 refused.
    public static func reorder(directory: String, order: String, write: Bool, workingDirectory: URL) -> CommandResult {
        let place = ReviseRun.resolve(directory, workingDirectory)
        let sectionURL = place.appendingPathComponent(Outline.sectionFile), paragraphURL = place.appendingPathComponent(Outline.paragraphFile)
        guard (try? Outline(directory: place)) != nil,
              let sections = LedgerOrder.read(sectionURL), let paragraphs = LedgerOrder.read(paragraphURL) else {
            return failure("reorder", "cannot read the outline in \(CiteOrder.visible(directory))")
        }
        guard let ids = ids(order, workingDirectory) else { return failure("reorder", "\(CiteOrder.visible(order)) is not a JSON list of section ids") }
        let new: (sections: Data, paragraphs: Data)
        do { new = try OutlineReorder.reorder(sections: sections.data, paragraphs: paragraphs.data, order: ids) } catch {
            return failure("reorder", "\(error)")
        }
        // The groups of choices are not moved, but two options can open the same commitment only with them.
        let choices = LedgerOrder.read(place.appendingPathComponent(Outline.choiceFile)).map { String(decoding: $0.data, as: UTF8.self) }
        let findings = OutlineCheck.findings(Outline(sections: String(decoding: new.sections, as: UTF8.self),
                                                     paragraphs: String(decoding: new.paragraphs, as: UTF8.self), approvals: nil, choices: choices))
        guard findings.isEmpty else {
            return CommandResult(stderr: ["outline reorder: in this order the outline does not pass outline check; nothing was written"] + findings, exitCode: 2)
        }
        let changed = (new.sections != sections.data, new.paragraphs != paragraphs.data)
        guard changed.0 || changed.1 else { return CommandResult(stdout: ["nothing to change"], exitCode: 0) }
        let report = "\(ids.count) section(s) and their paragraph records in the order given"
        guard write else { return CommandResult(stdout: [report], exitCode: 1) }
        do {
            if changed.0 { _ = try LedgerOrder.write(new.sections, to: sectionURL, replacing: sections) }
        } catch { return failure("reorder", "the section file could not be written; nothing was changed") }
        do {
            if changed.1 { _ = try LedgerOrder.write(new.paragraphs, to: paragraphURL, replacing: paragraphs) }
        } catch { return failure("reorder", "the section file is written and the paragraph file could not be; run the command again") }
        return CommandResult(stdout: [report, "written"], exitCode: 0)
    }
}

extension OutlineShow {
    /// The first line of every page.
    static let mark = Data("# The outline, to be read before it is approved\n".utf8)
}
