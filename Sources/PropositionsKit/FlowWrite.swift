import Foundation

/// What became of a file a write set out to create.
enum FlowCreated: Sendable {
    /// The file is there, whole, with its permission bits.
    case done
    /// No file was created: the name is taken, or the directory cannot be written to.
    case notCreated
    /// The file was created and is not whole, or does not have its permission bits.
    case unfinished
}

/// The operations on files that a write is made of. The command uses `system`; a test replaces
/// one of them to make that step of a write fail, and leaves the others as they are.
struct FlowWriteSteps: Sendable {
    /// Creates a file under a name that is not taken, with the bytes given and, when a mode is
    /// given, with exactly its permission bits.
    var create: @Sendable (_ path: String, _ data: Data, _ mode: mode_t?) -> FlowCreated
    /// Gives the file at the first path the second path as another name. Returns 0, or the error
    /// number: `EEXIST` when the second path is taken.
    var link: @Sendable (_ from: String, _ to: String) -> Int32
    /// Renames the first path to the second, in the place of a file that is there.
    var rename: @Sendable (_ from: String, _ to: String) -> Bool
    /// Removes a name.
    var remove: @Sendable (_ path: String) -> Bool
    /// Called once, when the new files and the second name of `SOURCES.md` are in the directory
    /// and before the two files are read again.
    var prepared: @Sendable () -> Void

    static let system = FlowWriteSteps(
        create: { path, data, mode in FlowRenumberWrite.create(path, data, mode: mode) },
        link: { from, to in Darwin.link(from, to) == 0 ? 0 : errno },
        rename: { from, to in Darwin.rename(from, to) == 0 },
        // A name that is no longer there is removed.
        remove: { path in Darwin.unlink(path) == 0 || errno == ENOENT },
        prepared: {})
}

