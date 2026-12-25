import ArgumentParser
import Foundation

/// The `propositions` command: its arguments, what it prints and its exit code.
///
/// Everything is decided here so that it can be tested without starting a process; the
/// executable prints the result and exits. Wrong arguments exit with 2, as the Python tools
/// of this repository do (swift-argument-parser's own default is 64).
public enum PropositionsCLI {
    public static func run(_ arguments: [String], workingDirectory: URL) -> CommandResult {
        do {
            let command = try Root.parseAsRoot(arguments)
            if let command = command as? any ResultCommand { return command.result(workingDirectory: workingDirectory) }
            if let citeOrder = command as? CiteOrderOptions {
                return CiteOrderRun.run(
                    jsonl: citeOrder.jsonl, tex: citeOrder.tex, discourse: citeOrder.discourse,
                    structure: citeOrder.structure, json: citeOrder.json, report: citeOrder.report.path, workingDirectory: workingDirectory)
            }
            if let overlap = command as? OverlapOptions {
                return OverlapRun.run(jsonl: overlap.jsonl, tex: overlap.tex, report: overlap.report.path, workingDirectory: workingDirectory)
            }
            if let ledgerOrder = command as? LedgerOrderOptions {
                return LedgerOrderRun.run(
                    jsonl: ledgerOrder.jsonl, tex: ledgerOrder.tex, write: ledgerOrder.write,
                    report: ledgerOrder.report.path, workingDirectory: workingDirectory)
            }
            if let paragraphs = command as? ParagraphsOptions {
                return ParagraphsRun.run(
                    jsonl: paragraphs.jsonl, tex: paragraphs.tex, structure: paragraphs.structure,
                    workingDirectory: workingDirectory)
            }
            if let single = command as? SingleSentenceParagraphsOptions {
                return SingleSentenceParagraphsRun.run(
                    tex: single.tex, jsonl: single.jsonl, article: single.article, workingDirectory: workingDirectory)
            }
            if let placement = command as? PlacementOptions {
                return SectionPlacementRun.run(
                    jsonl: placement.jsonl, structure: placement.structure, discourse: placement.discourse,
                    report: placement.report.path, workingDirectory: workingDirectory)
            }
            if let audit = command as? AuditSymbolsOptions {
                return AuditRun.run(.symbols, manuscriptRoot: audit.common.manuscriptRoot, tex: audit.common.tex,
                                    format: audit.common.reportFormat, report: audit.common.report.path, workingDirectory: workingDirectory)
            }
            if let audit = command as? AuditCitationsOptions {
                return AuditRun.run(.citations, manuscriptRoot: audit.common.manuscriptRoot, tex: audit.common.tex,
                                    format: audit.common.reportFormat, report: audit.common.report.path, workingDirectory: workingDirectory)
            }
            if let retire = command as? RetireOptions {
                return ReviseRun.retire(jsonl: retire.jsonl, retirements: retire.retire, since: retire.since,
                                        mechanism: retire.mechanism, match: retire.match, reason: retire.reason,
                                        ref: retire.ref, ledgerDir: retire.ledgerDir, write: retire.write, workingDirectory: workingDirectory)
            }
            if let repoint = command as? RepointOptions {
                return ReviseRun.repoint(jsonl: repoint.jsonl, retirements: repoint.repoint, ledgerDir: repoint.ledgerDir,
                                         write: repoint.write, workingDirectory: workingDirectory)
            }
            if let check = command as? ReviseCheckOptions {
                return ReviseRun.check(jsonl: check.jsonl, ledgerDir: check.ledgerDir, report: check.report.path, workingDirectory: workingDirectory)
            }
            if let redirect = command as? RedirectOptions {
                return ReviseRun.redirect(jsonl: redirect.jsonl, tex: redirect.tex, ledgerDir: redirect.ledgerDir, write: redirect.write,
                                          workingDirectory: workingDirectory)
            }
            if let prepare = command as? WritePrepareOptions {
                return WriteParagraphRun.prepare(jsonl: prepare.jsonl, tex: prepare.tex, structure: prepare.structure,
                                                 discourse: prepare.discourse, stage: prepare.stage, heading: prepare.heading,
                                                 outline: prepare.outline, outlineParagraph: prepare.outlineParagraph,
                                                 rewrite: prepare.rewrite, preview: prepare.preview,
                                                 workingDirectory: workingDirectory)
            }
            if let placeholders = command as? PlaceholdersOptions {
                return PlaceholdersRun.run(tex: placeholders.tex, report: placeholders.report.path, workingDirectory: workingDirectory)
            }
            if let phrasing = command as? PhrasingOptions {
                return PhrasingRun.run(tex: phrasing.tex, article: phrasing.article, workingDirectory: workingDirectory)
            }
            if let check = command as? WriteCheckOptions {
                return WriteParagraphRun.check(stage: check.stage, workingDirectory: workingDirectory)
            }
            if let commit = command as? WriteCommitOptions {
                return WriteParagraphRun.commit(stage: commit.stage, workingDirectory: workingDirectory)
            }
            if let relocate = command as? RelocateOptions {
                return RelocateRun.run(jsonl: relocate.jsonl, tex: relocate.tex, write: relocate.write,
                                       workingDirectory: workingDirectory)
            }
            if let check = command as? OutlineCheckOptions {
                return OutlineRun.check(directory: check.directory, copies: check.copies, workingDirectory: workingDirectory)
            }
            if let length = command as? OutlineLengthOptions {
                return OutlineLengthRun.run(directory: length.directory, jsonl: length.jsonl, tex: length.tex, written: length.written, workingDirectory: workingDirectory)
            }
            if let trace = command as? OutlineTraceOptions {
                return OutlineTraceRun.run(directory: trace.directory, jsonl: trace.jsonl, workingDirectory: workingDirectory)
            }
            if let status = command as? OutlineStatusOptions {
                return OutlineRun.status(directory: status.directory, differences: status.differences, workingDirectory: workingDirectory)
            }
            if let check = command as? FlowCheckOptions {
                return FlowRun.format(directory: check.directory, workingDirectory: workingDirectory)
            }
            if let show = command as? OutlineShowOptions {
                return OutlineRun.show(directory: show.directory, copies: show.copies, sections: show.sections, out: show.out,
                                       workingDirectory: workingDirectory)
            }
            if let reorder = command as? OutlineReorderOptions {
                return OutlineRun.reorder(directory: reorder.directory, order: reorder.order, write: reorder.write,
                                          workingDirectory: workingDirectory)
            }
            if let result = OutlineRun.action(command, workingDirectory: workingDirectory) { return result }
            if let edit = command as? OutlineEditOptions {
                return OutlineRun.edit(directory: edit.directory, changes: edit.changes, backup: edit.backup, new: edit.new, write: edit.write,
                                       workingDirectory: workingDirectory)
            }
            if let locators = command as? OutlineLocatorsOptions {
                return OutlineRun.locators(
                    directory: locators.directory, copies: locators.copies, root: locators.root, list: locators.list, workingDirectory: workingDirectory)
            }
            if let renumber = command as? FlowRenumberOptions {
                return FlowRun.renumber(directory: renumber.directory, write: renumber.write, all: renumber.all, workingDirectory: workingDirectory)
            }
            if let check = command as? FlowRenumberCheckOptions {
                return FlowRun.check(directory: check.directory, workingDirectory: workingDirectory)
            }
            if let markers = command as? FlowMarkersOptions {
                return FlowRun.markers(directory: markers.directory, tex: markers.tex, ideas: markers.ideas, workingDirectory: workingDirectory)
            }
            if let id = command as? FlowIDOptions {
                return FlowRun.id(directory: id.directory, id: id.id, fromVersion: id.fromVersion, workingDirectory: workingDirectory)
            }
            if let split = command as? FlowCiteSplitOptions {
                return FlowRun.citeSplit(directory: split.directory, out: split.out, workingDirectory: workingDirectory)
            }
            if let works = command as? FlowCiteWorksOptions {
                return FlowRun.citeWorks(library: works.library, bib: works.bib, fulltext: works.fulltext, out: works.out, workingDirectory: workingDirectory)
            }
            if let quotes = command as? FlowCiteQuotesOptions {
                return FlowRun.citeQuotes(directory: quotes.directory, works: quotes.works, fulltext: quotes.fulltext, answers: quotes.answers,
                                          sections: quotes.section, out: quotes.out, workingDirectory: workingDirectory)
            }
            if let apply = command as? FlowCiteApplyOptions {
                return FlowRun.citeApply(directory: apply.directory, results: apply.results, decisions: apply.decisions, entry: apply.entry,
                                         write: apply.write, workingDirectory: workingDirectory)
            }
            if let report = command as? FlowCiteReportOptions {
                return FlowRun.citeReport(results: report.results, workingDirectory: workingDirectory)
            }
            // No subcommand, or help was asked for (the parser hands back its help command for
            // `--help`, `-h` and `help`): print the help of the command that was named.
            return CommandResult(stdout: lines(help(for: arguments)), exitCode: 0)
        } catch {
            let message = lines(Root.fullMessage(for: error))
            let code = Root.exitCode(for: error)
            if code == .success { return CommandResult(stdout: message, exitCode: 0) }  // --help, --version
            return CommandResult(stderr: message, exitCode: code == .validationFailure ? 2 : code.rawValue)
        }
    }

