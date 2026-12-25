import Foundation

/// The commands of the outline actions that find, list, compare and record (issue 282). Each prints its
/// answer and then an `ok` line; a line that begins with `STOP` says why there is none.
enum OutlineActions {
    private static func answer(_ work: () throws -> [String]) -> CommandResult {
        do { return CommandResult(stdout: try work(), exitCode: 0) } catch let stop as OutlinePaths.Stop {
            return CommandResult(stdout: ["STOP \(stop.description)"], exitCode: 2)
        } catch { return CommandResult(stdout: ["STOP \(CiteOrder.visible("\(error)"))"], exitCode: 2) }
    }

    private static func quoted(_ text: String) -> String { JSONValue.quoted(text) }

    // MARK: paths

    static func begin(directory: String, temporary: String) -> CommandResult {
        answer {
            guard directory.hasPrefix("/") else { throw OutlinePaths.Stop("the directory does not begin with /") }
            try OutlinePaths.checkGit()
            let root = try OutlinePaths.outermost(directory)
            guard root != "/" else { throw OutlinePaths.Stop("a repository whose root is the root of the file system is not supported") }
            let stage = try OutlinePaths.makeStage(root: root, temporary: temporary)
            return ["ROOT=\(root)", "STAGE=\(stage)", "ok the stage directory is outside the repository"]
        }
    }

    static func manuscript(_ path: String, root: String, stage: String) -> CommandResult {
        answer {
            try OutlinePaths.confirm(stage: stage, root: root)
            let file = try OutlinePaths.manuscript(path, root: root)
            return ["MAIN=\(file)", "NAME=\(OutlinePaths.below(file, root)!)", "ok the manuscript is a file of the repository"]
        }
    }

    static func ledgers(root: String, manuscript: String?) -> CommandResult {
        answer {
            guard OutlinePaths.same(OutlinePaths.real(root), root) else { throw OutlinePaths.Stop("the root is not written as it was printed") }
            let main = try manuscript.map { try OutlinePaths.manuscript($0, root: root) }
            var out: [String] = []
            for meta in try OutlinePaths.files(root, { $0 == "_meta.json" }) {
                func line(_ file: String?, _ words: String) -> String { "ledger\t\(quoted(meta))\tfor \(quoted(file ?? "?"))\t\(words)" }
                switch try OutlinePaths.ledger(meta, manuscript: main, root: root) {
                case .notOne: out.append("not one ledger\t\(quoted(meta))")
                case let .unknown(file): out.append(line(file, "could not be compared"))
                case let .names(file, isMain): out.append(line(file, isMain.map { $0 ? "names MAIN" : "names another manuscript, or none" } ?? "there is no manuscript yet"))
                }
            }
            let outlines = try OutlinePaths.files(root) { $0.hasPrefix("outline-") && $0.hasSuffix(".jsonl") }
            return out + outlines.map { "outline file\t\(quoted($0))" } + ["ok listed"]
        }
    }

    static func root(directory: String, root: String, stage: String, manuscript: String) -> CommandResult {
        answer {
            try OutlinePaths.confirm(stage: stage, root: root)
            let place = try OutlinePaths.directory(directory, root: root)
            let own = try OutlinePaths.root(of: place, inside: root)
            guard let main = OutlinePaths.real(manuscript), OutlinePaths.isFile(main) || OutlinePaths.isDirectory(main) else {
                throw OutlinePaths.Stop("the manuscript, or the directory where it will be, is not a file or a directory that can be found")
            }
            guard OutlinePaths.below(main, own) != nil else {
                throw OutlinePaths.Stop("the manuscript, or the directory where it will be, is not in the repository of the outline directory")
            }
            try OutlinePaths.record(root: own, in: stage)
            return ["ROOT=\(own)", "OUTDIR=\(place)", "ok the root is the repository of the outline directory"]
        }
    }

