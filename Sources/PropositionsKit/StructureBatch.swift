import ArgumentParser
import Foundation

/// The sidecars of a long ledger cut into batches for its annotators, and their answers put together: the port
/// of `structure-batch.py` (issue 179). The files and the lines are those of the Python, except for the
/// differences that the specification `paragraph-moves` lists: the first is that the moves alone are refused
/// while the tree is not in place.
struct StructureBatch {
    struct Failure: Error {
        let lines: [String]
        let code: Int32
        init(_ message: String) { lines = ["error: \(message)"]; code = 2 }
        init(refusal lines: [String]) { self.lines = lines; code = 1 }
    }

    struct Unit {
        let id: String
        /// The position of its first proposition.
        let first: Int
    }

    let live: [StructureCheck.Row]
    let positions: [JSONKey: Int]
    let structure: JSONValue
    let records: [JSONValue]
    let paragraphs: [Unit]
    let sections: [Unit]
    let names: (structure: String, discourse: String)

    // MARK: - Reading

    init(ledger: String, structure: String, discourse: String, name: (ledger: String, structure: String, discourse: String)) throws {
        // The rows of the ledger, by the lines Python's `splitlines` gives.
        var live: [StructureCheck.Row] = [], positions: [JSONKey: Int] = [:]
        for (line, value) in try Self.rows(ledger, name.ledger) where !value.has("retired") {
            guard let id = value["id"]?.string else { throw Failure("\(name.ledger) line \(line): the `id` is not a string") }
            live.append(.init(line: line, value: value, position: live.count + 1))
            positions[JSONKey(id)] = live.count
        }
        guard let article = try? JSONValue.parse(PythonText.string(PythonFiles.withLineFeeds(structure))) else { throw Failure("\(name.structure): invalid JSON") }
        let records = try Self.rows(discourse, name.discourse).map(\.value)
        guard records.count == live.count, zip(records, live).allSatisfy({ $0["prop_id"] == $1.id }) else {
            throw Failure("the discourse records do not match the ledger's non-retired propositions (S1)")
        }
        func units(_ key: String) throws -> [Unit] {
            guard let list = article[key]?.array, !list.isEmpty else { throw Failure("\(name.structure): `\(key)` is not a list with an entry") }
            var units: [Unit] = []
            for (index, entry) in list.enumerated() {
                guard let id = entry["id"]?.string else { throw Failure("\(name.structure): \(key)[\(index)] has no `id` that is a string") }
                guard let first = entry["first_prop"] else { throw Failure("structure.json names an unknown proposition or lacks a field: 'first_prop'") }
                guard let position = first.string.flatMap({ positions[JSONKey($0)] }) else {
                    throw Failure("structure.json names an unknown proposition or lacks a field: \(PythonText.repr(first))")
                }
                if units.contains(where: { JSONKey($0.id) == JSONKey(id) }) { throw Failure("\(name.structure): two entries of `\(key)` have the id \(PythonText.repr(.string(id)))") }
                units.append(.init(id: id, first: position))
            }
            guard units[0].first == 1, zip(units, units.dropFirst()).allSatisfy({ $0.first <= $1.first }) else {
                throw Failure("\(key) must start at the first proposition and follow reading order")
            }
            return units
        }
        (self.live, self.positions, self.structure, self.records) = (live, positions, article, records)
        names = (name.structure, name.discourse)
        paragraphs = try units("paragraphs")
        sections = try units("sections")
    }

    private static func rows(_ text: String, _ name: String) throws -> [(line: Int, value: JSONValue)] {
        try PythonText.lines(text).enumerated().compactMap { index, raw in
            let line = PythonText.stripped(raw)
            if line.isEmpty || line.unicodeScalars.starts(with: "//".unicodeScalars) { return nil }
            guard let value = try? JSONValue.parse(line) else { throw Failure("\(name) line \(index + 1): invalid JSON") }
            guard value.isObject else { throw Failure("\(name) line \(index + 1): not a JSON object") }
            return (index + 1, value)
        }
    }

    // MARK: - Whether the tree is in place