    /// The help of the command that the arguments name. The command is looked up in the tree the
    /// parser itself reads (`subcommands`), so a new command needs no entry here (issue 230).
    private static func help(for arguments: [String]) -> String {
        // The command is named by the first words, not by any argument that happens to read
        // like one: a directory can be called `status`.
        let words = (arguments.first == "help" ? arguments.dropFirst() : arguments[...]).prefix { !$0.hasPrefix("-") }
        var command: any ParsableCommand.Type = Root.self
        for word in words {
            guard let next = command.configuration.subcommands.first(where: { $0.configuration.commandName == word }) else { break }
            command = next
        }
        return Root.helpMessage(for: command)
    }

    private static func lines(_ text: String) -> [String] {
        text.isEmpty ? [] : text.components(separatedBy: "\n")
    }
}

/// A command that says itself what to run, so that adding one changes only its own file and the list of
/// subcommands of its group.
protocol ResultCommand: ParsableCommand {
    func result(workingDirectory: URL) -> CommandResult
}

struct Root: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "propositions",
        abstract: "Mechanical checks for a propositions ledger.",
        version: PropositionsVersion.current,
        subcommands: [CiteOrderOptions.self, LedgerOrderOptions.self, OverlapOptions.self, ComparisonGroupsOptions.self, LocationsOptions.self, ParagraphsOptions.self, SingleSentenceParagraphsOptions.self, PlacementOptions.self, AuditOptions.self, ReviseOptions.self, WriteOptions.self, OutlineOptions.self, PhrasingOptions.self, PlaceholdersOptions.self, FlowOptions.self, ValidateOptions.self, StructureOptions.self, RecordsOptions.self, ObligationsOptions.self])
}

struct CiteOrderOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "cite-order",
        abstract: "Warn about every citation of a proposition that comes later in reading order.",
        discussion: """
            Reading order is taken from each proposition's location and the manuscript's \\input \
            tree, never from the order of the ledger's lines. Warnings do not fail the command. With \
            --discourse, a citation made by a sentence that opens a plan or an announcement is \
            counted apart and is no warning. So is a citation made in the abstract, the section that \
            the structure file gives the role abstract. Without that file, or when its section list \
            cannot be used, which standard error then says, the abstract is judged like any other \
            section.
            Exit codes: 0 no warning, or warnings only; 1 something could not be read, so the \
            check is incomplete; 2 a file is missing, the input tree cannot be read, or an \
            argument is wrong.
            """)

    @Option(help: "The ledger.")
    var jsonl = CiteOrderRun.defaultLedger

    @Option(help: "The manuscript's main file.")
    var tex = CiteOrderRun.defaultMainFile

    @Option(help: "The discourse sidecar, for the sentences that announce what comes later.")
    var discourse: String?

    @Option(help: "The structure file (default: structure.json in the ledger's directory, when it is there).")
    var structure: String?

    @Flag(help: "Print one JSON object instead of lines.")
    var json = false

    @OptionGroup var report: ReportFileOption
}

struct PlacementOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "placement",
        abstract: "Warn about a hypothesis opened in a discussion and an interpretation in a method section.",
        discussion: """
            placement:hypothesis is a live proposition of a section with the role discussion whose \
            discourse record opens a commitment of the kind hypothesis. placement:interpretation \
            is a live proposition of a section with the role method whose claim_type is \
            interpretation. Only the empirical profile has that claim type: in a ledger with the \
            default profile the propositions of method sections are listed as not checked, and \
            have to be read; their ids are listed. Warnings do not fail the command.
            _meta.json is read from the ledger's directory.
            Exit codes: 0 no warning, or warnings only; 1 something could not be read, so the \
            check is incomplete; 2 the ledger or the section list cannot be read, or an argument \
            is wrong.
            """)

    @Option(help: "The ledger.")
    var jsonl = CiteOrderRun.defaultLedger

    @Option(help: "The structure file (default: structure.json in the ledger's directory).")
    var structure: String?

    @Option(help: "The discourse file (default: discourse.jsonl in the ledger's directory).")
    var discourse: String?

    @OptionGroup var report: ReportFileOption
}

