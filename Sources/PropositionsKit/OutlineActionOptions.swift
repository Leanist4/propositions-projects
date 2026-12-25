import ArgumentParser
import Foundation

// The arguments of the commands in `OutlineActions` (issue 282). The skills of the outline actions call
// them; every path is given in full, as an earlier command printed it.

struct OutlineBeginOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "begin", abstract: "Find the outermost repository of a directory and make a stage directory outside it.",
        discussion: "Prints ROOT=, STAGE= and an ok line, or a line that begins with STOP. Exit codes: 0 or 2.")
    @Argument(help: "The directory of the manuscript, or the nearest one above it that exists.") var directory: String
}

struct OutlineManuscriptOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "manuscript", abstract: "Say whether a file is one the outline may be written from, and give its real path.",
        discussion: "A regular file of the repository that git lists, and no symbolic link. Prints MAIN=, NAME= (the path from the root) and an ok line, or a line that begins with STOP. Exit codes: 0 or 2.")
    @Argument(help: "The file.") var file: String
    @OptionGroup var places: OutlinePlaces
}

struct OutlineLedgersOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "ledgers", abstract: "List the ledgers of the repository with the manuscript each is for, and the outline files.",
        discussion: "One line for each _meta.json and each outline file, and `ok listed`. Exit codes: 0 or 2.")
    @Option(help: "The root.") var root: String
    @Option(help: "The manuscript's main file, to say which ledgers name it.") var manuscript: String?
}

struct OutlineRootOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "root", abstract: "Take the repository that holds the outline directory as the root, and record it in the stage directory.",
        discussion: "Prints ROOT=, OUTDIR= and an ok line, or a line that begins with STOP. Exit codes: 0 or 2.")
    @Argument(help: "The directory of the outline files, which may not exist yet.") var directory: String
    @OptionGroup var places: OutlinePlaces
    @Option(help: "The manuscript's main file, or the directory where it will be.") var manuscript: String
}

struct OutlineConfirmOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "confirm", abstract: "Say whether the root, the stage directory and the outline directory are still the ones an earlier command printed.",
        discussion: "Prints an ok line, or a line that begins with STOP. Exit codes: 0 or 2.")
    @Argument(help: "The directory of the outline files.") var directory: String
    @OptionGroup var places: OutlinePlaces
    @Flag(help: "Stop also when an outline file is there.") var none = false
}

struct OutlineSourcesOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "sources", abstract: "List the .tex files of the repository that an outline may be derived from.",
        discussion: "One path a line, then a `left out` line for each other .tex file (a link, or a file git ignores), and `ok files listed`. Exit codes: 0 or 2.")
    @Option(help: "The root.") var root: String
}

struct OutlineReferencesOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "references", abstract: "Check that every reference to another outline names a record or a point there.",
        discussion: "Exit codes: 0 every reference resolves; 1 at least one does not; 2 a file cannot be read or an argument is wrong.")
    @Argument(help: "The directory that holds the outline files.") var directory: String
    @Option(help: "The root of the repository.") var root: String
    @Option(help: "The directory with the copies kept for an approval, read in place of the files of the outline.") var copies: String?
}

struct OutlineIDsOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "ids", abstract: "List the ids no new record may take: in use, named by a record, or in an approval.",
        discussion: "One JSON string a line, and `ok ids listed`. Exit codes: 0 or 2.")
    @Argument(help: "The directory that holds the outline files.") var directory: String
}

struct OutlinePlaceOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "place", abstract: "Put the staged section file and paragraph file in the outline directory, where there is no outline yet.",
        discussion: "Makes the directory when it does not exist. Refused when the staged outline does not pass outline check. Exit codes: 0 or 2.")
    @Argument(help: "The directory of the outline files.") var directory: String
    @Option(help: "The stage directory.") var stage: String
}

struct OutlineKeepOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "keep", abstract: "Keep copies of the outline in the stage directory, to show for an approval.",
        discussion: "Writes shown-sections.jsonl, shown-paragraphs.jsonl, shown-choices.jsonl, shown-dir.txt and shown-ids.json, which lists every section. Exit codes: 0 or 2.")
    @Argument(help: "The directory of the outline files.") var directory: String
    @Option(help: "The stage directory.") var stage: String
}

struct OutlineApproveOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "approve", abstract: "Add the author's approval of what was shown to the approvals file.",
        discussion: """
            Reads approval-input.txt in the stage directory: its first line names the sections (a JSON list of ids, or \
            "all-shown"), the rest are the author's words. Refused when the outline is not what `outline keep` \
            kept. The input is removed either way. Exit codes: 0 or 2.
            """)
    @Argument(help: "The directory of the outline files.") var directory: String
    @Option(help: "The stage directory.") var stage: String
}

struct OutlinePlaces: ParsableArguments {
    @Option(help: "The root, as it was printed.") var root: String
    @Option(help: "The stage directory, as it was printed.") var stage: String
}

extension OutlineRun {
    /// The result of one of the commands above, or nil when `command` is another.
    static func action(_ command: any ParsableCommand, workingDirectory: URL) -> CommandResult? {
        switch command {
        case let c as OutlineBeginOptions:
            return OutlineActions.begin(directory: c.directory, temporary: ProcessInfo.processInfo.environment["TMPDIR"].flatMap { $0.isEmpty ? nil : $0 } ?? "/tmp")
        case let c as OutlineManuscriptOptions: return OutlineActions.manuscript(c.file, root: c.places.root, stage: c.places.stage)
        case let c as OutlineLedgersOptions: return OutlineActions.ledgers(root: c.root, manuscript: c.manuscript)
        case let c as OutlineRootOptions:
            return OutlineActions.root(directory: c.directory, root: c.places.root, stage: c.places.stage, manuscript: c.manuscript)
        case let c as OutlineConfirmOptions:
            return OutlineActions.confirm(directory: c.directory, root: c.places.root, stage: c.places.stage, none: c.none)
        case let c as OutlineSourcesOptions: return OutlineActions.sources(root: c.root)
        case let c as OutlinePlaceOptions: return OutlineActions.place(directory: c.directory, from: c.stage)
        case let c as OutlineKeepOptions: return OutlineActions.keep(directory: c.directory, stage: c.stage)
        case let c as OutlineApproveOptions: return OutlineActions.approve(directory: c.directory, stage: c.stage)
        case let c as OutlineIDsOptions:
            let (outline, failure) = read(c.directory, workingDirectory, "ids")
            return outline.map(OutlineActions.ids) ?? failure
        case let c as OutlineReferencesOptions:
            let (outline, failure) = read(c.directory, copies: c.copies, workingDirectory, "references")
            guard let outline else { return failure }
            do {
                guard let root = OutlinePaths.real(ReviseRun.resolve(c.root, workingDirectory).path), OutlinePaths.same(try OutlinePaths.repository(root), root) else {
                    return CommandResult(stderr: ["outline references: \(CiteOrder.visible(c.root)) is not the root of a git repository"], exitCode: 2)
                }
                let own = OutlinePaths.real(ReviseRun.resolve(c.directory, workingDirectory).path) ?? c.directory
                let findings = try OutlineActions.references(outline.paragraphs, directory: own, root: root)
                return CommandResult(stdout: findings.isEmpty ? ["ok references"] : findings, exitCode: findings.isEmpty ? 0 : 1)
            } catch { return CommandResult(stderr: ["outline references: \(error)"], exitCode: 2) }
        default: return nil
        }
    }
}
