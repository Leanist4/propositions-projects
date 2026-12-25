import Foundation

/// The style files and the class a manuscript keeps beside its main file, read only for the
/// environments and the commands they declare (issue 219): `\newtheorem` lines and shorthands for a
/// display are often kept there. A package installed elsewhere is not looked for.
struct LocalDeclarations {
    private static let extensions = [
        "usepackage": "sty", "RequirePackage": "sty", "RequirePackageWithOptions": "sty",
        "documentclass": "cls", "LoadClass": "cls", "LoadClassWithOptions": "cls",
    ]

    /// The code of each file, one that another file reads in before that file.
    private(set) var codes: [[Character]] = []
    private(set) var notes: [String] = []
    private var seen: Set<String> = []
    private let directory: URL

    init(_ manuscript: Audit.Manuscript) {
        directory = manuscript.mainDirectory
        for source in manuscript.sources { follow(source.code.chars) }
    }

    private mutating func follow(_ code: [Character]) {
        for command in LatexText.commands(code) {
            guard let type = LocalDeclarations.extensions[command.name],
                  let group = LatexReading.firstBraced(code, from: command.end) else { continue }
            for name in String(code[group.range]).split(separator: ",") {
                read(name.trimmingCharacters(in: .whitespacesAndNewlines) + "." + type)
            }
        }
    }

    private mutating func read(_ name: String) {
        let url = directory.appendingPathComponent(name).resolvingSymlinksInPath().standardizedFileURL
        var info = stat()
        guard stat(url.path, &info) == 0, info.st_mode & S_IFMT == S_IFREG, seen.insert(url.path).inserted else { return }
        guard let data = FileManager.default.contents(atPath: url.path) else {
            notes.append("[warn] \(CiteOrder.visible(name)) cannot be read; the environments and commands it declares are not known")
            return
        }
        // What is looked for is ASCII, so an old file with accents in another encoding is read too.
        let lines = LatexLine.splitLines(String(decoding: data, as: UTF8.self))
        let code = LatexText.tokenize(Array(lines.joined(separator: "\n"))).code.chars
        follow(code)
        codes.append(code)
    }
}