struct OverlapOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "overlap",
        abstract: "Report two live propositions whose text takes the same words of the manuscript.",
        discussion: """
            Each text is looked for as written, or with runs of white space read as one space, in every \
            file of the main file's input tree. A text that stands in several places is placed by its \
            location; one that this does not settle, and one that is not there as written, is named in \
            a warning and not compared. The text of a footnote may stand beside a text that holds the \
            footnote whole.
            Exit codes: 0 no overlap; 1 an overlap; 2 a file cannot be read, or a line of the ledger is wrong.
            """)

    @Option(help: "The ledger.")
    var jsonl: String

    @Option(help: "The manuscript's main file.")
    var tex: String

    @OptionGroup var report: ReportFileOption
}

struct LedgerOrderOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "ledger-order",
        abstract: "Say whether a ledger's lines are in reading order, and put them in it.",
        discussion: """
            A dry run unless --write is given. Lines are moved, never edited. A retired \
            proposition, a comment and an empty line stay behind the proposition they followed. \
            Propositions that start on the same line keep their order and are reported.
            Without --tex the order is that of the first line of each location, and a location \
            that names another file is refused. With --tex the order is the manuscript's reading \
            order through its \\input tree, so a manuscript of several files can be ordered.
            Exit codes: 0 in reading order, or written; 1 a dry run in which lines would move; \
            2 a file cannot be read, a line is not JSON, a location cannot be used, or an \
            argument is wrong.
            """)

    @Option(help: "The ledger.")
    var jsonl: String

    @Option(help: "The manuscript's main file. Needed for a manuscript of several files.")
    var tex: String?

    @Flag(help: "Rewrite the ledger.")
    var write = false

    @OptionGroup var report: ReportFileOption

    func validate() throws {
        guard write, report.path != nil else { return }
        throw ValidationError("--report is of a dry run; with --write the ledger it names would be another one afterwards")
    }
}

struct ParagraphsOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "paragraphs",
        abstract: "Propose the paragraph plan of a structure sidecar from the TeX source.",
        discussion: """
            Each run of non-blank lines of a file is a paragraph. A proposition belongs to the \
            paragraph that holds the first line of its location; paragraphs without a proposition \
            are skipped. With --structure, a proposition that a section starts with starts a \
            paragraph. A location may name any file of the main file's \\input tree; a paragraph \
            does not run from one file into another. Propositions are taken in the ledger's \
            order. Prints the `paragraphs` list as JSON.
            Exit codes: 0 the list was printed; 2 an input cannot be read, a location cannot be \
            used, or an argument is wrong.
            """)

    @Option(help: "The ledger.")
    var jsonl: String

    @Option(help: "The manuscript's main file.")
    var tex: String

    @Option(help: "A structure sidecar whose sections the paragraphs must not cross.")
    var structure: String?
}

struct SingleSentenceParagraphsOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "single-sentence-paragraphs",
        abstract: "List the body paragraphs of a manuscript that hold one sentence.",
        discussion: """
            Reads every file of the main file's \\input tree and prints, for each such paragraph, its \
            file, its line, how the sentences were counted and its text. It only reports. Four \
            cases are not listed: the statement of a theorem-like environment, an item of a list, \
            the caption of a figure or a table, and a sentence with a display and more text after it.
            With --jsonl, a paragraph whose text the live propositions hold is counted from them \
            ([ledger]), whatever their locations say; when they give one sentence and the \
            punctuation inside a proposition gives more, the paragraph is named on a line of its \
            own and not listed. Every other paragraph is counted from the TeX, which is an \
            estimate ([estimate]).
            A style file or a class that \\usepackage or \\documentclass names and that stands beside \
            the main file is read for the environments and commands it declares. A package that is \
            installed elsewhere is not: a theorem-like environment that it declares under an \
            uncommon name is read as text.
            With --article, "single_sentence_paragraphs": false in article.json turns the check off.
            Exit codes: 0 the paragraphs were listed, or there are none, or the check is off; 2 a \
            file cannot be read, the ledger or article.json is not in its format, or an argument is \
            wrong.
            """)

    @Option(help: "The manuscript's main file.")
    var tex: String

    @Option(help: "The ledger. Without it every count is an estimate from the TeX.")
    var jsonl: String?

    @Option(help: "The article file, article.json.")
    var article: String?
}

struct PhrasingOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "phrasing",
        abstract: "List where a manuscript holds a banned phrasing of article.json.",
        discussion: """
            Compares every file of the main file's input tree with the banned list of article.json. \
            Letter case does not count, a run of white space (a line break included) is one space, \
            a comment is not compared, and a phrasing does not run across an empty line. The \
            comparison is literal.
            Exit codes: 0 no occurrence; 1 an occurrence; 2 a file cannot be read, or article.json \
            is not in the format.
            """)

    @Option(help: "The manuscript's main file.")
    var tex: String

    @Option(help: "The article file, article.json.")
    var article: String
}

struct PlaceholdersOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "placeholders",
        abstract: "List every {PENDING: …} that a manuscript still holds.",
        discussion: """
            Reads every file of the main file's input tree. Only what is surely a comment does not \
            count, and each placeholder in one is listed as not counted. A placeholder can run over \
            a line break, not over an empty line.
            Exit codes: 0 no placeholder; 1 a placeholder, or a command that names a file which is \
            not read (\\input without a brace, \\InputIfFileExists, \\subimport, \\subfile, \
            \\import); 2 the input tree cannot be read.
            """)

    @Option(help: "The manuscript's main file.")
    var tex: String

    @OptionGroup var report: ReportFileOption
}

struct WriteOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "write",
        abstract: "Write one new paragraph into a draft, with its propositions and records, behind one confirmation.",
        subcommands: [WritePrepareOptions.self, WriteCheckOptions.self, WriteCommitOptions.self])
}