    /// Refuses the moves alone when the tree is not in place: it is when no head is `pending` and no rule other
    /// than S9, which is the one on moves and types, finds an error in the sidecars read as a draft. Sidecars of
    /// another version are none that the validator reads, so they are an input that cannot be used.
    func requireTree(ledger: String, discourse: String) throws {
        guard structure["structure_version"]?.string == "2.0" else {
            throw Failure("\(names.structure): structure_version \(PythonText.repr(structure["structure_version"])) is not '2.0'; "
                + "migrate version 1.0 sidecars with migrate-structure-v2.py")
        }
        func bare(_ value: JSONValue, _ keys: [String]) -> JSONValue {
            value.members.map { .object($0.filter { member in !keys.contains(member.key) }) } ?? value
        }
        var found: [String] = []
        for (index, record) in records.enumerated() where record["head"]?.string == "pending" {
            found.append("  #\(index + 1) \(live[index].name): `head` is still `pending`")
        }
        do {
            let rows = try StructureCheck.ledger(ledger)
            let read = try StructureCheck.records(discourse, file: names.discourse, positions: rows.positions)
                .map { StructureCheck.Record(index: $0.index, line: $0.line, data: bare($0.data, ["move"]), position: $0.position) }
            let article = JSONValue.object((structure.members ?? []).map { member in
                guard member.key == "paragraphs", let entries = member.value.array else { return member }
                return JSONMember(key: member.key, value: .array(entries.map { bare($0, ["type"]) }))
            })
            let check = try StructureCheck(ledger: rows, records: read, structure: article, partial: true) {
                throw StructureCheck.Failure(message: "the vocabulary is not read here")
            }
            for (rule, _) in StructureCheck.rules where rule != "S9" {
                found += check.problems(of: rule).filter { $0.severity == .error && !$0.message.hasPrefix("`head: pending`") }.map { "  [\(rule)] \($0.place): \($0.message)" }
            }
        } catch let failure as StructureCheck.Failure {
            throw Failure(failure.message)
        }
        if !found.isEmpty {
            throw Failure(refusal: ["error: the tree is not in place, so the moves are not annotated alone:"] + found
                + ["Nothing was written. Do everything that is missing by one full annotation."])
        }
    }

    // MARK: - Split

    /// The batches, each as the text of its file.
    func batches(maxProps: Int, movesOnly: Bool) throws -> [String] {
        let bounds = paragraphs.map(\.first) + [live.count + 1]
        var batches: [[Int]] = [[]], size = 0
        for index in paragraphs.indices {
            let count = bounds[index + 1] - bounds[index]
            if !batches[batches.count - 1].isEmpty, size + count > maxProps { batches.append([]); size = 0 }
            batches[batches.count - 1].append(index)
            size += count
        }
        let entries = structure["sections"]?.array ?? []
        let sections = JSONValue.array(zip(self.sections, entries).map { unit, entry in
            PythonFiles.object(["id": .string(unit.id), "first": PythonFiles.number(unit.first), "role": entry["role"] ?? .null,
                                "heading": entry["heading"] ?? .null, "parent": entry["parent"] ?? .null])
        })
        return try batches.map { members in
            var propositions: [JSONValue] = []
            for index in members {
                for position in bounds[index]..<max(bounds[index + 1], bounds[index]) {
                    propositions.append(try proposition(position, paragraph: paragraphs[index].id, movesOnly: movesOnly))
                }
            }
            guard let first = propositions.first?["position"], let last = propositions.last?["position"] else {
                throw Failure("structure.json has paragraphs that hold no proposition: \(members.map { paragraphs[$0].id }.joined(separator: ", "))")
            }
            let batch = PythonFiles.object([
                "range": .array([first, last]), "sections": sections,
                "paragraphs": .array(members.map { PythonFiles.object(["id": .string(paragraphs[$0].id), "first": PythonFiles.number(paragraphs[$0].first)]) }),
                "propositions": .array(propositions),
            ])
            return PythonFiles.dumps(batch, indent: 1).joined(separator: "\n") + "\n"
        }
    }

