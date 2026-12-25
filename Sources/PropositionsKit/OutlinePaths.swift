import Foundation

/// Where an outline is, and what may be read for it: the paths the outline actions work with
/// (issue 282).
///
/// Every path is compared by the name the system gives it (`realpath`), so that a symbolic link, `..`
/// or another spelling of a directory cannot make a place inside the repository look like one outside.
enum OutlinePaths {
    /// Why the work stops: said after `STOP`.
    struct Stop: Error, Equatable, CustomStringConvertible {
        let description: String
        init(_ description: String) { self.description = description }
    }

    // MARK: names

    /// The real path of something that exists, or nil. Only a path written from `/` is taken.
    static func real(_ path: String) -> String? {
        guard path.hasPrefix("/"), !path.utf8.contains(0), let found = realpath(path, nil) else { return nil }
        defer { free(found) }
        return String(validatingUTF8: found)
    }

    /// What `lstat` says is there: the kind of the file itself, not of what a link leads to.
    static func kind(_ path: String) -> mode_t? {
        var info = stat()
        return lstat(path, &info) == 0 ? info.st_mode & S_IFMT : nil
    }

    static func isDirectory(_ path: String) -> Bool { kind(path) == S_IFDIR }
    static func isFile(_ path: String) -> Bool { kind(path) == S_IFREG }

    /// The path below `root`, `""` for `root` itself, or nil when it is not inside. Compared byte by byte.
    static func below(_ path: String, _ root: String) -> String? {
        let base = Array((root == "/" ? "/" : root + "/").utf8), bytes = Array(path.utf8)
        if bytes == Array(root.utf8) { return "" }
        guard bytes.count > base.count, bytes.starts(with: base) else { return nil }
        return String(decoding: bytes[base.count...], as: UTF8.self)
    }

    /// Whether a path below the root is one an outline may name: no `.git` directory in it, and no
    /// character a locator's `file` may not hold.
    static func isAllowed(_ below: String) -> Bool {
        OutlineText.isClean(below) && !("/" + below.lowercased() + "/").contains("/.git/")
    }

    static func joined(_ root: String, _ below: String) -> String { root == "/" ? "/" + below : root + "/" + below }

    // MARK: git

    /// What git prints, and nil when it fails. It runs without the variables that make it answer for
    /// another repository, and with the two settings that keep it from running what a repository names.
    static func git(_ directory: String, _ arguments: [String]) -> Data? {
        let process = Process(), pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["git", "-c", "safe.bareRepository=explicit", "-c", "core.fsmonitor=false", "-C", directory] + arguments
        process.environment = OutlineLocators.environment
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        process.standardInput = FileHandle.nullDevice
        do { try process.run() } catch { return nil }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return process.terminationStatus == 0 ? data : nil
    }

    /// One path that git prints, without its line feed; `""` when it prints none.
    private static func path(_ data: Data?) -> String? {
        guard var bytes = data.map({ Array($0) }) else { return nil }
        if bytes.last == 0x0A { bytes.removeLast() }
        return String(validatingUTF8: bytes.map { CChar(bitPattern: $0) } + [0])
    }

    /// The real path of the repository that holds a directory.
    static func repository(_ directory: String) -> String? {
        path(git(directory, ["rev-parse", "--show-toplevel"])).flatMap(real)
    }

    /// The outermost repository a directory is checked out in, through every level of submodules.
    static func outermost(_ directory: String) throws -> String {
        guard var top = path(git(directory, ["rev-parse", "--show-toplevel"])), !top.isEmpty else {
            throw Stop("git finds no repository for the directory: it does not exist or is in no git repository")
        }
        while true {
            guard let outer = path(git(top, ["rev-parse", "--show-superproject-working-tree"])) else {
                throw Stop("git could not say whether the repository is checked out inside another")
            }
            if outer.isEmpty { break }
            top = outer
        }
        guard let root = real(top) else { throw Stop("the root of the repository cannot be entered") }
        return root
    }