struct WritePrepareOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "prepare",
        abstract: "Copy the manuscript, the ledger and its sidecars into a staging directory, and say where the paragraph goes.",
        discussion: """
            The paragraph goes after the paragraph that holds the start of the last live \
            proposition in reading order; when the ledger has none, after the last line of text \
            before \\end{document} in the main file. The staging directory has to be empty or new; \
            it gets the input tree under manuscript/, the ledger, _meta.json and the sidecars under \
            ledger/, and write.json, which records the originals and their hashes.
            With --outline and --outline-paragraph, the outline has to pass outline check and the \
            paragraph record's section has to stand as approved; the outline's files are copied \
            under outline/ and may not change, and commit appends a record to \
            outline-trace.jsonl in the outline directory.
            With --rewrite and --outline, the whole outline has to stand as approved; every file of \
            the input tree may change, the ledger keeps every proposition (only location and cites \
            may change, and retired may be added), and the staging directory has to hold \
            outline-map.jsonl, one line per paragraph record written, which commit copies into \
            outline-trace.jsonl. With --preview too, the outline only has to pass outline check: \
            the copies are for reading, check lists the propositions whose text is not in them, and \
            commit refuses them.
            An article.json in the outline directory (else beside the ledger) is copied as an input: \
            its banned phrasings are compared with the new text, and with destinations the main \
            file and ledger given have to be the document of the section's part.
            Exit codes: 0 staged; 2 a file cannot be read, the staging directory is not empty, \
            the paragraph has nowhere to go, or the outline record cannot be written from.
            """)

    @Option(help: "The ledger.")
    var jsonl: String

    @Option(help: "The manuscript's main file.")
    var tex: String

    @Option(help: "The structure sidecar, structure.json.")
    var structure: String

    @Option(help: "The discourse sidecar, discourse.jsonl.")
    var discourse: String

    @Option(help: "The staging directory, empty or new.")
    var stage: String

    @Flag(help: "Allow one line of a section heading before the paragraph.")
    var heading = false

    @Option(help: "The outline directory, when the paragraph is written from an outline record.")
    var outline: String?

    @Option(name: .customLong("outline-paragraph"), help: "The id of the outline's paragraph record the paragraph is written from.")
    var outlineParagraph: String?

    @Flag(help: "Rewrite the whole manuscript from the outline given with --outline, which has to stand as approved as a whole.")
    var rewrite = false

    @Flag(help: "With --rewrite: copies for the author to read before the outline is approved. commit refuses them.")
    var preview = false
}

struct OutlineTraceOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "trace",
        abstract: "List which outline record each written paragraph came from, and check the records.",
        discussion: """
            Reads outline-trace.jsonl in the outline directory, which write commit appends to. Each \
            record has to name a paragraph record of the outline and a live proposition of the ledger, \
            and no proposition may be recorded twice.
            Exit codes: 0 every record holds; 1 a record does not; 2 a file cannot be read.
            """)

    @Argument(help: "The directory that holds the outline files.")
    var directory: String

    @Option(help: "The ledger.")
    var jsonl: String
}

struct WriteCheckOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "check",
        abstract: "Say whether the staged copies differ from the files only as one new paragraph does.",
        discussion: """
            The staged manuscript file has to be the file with a paragraph added where prepare \
            said, set off by blank lines, and nothing else changed; the staged ledger and discourse \
            sidecar the files with lines added at their ends. Counts the lines that hold \
            {PENDING: …}. The validators are run on the copies by the skill, not by this command. \
            For a preview of a rewrite it lists the live propositions whose text is not in it.
            Exit codes: 0 the copies are a new paragraph; 1 they are not; 2 the staging directory \
            cannot be read.
            """)

    @Option(help: "The staging directory prepare made.")
    var stage: String
}

struct WriteCommitOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "commit",
        abstract: "Write the staged manuscript file, ledger and sidecars.",
        discussion: """
            Writes only when check passes and every original is as prepare found it, after keeping \
            a copy of each under backup/ in the staging directory. Writes the manuscript file, the \
            ledger, the discourse sidecar and the structure sidecar, in that order; a failure stops \
            and names the files already written.
            Exit codes: 0 written; 2 refused or failed.
            """)

    @Option(help: "The staging directory prepare made.")
    var stage: String
}

struct ReviseOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "revise",
        abstract: "Bring a ledger up to a revised manuscript.",
        subcommands: [RelocateOptions.self, RetireOptions.self, RepointOptions.self, ReviseCheckOptions.self, RedirectOptions.self])
}

struct RelocateOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "relocate",
        abstract: "Find each proposition's text in the revised manuscript, and write where it now stands.",
        discussion: """
            A dry run unless --write is given. Each proposition that is not retired is looked for in \
            every file of the main file's \\input tree, as written, then with runs of white space \
            read as one. A line that is all comment may stand between two lines of the text, which \
            leaves it out; a text that holds it is found too. A proposition is in place, moved (a \
            new location), rewrapped (a new text, with other line breaks or without its comment \
            lines, and a new location), ambiguous (in several places outside the file its \
            location names) or missing. Only moved and rewrapped lines are written again.
            Exit codes: 0 every proposition in place, or written with nothing left; 1 something \
            would change, or a proposition is ambiguous or missing; 2 a file cannot be read, a \
            line is not JSON, a proposition has no text, or an argument is wrong.
            """)

    @Option(help: "The ledger.")
    var jsonl: String

    @Option(help: "The manuscript's main file.")
    var tex: String

    @Flag(help: "Write the new locations and texts.")
    var write = false
}

struct RetireOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "retire",
        abstract: "Mark propositions retired, each with the propositions that replace it.",
        discussion: """
            A dry run unless --write is given. Each --retire names a proposition, and after `=` the \
            ids that replace it, separated by commas; none means it was deleted. It gets a retired \
            block with since, mechanism, match, reason, ref when given, and replaced_by (schema \
            v1.8). A replacement in another ledger, after the passage moved to another \
            document, is written <ledger>#<id>, the path relative to this ledger's directory, and \
            recorded as {"ledger", "id"} (schema v1.9). Every id has to name one live proposition, \
            of this ledger or of the one named; nothing is written otherwise.
            Exit codes: 0 written, or nothing to change; 1 a dry run; 2 an argument is wrong, an \
            id names no live proposition, or the ledger cannot be read.
            """)

    @Option(help: "The ledger.")
    var jsonl: String

    @Option(help: "<id> or <id>=<new id>,<new id>; a new id in another ledger is <ledger>#<id>. Repeat for each proposition.")
    var retire: [String] = []

    @Option(help: "The directory a <ledger>#<id> path is relative to, when --jsonl is a copy with the original's file name (default: the ledger's own).")
    var ledgerDir: String?

    @Option(help: "The date the passage left the paper, YYYY-MM-DD.")
    var since: String

    @Option(help: "comment_env, line_comment or removed.")
    var mechanism = "removed"

    @Option(help: "exact or by_reading.")
    var match = "exact"

    @Option(help: "One line on why.")
    var reason: String

    @Option(help: "The issue or commit that retired it.")
    var ref: String?

    @Flag(help: "Write the ledger.")
    var write = false
}