    private func proposition(_ position: Int, paragraph: String, movesOnly: Bool) throws -> JSONValue {
        let row = live[position - 1].value
        let cited: [JSONValue]
        switch row["cites"] {
        case nil, .null: cited = []
        case let .array(items): cited = items
        default: throw Failure("the ledger's line \(live[position - 1].line) has a `cites` that is not a list")
        }
        if cited.contains(where: { $0.isObject || $0.array != nil }) {
            throw Failure("the ledger's line \(live[position - 1].line) has a `cites` that holds a list or an object")
        }
        var members = [
            JSONMember(key: "position", value: PythonFiles.number(position)),
            JSONMember(key: "paragraph", value: .string(paragraph)),
            JSONMember(key: "section", value: .string(sections.last { $0.first <= position }!.id)),
            JSONMember(key: "claim_type", value: row["claim_type"] ?? .null),
            JSONMember(key: "containing_block", value: row["containing_block"] ?? .null),
            JSONMember(key: "text", value: row["text"] ?? .null),
            JSONMember(key: "cites", value: .array(cited.compactMap { $0.string.flatMap { positions[JSONKey($0)] } }.map(PythonFiles.number))),
        ]
        if movesOnly {
            let record = records[position - 1]
            let head = record["head"]?.string.flatMap { positions[JSONKey($0)] }
            members.append(JSONMember(key: "head", value: head.map(PythonFiles.number) ?? .null))
            members.append(JSONMember(key: "relation", value: record["relation"] ?? .null))
        }
        return .object(members)
    }

    // MARK: - Merge

    /// What one batch gave out.
    struct Batch {
        let positions: [Int]
        let paragraphs: [String]
    }

    /// One batch with its answer.
    struct Answer {
        let name: String
        let propositions: [(position: Int, value: JSONValue)]
        let paragraphs: [(id: String, value: JSONValue)]
    }

    static func batch(_ input: JSONValue, inputName: String) throws -> Batch {
        guard let given = input["propositions"]?.array, let units = input["paragraphs"]?.array else { throw Failure("\(inputName): is not a batch of `structure split`") }
        let positions = try given.map { entry -> Int in
            guard case let .number(number)? = entry["position"], let position = Int(number.literal) else { throw Failure("\(inputName): has a proposition without a position") }
            return position
        }
        let ids = try units.map { entry -> String in
            guard let id = entry["id"]?.string else { throw Failure("\(inputName): has a paragraph without an id") }
            return id
        }
        return Batch(positions: positions, paragraphs: ids)
    }

