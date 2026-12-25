import Foundation

/// Files and paths the way the Python tools take them.
enum PythonFiles {
    enum Kind { case file, directory, other }

    static func url(_ path: String, _ workingDirectory: URL) -> URL {
        URL(fileURLWithPath: PythonText.isAbsolute(path) ? path : workingDirectory.path + "/" + path)
    }

    /// What stands at a path, links followed; nil when nothing does, or a link leads nowhere.
    static func kind(_ path: String) -> Kind? {
        var info = stat()
        guard !path.utf8.contains(0), stat(path, &info) == 0 else { return nil }
        switch info.st_mode & S_IFMT {
        case S_IFREG: return .file
        case S_IFDIR: return .directory
        default: return .other
        }
    }
}