struct RepointOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "repoint",
        abstract: "Change what replaces a proposition that is retired already.",
        discussion: """
            A dry run unless --write is given. Only replaced_by changes; the date, the reason and the \
            rest of the retirement stay. For a replacement that is no longer live, in this ledger or \
            in another one, which `revise check` reports. The bare id says the passage was deleted.
            Exit codes: 0 written, or nothing to change; 1 a dry run that would change the ledger; 2 \
            an argument is wrong, an id names no retired proposition, a replacement is not a live \
            proposition, or the ledger cannot be read.
            """)

    @Option(help: "The ledger.")
    var jsonl: String

    @Option(help: "<id> or <id>=<new id>,<new id>; a new id in another ledger is <ledger>#<id>. Repeat for each proposition.")
    var repoint: [String] = []

    @Option(help: "The directory a <ledger>#<id> path is relative to, when --jsonl is a copy with the original's file name (default: the ledger's own).")
    var ledgerDir: String?

    @Flag(help: "Write the ledger.")
    var write = false
}

struct ReviseCheckOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "check",
        abstract: "Check that every replaced_by names live propositions, of the ledger or of the one it names.",
        discussion: """
            Reports each id of a replaced_by that is not a proposition of the ledger, is retired, \
            or is the retired proposition itself, and counts the retirements that are replaced, \
            deleted (an empty list) and without replaced_by. An item {"ledger", "id"} is looked up \
            in that ledger (schema v1.9): one that cannot be read, or that is this ledger, is a \
            problem too.
            Exit codes: 0 no problem; 1 at least one; 2 the ledger cannot be read.
            """)

    @Option(help: "The ledger.")
    var jsonl: String

    @Option(help: "The directory the ledger paths are relative to, when --jsonl is a copy with the original's file name (default: the ledger's own).")
    var ledgerDir: String?

    @OptionGroup var report: ReportFileOption
}

struct RedirectOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "redirect",
        abstract: "Point the citations of retired propositions at the propositions that replace them.",
        discussion: """
            A dry run unless --write is given. A citation of a retired proposition becomes its \
            replacements, those that do not come before the citing proposition in reading order \
            left out; one without replacements is dropped. Other citations are left as they are. \
            A citation is not carried into another ledger: one whose replacements are all \
            {"ledger", "id"} items is dropped, and a note names the items of another ledger when \
            some replacements are in this one. With --ledger-dir, those paths are read from the \
            original's directory, as revise check reads them.
            Exit codes: 0 written, or nothing to change; 1 a dry run that would change the ledger; \
            2 a file cannot be read, a line is not JSON, an argument is wrong, or an item of a cited \
            retirement names no live proposition of the ledger it names.
            """)

    @Option(help: "The ledger.")
    var jsonl: String

    @Option(help: "The manuscript's main file.")
    var tex: String

    @Option(help: "The directory a {\"ledger\", \"id\"} path is relative to, when --jsonl is a copy with the original's file name (default: the ledger's own).")
    var ledgerDir: String?

    @Flag(help: "Write the ledger.")
    var write = false
}

struct AuditOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "audit",
        abstract: "Cross-artifact audits of a manuscript: paths of working files, citations, and names of the code.",
        subcommands: [AuditSymbolsOptions.self, AuditCitationsOptions.self, AuditCodeOptions.self])
}

struct AuditCommonOptions: ParsableArguments {
    @Option(help: "The directory of the manuscript. Reports name files from it.")
    var manuscriptRoot: String

    @Option(help: "The manuscript's main file (default: main.tex in the manuscript directory).")
    var tex: String?

    @Option(help: "md or json.")
    var reportFormat = "md"

    @OptionGroup var report: ReportFileOption
}

struct AuditSymbolsOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "symbols",
        abstract: "Rule R1: a path to a working file written in the manuscript.",
        discussion: """
            Reads every file of the main file's \\input tree, and looks for a path with a code \
            or note extension in \\texttt, \\url, \\path, \\href, \\verb, \\Verb, \
            \\lstinline, \\mintinline, verbatim-like environments and running text. Comments are not read.
            Exit codes: 0 no finding; 1 at least one finding; 2 a file cannot be read, or an \
            argument is wrong.
            """)

    @OptionGroup var common: AuditCommonOptions
}

struct AuditCitationsOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "citations",
        abstract: "Rules R2 and R2-bis: leaked labels in citations, and cited keys against the bibliography.",
        discussion: """
            Reads every file of the main file's \\input tree and the bibliography files it \
            declares (\\bibliography, \\addbibresource and the like); when it declares none, \
            refs.bib in the manuscript directory. Every entry type counts but @string, @comment \
            and @preamble. A citation command may have two optional arguments and, for \\cites \
            and its kin, several groups of keys.
            Exit codes: 0 no finding; 1 at least one finding; 2 a file cannot be read, or an \
            argument is wrong.
            """)

    @OptionGroup var common: AuditCommonOptions
}

struct OutlineOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "outline",
        abstract: "Mechanical checks for the files of an article outline.",
        subcommands: [OutlineCheckOptions.self, OutlineStatusOptions.self, OutlineLocatorsOptions.self, OutlineTraceOptions.self, OutlineLengthOptions.self, OutlineShowOptions.self, OutlineReorderOptions.self, OutlineEditOptions.self,
                      OutlineBeginOptions.self, OutlineManuscriptOptions.self, OutlineLedgersOptions.self, OutlineRootOptions.self, OutlineConfirmOptions.self, OutlineSourcesOptions.self, OutlineReferencesOptions.self, OutlineIDsOptions.self, OutlinePlaceOptions.self, OutlineKeepOptions.self, OutlineApproveOptions.self])
}

struct OutlineCheckOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "check",
        abstract: "Check the format of the outline files in a directory.",
        discussion: """
            Reports what can be decided from the files alone: lines that are not JSON \
            objects, keys written twice, required keys and their types, ids, the order of the \
            paragraph records, parent and uses, and the shape of locators. It does not resolve a \
            locator and does not judge a sentence.
            Exit codes: 0 nothing to report; 1 at least one finding; 2 a file is missing or an \
            argument is wrong.
            """)

    @Argument(help: "The directory that holds the outline files.")
    var directory: String

    @Option(help: "The directory with shown-sections.jsonl, shown-paragraphs.jsonl and shown-choices.jsonl, the copies kept for an approval. They are read in place of the files of the outline.")
    var copies: String?
}

