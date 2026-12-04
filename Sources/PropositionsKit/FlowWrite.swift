import Foundation

/// The operations on files that a write is made of. The command uses `system`; a test replaces
/// one of them to make that step of a write fail, and leaves the others as they are.
struct FlowWriteSteps: Sendable {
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
        link: { from, to in Darwin.link(from, to) == 0 ? 0 : errno },
        rename: { from, to in Darwin.rename(from, to) == 0 },
        remove: { path in Darwin.unlink(path) == 0 },
        prepared: {})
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

    enum Outcome: Equatable {
        /// All three files are in place and nothing else is left.
        case written
        /// No file of the directory has changed. The text says why, ready to print after `not written: `.
        case refused(String)
        /// Files of this write are left in the directory. The text says what happened and names
        /// them, ready to print after `left unfinished: `.
        case unfinished(String)
    }

    /// The permission bits of the regular file at `path`; nil when there is none.
    private static func mode(_ path: String) -> mode_t? {
        var info = stat()
        guard lstat(path, &info) == 0, (info.st_mode & S_IFMT) == S_IFREG else { return nil }
        return info.st_mode & 0o7777
    }

    /// Creates `path`, which must not be there, with `data`. With `mode` the file never has a
    /// permission bit outside it, and ends with exactly those bits. The bytes are given to the
    /// disk before the function returns.
    private static func create(_ path: String, _ data: Data, mode: mode_t?) -> Bool {
        // The system takes the bits of the process mask away from the ones asked for here.
        let descriptor = open(path, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, mode ?? 0o666)
        guard descriptor >= 0 else { return false }
        var done = mode.map { fchmod(descriptor, $0) == 0 } ?? true
        if done {
            done = data.withUnsafeBytes { buffer -> Bool in
                var offset = 0
                while offset < buffer.count {
                    let count = Darwin.write(descriptor, buffer.baseAddress! + offset, buffer.count - offset)
                    if count < 0 {
                        if errno == EINTR { continue }
                        return false
                    }
                    offset += count
                }
                return true
            }
        }
        if done { done = fsync(descriptor) == 0 }
        return close(descriptor) == 0 && done
    }

    /// Puts the three files in place. `read` is the bytes of `FLOW.md` and `SOURCES.md` the
    /// command read, `new` the bytes to put under those names.
    ///
    /// The three new files are first created beside their places under names of their own, and
    /// the `SOURCES.md` that is there is given a second name, so that everything needed to undo
    /// the write is in the directory before a file of the flow is touched. The two files are then
    /// read again. Only then are the mapping file, `SOURCES.md` and `FLOW.md` put in place, in
    /// that order; when one cannot be, what was put before it is undone, `SOURCES.md` by giving
    /// its second name its name back.
    static func write(directory: URL, read: (flow: Data, sources: Data), new: (flow: Data, sources: Data),
                      mappingName: String, mapping: Data, steps: FlowWriteSteps) -> Outcome {
        func path(_ name: String) -> String { directory.appendingPathComponent(name).path }
        let flowFile = FlowDirectory.flowFile, sourcesFile = FlowDirectory.sourcesFile
        let flowPath = path(flowFile), sourcesPath = path(sourcesFile), mappingPath = path(mappingName)
        guard let flowMode = mode(flowPath) else { return .refused("\(flowFile) changed while the command ran") }
        guard let sourcesMode = mode(sourcesPath) else { return .refused("\(sourcesFile) changed while the command ran") }
        // A file its owner may not write to is not replaced by one the owner may write to.
        guard flowMode & S_IWUSR != 0 else { return .refused("\(flowFile) is read-only") }
        guard sourcesMode & S_IWUSR != 0 else { return .refused("\(sourcesFile) is read-only") }

        let tag = UUID().uuidString
        func staged(_ name: String) -> String { path(".\(name)\(FlowDirectory.stagedMark)\(tag)") }
        let newMapping = staged(mappingName), newSources = staged(sourcesFile), newFlow = staged(flowFile)
        let kept = newSources + ".kept"
        // The names this write has made beside the files and has neither removed nor given away.
        var made: [String] = []
        var mappingPlaced = false

        /// Ends a write that did not put all three files in place: removes the names it made, the
        /// ones in `keep` apart, and the mapping file when `removeMapping` says so.
        func end(_ message: String, keep: Set<String> = [], removeMapping: Bool = true) -> Outcome {
            var left: [String] = []
            if mappingPlaced, !(removeMapping && steps.remove(mappingPath)) { left.append(mappingName) }
            for name in made.sorted() where keep.contains(name) || !steps.remove(name) {
                left.append(URL(fileURLWithPath: name).lastPathComponent)
            }
            return left.isEmpty ? .refused(message) : .unfinished(message + "; left in the directory: " + left.joined(separator: ", "))
        }

        // 1. The three new files, each under a name of its own.
        for (name, data, mode) in [(newMapping, mapping, nil), (newSources, new.sources, sourcesMode), (newFlow, new.flow, flowMode)] as [(String, Data, mode_t?)] {
            let created = create(name, data, mode: mode)
            // A file that was created and not filled is removed with the others.
            if created || lstatExists(name) { made.append(name) }
            guard created else { return end("the directory cannot be written to") }
        }
        // 2. A second name for the SOURCES.md that is there: the file itself, not a copy of it.
        guard steps.link(sourcesPath, kept) == 0 else { return end("\(sourcesFile) cannot be kept under a second name in the directory") }
        made.append(kept)
        steps.prepared()
        // 3. The two files are still the ones that were read.
        for (name, url, bytes) in [(flowFile, flowPath, read.flow), (sourcesFile, sourcesPath, read.sources)] {
            guard case let .data(now) = FlowDirectory.file(at: URL(fileURLWithPath: url)), now == bytes else {
                return end("\(name) changed while the command ran")
            }
        }
        // 4. The mapping file, never in the place of a file that is there.
        let placed = steps.link(newMapping, mappingPath)
        guard placed == 0 else { return end(placed == EEXIST ? "\(mappingName) is already there" : "\(mappingName) cannot be written") }
        mappingPlaced = true
        // The file has its name now; the name it was created under goes. When it cannot be
        // removed here, it is removed, or named, when the write ends.
        if steps.remove(newMapping) { made.removeAll { $0 == newMapping } }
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
            return end("\(flowFile) cannot be written and \(sourcesFile) could not be put back", keep: [newFlow, kept], removeMapping: false)
        }
        made.removeAll { $0 == newFlow }
        // 7. The second name and the first name of the mapping file are no longer needed.
        let left = made.sorted().filter { !steps.remove($0) }.map { URL(fileURLWithPath: $0).lastPathComponent }
        // The new names are given to the disk with the files they name.
        let descriptor = open(directory.path, O_RDONLY | O_CLOEXEC)
        if descriptor >= 0 {
            _ = fsync(descriptor)
            close(descriptor)
        }
        return left.isEmpty ? .written : .unfinished("the three files are written; left in the directory: " + left.joined(separator: ", "))
    }

    private static func lstatExists(_ path: String) -> Bool {
        var info = stat()
        return lstat(path, &info) == 0
    }
}
