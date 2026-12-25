import Foundation

/// The files of one run of a check. Each is read from the disk once, and whatever reads it again gets the
/// same bytes, so that the digest in a report is that of the bytes that were judged (issue 68).
final class FilesRead {
    private var bytes: [String: Data?] = [:]
    /// Every file that was asked for, in order, also one that could not be read.
    private(set) var asked: [URL] = []

    /// The file's bytes, or nil when it cannot be read.
    func data(_ url: URL) -> Data? {
        let key = url.resolvingSymlinksInPath().standardizedFileURL.path
        if let known = bytes[key] { return known }
        let read = try? Data(contentsOf: url)
        keep(read, url, key)
        return read
    }

    /// The bytes of a file that was read before, nil for one that was not.
    func known(_ url: URL) -> Data? { bytes[url.resolvingSymlinksInPath().standardizedFileURL.path] ?? nil }

    /// Bytes that were read in another way.
    func take(_ data: Data, from url: URL) { keep(data, url, url.resolvingSymlinksInPath().standardizedFileURL.path) }

    private func keep(_ data: Data?, _ url: URL, _ key: String) {
        bytes[key] = .some(data)
        asked.append(url)
    }

    /// The file's text, nil when it is not UTF-8, a byte-order mark kept.
    func text(_ url: URL) -> String? { data(url).flatMap(FilesRead.text) }

    /// The same without the byte-order mark, as `String(contentsOf:encoding:)` gives it.
    func textWithoutMark(_ url: URL) -> String? {
        guard let text = text(url) else { return nil }
        return text.unicodeScalars.first == "\u{FEFF}" ? String(text.unicodeScalars.dropFirst()) : text
    }

    /// The bytes as text, nil when they are not UTF-8, a byte-order mark kept.
    static func text(_ data: Data) -> String? {
        let text = String(decoding: data, as: UTF8.self)
        return text.utf8.elementsEqual(data) ? text : nil
    }

    /// Where the files of an input tree come from: the disk, through this.
    var source: TreeSource {
        var source = TreeSource.disk
        source.read = { self.textWithoutMark($0) }
        return source
    }

    /// The files as a report lists them, each under the name given for it. One that could not be read is not listed.
    func inputs(_ named: [(path: String, url: URL)]) -> [CheckReport.Input] {
        named.compactMap { item in data(item.url).map { CheckReport.Input(path: item.path, bytes: $0) } }
    }

    /// The files of an input tree with the paths a report gives them: that of the main file as the
    /// command was given it, and the others from its directory.
    static func tree(_ order: ReadingOrder, main: URL, given: String) -> [(path: String, url: URL)] {
        let directory = main.resolvingSymlinksInPath().standardizedFileURL.deletingLastPathComponent()
        return order.files.enumerated().map { index, name in
            index == 0 ? (given, main) : (beside(given, name), directory.appendingPathComponent(name))
        }
    }

    /// The path of a file in a directory, whose path is as the command was given it.
    static func under(_ directory: String, _ name: String) -> String { directory.hasSuffix("/") ? directory + name : directory + "/" + name }

    /// The path of a file beside another, whose path is as the command was given it.
    static func beside(_ given: String, _ name: String) -> String {
        guard let slash = given.lastIndex(of: "/") else { return name }
        return given[...slash] + name
    }
}
