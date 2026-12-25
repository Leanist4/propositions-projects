import Foundation

/// `propositions outline edit`: changes to the records of an outline, read from a file of plain text
/// (issue 281).
///
/// The text of a record is written there as it is, with its backslashes and quotes; the escapes of
/// JSON are made here. A line that no change names keeps its bytes.
enum OutlineEdit {
    struct Failure: Error, Equatable, CustomStringConvertible {
        let description: String
        /// Whether the description says which line of the changes it is about.
        var isPlaced = false
    }

    enum Kind: String {
        case section, paragraph, point, choice

        /// The keys `docs/OUTLINE.md` defines for a record of the kind.
        var keys: Set<String> {
            switch self {
            case .section: return ["id", "heading", "says", "role", "parent", "dropped", "moved_to", "part", "unread", "length"]
            case .paragraph:
                return ["id", "section", "points", "from", "carry", "edits", "replaces", "uses", "dropped", "moved_to", "note",
                        "opens", "discharges", "enters_with", "hands_on", "order"]
            case .point: return ["id", "text", "basis", "pending"]
            case .choice: return ["id", "options", "chosen"]
            }
        }
    }

    enum Relation: String { case before, after, `in` }

    struct Place: Equatable {
        let relation: Relation
        let id: String
    }

    enum Action: Equatable {
        case add(Place?)
        case change
        case move(Place)
        case remove
    }

    /// One step into a record: a key, or a position in a list, counted from 1.
    enum Step: Equatable {
        case key(String)
        case position(Int)
    }

    struct Setting: Equatable {
        let line: Int
        let path: [Step]
        /// Nil takes the key, or the entry of the list, out.
        let value: JSONValue?
    }

    struct Change: Equatable {
        let line: Int
        let action: Action
        let kind: Kind
        let id: String
        var settings: [Setting] = []
    }

    // MARK: reading the file of changes