    /// The guard of every call: the three paths are the ones that were printed, and still lead there.
    static func confirm(directory: String, root: String, stage: String, none: Bool) -> CommandResult {
        answer {
            try OutlinePaths.confirm(stage: stage, root: root)
            guard OutlinePaths.same(try OutlinePaths.directory(directory, root: root), directory) else { throw OutlinePaths.Stop("the outline directory is not written as it was printed") }
            guard OutlinePaths.same(try OutlinePaths.root(of: directory, inside: root), root) else {
                throw OutlinePaths.Stop("the root is not the repository that holds the outline directory")
            }
            let there = (OutlinePaths.files + [Outline.approvalFile]).filter { OutlinePaths.kind(OutlinePaths.joined(directory, $0)) != nil }
            if none, !there.isEmpty { throw OutlinePaths.Stop("an outline file exists: \(there.joined(separator: ", "))") }
            return (none ? ["ok no outline files yet"] : []) + ["ok outline directory: \(directory)"]
        }
    }

    static func sources(root: String) -> CommandResult {
        answer {
            guard OutlinePaths.same(OutlinePaths.real(root), root) else { throw OutlinePaths.Stop("the root is not written as it was printed") }
            let all = try OutlinePaths.files(root, all: true) { $0.lowercased().hasSuffix(".tex") }
            // The others are there and are not read: whether an include names one of them says from which
            // directory the manuscript is compiled (issue 89).
            var readable: [String] = [], others: [String] = []
            for path in all {
                let isNamed = OutlinePaths.isFile(path) && OutlinePaths.below(path, root).map(OutlineText.isClean) == true
                if isNamed, try OutlinePaths.isListed(path, root: root) { readable.append(path) } else { others.append("left out\t\(quoted(path))") }
            }
            return readable + others + ["ok files listed"]
        }
    }

    // MARK: references to another outline

    /// Every reference to another outline that does not resolve, with the record that names it.
    static func references(_ paragraphs: [OutlineLine], directory: String, root: String) throws -> [String] {
        var out: [String] = [], known: [JSONKey: Set<JSONKey>?] = [:]
        func ids(_ outline: String) throws -> Set<JSONKey>? {
            guard !outline.hasPrefix("/"), let place = OutlinePaths.real(OutlinePaths.joined(root, outline)), OutlinePaths.isDirectory(place),
                  let below = OutlinePaths.below(place, root), OutlinePaths.isAllowed(below), !OutlinePaths.same(place, directory),
                  OutlinePaths.same(try OutlinePaths.repository(place), root), try OutlinePaths.isInSubmodule(below, root) == false,
                  let own = try OutlinePaths.git(place, ["rev-parse", "--absolute-git-dir"]), try own == OutlinePaths.git(root, ["rev-parse", "--absolute-git-dir"]) else { return nil }
            let file = OutlinePaths.joined(place, Outline.paragraphFile)
            guard OutlinePaths.isFile(file), let data = FileManager.default.contents(atPath: file) else { return nil }
            let records = Outline.lines(of: data).map(\.value)
            guard records.allSatisfy({ $0 != nil }) else { return nil }
            var found = Set<JSONKey>()
            for case let record? in records {
                guard let id = record["id"]?.string, record["section"]?.string != nil, let points = record["points"]?.array else { continue }
                found.insert(JSONKey(id))
                for point in points where point["text"]?.string != nil { if let id = point["id"]?.string { found.insert(JSONKey(id)) } }
            }
            return found
        }
        for line in paragraphs {
            guard let record = line.value, record.isObject else { out.append("line \(line.number): not a JSON object"); continue }
            let owner = record["id"]?.string.map(quoted) ?? "line \(line.number)"
            if record.has("uses"), record["uses"]?.array == nil { out.append("\(owner): uses is not a list") }
            for key in ["from", "replaces"] {
                for _ in (record[key]?.array ?? []).filter({ $0.has("outline") }) { out.append("\(owner): a reference to another outline is in \(key), where only locators go") }
            }
            for entry in record["uses"]?.array ?? [] where entry.nonEmptyString == nil && !entry.has("outline") {
                out.append("\(owner): uses has an entry that is neither an id nor a reference to another outline")
            }
            let named = (record["uses"]?.array ?? []) + (record["points"]?.array ?? []).flatMap { $0["basis"]?.array ?? [] }
            for reference in named where reference.has("outline") {
                if let problem = OutlineCheck.referenceProblem(reference) { out.append("\(owner): \(problem)"); continue }
                guard let outline = reference["outline"]?.string, let id = reference["id"]?.string else { continue }
                let key = JSONKey(outline)
                if known[key] == nil { known[key] = .some(try ids(outline)) }
                if let there = known[key]!, there.contains(JSONKey(id)) { continue }
                out.append(known[key]! == nil
                    ? "\(owner): \(quoted(id)) in \(quoted(outline)): that is not the directory of another outline of this repository that can be read"
                    : "\(owner): \(quoted(id)) is not the id of a record or of a point in the outline at \(quoted(outline))")
            }
        }
        return out
    }