struct OutlineLengthOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "length",
        abstract: "Report the length target of each section, what was written from it, and the totals against the limit.",
        discussion: """
            Prints one line for each section that is not dropped: its id, the part it goes to, its \
            target, and, with --jsonl and --tex, the words written from its paragraph records (as \
            outline-trace.jsonl names them) and how many of its records are written. Then one line \
            for each part, one for the limit of article.json when it has one, and `ok length`. \
            A length over its target or its limit is marked; the exit code does not change. Words \
            are an estimate: mathematics, comments and command names are not counted, and each \
            Chinese character, kana or hangul syllable is one word.
            Exit codes: 0 the report was printed; 2 a file cannot be read, the outline does not \
            pass outline check, or an argument is wrong.
            """)

    @Argument(help: "The directory that holds the outline files.")
    var directory: String

    @Option(help: "The ledger, to count what was written.")
    var jsonl: String?

    @Option(help: "The manuscript's main file, to count what was written.")
    var tex: String?

    @Flag(help: "Count what was written from the documents article.json names as destinations.")
    var written = false
}

struct OutlineShowOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "show",
        abstract: "Write the outline as a page to read before it is approved.",
        discussion: """
            Prints Markdown, or with --out writes it to a .md file and prints the counts. A section \
            that was never approved is shown in full, one that changed since its approval by its \
            differences, and one that stands as approved in one line. When every section is shown, \
            the order of the sections and the sections removed since their approval come first. The \
            words of a record stand in fenced blocks, control characters as code points; a note \
            that several records share is printed once.
            Exit codes: 0 printed or written; 2 a file cannot be read or written, a line of the \
            outline is not a JSON object, or an argument is wrong.
            """)

    @Argument(help: "The directory that holds the outline files.")
    var directory: String

    @Option(help: "The directory with shown-sections.jsonl and shown-paragraphs.jsonl, the copies kept for an approval. Without it the files of the outline are read.")
    var copies: String?

    @Option(help: "A file with a JSON list of the section ids to show (default: every section).")
    var sections: String?

    @Option(help: "The .md file to write, not in the directory of the outline. A page this command made before is written anew.")
    var out: String?
}

struct OutlineReorderOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "reorder",
        abstract: "Put the sections, and the paragraph records of each, in a given order.",
        discussion: """
            A dry run unless --write is given. Moves whole lines and changes none: the section file in \
            the order of the list, the paragraph file grouped by section in that order, each group as \
            it was. Refused when the list does not name every section once, when a paragraph record \
            names none of them, or when the result would not pass outline check.
            Exit codes: 0 written, or nothing to change; 1 a dry run; 2 refused, or a file cannot be read.
            """)

    @Argument(help: "The directory that holds the outline files.")
    var directory: String

    @Option(help: "A file with a JSON list of every section id, in the new order.")
    var order: String

    @Flag(help: "Write the two files.")
    var write = false
}

struct OutlineEditOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "edit",
        abstract: "Add, change, move and remove records of an outline, from a file of plain text.",
        discussion: """
            The words of a record are written in the file as they are, one line each, with their \
            backslashes and quotes; this command writes the JSON. A line that begins with @ begins a \
            change:
              @add paragraph p-7 after p-6
              @add point p-7.1 in p-7
              text = The slope $\\beta$ is "small" in every panel.
              @change paragraph p-3
              dropped = Said in the introduction.
              from[2].file = paper/main.tex
              from[2].starts = We call a test \\emph{fair}
              carry := true
              delete note
              @move section s-method before s-results
              @remove point p-2.4
            The kinds are section, paragraph, point and choice; a place is before, after or in, and an \
            id; a section without a place goes last, also one with a parent. `=` takes the rest of the \
            line as text, `:=` as JSON. All changes are made together. A line of the outline that no \
            change names keeps its bytes.
            A dry run unless --write is given. Refused when a new id is in use or was in an approval, when \
            a line gives a key that the format does not have and the record neither, when two lines of one \
            change set the same key, or when the result would not pass outline check.
            Exit codes: 0 written, or nothing to change; 1 a dry run; 2 refused, or a file cannot be \
            read or written.
            """)

    @Argument(help: "The directory that holds the outline files.")
    var directory: String

    @Option(help: "The file of changes.")
    var changes: String

    @Option(help: "A directory outside the outline's, where the files as they are get copied first, each time into a new directory before-edit-<n>. Needed with --write, but not with --new.")
    var backup: String?

    @Flag(help: "Make the section file and the paragraph file of an outline that does not exist yet.")
    var new = false

    @Flag(help: "Write the files.")
    var write = false
}

struct OutlineStatusOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "status",
        abstract: "Say which sections still stand as approved, and whether their order does.",
        discussion: """
            Prints one line for each section, one for the order of sections, one for the sections \
            removed since their approval, one for the paragraph records that name no section, \
            two counts, one for the sections that carry unread (included files that were not read), \
            one for the groups of paragraphs that wait for a choice, and `ok status`. Records are compared as JSON values.
            With --differences, prints in their place what differs from the approved copies: records, \
            the order of paragraphs and sections, choices, and the sections that are gone or were added.
            Exit codes: 0 the status was printed; 2 a file is missing, a line is not a record, or \
            an argument is wrong.
            """)

    @Argument(help: "The directory that holds the outline files.")
    var directory: String

    @Flag(help: "Print what differs from the approved copies.")
    var differences = false
}

struct OutlineLocatorsOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "locators",
        abstract: "Check that every locator of the paragraph file names exactly one place.",
        discussion: """
            A locator's file is a regular file inside the root, outside every .git directory, \
            that git lists. A label and opening words are counted with every run of white space \
            as one space, from every position. Runs git.
            Exit codes: 0 every locator resolves; 1 at least one does not; 2 a file is missing \
            or an argument is wrong.
            """)

    @Argument(help: "The directory that holds the outline files.")
    var directory: String

    @Option(help: "The root of the repository, from which a locator's file is written.")
    var root: String

    @Option(help: "The directory with shown-sections.jsonl, shown-paragraphs.jsonl and shown-choices.jsonl, the copies kept for an approval. They are read in place of the files of the outline.")
    var copies: String?

    @Option(help: "Write the files that were read there, one JSON object a line: the name the locators give (file) and the real path (path).")
    var list: String?
}

struct FlowOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "flow",
        abstract: "Check the format of a flow, the markers of its manuscript and its citations, renumber its position ids, and find a position under an earlier id.",
        subcommands: [FlowCheckOptions.self, FlowRenumberOptions.self, FlowRenumberCheckOptions.self, FlowIDOptions.self, FlowMarkersOptions.self,
                      FlowCiteSplitOptions.self, FlowCiteWorksOptions.self, FlowCiteQuotesOptions.self, FlowCiteApplyOptions.self, FlowCiteReportOptions.self])
}