    /// The changes, in the order of the file. A line that begins with `@` begins one; the lines under
    /// it are `key = text`, `key := JSON` or `delete key`.
    static func changes(_ data: Data) throws -> [Change] {
        guard let text = String(data: data, encoding: .utf8) else { throw Failure(description: "the file of changes is not UTF-8") }
        var out: [Change] = []
        for (index, scalars) in text.unicodeScalars.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
            let line = trimmed(scalars), number = index + 1
            if line.isEmpty { continue }
            if line.hasPrefix("@") { out.append(try head(line, number)); continue }
            guard !out.isEmpty else { throw at(number, "the file has to begin with a line such as `@change paragraph p-1`") }
            guard out[out.count - 1].takesSettings else { throw at(number, "no line stands under @move or @remove") }
            out[out.count - 1].settings.append(try setting(line, number))
        }
        guard !out.isEmpty else { throw Failure(description: "the file of changes holds no change") }
        return out
    }

    private static func at(_ line: Int, _ message: String) -> Failure {
        Failure(description: "line \(line) of the changes: \(message)", isPlaced: true)
    }

    private static func trimmed(_ scalars: Substring.UnicodeScalarView) -> String {
        func space(_ s: Unicode.Scalar) -> Bool { s == " " || s == "\t" || s == "\r" }
        var part = scalars.drop(while: space)
        while let last = part.last, space(last) { part.removeLast() }
        return String(part)
    }

    private static func head(_ line: String, _ number: Int) throws -> Change {
        let words = line.dropFirst().split(separator: " ", omittingEmptySubsequences: true).map(String.init)
        guard words.count == 3 || words.count == 5, let kind = Kind(rawValue: words[1]) else {
            throw at(number, "not `@add`, `@change`, `@move` or `@remove`, then section, paragraph, point or choice, an id, and a place where one is needed")
        }
        var place: Place?
        if words.count == 5 {
            guard let relation = Relation(rawValue: words[3]) else { throw at(number, "a place is `before`, `after` or `in`, and an id") }
            place = Place(relation: relation, id: words[4])
        }
        if let place {
            if kind == .choice { throw at(number, "a group of choices has no place") }
            if kind == .section && place.relation == .in { throw at(number, "a section is put before or after another; what it is under is its `parent`") }
        }
        let action: Action
        switch words[0] {
        case "add":
            if place == nil && (kind == .paragraph || kind == .point) {
                throw at(number, "say where: `in` the \(kind == .point ? "paragraph" : "section"), or `before` or `after` another \(kind.rawValue)")
            }
            action = .add(place)
        case "move":
            guard let place else { throw at(number, "say where it goes, such as `after` and an id") }
            action = .move(place)
        case "change", "remove":
            guard place == nil else { throw at(number, "`@\(words[0])` takes no place") }
            action = words[0] == "change" ? .change : .remove
        default: throw at(number, "`@\(words[0])` is not one of `@add`, `@change`, `@move` and `@remove`")
        }
        return Change(line: number, action: action, kind: kind, id: words[2])
    }

    private static func setting(_ line: String, _ number: Int) throws -> Setting {
        let parts = line.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: true).map(String.init)
        let rest = parts.count > 1 ? trimmed(Substring(parts[1]).unicodeScalars) : ""
        if parts[0] == "delete", !rest.isEmpty, !rest.contains(" "), rest != "=", rest != ":=" {
            return Setting(line: number, path: try path(rest, number), value: nil)
        }
        for (mark, isJSON) in [(":=", true), ("=", false)] where rest == mark || rest.hasPrefix(mark + " ") {
            let written = trimmed(Substring(rest.dropFirst(mark.count)).unicodeScalars)
            guard !written.isEmpty else { throw at(number, "no value; `delete \(parts[0])` takes the key out") }
            let steps = try path(parts[0], number)
            guard isJSON else { return Setting(line: number, path: steps, value: .string(written)) }
            let value: JSONValue
            do { value = try JSONValue.parse(written) } catch { throw at(number, "what follows `:=` is not JSON: \(error)") }
            if let twice = CiteCheck.keysWrittenTwice(value).first { throw at(number, "what follows `:=` holds the key \(shown(twice)) twice in one object") }
            return Setting(line: number, path: steps, value: value)
        }
        throw at(number, "not `key = text`, `key := JSON` or `delete key`; a text is one line, however long it is")
    }

    /// `basis[1].file` as steps.
    private static func path(_ text: String, _ number: Int) throws -> [Step] {
        var steps: [Step] = []
        for part in text.split(separator: ".", omittingEmptySubsequences: false) {
            let pieces = part.split(separator: "[", omittingEmptySubsequences: false)
            guard let key = pieces.first, !key.isEmpty, !key.contains("]") else { throw at(number, "`\(text)` is not a key such as `says` or `from[1].file`") }
            steps.append(.key(String(key)))
            for piece in pieces.dropFirst() {
                guard piece.last == "]", let position = Int(piece.dropLast()), position > 0, piece.dropLast().allSatisfy(\.isNumber) else {
                    throw at(number, "`\(text)`: a list is counted from 1, as in `from[1]`")
                }
                steps.append(.position(position))
            }
        }
        return steps
    }

    // MARK: the records

    struct Row {
        var value: JSONValue
        /// The line as it was read, line end included; nil when the record is new or was changed.
        var raw: Data?
        /// The line end the line had; nil when it had none, or the record is new.
        var ending: String?

        var id: String? { value["id"]?.string }
        var points: [JSONValue] { value["points"]?.array ?? [] }

        /// Writing a record again keeps one value for each key, so a record that has two is not written.
        mutating func set(_ value: JSONValue) throws {
            if let twice = CiteCheck.keysWrittenTwice(self.value).first {
                throw Failure(description: "the record \(JSONValue.quoted(id ?? "")) holds the key \(JSONValue.quoted(twice)) twice in one object, and only one of the two values can stay: correct that line of the outline by hand first")
            }
            self.value = value
            raw = nil
        }

        /// The line, with `usual` for its end when it had none of its own.
        func line(_ usual: String) -> Data {
            let end = Data((ending ?? usual).utf8)
            guard let raw else { return Data(Revise.dumps(value).utf8) + end }
            return raw.last == 0x0A ? raw : raw + end
        }
    }

    struct Files {
        var sections: [Row] = []
        var paragraphs: [Row] = []
        var choices: [Row] = []

        init() {}

        init(sections: Data, paragraphs: Data, choices: Data?) throws {
            self.sections = try Files.rows(sections, Outline.sectionFile)
            self.paragraphs = try Files.rows(paragraphs, Outline.paragraphFile)
            self.choices = try choices.map { try Files.rows($0, Outline.choiceFile) } ?? []
        }

        /// Empty lines are left out: the format passes them over.
        private static func rows(_ data: Data, _ name: String) throws -> [Row] {
            let raw = Revise.lines(data)
            return try Outline.lines(of: data).map { line in
                guard let value = line.value, value.isObject else {
                    throw Failure(description: "\(name) line \(line.number) is not a JSON object: correct that line by hand first")
                }
                let bytes = raw[line.number - 1]
                let ending = Revise.ending(of: bytes)
                return Row(value: value, raw: bytes, ending: ending.isEmpty ? nil : ending)
            }
        }

        /// A new record ends as the other lines of its file do: with CRLF only when they all do.
        static func data(_ rows: [Row]) -> Data {
            let usual = Set(rows.compactMap(\.ending)) == ["\r\n"] ? "\r\n" : "\n"
            return rows.reduce(into: Data()) { $0.append($1.line(usual)) }
        }

        var outline: Outline {
            func text(_ rows: [Row]) -> String { String(decoding: Files.data(rows), as: UTF8.self) }
            return Outline(sections: text(sections), paragraphs: text(paragraphs), approvals: nil, choices: choices.isEmpty ? nil : text(choices))
        }
    }

    // MARK: applying

    /// The files after the changes. `used` holds the ids no new record may take.
    static func apply(_ changes: [Change], to files: Files, used: Set<JSONKey>) throws -> Files {
        var files = files, used = used
        for change in changes {
            do { try apply(change, to: &files, used: &used) } catch let failure as Failure {
                throw failure.isPlaced ? failure : at(change.line, failure.description)
            }
        }
        return files
    }

    private static func apply(_ change: Change, to files: inout Files, used: inout Set<JSONKey>) throws {
        if case .add = change.action {
            guard used.insert(JSONKey(change.id)).inserted else {
                throw Failure(description: "the id \(shown(change.id)) is in use, or was in an approval: a new record takes a new id")
            }
        }
        switch change.kind {
        case .section: try applySection(change, to: &files)
        case .paragraph: try applyParagraph(change, to: &files)
        case .point: try applyPoint(change, to: &files)
        case .choice:
            if case .add = change.action {
                files.choices.append(Row(value: try settled(.object([JSONMember(key: "id", value: .string(change.id))]), change)))
                return
            }
            let index = try locate(change.id, in: files.choices, "group of choices")
            if case .remove = change.action { files.choices.remove(at: index) } else { try files.choices[index].set(settled(files.choices[index].value, change)) }
        }
    }

    private static func applySection(_ change: Change, to files: inout Files) throws {
        let new = Row(value: .object([JSONMember(key: "id", value: .string(change.id))]))
        switch change.action {
        case let .add(place):
            var row = new
            try row.set(settled(row.value, change))
            files.sections.insert(row, at: try place.map { try position($0, in: files.sections) } ?? files.sections.count)
        case .change:
            let index = try locate(change.id, in: files.sections, "section")
            try files.sections[index].set(settled(files.sections[index].value, change))
        case .remove: files.sections.remove(at: try locate(change.id, in: files.sections, "section"))
        case let .move(place):
            // The sections under it go along, and so do the paragraph records of them all.
            _ = try locate(change.id, in: files.sections, "section")
            let block = under(change.id, files.sections)
            guard !block.contains(JSONKey(place.id)) else { throw Failure(description: "\(shown(place.id)) is the section that moves, or one under it") }
            func moves(_ row: Row) -> Bool { row.id.map { block.contains(JSONKey($0)) } ?? false }
            let moved = files.sections.filter(moves)
            files.sections.removeAll(where: moves)
            files.sections.insert(contentsOf: moved, at: try position(place, in: files.sections))
            let order = files.sections.compactMap(\.id).map(JSONKey.init)
            func section(_ row: Row) -> Int { order.firstIndex(of: JSONKey(row.value["section"]?.string ?? "")) ?? order.count }
            files.paragraphs = files.paragraphs.enumerated().sorted { (section($0.element), $0.offset) < (section($1.element), $1.offset) }.map(\.element)
        }
    }

    /// A section and every section under it, however deep.
    private static func under(_ id: String, _ sections: [Row]) -> Set<JSONKey> {
        var block: Set<JSONKey> = [JSONKey(id)], grew = true
        while grew {
            grew = false
            for row in sections {
                if let own = row.id, let parent = row.value["parent"]?.string, block.contains(JSONKey(parent)), block.insert(JSONKey(own)).inserted { grew = true }
            }
        }
        return block
    }

    /// Where a section goes: before another, or after it and the sections under it.
    private static func position(_ place: Place, in sections: [Row]) throws -> Int {
        let at = try locate(place.id, in: sections, "section")
        guard place.relation == .after else { return at }
        let block = under(place.id, sections)
        return (sections.lastIndex { $0.id.map { block.contains(JSONKey($0)) } ?? false } ?? at) + 1
    }

    private static func applyParagraph(_ change: Change, to files: inout Files) throws {
        /// Puts the record at its place, in the section of the place.
        func put(_ row: Row, _ place: Place) throws {
            var row = row
            let section: JSONValue, at: Int
            if place.relation == .in {
                let own = try locate(place.id, in: files.sections, "section")
                section = .string(place.id)
                let order = files.sections.compactMap(\.id).map(JSONKey.init)
                // After the records of the section; with none, before those of the next section that has some.
                at = files.paragraphs.lastIndex { $0.value["section"] == section }.map { $0 + 1 }
                    ?? files.paragraphs.firstIndex { (order.firstIndex(of: JSONKey($0.value["section"]?.string ?? "")) ?? -1) > own }
                    ?? files.paragraphs.count
            } else {
                let other = try locate(place.id, in: files.paragraphs, "paragraph")
                section = files.paragraphs[other].value["section"] ?? .null
                at = place.relation == .before ? other : other + 1
            }
            if row.value["section"] != section { try row.set(.object(Revise.setting(row.value.members ?? [], "section", to: section))) }
            files.paragraphs.insert(row, at: at)
        }
        if case let .add(place?) = change.action {
            let start = JSONValue.object([JSONMember(key: "id", value: .string(change.id)), JSONMember(key: "section", value: .null)])
            try put(Row(value: try settled(start, change)), place)
            return
        }
        let index = try locate(change.id, in: files.paragraphs, "paragraph")
        switch change.action {
        case .remove: files.paragraphs.remove(at: index)
        case let .move(place):
            guard place.relation == .in || JSONKey(place.id) != JSONKey(change.id) else { throw Failure(description: "\(shown(change.id)) is the paragraph that moves") }
            try put(files.paragraphs.remove(at: index), place)
        default: try files.paragraphs[index].set(settled(files.paragraphs[index].value, change))
        }
    }

    private static func applyPoint(_ change: Change, to files: inout Files) throws {
        func find(_ id: String) throws -> (row: Int, point: Int) {
            let found = files.paragraphs.indices.flatMap { row in
                files.paragraphs[row].points.indices.filter { (files.paragraphs[row].points[$0]["id"]?.string).map(JSONKey.init) == JSONKey(id) }.map { (row, $0) }
            }
            guard let first = found.first else { throw Failure(description: "no point has the id \(shown(id))") }
            guard found.count == 1 else { throw Failure(description: "more than one point has the id \(shown(id))") }
            return first
        }
        func write(_ points: [JSONValue], _ row: Int) throws {
            try files.paragraphs[row].set(.object(Revise.setting(files.paragraphs[row].value.members ?? [], "points", to: .array(points))))
        }
        func put(_ point: JSONValue, _ place: Place) throws {
            if place.relation == .in {
                let row = try locate(place.id, in: files.paragraphs, "paragraph")
                if let points = files.paragraphs[row].value["points"], points.array == nil {
                    throw Failure(description: "`points` of the paragraph \(shown(place.id)) is not a list: correct that line of the outline by hand first")
                }
                return try write(files.paragraphs[row].points + [point], row)
            }
            let (row, at) = try find(place.id)
            var points = files.paragraphs[row].points
            points.insert(point, at: place.relation == .before ? at : at + 1)
            try write(points, row)
        }
        if case let .add(place?) = change.action {
            return try put(try settled(.object([JSONMember(key: "id", value: .string(change.id))]), change), place)
        }
        let (row, at) = try find(change.id)
        var points = files.paragraphs[row].points
        switch change.action {
        case .remove: points.remove(at: at); try write(points, row)
        case let .move(place):
            guard place.relation == .in || JSONKey(place.id) != JSONKey(change.id) else { throw Failure(description: "\(shown(change.id)) is the point that moves") }
            let point = points.remove(at: at)
            try write(points, row)
            try put(point, place)
        default: points[at] = try settled(points[at], change); try write(points, row)
        }
    }

    private static func shown(_ id: String) -> String { JSONValue.quoted(id) }

    private static func locate(_ id: String, in rows: [Row], _ name: String) throws -> Int {
        let found = rows.indices.filter { rows[$0].id.map(JSONKey.init) == JSONKey(id) }
        guard let first = found.first else { throw Failure(description: "no \(name) has the id \(shown(id))") }
        guard found.count == 1 else { throw Failure(description: "more than one \(name) has the id \(shown(id))") }
        return first
    }

    /// The record after the lines that stand under a change.
    private static func settled(_ record: JSONValue, _ change: Change) throws -> JSONValue {
        var earlier: [Setting] = []
        return try change.settings.reduce(record) { record, setting in
            if let first = setting.path.first {
                if first == .key("id") { throw at(setting.line, "an id does not change") }
                if change.kind == .paragraph, first == .key("points") { throw at(setting.line, "a point has a change of its own, such as `@change point` and its id") }
                if change.kind == .paragraph, first == .key("section") { throw at(setting.line, "the section of a paragraph is where it stands: `@move paragraph \(change.id) in` and the section") }
                if case let .key(key) = first, setting.value != nil, !record.has(key), !change.kind.keys.contains(key) {
                    throw at(setting.line, "\(shown(key)) is no key the format has for a \(change.kind == .choice ? "group of choices" : change.kind.rawValue), and the record does not have it yet; a text is one line, however long it is, and a key of the author's own is added by hand")
                }
            }
            for one in earlier {
                // After an entry was taken out, the numbers of its list no longer say which entry is meant.
                if one.value == nil, case .position? = one.path.last, setting.path.count >= one.path.count,
                   case .position = setting.path[one.path.count - 1], setting.path.prefix(one.path.count - 1) == one.path.dropLast() {
                    throw at(setting.line, "line \(one.line) took an entry out of this list, so its entries have other numbers now; put this line into a second `@change` of the record, which counts the entries that are left")
                }
                if one.path.starts(with: setting.path) {
                    throw at(setting.line, "line \(one.line) of the same change sets this, or something in it, already; a text is one line, however long it is")
                }
            }
            earlier.append(setting)
            return try replacing(record, setting.path[...], setting)
        }
    }

    private static func replacing(_ value: JSONValue?, _ path: ArraySlice<Step>, _ setting: Setting) throws -> JSONValue {
        guard let step = path.first else { return setting.value ?? .null }
        let rest = path.dropFirst(), takesOut = rest.isEmpty && setting.value == nil
        func missing() -> Failure { at(setting.line, "there is nothing at that key to take out") }
        switch step {
        case let .key(key):
            if let value, !value.isObject { throw at(setting.line, "`\(key)` is asked of a value that is not an object") }
            let members = value?.members ?? []
            if takesOut {
                guard value?.has(key) == true else { throw missing() }
                return .object(members.filter { JSONKey($0.key) != JSONKey(key) })
            }
            if setting.value == nil, value?.has(key) != true { throw missing() }
            return .object(Revise.setting(members, key, to: try replacing(value?[key], rest, setting)))
        case let .position(number):
            if let value, value.array == nil { throw at(setting.line, "a position is asked of a value that is not a list") }
            var items = value?.array ?? []
            guard number <= items.count || (setting.value != nil && number == items.count + 1) else {
                throw at(setting.line, "the list has \(items.count) entries; a new one takes the number \(items.count + 1)")
            }
            if takesOut { items.remove(at: number - 1); return .array(items) }
            let new = try replacing(number <= items.count ? items[number - 1] : nil, rest, setting)
            if number <= items.count { items[number - 1] = new } else { items.append(new) }
            return .array(items)
        }
    }

    // MARK: what changed

    static func report(_ old: Files, _ new: Files) -> [String] {
        var out: [String] = []
        for (name, before, after) in [("section", old.sections, new.sections), ("paragraph", old.paragraphs, new.paragraphs), ("group of choices", old.choices, new.choices)] {
            func ids(_ rows: [Row]) -> [JSONKey] { rows.compactMap(\.id).map(JSONKey.init) }
            func row(_ id: String, _ rows: [Row]) -> Row? { rows.first { $0.id.map(JSONKey.init) == JSONKey(id) } }
            for id in after.compactMap(\.id) {
                guard let was = row(id, before) else { out.append("\(name) \(shown(id)): added"); continue }
                if was.value != row(id, after)?.value { out.append("\(name) \(shown(id)): changed") }
            }
            let kept = Set(ids(before)).intersection(ids(after))
            for id in before.compactMap(\.id) where !kept.contains(JSONKey(id)) { out.append("\(name) \(shown(id)): removed") }
            if ids(before).filter(kept.contains) != ids(after).filter(kept.contains) { out.append("the \(name)s stand in another order") }
        }
        return out
    }
}