    // MARK: ids and differences

    static func ids(_ outline: Outline) -> CommandResult {
        do { return CommandResult(stdout: try OutlineIDs.used(outline).map(quoted) + ["ok ids listed"], exitCode: 0) } catch {
            return CommandResult(stderr: ["outline ids: \(error)"], exitCode: 2)
        }
    }

    /// What differs from the approved copies: the records, the order, and the sections that are gone or new.
    static func differences(_ outline: Outline) throws -> [String] {
        let reading = try OutlineStatus.Reading(outline)
        func compact(_ value: JSONValue) -> String {
            switch value {
            case let .string(text): return quoted(text)
            case let .array(items): return "[" + items.map(compact).joined(separator: ",") + "]"
            case let .object(members): return "{" + Revise.deduplicated(members).map { quoted($0.key) + ":" + compact($0.value) }.joined(separator: ",") + "}"
            default: return Revise.dumps(value)
            }
        }
        func list(_ ids: [JSONValue]) -> String { compact(.array(ids)) }
        let id = OutlineStatus.Reading.id
        var out: [String] = []
        for section in reading.sections {
            guard let approved = reading.latest(id(section)), !reading.stands(section, approved) else { continue }
            let name = compact(id(section)), records = reading.records(of: section), now = [section] + records, then = [approved.section] + approved.paragraphs
            out += then.filter { !now.contains($0) }.map { "\(name)\tapproved\t\(compact($0))" }
            out += now.filter { !then.contains($0) }.map { "\(name)\tcurrent\t\(compact($0))" }
            if approved.paragraphs.map(id) != records.map(id) { out.append("\(name)\torder\tapproved \(list(approved.paragraphs.map(id))), current \(list(records.map(id)))") }
            let groups = reading.choices(of: records)
            if !OutlineChoices.stand(approved: approved.choices, now: groups) { out.append("\(name)\tchoices\tapproved \(list(approved.choices)), current \(list(groups))") }
        }
        if let whole = reading.whole {
            let then = reading.entries[whole].map { id($0.section) }
            if then != reading.order { out.append("order of sections\tdiffers\tapproved \(list(then)), current \(list(reading.order))") }
            out += reading.order.filter { !then.contains($0) }.map { "added\t\(compact($0))" }
        } else {
            out.append("order of sections\tnever approved\tcurrent \(list(reading.order))")
        }
        for gone in reading.removed {
            if let entry = reading.latest(gone) { out.append("gone\t\(compact(entry.section))\t\(list(entry.paragraphs))") }
        }
        return out + ["ok differences listed"]
    }

    // MARK: writing

    /// Puts the staged files of derive and draft in the directory of the outline.
    static func place(directory: String, from stage: String) -> CommandResult {
        answer {
            let staged: Outline
            do { staged = try Outline(directory: URL(fileURLWithPath: stage)) } catch { throw OutlinePaths.Stop("\(error) in the stage directory") }
            guard staged.approvals == nil, staged.choices == nil, OutlineCheck.findings(staged).isEmpty else {
                throw OutlinePaths.Stop("the staged outline does not pass outline check; nothing was written")
            }
            if let there = (OutlinePaths.files + [Outline.approvalFile]).first(where: { OutlinePaths.kind(OutlinePaths.joined(directory, $0)) != nil }) {
                throw OutlinePaths.Stop("an outline file exists: \(there); nothing was written")
            }
            if !OutlinePaths.isDirectory(directory), mkdir(directory, 0o777) != 0 { throw OutlinePaths.Stop("the outline directory could not be made; nothing was written") }
            var done: [String] = []
            for name in [Outline.sectionFile, Outline.paragraphFile] {
                do {
                    let data = try Data(contentsOf: URL(fileURLWithPath: OutlinePaths.joined(stage, name)))
                    try OutlinePaths.create(data, at: OutlinePaths.joined(directory, name))
                    done.append(name)
                } catch { throw OutlinePaths.Stop("\(name) could not be written; \(done.first.map { "\($0) is there" } ?? "nothing was written")") }
            }
            return ["ok outline files written"]
        }
    }