    /// Whether `below` (a directory of the repository at `root`) is a submodule that is not checked out,
    /// or inside one. Nil when git cannot say.
    static func isInSubmodule(_ below: String, _ root: String) -> Bool? {
        guard let entries = git(root, ["ls-files", "-s", "-z"]) else { return nil }
        let wanted = Array(below.utf8)
        return entries.split(separator: 0).contains { entry in
            guard entry.starts(with: Array("160000 ".utf8)), let tab = entry.firstIndex(of: 0x09) else { return false }
            let module = Array(entry[entry.index(after: tab)...])
            return wanted == module || wanted.starts(with: module + [0x2F])
        }
    }

    /// Whether git lists a file (tracks it, or neither tracks nor ignores it) in the repository that
    /// holds it, and the repository at `root` does not ignore it. `path` is a real path.
    static func isListed(_ path: String, root: String) -> Bool {
        let directory = (path as NSString).deletingLastPathComponent
        if git(directory, ["--literal-pathspecs", "ls-files", "--cached", "--others", "--exclude-standard", "--error-unmatch", "--", path]) == nil {
            // A file renamed on the disk in letter case alone, on a file system that does not tell the
            // two apart, is still the file git tracks.
            let swapped = String(decoding: path.utf8.map { byte -> UInt8 in
                (0x41...0x5A).contains(byte) || (0x61...0x7A).contains(byte) ? byte ^ 0x20 : byte
            }, as: UTF8.self)
            guard real(swapped) == path,
                  git(directory, ["ls-files", "--cached", "--error-unmatch", "--", ":(literal,icase)\(path)"]) != nil else { return false }
        }
        return git(root, ["check-ignore", "-q", "--", path]) == nil
    }

    // MARK: the files of a repository

    /// Every regular file under `root` that `wanted` takes by its name, in the order of their paths. No
    /// link is followed; nothing in a `.git` directory, and no path a locator cannot carry, is listed.
    /// With `all`, links and paths no locator can carry are listed too.
    static func files(_ root: String, all: Bool = false, _ wanted: (String) -> Bool) throws -> [String] {
        var found: [String] = []
        func look(_ directory: String) throws {
            guard let stream = opendir(directory) else { throw Stop("the directory \(CiteOrder.visible(directory)) could not be read, so the list is not complete") }
            defer { closedir(stream) }
            var inner: [String] = []
            errno = 0
            while let entry = readdir(stream) {
                let name = withUnsafePointer(to: &entry.pointee.d_name) { raw in
                    raw.withMemoryRebound(to: CChar.self, capacity: MemoryLayout.size(ofValue: entry.pointee.d_name)) { String(validatingUTF8: $0) }
                }
                guard let name, name != ".", name != "..", name.lowercased() != ".git" else { errno = 0; continue }
                let path = joined(directory, name)
                switch kind(path) {
                case S_IFDIR: inner.append(path)
                case S_IFREG: if wanted(name), all || below(path, root).map(OutlineText.isClean) == true { found.append(path) }
                case S_IFLNK: if all, wanted(name) { found.append(path) }
                default: break
                }
                errno = 0
            }
            guard errno == 0 else { throw Stop("the directory \(CiteOrder.visible(directory)) could not be read to its end, so the list is not complete") }
            for path in inner { try look(path) }
        }
        try look(root)
        return found.sorted { $0.unicodeScalars.lexicographicallyPrecedes($1.unicodeScalars) }
    }

    // MARK: the stage directory

    /// Makes a directory for the temporary files of a session, outside the repository.
    static func makeStage(root: String, temporary: String) throws -> String {
        guard let place = real(temporary), isDirectory(place) else { throw Stop("the temporary directory of this machine cannot be entered") }
        guard below(place, root) == nil else { throw Stop("the temporary directory of this machine is inside the repository") }
        var template = Array(joined(place, "outline-XXXXXX").utf8CString)
        guard mkdtemp(&template) != nil else { throw Stop("no stage directory could be made") }
        let stage = String(cString: template)
        try record(root: root, in: stage)
        return stage
    }

    static func record(root: String, in stage: String) throws {
        do { try Data((root + "\n").utf8).write(to: URL(fileURLWithPath: joined(stage, "root.txt"))) } catch {
            throw Stop("the stage directory cannot be written to")
        }
    }