    /// Stops a merge whose batches do not cover the ledger once. It looks at the batches alone, so that one an
    /// earlier split left there is named as that, and not as one whose answer is missing.
    func requireCover(_ batches: [Batch]) throws {
        var times: [Int: Int] = [:]
        for position in batches.flatMap(\.positions) { times[position, default: 0] += 1 }
        let missing = (1...max(live.count, 1)).filter { times[$0] == nil }, twice = times.filter { $0.value > 1 }.keys.sorted()
        let strange = times.keys.filter { $0 < 1 || $0 > live.count }.sorted()
        for (positions, what) in [(strange, "are in a batch and not in the ledger"), (missing, "are in no batch"), (twice, "are in more than one batch, so the directory holds batches of two splits")]
        where !positions.isEmpty {
            throw Failure("the propositions \(positions.map { "#\($0)" }.joined(separator: ", ")) \(what)")
        }
        let given = Set(batches.flatMap(\.paragraphs).map { JSONKey($0) })
        let left = paragraphs.map(\.id).filter { !given.contains(JSONKey($0)) }
        if !left.isEmpty { throw Failure("the paragraphs \(left.map { PythonText.repr(.string($0)) }.joined(separator: ", ")) are in no batch") }
    }

    static func answer(_ batch: Batch, output: JSONValue, name: String) throws -> Answer {
        let positions = batch.positions, ids = batch.paragraphs
        guard output["propositions"]?.isObject == true, output["paragraphs"]?.isObject == true else {
            throw Failure("\(name): needs `propositions` and `paragraphs` objects")
        }
        let props = output["propositions"]!.dictionary, pars = output["paragraphs"]!.dictionary
        let expected = Set(positions.map { JSONKey(String($0)) })
        guard Set(props.keys) == expected else {
            /// The keys as Python prints a sorted list of them.
            func list(_ keys: Set<JSONKey>) -> String {
                PythonText.repr(.array(keys.sorted { $0.scalars.lexicographicallyPrecedes($1.scalars) }
                    .map { .string(PythonText.string($0.scalars.compactMap(Unicode.Scalar.init))) }))
            }
            throw Failure("\(name): answers differ from the batch: missing \(list(expected.subtracting(props.keys))), extra \(list(Set(props.keys).subtracting(expected)))")
        }
        guard Set(pars.keys) == Set(ids.map { JSONKey($0) }) else { throw Failure("\(name): paragraph answers differ from the batch") }
        return Answer(name: name, propositions: positions.map { ($0, props[JSONKey(String($0))]!) }, paragraphs: ids.map { ($0, pars[JSONKey($0)]!) })
    }

    /// The two sidecars with the answers in them: the text of `discourse.jsonl` and of `structure.json`.
    func merged(_ answers: [Answer], movesOnly: Bool) throws -> (discourse: String, structure: String) {
        var records = self.records
        var entries = structure["paragraphs"]?.array ?? []
        for answer in answers {
            for (position, item) in answer.propositions {
                records[position - 1] = try movesOnly
                    ? Self.set(records[position - 1], ["move": .string(Self.text(item, "move", "\(answer.name) #\(position)"))])
                    : tree(records[position - 1], item, "\(answer.name) #\(position)")
            }
            for (id, item) in answer.paragraphs {
                guard let index = paragraphs.firstIndex(where: { JSONKey($0.id) == JSONKey(id) }) else { throw Failure("\(answer.name): the ledger's structure has no paragraph \(PythonText.repr(.string(id)))") }
                entries[index] = try movesOnly
                    ? Self.set(entries[index], ["type": .string(Self.text(item, "type", "\(answer.name) \(id)"))])
                    : paragraph(entries[index], item, "\(answer.name) \(id)")
            }
        }
        return (records.map { Revise.dumps($0) + "\n" }.joined(),
                PythonFiles.dumps(Self.set(structure, ["paragraphs": .array(entries)]), indent: 1).joined(separator: "\n") + "\n")
    }

    /// The object with the given members: each in the place it has there, a new one at the end.
    private static func set(_ value: JSONValue, _ new: KeyValuePairs<String, JSONValue>) -> JSONValue {
        .object(Revise.deduplicated((value.members ?? []) + new.map { JSONMember(key: $0.key, value: $0.value) }))
    }

    private static func removing(_ keys: [String], from value: JSONValue) -> JSONValue {
        .object((value.members ?? []).filter { !keys.contains($0.key) })
    }

    /// An answer that has to be a string with something in it.
    private static func text(_ item: JSONValue, _ key: String, _ place: String) throws -> String {
        guard let text = item[key]?.string, !PythonText.stripped(text).isEmpty else {
            throw Failure("\(place) \(key): \(PythonText.repr(item[key])) is not a non-empty string")
        }
        return text
    }

    /// What an answer gives for `key`; nil when it gives nothing or null.
    private static func given(_ item: JSONValue, _ key: String) -> JSONValue? {
        if case .null? = item[key] { return nil }
        return item[key]
    }

    private func id(_ value: JSONValue?, _ place: String) throws -> JSONValue {
        guard case let .number(number)? = value, let position = Int(number.literal), (1...max(live.count, 1)).contains(position) else {
            throw Failure("\(place): \(PythonText.repr(value)) is not a position in the ledger")
        }
        return live[position - 1].id
    }

    /// An answer about the tree is an object with a `head`: without one, as in an answer about moves, the head
    /// that stands there would be lost.
    private static func requireHead(_ item: JSONValue, _ place: String) throws {
        guard item.isObject else { throw Failure("\(place): the answer is not an object") }
        guard item.has("head") else { throw Failure("\(place): the answer has no head; it is null for a root") }
    }

    private func tree(_ record: JSONValue, _ item: JSONValue, _ place: String) throws -> JSONValue {
        try Self.requireHead(item, place)
        var record = Self.removing(["head", "relation", "also", "note"], from: record)
        if let head = Self.given(item, "head") {
            record = Self.set(record, ["head": try id(head, "\(place) head"), "relation": item["relation"] ?? .null])
        }
        if let also = Self.given(item, "also") {
            guard let list = also.array, list.allSatisfy(\.isObject) else { throw Failure("\(place): `also` is not a list of objects") }
            if !list.isEmpty {
                record = Self.set(record, ["also": .array(try list.map {
                    PythonFiles.object(["to": try id($0["to"], "\(place) also"), "relation": $0["relation"] ?? .null])
                })])
            }
        }
        if let note = Self.given(item, "note") {
            guard let text = note.string else { throw Failure("\(place): `note` is not a string") }
            if !text.unicodeScalars.isEmpty { record = Self.set(record, ["note": note]) }
        }
        return record
    }

    private func paragraph(_ entry: JSONValue, _ item: JSONValue, _ place: String) throws -> JSONValue {
        try Self.requireHead(item, place)
        let entry = Self.removing(["head", "relation"], from: entry)
        guard let head = Self.given(item, "head") else { return entry }
        guard let id = head.string, paragraphs.contains(where: { JSONKey($0.id) == JSONKey(id) }) else {
            throw Failure("\(place): unknown head paragraph \(PythonText.repr(head))")
        }
        return Self.set(entry, ["head": head, "relation": item["relation"] ?? .null])
    }
}

// MARK: - The commands

struct StructureOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "structure",
        abstract: "Annotate the article-structure sidecars of a long ledger in batches.",
        subcommands: [StructureSplitOptions.self, StructureMergeOptions.self])
}