    /// The names of the copies an approval is shown from.
    static let shown = ["shown-sections.jsonl", "shown-paragraphs.jsonl", "shown-choices.jsonl"]

    private static func contents(_ directory: String, _ name: String) throws -> Data {
        let path = OutlinePaths.joined(directory, name)
        if OutlinePaths.kind(path) == nil, name == Outline.choiceFile { return Data() }
        guard OutlinePaths.isFile(path), let data = FileManager.default.contents(atPath: path) else { throw OutlinePaths.Stop("cannot read \(name)") }
        return data
    }

    /// Keeps the copies an approval is shown from, and lists every section as shown.
    static func keep(directory: String, stage: String) -> CommandResult {
        answer {
            func write(_ data: Data, _ name: String) throws {
                do { try data.write(to: URL(fileURLWithPath: OutlinePaths.joined(stage, name))) } catch { throw OutlinePaths.Stop("\(name) could not be written to the stage directory") }
            }
            for name in ["shown-ids.json", "approval-input.txt"] { unlink(OutlinePaths.joined(stage, name)) }
            let data = try OutlinePaths.files.map { try contents(directory, $0) }
            for (name, bytes) in zip(shown, data) { try write(bytes, name) }
            try write(Data((directory + "\n").utf8), "shown-dir.txt")
            let ids = try Outline.lines(of: data[0]).map { line -> JSONValue in
                guard let id = line.value?["id"], id.string != nil else { throw OutlinePaths.Stop("\(Outline.sectionFile) line \(line.number) is not a record with an id") }
                return id
            }
            try write(Data((Revise.dumps(.array(ids)) + "\n").utf8), "shown-ids.json")
            return ["ok shown copies kept", "ok every section will be shown"]
        }
    }

    /// The approval record for the sections the first line of the input names, with the author's words
    /// from the lines after it, built from the copies that were shown.
    static func record(input: String, shown ids: [JSONValue], outline: Outline, at time: String) throws -> JSONValue {
        let reading = try OutlineStatus.Reading(outline), id = OutlineStatus.Reading.id
        // Split by scalars: a CRLF is one `Character`, and no line feed.
        let lines = input.unicodeScalars.split(separator: "\n", omittingEmptySubsequences: false).map { String($0.last == "\r" ? $0.dropLast() : $0) }
        let first = lines.first.flatMap { try? JSONValue.parse($0) }
        let named = first == .string("all-shown") ? ids : first?.array ?? []
        var words = Substring(lines.dropFirst().joined(separator: "\n"))
        while words.unicodeScalars.last == "\n" { words.unicodeScalars.removeLast() }

        guard reading.orphans.isEmpty else { throw OutlinePaths.Stop("a paragraph record of the copy shown names no section") }
        guard !named.isEmpty, named.allSatisfy({ ids.contains($0) && reading.order.contains($0) }) else {
            throw OutlinePaths.Stop("the ids listed are not ids of sections that were shown")
        }
        let sections = reading.sections.filter { named.contains(id($0)) }
        let paragraphs = sections.flatMap(reading.records(of:)).map(id)
        let groups = reading.choices.filter { group in (group["options"]?.array ?? []).contains { ($0.array ?? []).contains(where: paragraphs.contains) } }
        guard groups.allSatisfy({ group in
            group.has("chosen") || (group["options"]?.array ?? []).allSatisfy { ($0.array ?? []).allSatisfy(paragraphs.contains) }
        }) else { throw OutlinePaths.Stop("a group that waits for a choice has a paragraph in a section that is not among those approved") }
        guard words.unicodeScalars.contains(where: { !$0.properties.isWhitespace }) else { throw OutlinePaths.Stop("the statement is empty") }

        var members = [JSONMember(key: "approved_at", value: .string(time)), JSONMember(key: "statement", value: .string(String(words))),
                       JSONMember(key: "sections", value: .array(sections.map { section in
                           .object([JSONMember(key: "section", value: section), JSONMember(key: "paragraphs", value: .array(reading.records(of: section)))])
                       }))]
        if sections.count == reading.sections.count { members.append(JSONMember(key: "whole", value: .bool(true))) }
        if !groups.isEmpty { members.append(JSONMember(key: "choices", value: .array(groups))) }
        return .object(members)
    }