struct FlowCheckOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "check",
        abstract: "Check FLOW.md and SOURCES.md of a flow against the format document.",
        discussion: """
            Reports each line of the two files that is outside the format, with file and line number: \
            its kind, the ids and that each is there once, the roles, the point of each idea and its \
            function when it has one, and that the source lines and section lines of SOURCES.md are \
            those of FLOW.md in the same order. Of lines in another order it reports the fewest that \
            have to move, all of them in one run. \
            SOURCES.md is compared with FLOW.md only when each file is in the format by itself, and \
            the order only when the ids of the two files match. The field line of SOURCES.md is \
            optional and stands on line 2 only. The command \
            does not read REMOVED.md, DECISIONS.md, APPROVALS.md or the reports in readers/, and it \
            judges no sentence. It writes nothing.
            Exit codes: 0 no problem; 1 a problem in the format; 2 a file or the directory cannot be \
            read, the directory holds a file under a name that begins with a period and has \
            .renumber- in it, or an argument is wrong.
            """)

    @Argument(help: "The directory that holds the flow.")
    var directory: String
}

struct FlowRenumberOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "renumber",
        abstract: "Put the position ids of a flow in reading order.",
        discussion: """
            Reads FLOW.md and SOURCES.md of the directory as the format document writes them, and \
            refuses them with file and line number when a line is outside the format. A position \
            takes the prefix of the idea it stands under and the next number of that prefix; idea \
            ids do not change. The report lists the positions out of order (created under another \
            idea, or a number that steps back), the places outside an id field that name an id \
            that would change or that a position would take, which are not changed, and, when ids \
            would change, whether the flow stands as approved.
            A dry run unless --write is given. When no id would change nothing is written, with \
            or without --write, and the approval record is not read. Otherwise --write is refused \
            unless the last entry of APPROVALS.md is of the version of SOURCES.md and records the \
            two files, and when the version has no next version, a mapping file of a later version \
            is there, FLOW.md or SOURCES.md is read-only (its owner has no permission to write), or the new files would not go back to the \
            files that were read. It replaces the id fields, sets the version \
            of SOURCES.md to the next one and writes RENUMBER_v<that version>.tsv, one line for \
            each position: the id as it was, a tab and the new id. Every other byte stays.
            The new files are first written beside the old ones under names that hold .renumber-, \
            and the two files are read again before any is put in place. When a step cannot be \
            done, what was done is undone, but for one case: when FLOW.md cannot be put in place \
            and SOURCES.md cannot be given its name back, the files that finish or undo the write \
            by hand are kept. What is left in the directory is named on standard error; every flow command refuses a directory that holds a file \
            under a name that begins with a period and has .renumber- in it. \
            FLOW.md and SOURCES.md are replaced by new files with the same permission bits: another \
            name of an old file keeps the old bytes, and its owner, group, extended attributes and \
            access control list are not carried over.
            Exit codes: 0 no id would change, or written; 1 a dry run in which ids would change; \
            2 a file or the directory cannot be read or is not in the format, the directory holds \
            a file under a name that begins with a period and has .renumber- in it, an argument is \
            wrong, or the write is refused or left unfinished.
            """)

    @Argument(help: "The directory that holds the flow.")
    var directory: String

    @Flag(help: "Rewrite FLOW.md and SOURCES.md and write the mapping file.")
    var write = false

    @Flag(help: "List every position whose id changes, also those that are in order already.")
    var all = false
}

struct FlowRenumberCheckOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "renumber-check",
        abstract: "Show that a renumbered flow is the approved flow with other position ids.",
        discussion: """
            Takes the mapping file RENUMBER_v<M>.tsv with the largest M, puts the old ids and the \
            version M-1 back into FLOW.md and SOURCES.md, and compares the SHA-256 of both with the \
            last approval of version M-1 in APPROVALS.md. An entry that does not say its version (no \
            line "- version: " with a version, or more than one) could be that approval: when one \
            stands after the last entry of version M-1, the check stops there and uses no earlier \
            entry. It writes nothing.
            Exit codes: 0 the two files are that approval's, the ids and the version apart; 1 they \
            are not, that entry of APPROVALS.md cannot be read or there is none, a line of the \
            mapping file is not in its form, or the mapping file does not fit the flow; 2 FLOW.md, \
            SOURCES.md, APPROVALS.md, the mapping file or the directory cannot be read, FLOW.md or \
            SOURCES.md is not in the format, the directory holds a file under a name that begins \
            with a period and has .renumber- in it, there is no mapping file, or an argument is wrong.
            """)

    @Argument(help: "The directory that holds the flow.")
    var directory: String
}

struct FlowIDOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "id",
        abstract: "Find a position under the id an earlier version gave it, or list the ids it had.",
        discussion: """
            With --from-version, the id is one that a record of that version names: it is taken \
            through every mapping file RENUMBER_v<M>.tsv with M greater than that version, in the \
            order of M, to the id the position has now. Without it, the id is that of a position \
            of FLOW.md, and the ids it had are listed, newest first. A mapping file is read only \
            when the lookup comes to it. It writes nothing.
            Exit codes: 0 found; 1 the id left the flow before a renumbering, or FLOW.md does not \
            hold it; 2 a file or the directory cannot be read, FLOW.md or SOURCES.md is not in the \
            format, a mapping file the lookup comes to has a line that is not in its form, a \
            mapping file is of a later version than the flow, the directory holds a file under a \
            name that begins with a period and has .renumber- in it, or an argument is wrong.
            """)

    @Argument(help: "The directory that holds the flow.")
    var directory: String

    @Argument(help: "A position id, such as K3.4.")
    var id: String

    @Option(help: "The version whose records name the id.")
    var fromVersion: Int?
}