/// The files both commands read.
struct StructureBatchFiles: ParsableArguments {
    @Option(help: "The ledger (main.jsonl).")
    var jsonl: String

    @Option(help: "The staged structure file.")
    var structure: String

    @Option(help: "The staged discourse file.")
    var discourse: String

    @Option(help: "The directory of the batches.")
    var outDir: String

    @Flag(help: "Annotate only the moves of the propositions and the types of the paragraphs; the tree has to be in place, and is left alone.")
    var movesOnly = false

    func read(_ workingDirectory: URL) throws -> StructureBatch {
        func text(_ path: String) throws -> (text: String, name: String) {
            let shown = PythonText.path(path), url = PythonFiles.url(shown, workingDirectory)
            guard PythonFiles.kind(url.path) == .file else { throw StructureBatch.Failure("not found: \(shown)") }
            guard let data = FileManager.default.contents(atPath: url.path), let text = FilesRead.text(data) else {
                throw StructureBatch.Failure("\(shown): cannot be read as UTF-8 text")
            }
            return (text, PythonText.parts(shown).last ?? shown)
        }
        let ledger = try text(jsonl), article = try text(structure), records = try text(discourse)
        let batch = try StructureBatch(ledger: ledger.text, structure: article.text, discourse: records.text, name: (ledger.name, article.name, records.name))
        if movesOnly { try batch.requireTree(ledger: ledger.text, discourse: records.text) }
        return batch
    }

    func directory(_ workingDirectory: URL) -> URL { PythonFiles.url(PythonText.path(outDir), workingDirectory) }

    /// Writes every file beside its place and then puts them all in place, so that one that cannot be written
    /// leaves the others as they were. A link is followed, and a file keeps its permissions.
    static func write(_ files: [(name: String, text: String)], to directory: URL) throws {
        func failure(_ name: String) -> StructureBatch.Failure { StructureBatch.Failure("cannot write \(name) in \(directory.path)") }
        var ready: [(name: String, temporary: String, target: String)] = []
        defer { for file in ready { unlink(file.temporary) } }
        for file in files {
            let target = directory.appendingPathComponent(file.name).resolvingSymlinksInPath().path
            var info = stat()
            let exists = stat(target, &info) == 0
            if exists {
                guard info.st_mode & S_IFMT == S_IFREG, access(target, W_OK) == 0 else { throw failure(file.name) }
            }
            let temporary = target + "." + UUID().uuidString + ".tmp"
            ready.append((name: file.name, temporary: temporary, target: target))
            do { try Data(file.text.utf8).write(to: URL(fileURLWithPath: temporary), options: .withoutOverwriting) }
            catch { throw failure(file.name) }
            if exists {
                guard chmod(temporary, info.st_mode & 0o7777) == 0 else { throw failure(file.name) }
            }
        }
        for file in ready {
            guard rename(file.temporary, file.target) == 0 else { throw failure(file.name) }
        }
    }

    static func result(_ run: () throws -> String) -> CommandResult {
        do { return CommandResult(stdout: [try run()], exitCode: 0) }
        catch let failure as StructureBatch.Failure { return CommandResult(stderr: failure.lines, exitCode: failure.code) }
        catch { return CommandResult(stderr: ["error: \(error)"], exitCode: 2) }
    }
}

struct StructureSplitOptions: ResultCommand {
    static let configuration = CommandConfiguration(
        commandName: "split",
        abstract: "Cut the staged sidecars into input-NN.json files at the ends of paragraphs.",
        discussion: """
            One annotator then holds whole paragraphs, and every head of a sentence stays inside its \
            batch. A batch holds at most --max-props propositions, unless one paragraph is longer. \
            With --moves-only each proposition also has its head, as a position, and its relation.
            With --moves-only the command refuses while the tree is not in place: a head is still \
            pending, or the sidecars, read as a draft, have an error of a rule other than S9 \
            (`propositions validate structure --partial`). It names each such place, and a full \
            annotation does the whole then. Sidecars whose structure_version is not 2.0 are an invalid \
            input.
            Exit codes: 0 the batches are written; 1 the tree is not in place, nothing is written; 2 \
            an input is missing or invalid, or an argument is wrong.
            """)