    /// Whether `stage` is a directory this tool, or the commands of the skills, made for `root`.
    static func confirm(stage: String, root: String) throws {
        var info = stat()
        guard real(root) == root, isDirectory(root), real(stage) == stage, below(stage, root) == nil,
              lstat(stage, &info) == 0, info.st_mode & S_IFMT == S_IFDIR, info.st_uid == geteuid(), info.st_mode & 0o7777 == 0o700,
              FileManager.default.contents(atPath: joined(stage, "root.txt")) == Data((root + "\n").utf8) else {
            throw Stop("the root is not written as it was printed, or the stage directory is not the one made for this repository")
        }
    }

    // MARK: the manuscript and the directory of the outline

    /// The real path of a manuscript, or of a file the author points to.
    static func manuscript(_ path: String, root: String) throws -> String {
        guard isFile(path), let file = real(path), let below = below(file, root), !below.isEmpty, isAllowed(below), isListed(file, root: root) else {
            throw Stop("the manuscript is not a regular file of the repository: it is missing, a symbolic link, outside the repository, inside .git, ignored by git, or named with a character that no locator can carry")
        }
        return file
    }

    /// The real path of the directory of the outline, which may not exist yet in a directory that does.
    static func directory(_ path: String, root: String) throws -> String {
        let stop = Stop("the outline directory is not a directory inside the repository and outside .git, or its path holds a character no locator can carry, or an outline file in it is a symbolic link")
        var place = real(path)
        if place == nil {
            let trimmed = "/" + path.split(separator: "/").joined(separator: "/")
            let last = (trimmed as NSString).lastPathComponent
            guard path.hasPrefix("/"), kind(trimmed) == nil, ![".", "..", "/"].contains(last),
                  let above = real((trimmed as NSString).deletingLastPathComponent), isDirectory(above) else { throw stop }
            place = joined(above, last)
        } else if !isDirectory(place!) { throw stop }
        guard let place, let inside = below(place, root), isAllowed(inside),
              !(files + [Outline.approvalFile]).contains(where: { kind(joined(place, $0)) == S_IFLNK }) else { throw stop }
        return place
    }

    /// The files of an outline that hold its content: all but the approvals.
    static let files = [Outline.sectionFile, Outline.paragraphFile, Outline.choiceFile]

    /// The repository that holds the directory of an outline: the root its locators are written from.
    static func root(of place: String, inside outer: String) throws -> String {
        let asked = isDirectory(place) ? place : (place as NSString).deletingLastPathComponent
        guard let root = repository(asked) else { throw Stop("git finds no repository for the outline directory") }
        guard root != "/", below(root, outer) != nil, let below = below(place, root) else {
            throw Stop("the repository of the outline directory is not inside the repository, or does not hold the outline directory")
        }
        guard isInSubmodule(below, root) == false else { throw Stop("the outline directory is inside a submodule that is not checked out") }
        return root
    }

    // MARK: ledgers

    /// Which manuscript the ledger of a `_meta.json` is for, seen from `manuscript`.
    enum Ledger: Equatable {
        case notOne
        case names(file: String?, isMain: Bool?)
        case unknown(file: String?)
    }

    static func ledger(_ meta: String, manuscript: String?, root: String) -> Ledger {
        guard let data = FileManager.default.contents(atPath: meta), let value = try? JSONValue.parse(String(decoding: data, as: UTF8.self)),
              value.isObject else { return .notOne }
        let file = value["source"]?["file"]?.string
        guard let manuscript else { return .names(file: file, isMain: nil) }
        guard let own = repository((meta as NSString).deletingLastPathComponent) else { return .unknown(file: file) }
        guard let file, !file.isEmpty, !OutlineText.hasControl(file) else { return .names(file: file, isMain: false) }
        // Written from the root of the ledger's own repository, or, by some ledgers, from the outermost.
        for base in [own, root] {
            if let named = real(joined(base, file)), isFile(named), below(named, own) != nil { return .names(file: file, isMain: Array(named.utf8) == Array(manuscript.utf8)) }
        }
        return .names(file: file, isMain: false)
    }
}
