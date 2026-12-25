import Foundation

/// A `replaced_by` item that names a proposition of another ledger (issue 133, schema v1.9): the
/// passage moved to another document, whose ledger holds the propositions that replace it.
extension ReviseLedger {
    /// One item of a `replaced_by` list: an id of this ledger, written as a string, or a
    /// proposition of another ledger, written `{"ledger": <path>, "id": <id>}` with the path
    /// relative to the directory of the ledger that holds the retirement.
    enum Replacement: Equatable {
        case here(String)
        case there(ledger: String, id: String)

        /// `<id>`, or `<path>#<id>` as `revise retire` takes it.
        var shown: String {
            switch self {
            case .here(let id): return CiteOrder.visible(id)
            case .there(let ledger, let id): return CiteOrder.visible(ledger + "#" + id)
            }
        }

        var json: JSONValue {
            switch self {
            case .here(let id): return .string(id)
            case .there(let ledger, let id):
                return .object([JSONMember(key: "ledger", value: .string(ledger)), JSONMember(key: "id", value: .string(id))])
            }
        }
    }

    /// The item read, or `nil` when it is neither a string nor an object with exactly the keys
    /// `ledger` and `id`, each once, both non-empty strings, the path not absolute.
    static func replacement(_ value: JSONValue) -> Replacement? {
        if let id = value.string { return .here(id) }
        guard case .object(let members) = value, members.count == 2,
              Set(members.map { key($0.key) }) == [key("ledger"), key("id")],
              let ledger = members.first(where: { $0.key == "ledger" })?.value.string,
              let id = members.first(where: { $0.key == "id" })?.value.string,
              !LedgerOrder.stripped(ledger).isEmpty, !ledger.hasPrefix("/"), !LedgerOrder.stripped(id).isEmpty
        else { return nil }
        return .there(ledger: ledger, id: id)
    }

    /// Parses one replacement of `--retire`: `<id>`, or `<path>#<id>` for another ledger (the
    /// last `#` splits them).
    static func replacement(argument: String) throws -> Replacement {
        guard let hash = argument.lastIndex(of: "#") else { return .here(argument) }
        let ledger = String(argument[..<hash]), id = String(argument[argument.index(after: hash)...])
        guard !LedgerOrder.stripped(ledger).isEmpty, !LedgerOrder.stripped(id).isEmpty else {
            throw Revise.Failure(message: "\(CiteOrder.visible(argument)) is not <ledger>#<id>")
        }
        guard !ledger.hasPrefix("/") else {
            throw Revise.Failure(message: "\(CiteOrder.visible(argument)): the ledger is written relative to this ledger's directory")
        }
        return .there(ledger: ledger, id: id)
    }

    /// The other ledgers a ledger's retirements name, each read once.
    final class OtherLedgers {
        /// A ledger past this size is not read: the path may lead to any file.
        static let maximumBytes = 64 * 1024 * 1024
        /// The directory the paths are relative to: that of the ledger, or the one given for a copy.
        let directory: URL
        let itself: Itself
        private var read: [String: Other] = [:]
        /// Those that could be read, by the first path that names each.
        private(set) var ledgers: [(path: String, url: URL, data: Data)] = []

        /// The places that are this ledger itself, by path and by file (device and inode, so that a
        /// hard link counts too).
        struct Itself {
            var places: Set<String> = []
            var files: Set<[UInt64]> = []

            init() {}

            init(_ urls: [URL]) {
                for url in urls {
                    add(url)
                    if let file = OtherLedgers.file(url.resolvingSymlinksInPath()) { files.insert(file) }
                }
            }

            /// Adds the path itself and the place it leads to now.
            mutating func add(_ url: URL) { places.formUnion([OtherLedgers.named(url), OtherLedgers.place(url)]) }

            /// Adds the file `read` came from.
            mutating func add(_ read: LedgerOrder.Snapshot) { files.insert([UInt64(bitPattern: Int64(read.device)), UInt64(read.inode)]) }

            func holds(_ url: URL) -> Bool {
                places.contains(OtherLedgers.named(url)) || places.contains(OtherLedgers.place(url))
                    || OtherLedgers.file(url.resolvingSymlinksInPath()).map(files.contains) == true
            }
        }

        /// Another ledger as it was read: its ids, or why it has none to offer.
        private enum Other {
            case census(live: [[UInt32]: Int], retired: [[UInt32]: Int])
            case unusable(String)

            init(_ data: Data?) {
                guard let data else {
                    self = .unusable("is in a ledger that is not there, is no regular file or cannot be opened")
                    return
                }
                do {
                    let counts = ReviseLedger.census(try ReviseLedger.lines(data, ledger: "that ledger"))
                    self = .census(live: counts.live, retired: counts.retired)
                } catch {
                    let why = (error as? Revise.Failure)?.message ?? "\(error)"
                    self = .unusable("is in a ledger that cannot be parsed (\(why))")
                }
            }
        }

        init(directory: URL, itself: Itself) {
            self.directory = directory
            self.itself = itself
        }

        /// The path itself, not what a link at it leads to; links above it are followed.
        static func named(_ url: URL) -> String { place(url.deletingLastPathComponent()) + "/" + url.lastPathComponent }

        static func place(_ url: URL) -> String { url.resolvingSymlinksInPath().standardizedFileURL.path }

        static func file(_ url: URL) -> [UInt64]? {
            guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
                  let device = (attributes[.systemNumber] as? NSNumber)?.uint64Value,
                  let inode = (attributes[.systemFileNumber] as? NSNumber)?.uint64Value else { return nil }
            return [device, inode]
        }

        /// Why `id` does not name exactly one live proposition of the ledger at `path`, or `nil`.
        func why(_ path: String, _ id: String) -> String? {
            let url = directory.appendingPathComponent(path)
            let place = Self.place(url)
            if itself.holds(url) { return "names this ledger: write the id alone" }
            let size = (try? FileManager.default.attributesOfItem(atPath: url.resolvingSymlinksInPath().path))?[.size] as? NSNumber
            if let size, size.int64Value > Int64(Self.maximumBytes) { return "is in a ledger larger than 64 MiB, which is not read" }
            if read[place] == nil {
                let data = LedgerOrder.read(url)?.data
                if let data { ledgers.append((path, url, data)) }
                read[place] = Other(data)
            }
            switch read[place]! {
            case let .unusable(why): return why
            case let .census(live, retired): return ReviseLedger.state(id, (live, retired))?.message("that ledger")
            }
        }
    }
}