    /// Now, with the offset from UTC: `2026-11-13T16:30:00+08:00`.
    static func time(_ date: Date, _ zone: TimeZone) -> String {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.calendar = Calendar(identifier: .gregorian)
        format.timeZone = zone
        format.dateFormat = "yyyy-MM-dd'T'HH:mm:ssxxx"
        return format.string(from: date)
    }

    /// Adds the approval record at the end of the approvals file; every line that is there keeps its bytes.
    static func approve(directory: String, stage: String, time: String = OutlineActions.time(Date(), .current)) -> CommandResult {
        let input = OutlinePaths.joined(stage, "approval-input.txt")
        // Used once: words left from one approval cannot serve another.
        defer { unlink(input) }
        return answer {
            func staged(_ name: String) throws -> Data {
                guard let data = FileManager.default.contents(atPath: OutlinePaths.joined(stage, name)) else {
                    throw OutlinePaths.Stop("\(name) is not in the stage directory; nothing was appended")
                }
                return data
            }
            guard try staged("shown-dir.txt") == Data((directory + "\n").utf8) else { throw OutlinePaths.Stop("the outline that was shown is in another directory; nothing was appended") }
            for (name, copy) in zip(OutlinePaths.files, shown) where try contents(directory, name) != staged(copy) {
                throw OutlinePaths.Stop("\(name) changed after it was shown; nothing was appended")
            }
            guard let ids = (try? JSONValue.parse(String(decoding: try staged("shown-ids.json"), as: UTF8.self)))?.array else {
                throw OutlinePaths.Stop("shown-ids.json is not a list of ids; nothing was appended")
            }
            guard let words = String(data: try staged("approval-input.txt"), encoding: .utf8) else { throw OutlinePaths.Stop("the statement is not UTF-8; nothing was appended") }
            let outline: Outline, line: Data
            do { outline = try Outline(shownIn: URL(fileURLWithPath: stage), approvalsOf: URL(fileURLWithPath: directory)) } catch {
                throw OutlinePaths.Stop("the approvals file cannot be read; nothing was appended")
            }
            // Read apart, so that a fault of the approvals file is told from one of the copies.
            do { _ = try OutlineStatus.Reading(Outline(files: [Data(), Data(), FileManager.default.contents(atPath: OutlinePaths.joined(directory, Outline.approvalFile)) ?? Data()])) } catch {
                throw OutlinePaths.Stop("the approvals file holds a line that is not an approval record written as JSON; it was changed by hand, or an append to it failed; nothing was appended")
            }
            do { line = Data((Revise.dumps(try record(input: words, shown: ids, outline: outline, at: time)) + "\n").utf8) } catch {
                throw OutlinePaths.Stop("\(error); nothing was appended")
            }
            let target = URL(fileURLWithPath: OutlinePaths.joined(directory, Outline.approvalFile))
            do {
                if outline.approvals != nil {
                    guard let was = LedgerOrder.read(target) else { throw OutlinePaths.Stop("") }
                    let end = was.data.isEmpty || was.data.last == 0x0A ? Data() : Data([0x0A])
                    _ = try LedgerOrder.write(was.data + end + line, to: target, replacing: was)
                } else { try OutlinePaths.create(line, at: target.path) }
            } catch { throw OutlinePaths.Stop("the approvals file could not be written, or changed meanwhile; nothing was appended") }
            return ["ok approval appended"]
        }
    }
}