extension OutlineEdit.Change {
    var takesSettings: Bool {
        switch action {
        case .add, .change: return true
        case .move, .remove: return false
        }
    }
}

/// The ids no new record of an outline may take: those of its records and points, those of the copies
/// in its approvals, and those that `section`, `parent` and `uses` name, also when no record has them.
enum OutlineIDs {
    static func used(_ outline: Outline) throws -> [String] {
        func values(_ lines: [OutlineLine], _ name: String) throws -> [JSONValue] {
            try lines.map { line in
                guard let value = line.value, value.isObject else {
                    throw OutlineStatus.Failure(description: "\(name) line \(line.number) is not a JSON object, so the ids in use are not known")
                }
                return value
            }
        }
        var ids: [JSONKey: String] = [:]
        let records = try values(outline.sections, Outline.sectionFile) + values(outline.paragraphs, Outline.paragraphFile)
            + values(outline.choices ?? [], Outline.choiceFile) + values(outline.approvals ?? [], Outline.approvalFile)
        for record in records {
            record.walk { inner in
                guard inner.isObject else { return }
                let named = [inner["id"], inner["section"], inner["parent"]].compactMap { $0?.string } + (inner["uses"]?.array ?? []).compactMap(\.string)
                for id in named { ids[JSONKey(id)] = id }
            }
        }
        return ids.sorted { $0.key.scalars.lexicographicallyPrecedes($1.key.scalars) }.map(\.value)
    }
}