/// Writing a renumbering: the id fields and the digits of the version line are replaced, and
/// every other byte of the two files stays. `flow cite-apply` puts its two files in place by the same steps.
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

    enum Outcome: Equatable {
        /// All files are in place and nothing else is left.
        case written
        /// `FLOW.md` and `SOURCES.md` are as they were and nothing of the write is left. The text
        /// says why, ready to print after `not written: `.
        case refused(String)
        /// Files of this write are left in the directory, or `SOURCES.md` is the new file beside
        /// the old `FLOW.md`. The text says what happened and names what is left, ready to print
        /// after `left unfinished: `.
        case unfinished(String)
    }

    /// Creates `path`, which must not be taken, with `data`. With `mode` the file is created with
    /// no permission bit outside it and is given exactly those bits once its bytes are written;
    /// the bits it then has are read back. The bytes are handed to the system to be written
    /// before the function returns; that does not say that they have reached the disk. `sync`
    /// hands an open file to the system and says whether the system took it, and `shut` closes it
    /// and says whether that was done; `put` writes bytes to it as `write(2)` does. A test gives its own.
    static func create(_ path: String, _ data: Data, mode: mode_t?,
                       put: (Int32, UnsafeRawPointer, Int) -> Int = { Darwin.write($0, $1, $2) },
                       sync: (Int32) -> Bool = { fsync($0) == 0 },
                       shut: (Int32) -> Bool = { close($0) == 0 }) -> FlowCreated {
        // The system takes the bits of the process mask away from the ones asked for here.
        let descriptor = open(path, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, mode.map { $0 & 0o777 } ?? 0o666)
        guard descriptor >= 0 else { return .notCreated }
        var done = data.withUnsafeBytes { buffer -> Bool in
            var offset = 0
            while offset < buffer.count {
                let count = put(descriptor, buffer.baseAddress! + offset, buffer.count - offset)
                // A write that takes no byte does not go on: the file is not whole.
                if count <= 0 {
                    if count < 0, errno == EINTR { continue }
                    return false
                }
                offset += count
            }
            return true
        }
        if done, let mode {
            // Set after the bytes: writing can take bits away. Then read back what the file has.
            var info = stat()
            done = fchmod(descriptor, mode) == 0 && fstat(descriptor, &info) == 0 && (info.st_mode & 0o7777) == mode
        }
        // A file the system does not take, or that cannot be closed, is not a file to put in place.
        if done { done = sync(descriptor) }
        return shut(descriptor) && done ? .done : .unfinished
    }

    /// The file a name of the directory leads to, without following a link; nil when there is none.
    private static func identity(_ path: String) -> FlowDirectory.FileIdentity? {
        var info = stat()
        guard lstat(path, &info) == 0 else { return nil }
        return FlowDirectory.FileIdentity(inode: UInt64(info.st_ino), device: Int32(info.st_dev))
    }

    /// Puts the three files in place, or the two files of the flow when there is no mapping file.
    /// `read` is the bytes of `FLOW.md` and `SOURCES.md` the command read, `modes` the permission bits
    /// they had then and `identities` which files they were; `new` is the bytes to put under those names.
    ///
    /// The command takes it that no other program changes the directory while it runs. It looks
    /// for one in two ways only: a name it is about to create and that is taken (first, second and
    /// fourth step), and, in the third step, the two files of the flow. Everywhere else it acts on
    /// names as it finds them.
    ///
    /// The three new files are first created beside their places under names of their own, and
    /// the `SOURCES.md` that is there is given a second name, so that everything needed to undo
    /// the write is in the directory before a file of the flow is touched. The two files are then
    /// read again. Only then are the mapping file, `SOURCES.md` and `FLOW.md` put in place, in
    /// that order; when one cannot be, what was put before it is undone, `SOURCES.md` by giving
    /// its second name its name back.
    static func write(directory: URL, read: (flow: Data, sources: Data), modes: (flow: mode_t, sources: mode_t),
                      identities: (flow: FlowDirectory.FileIdentity, sources: FlowDirectory.FileIdentity),
                      new: (flow: Data, sources: Data), mapping: (name: String, data: Data)?, steps: FlowWriteSteps) -> Outcome {
        func path(_ name: String) -> String { directory.appendingPathComponent(name).path }
        let flowFile = FlowDirectory.flowFile, sourcesFile = FlowDirectory.sourcesFile
        let mappingName = mapping?.name ?? ""
        let flowPath = path(flowFile), sourcesPath = path(sourcesFile), mappingPath = path(mappingName)

        let tag = UUID().uuidString
        func staged(_ name: String) -> String { path(".\(name)\(FlowDirectory.stagedMark)\(tag)") }
        let newMapping = staged(mappingName), newSources = staged(sourcesFile), newFlow = staged(flowFile)
        let kept = newSources + ".kept"
        // The names this write has made beside the files and has neither removed nor given away.
        // Only these names are ever removed, and by name: a name the write could not create
        // because it was taken is not among them.
        var made: [String] = []
        var mappingPlaced = false

        /// Ends a write that did not put all files in place: removes the names it made, the
        /// ones in `keep` apart, and the mapping file when `removeMapping` says so. `replaced`
        /// says that `SOURCES.md` is the new file and could not be given its name back: the write
        /// is then unfinished whatever is left.
        func end(_ message: String, keep: Set<String> = [], removeMapping: Bool = true, replaced: Bool = false) -> Outcome {
            /// Whether a name is in the directory: what is listed as left is what is there. A name
            /// that cannot be looked at is taken to be there.
            func there(_ name: String) -> Bool {
                var info = stat()
                return lstat(name, &info) == 0 || errno != ENOENT
            }
            var left: [String] = []
            if mappingPlaced, removeMapping ? !steps.remove(mappingPath) : there(mappingPath) { left.append(mappingName) }
            for name in made.sorted() where keep.contains(name) ? there(name) : !steps.remove(name) {
                left.append(URL(fileURLWithPath: name).lastPathComponent)
            }
            if left.isEmpty { return replaced ? .unfinished(message) : .refused(message) }
            return .unfinished(message + "; left in the directory: " + left.joined(separator: ", "))
        }

        // 1. The three new files, each under a name of its own. The mapping file takes the
        //    permission bits of SOURCES.md.
        var files: [(String, Data, mode_t?)] = [(newSources, new.sources, modes.sources), (newFlow, new.flow, modes.flow)]
        if let mapping { files.insert((newMapping, mapping.data, modes.sources), at: 0) }
        for (name, data, mode) in files {
            switch steps.create(name, data, mode) {
            case .done: made.append(name)
            case .unfinished:
                made.append(name)
                return end("the directory cannot be written to")
            case .notCreated: return end("the directory cannot be written to")
            }
        }
        // 2. A second name for the SOURCES.md that is there: the file itself, not a copy of it.
        guard steps.link(sourcesPath, kept) == 0 else { return end("\(sourcesFile) cannot be kept under a second name in the directory") }
        made.append(kept)
        steps.prepared()
        // 3. The two files are still the ones that were opened at the start: the very files, with
        //    the same bytes and the same permission bits, and SOURCES.md the file that has the
        //    second name. Each is looked at once, FLOW.md first.
        for (name, file, bytes, mode, identity) in [
            (flowFile, flowPath, read.flow, modes.flow, identities.flow),
            (sourcesFile, sourcesPath, read.sources, modes.sources, identities.sources),
        ] {
            guard let now = FlowDirectory.regular(at: URL(fileURLWithPath: file)).opened,
                  now.identity == identity, now.data == bytes, now.mode == mode else {
                return end("\(name) changed while the command ran")
            }
            if name == sourcesFile, Self.identity(kept) != now.identity {
                return end("\(name) changed while the command ran")
            }
        }
        // 4. The mapping file, never in the place of a file that is there. The step is done when
        //    the name the file was created under is gone.
        if mapping != nil {
            let placed = steps.link(newMapping, mappingPath)
            guard placed == 0 else { return end(placed == EEXIST ? "\(mappingName) is already there" : "\(mappingName) cannot be written") }
            mappingPlaced = true
            guard steps.remove(newMapping) else { return end("\(mappingName) cannot be written") }
            made.removeAll { $0 == newMapping }
        }
        // 5. SOURCES.md.
        guard steps.rename(newSources, sourcesPath) else { return end("\(sourcesFile) cannot be written") }
        made.removeAll { $0 == newSources }
        // 6. FLOW.md. When it cannot be put in place, SOURCES.md gets its name back.
        guard steps.rename(newFlow, flowPath) else {
            if steps.rename(kept, sourcesPath) {
                made.removeAll { $0 == kept }
                return end("\(flowFile) cannot be written; \(sourcesFile) was put back")
            }
            // What is left is what finishes the write by hand, or undoes it.
            return end("\(flowFile) cannot be written and \(sourcesFile) could not be put back", keep: [newFlow, kept], removeMapping: false, replaced: true)
        }
        made.removeAll { $0 == newFlow }
        // 7. The second name is no longer needed.
        let left = made.sorted().filter { !steps.remove($0) }.map { URL(fileURLWithPath: $0).lastPathComponent }
        // The new names are handed to the system with the files they name; an error here changes nothing.
        let descriptor = open(directory.path, O_RDONLY | O_DIRECTORY | O_NONBLOCK | O_CLOEXEC)
        if descriptor >= 0 {
            _ = fsync(descriptor)
            close(descriptor)
        }
        return left.isEmpty ? .written : .unfinished("the \(mapping == nil ? "two" : "three") files are written; left in the directory: " + left.joined(separator: ", "))
    }
}