struct FlowMarkersOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "markers",
        abstract: "Check the markers that link a LaTeX manuscript to the positions of its flow.",
        discussion: """
            Reads FLOW.md of the directory and the manuscript from its main file on, with every file \
            it names by \\input or \\include, in reading order. A marker is a comment line before the \
            text of a position: % flow: <position id>, with several ids separated by a comma and a \
            space, or % flow: end. Prints one line for each of these:
            marker: a comment line that begins with the word flow, in any letter case, and then has a \
            colon or a position id, and is of neither form, or a marker that names an id FLOW.md lacks \
            or another marker named before;
            order: a position whose marker stands out of the order of FLOW.md. A marker is taken as a \
            whole, and the positions listed are the fewest that, set aside, leave the others in order; \
            the command says when another choice would be as small;
            no marker: with --ideas, a position of those ideas that no marker names;
            outside: a run of lines of text that lies in the text of no marker, such as an abstract or \
            a heading. These are listed and are no problem;
            not read: a command that names a file this command does not read, such as \\subfile{two} or \
            \\input without braces, or an environment such as verbatim that has no end in its file.
            Lines that TeX passes over hold no marker and no text: those of a comment environment, those \
            between \\iffalse and its \\fi, and those after \\endinput or \\end{document}. A file is read \
            once, where it is first named.
            It does not judge whether a text says what its position says, and it writes nothing.
            Exit codes: 0 nothing but lines outside; 1 any other line, or the manuscript holds no \
            marker; 2 a file or the directory cannot be read, FLOW.md or SOURCES.md is not in the \
            format, the directory holds a file under a name that begins with a period and has \
            .renumber- in it, or an argument is wrong.
            """)

    @Argument(help: "The directory that holds the flow.")
    var directory: String

    @Option(help: "The main LaTeX file of the manuscript.")
    var tex: String

    @Option(help: "The ideas whose positions must each have a marker: one idea id, or the first and the last, such as K1-K9.")
    var ideas: String?
}

private let flowCiteExits = """
    Exit codes: 0 done, with nothing to report; 1 done, and something is reported that a person has \
    to look at; 2 a file cannot be read or is not in its form, an argument is wrong, or a step is \
    refused, and nothing was written.
    """

struct FlowCiteSplitOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "cite-split",
        abstract: "Write one file for each section of a flow, for the readers who check its citations.",
        discussion: """
            Each file holds the ideas of one section with their points, every position with all its \
            lines and its source line, and the SHA-256 of FLOW.md. The files are named section-2.md, \
            appendix-b.md; the answer of a reader goes to section-2.json. A reader writes it to \
            section-2.json.partial and renames it when it is finished.
            \(flowCiteExits)
            """)

    @Argument(help: "The directory that holds the flow.")
    var directory: String

    @Option(help: "The directory to write to: one that is not there, or an empty one.")
    var out: String
}

struct FlowCiteWorksOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "cite-works",
        abstract: "Match the full texts at hand with the entries of a library and of the bibliography of the article.",
        discussion: """
            A PDF belongs to the entry of the library that names its SHA-256 among its sources, and that \
            entry to the one of the bibliography with the same DOI, or, without one, with the same title \
            and year. Two different DOIs are two works, whatever their titles say. A key is never compared: \
            one key can stand for another work. Prints the table, and what could not be matched.
            \(flowCiteExits)
            """)

    @Option(help: "The entries as the command line of the library prints them (akashic get-entry --json): a list, or one object on each line.")
    var library: String

    @Option(help: "The BibTeX file of the article; may be given more than once.")
    var bib: [String]

    @Option(help: "The directory that holds the PDF files.")
    var fulltext: String

    @Option(help: "Write the table to this new file, which cite-quotes reads.")
    var out: String?
}

struct FlowCiteQuotesOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "cite-quotes",
        abstract: "Look for each quotation the readers gave on the page they gave for it.",
        discussion: """
            Reads one answer for each section and refuses while one is missing or unfinished, or says that \
            a work supports a position without a quotation of it. The text of a page is what pdftotext of \
            Poppler gives, with its layout kept and in reading order; it is compared as cite-check compares \
            it, so that white space and the hyphens inside words do not count and every other mark does, \
            and without regard to letter case, and a quotation is not found where it cuts a word or a \
            number. A quotation is on the page, on the page beside it, or not \
            found. The place printed in the text is compared too: its pages with the printed pages of the \
            quotations, those with the numbers that stand on the pages of the file, an equation, table or \
            theorem with the page, and the printed page less the page of the file with the other \
            quotations of the work. A place or a work in the text that no answer gives is named.
            Whether a quotation supports the position is not judged.
            When the file of --out is there, what the answers say now is compared with it, and it is \
            replaced; with --section it is not replaced when it holds the results of other sections.
            \(flowCiteExits)
            """)

    @Argument(help: "The directory that holds the flow.")
    var directory: String

    @Option(help: "The table cite-works wrote.")
    var works: String

    @Option(help: "The directory that holds the PDF files.")
    var fulltext: String

    @Option(help: "The directory that holds the answers of the readers, section-2.json and so on.")
    var answers: String

    @Option(help: "Take the answer for this section only; may be given more than once.")
    var section: [String] = []

    @Option(help: "Write the results to this file.")
    var out: String
}

struct FlowCiteApplyOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "cite-apply",
        abstract: "Add the citations the author decided on to a flow; a dry run unless --write is given.",
        discussion: """
            Every changed content of the results has to be decided: the file of decisions holds the list \
            apply with position ids, and the list leave with an id and a reason in why for each. A content \
            is applied only when each of its quotations is on its page, it does nothing but add inside \
            parentheses, and what it adds is the author, one year and the checked places of a work whose \
            quotation was found; any other word, number or sign is refused. A place no command can look \
            up, such as a section or a chapter, is added with flow:flow-revise. Where two works have one \
            author and year, the answer of the reader has to name the file. The source line gets the \
            works the content cites by their first author and year, the works that were not read in full, \
            and the tag of the entry. The two files are put in place together.
            \(flowCiteExits)
            """)

    @Argument(help: "The directory that holds the flow.")
    var directory: String

    @Option(help: "The results cite-quotes wrote.")
    var results: String

    @Option(help: "The decisions, as JSON.")
    var decisions: String

    @Option(help: "The heading of the entry of DECISIONS.md that records the change, such as '2026-12-02 16:20 +08:00, version 3'.")
    var entry: String?

    @Flag(help: "Write FLOW.md and SOURCES.md.")
    var write = false
}

struct FlowCiteReportOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "cite-report",
        abstract: "Print the results of a check of the citations as Markdown for the author.",
        discussion: """
            Prints the positions that say more than their source, what was not checked against a full text, \
            a table of the positions, a table of the citations, and the works. The first two, and a \
            quotation or a place that was not found, are what a person has to look at.
            \(flowCiteExits)
            """)

    @Option(help: "The results cite-quotes wrote.")
    var results: String
}

/// The validators that were Python scripts (issues 62 and 68), one subcommand each, one to a line.
struct ValidateOptions: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "validate",
        abstract: "Check the ledger, its sidecars and its records.",
        subcommands: [
            ValidateStructureOptions.self,
            CoverageOptions.self,
            ValidateLedgerOptions.self,
            ValidateVerificationOptions.self,
        ])
}