extension OutlineRun {
    private static func refuse(_ message: String, _ more: [String] = []) -> CommandResult {
        CommandResult(stderr: ["outline edit: \(message)"] + more, exitCode: 2)
    }

    private static func isThere(_ url: URL) -> Bool {
        var info = stat()
        return lstat(url.path, &info) == 0 || errno != ENOENT
    }

    /// Exit codes: 0 written, or nothing to change; 1 a dry run; 2 refused, or a file cannot be read or
    /// written.
    static func edit(directory: String, changes: String, backup: String?, new: Bool, write: Bool, workingDirectory: URL) -> CommandResult {
        let place = ReviseRun.resolve(directory, workingDirectory)
        func file(_ name: String) -> URL { place.appendingPathComponent(name) }
        guard let written = LedgerOrder.read(ReviseRun.resolve(changes, workingDirectory)) else {
            return refuse("cannot read the changes in \(CiteOrder.visible(changes))")
        }
        let names = [Outline.sectionFile, Outline.paragraphFile, Outline.choiceFile]
        var held: [String: LedgerOrder.Snapshot] = [:]
        let old: OutlineEdit.Files, result: OutlineEdit.Files
        do {
            let asked = try OutlineEdit.changes(written.data)
            // Only a new record needs an id that is free, and the approvals are read for that alone.
            let adds = asked.contains { if case .add = $0.action { return true } else { return false } }
            var used: [String] = []
            if new {
                guard (try? FileManager.default.attributesOfItem(atPath: place.path)) != nil else { return refuse("there is no directory \(CiteOrder.visible(directory))") }
                if let there = (names + [Outline.approvalFile]).first(where: { isThere(file($0)) }) {
                    return refuse("--new makes an outline where there is none, and \(there) is there")
                }
                old = OutlineEdit.Files()
            } else {
                // The outline is read as every other command reads it, so that a link or a file that
                // cannot be read stops this one too.
                let outline = try Outline(directory: place)
                if adds { used = try OutlineIDs.used(outline) }
                for name in names { held[name] = LedgerOrder.read(file(name)) }
                guard let sections = held[names[0]], let paragraphs = held[names[1]], (held[names[2]] != nil) == (outline.choices != nil) else {
                    return refuse("the outline changed while it was read; run the command again")
                }
                old = try OutlineEdit.Files(sections: sections.data, paragraphs: paragraphs.data, choices: held[names[2]]?.data)
            }
            result = try OutlineEdit.apply(asked, to: old, used: Set(used.map(JSONKey.init)))
        } catch { return refuse(CiteOrder.visible("\(error)") + "; nothing was written") }

        let findings = OutlineCheck.findings(result.outline)
        guard findings.isEmpty else {
            return refuse("with these changes the outline does not pass outline check; nothing was written. The lines are counted in the files as they would be, not as they are", findings)
        }
        let report = OutlineEdit.report(old, result)
        guard new || !report.isEmpty else { return CommandResult(stdout: ["ok outline edit: nothing to change"], exitCode: 0) }
        guard write else { return CommandResult(stdout: report + ["a dry run: nothing was written"], exitCode: 1) }

        var out = report
        if !new {
            guard let backup else { return refuse("--write needs --backup, a directory outside the outline's for copies of the files as they are") }
            guard let kept = keep(held.mapValues(\.data), in: ReviseRun.resolve(backup, workingDirectory), outside: place) else {
                return refuse("the files as they are could not be copied to \(CiteOrder.visible(backup)), or it is the directory of the outline; nothing was written")
            }
            out.append("the files as they were: \(CiteOrder.visible(kept.path))")
        }
        if let name = changed(names, since: held, in: place) {
            return CommandResult(stdout: out, stderr: ["outline edit: \(name) changed meanwhile; nothing was written: run the command again"], exitCode: 2)
        }
        var done: [String] = []
        for (name, rows) in zip(names, [result.sections, result.paragraphs, result.choices]) {
            let content = OutlineEdit.Files.data(rows)
            do {
                if let was = held[name] {
                    if name == Outline.choiceFile && rows.isEmpty {
                        // The last group is gone, and the file with it, when it is still the one that was read.
                        // A file that held no group stays as it is.
                        guard !old.choices.isEmpty else { continue }
                        guard LedgerOrder.read(file(name)) == was, unlink(file(name).path) == 0 else { throw OutlineEdit.Failure(description: "") }
                    } else if content != was.data { _ = try LedgerOrder.write(content, to: file(name), replacing: was) } else { continue }
                } else if name != Outline.choiceFile || !rows.isEmpty {
                    try content.write(to: file(name), options: .withoutOverwriting)
                } else { continue }
                done.append(name)
            } catch {
                var message = "outline edit: \(name) could not be written, or changed meanwhile; "
                if done.isEmpty { message += "nothing was written" } else {
                    message += "\(done.joined(separator: " and ")) \(done.count == 1 ? "is" : "are") written already"
                    if !new { message += ": take the edit back from the copies" }
                }
                return CommandResult(stdout: out, stderr: [message], exitCode: 2)
            }
        }
        let empty = result.paragraphs.isEmpty ? ["EMPTY: the paragraph file holds no record"] : []
        return CommandResult(stdout: out + empty + ["ok outline edit: written"], exitCode: 0)
    }

    /// The first of the files that is no longer as it was read, one that was not there and is now included.
    static func changed(_ names: [String], since held: [String: LedgerOrder.Snapshot], in place: URL) -> String? {
        names.first { name in
            let url = place.appendingPathComponent(name)
            return held[name].map { LedgerOrder.read(url) != $0 } ?? isThere(url)
        }
    }

    /// Copies of the files in a directory of their own, `before-edit-1` and so on, or nil.
    private static func keep(_ files: [String: Data], in directory: URL, outside place: URL) -> URL? {
        func real(_ url: URL) -> String { url.resolvingSymlinksInPath().standardizedFileURL.path }
        guard real(directory) != real(place) else { return nil }
        for number in 1...9999 {
            let target = directory.appendingPathComponent("before-edit-\(number)")
            if mkdir(target.path, 0o700) != 0 {
                if errno == EEXIST { continue }
                return nil
            }
            do { for (name, data) in files { try data.write(to: target.appendingPathComponent(name), options: .withoutOverwriting) } } catch { return nil }
            return target
        }
        return nil
    }
}