    @OptionGroup var files: StructureBatchFiles

    @Option(help: "The most propositions in a batch.")
    var maxProps = 60

    func result(workingDirectory: URL) -> CommandResult {
        StructureBatchFiles.result {
            let batch = try files.read(workingDirectory)
            guard maxProps >= 1 else { throw StructureBatch.Failure("--max-props must be at least 1") }
            let texts = try batch.batches(maxProps: maxProps, movesOnly: files.movesOnly), directory = files.directory(workingDirectory)
            do { try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true) }
            catch { throw StructureBatch.Failure("cannot make the directory \(PythonText.path(files.outDir))") }
            try StructureBatchFiles.write(texts.enumerated().map { index, text in ("input-\(index < 9 ? "0" : "")\(index + 1).json", text) }, to: directory)
            return "\(texts.count) batch(es), \(batch.paragraphs.count) paragraphs, \(batch.live.count) propositions: \(PythonText.path(files.outDir))"
        }
    }
}

struct StructureMergeOptions: ResultCommand {
    static let configuration = CommandConfiguration(
        commandName: "merge",
        abstract: "Put the answers output-NN.json into the staged sidecars.",
        discussion: """
            Writes discourse.jsonl and structure.json into --out-dir, with commitments and everything \
            else the staged sidecars hold. An answer is \
            {"propositions": {"<position>": {"head": <position>|null, "relation": <name>|null, \
            "also": [{"to": <position>, "relation": <name>}], "note": <text>}}, \
            "paragraphs": {"<id>": {"head": <paragraph id>|null, "relation": <name>|null}}}, where \
            "also" and "note" are optional; with --moves-only it is \
            {"propositions": {"<position>": {"move": <name>}}, "paragraphs": {"<id>": {"type": <name>}}}, \
            and only `move` and `type` change. Without --moves-only an answer that has no `head` is \
            refused; it is null for a root. The shape of the answers is checked and not the tree: \
            run `propositions validate structure` on the result.
            Nothing is written unless every batch answers all it was given, the batches cover the \
            ledger once and hold every paragraph, and both files can be written.
            Exit codes: 0 the two files are written; 1 the tree is not in place (--moves-only); 2 an \
            input is missing or invalid, an answer is incomplete, or an argument is wrong.
            """)

    @OptionGroup var files: StructureBatchFiles

    func result(workingDirectory: URL) -> CommandResult {
        StructureBatchFiles.result {
            let batch = try files.read(workingDirectory), directory = files.directory(workingDirectory), shown = PythonText.path(files.outDir)
            let inputs = ((try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? [])
                .filter { $0.hasPrefix("input-") && $0.hasSuffix(".json") }
                .sorted { $0.unicodeScalars.lexicographicallyPrecedes($1.unicodeScalars) }
            if inputs.isEmpty { throw StructureBatch.Failure("no input-*.json in \(shown)") }
            func json(_ name: String) throws -> JSONValue {
                let path = directory.appendingPathComponent(name).path
                guard PythonFiles.kind(path) == .file, let data = FileManager.default.contents(atPath: path) else {
                    throw StructureBatch.Failure("not found: \(FilesRead.under(shown, name))")
                }
                guard let text = FilesRead.text(data), let value = try? JSONValue.parse(text) else { throw StructureBatch.Failure("\(name): invalid JSON") }
                return value
            }
            let batches: [StructureBatch.Batch] = try inputs.map { input in try StructureBatch.batch(json(input), inputName: input) }
            try batch.requireCover(batches)
            let answers: [StructureBatch.Answer] = try zip(inputs, batches).map { input, given in
                let output = "output-" + input.dropFirst("input-".count)
                return try StructureBatch.answer(given, output: json(output), name: output)
            }
            let merged = try batch.merged(answers, movesOnly: files.movesOnly)
            try StructureBatchFiles.write([("discourse.jsonl", merged.discourse), ("structure.json", merged.structure)], to: directory)
            return "merged \(inputs.count) batch(es) into \(shown); run `propositions validate structure` on the result"
        }
    }
}
