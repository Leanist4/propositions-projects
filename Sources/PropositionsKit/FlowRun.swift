import Foundation

/// `propositions flow check`, `flow renumber`, `flow renumber-check` and `flow id`; `flow markers` is in
/// `FlowMarkers.swift`.
///
/// `flow check` exits with 1 for a problem in the format, which is what it is asked to find. Exit
/// codes of the other three: 0 nothing to report, or written; 1 something is reported (ids that
/// would change in a dry run, a check that does not hold, an id that is not found); 2 a file or
/// the directory cannot be read or is not in the format, an argument is wrong, or a write is
/// refused or left unfinished.
public enum FlowRun {
    static func resolve(_ path: String, _ workingDirectory: URL) -> URL {
        path.hasPrefix("/") ? URL(fileURLWithPath: path) : workingDirectory.appendingPathComponent(path)
    }

    static func refuse(_ command: String, _ messages: [String], stdout: [String] = []) -> CommandResult {
        CommandResult(stdout: stdout, stderr: messages.map { "flow \(command): \($0)" }, exitCode: 2)
    }

    /// The two files of the directory an argument names. An empty argument names no directory: it is
    /// a wrong argument, and not the working directory.
    static func files(of directory: String, _ workingDirectory: URL) -> Result<FlowDirectory, FlowDirectory.Failure> {
        guard !directory.isEmpty else { return .failure(FlowDirectory.Failure(messages: ["the directory argument is empty"])) }
        return FlowDirectory.read(resolve(directory, workingDirectory))
    }

    /// The format of the two files the other commands read, reported in place of refused.
    public static func format(directory: String, workingDirectory: URL) -> CommandResult {
        switch files(of: directory, workingDirectory) {
        case let .failure(failure) where failure.isFormat:
            return CommandResult(stdout: failure.messages + ["flow check: \(failure.messages.count) problem(s) in the format"], exitCode: 1)
        case let .failure(failure): return refuse("check", failure.messages)
        case let .success(read):
            return CommandResult(stdout: ["flow check: version \(read.version), \(read.positions.count) positions, no problem in the format "
                                          + "of \(FlowDirectory.flowFile) and \(FlowDirectory.sourcesFile)"], exitCode: 0)
        }
    }

    public static func renumber(directory: String, write: Bool, all: Bool, workingDirectory: URL) -> CommandResult {
        renumber(directory: directory, write: write, all: all, workingDirectory: workingDirectory, steps: .system)
    }

    /// `steps` are the operations on files a write is made of; a test gives its own.
    static func renumber(directory: String, write: Bool, all: Bool, workingDirectory: URL, steps: FlowWriteSteps) -> CommandResult {
        let read: FlowDirectory
        switch files(of: directory, workingDirectory) {
        case let .failure(failure): return refuse("renumber", failure.messages)
        case let .success(found): read = found
        }
        let plan = FlowRenumbering(read)
        let head = "flow renumber: version \(read.version), \(read.positions.count) positions, "
        guard plan.changed > 0 else { return CommandResult(stdout: [head + "every id is in order"], exitCode: 0) }
        guard let approval = FlowApprovals.state(of: read) else { return refuse("renumber", ["cannot read \(FlowDirectory.approvalsFile)"]) }

        var report = [head + "\(plan.changed) would change"]
        for (index, idea) in read.ideas.enumerated() {
            let outOfOrder = plan.entries.filter { $0.idea == index && $0.reason != nil }
            guard !outOfOrder.isEmpty else { continue }
            report.append("\(idea.id) \(CiteOrder.visible(idea.name))")
            report += outOfOrder.map { "  \($0.old) -> \($0.new)  \($0.reason!)" }
        }
        let renamed = plan.renamedInOrder
        report.append("renamed, in order already: \(renamed.count)")
        if all { report += renamed.map { "  \($0.old) -> \($0.new)" } }
        if !plan.mentions.isEmpty {
            report.append("named outside an id field: \(plan.mentions.count)")
            report += plan.mentions
        }
        report.append(approval.line)
        guard write else { return CommandResult(stdout: report + ["dry run: nothing was written"], exitCode: 1) }

        // The refusals, the first that holds. Each leaves every file as it was.
        guard approval.approved else { return refuse("renumber", ["not written: the flow does not stand as approved"], stdout: report) }
        // A version has at most eighteen digits, so the one after the largest is not a version.
        guard let version = FlowID.version(String(read.version + 1)) else {
            return refuse("renumber", ["not written: the version \(read.version) has no next version"], stdout: report)
        }
        // A mapping file of a later version is there already: of this version, or of one this
        // renumbering would come before. Whatever is under that name, it is not written over.
        if let later = FlowMapping.names(in: read.names).first(where: { $0.version > read.version }) {
            return refuse("renumber", ["not written: \(later.name) is already there"], stdout: report)
        }
        // A file its owner may not write to is not replaced by one the owner may write to. The bits
        // are those the files had when they were read.
        for (file, mode) in [(FlowDirectory.flowFile, read.flowMode), (FlowDirectory.sourcesFile, read.sourcesMode)] where mode & S_IWUSR == 0 {
            return refuse("renumber", ["not written: \(file) is read-only"], stdout: report)
        }
        let mappingName = FlowMapping.name(version: version)
        let places = zip(read.positions, plan.entries).map {
            FlowRenumberWrite.Place(line: $0.line, sourceLine: $0.sourceLine, from: $1.old, to: $1.new)
        }
        let new = FlowRenumberWrite.rewrite(flow: read.flow, sources: read.sources, places: places, version: version)
        // The ids and the version put back have to give the two files that were read, byte for byte.
        let back = FlowRenumberWrite.rewrite(
            flow: new.flow, sources: new.sources,
            places: places.map { FlowRenumberWrite.Place(line: $0.line, sourceLine: $0.sourceLine, from: $0.to, to: $0.from) },
            version: read.version)
        guard back.flow.data == read.flow.data, back.sources.data == read.sources.data else {
            return refuse("renumber", ["not written: the new files do not go back to the files that were read"], stdout: report)
        }
        let outcome = FlowRenumberWrite.write(
            directory: read.url, read: (read.flow.data, read.sources.data), modes: (read.flowMode, read.sourcesMode),
            identities: (read.flowIdentity, read.sourcesIdentity),
            new: (new.flow.data, new.sources.data),
            mappingName: mappingName, mapping: FlowRenumberWrite.mapping(plan.entries), steps: steps)
        switch outcome {
        case let .refused(why): return refuse("renumber", ["not written: \(why)"], stdout: report)
        case let .unfinished(what): return refuse("renumber", ["left unfinished: \(what)"], stdout: report)
        case .written:
            return CommandResult(
                stdout: report + ["written: \(FlowDirectory.flowFile), \(FlowDirectory.sourcesFile) (version \(version)), \(mappingName)"], exitCode: 0)
        }
    }

    public static func check(directory: String, workingDirectory: URL) -> CommandResult {
        let read: FlowDirectory
        switch files(of: directory, workingDirectory) {
        case let .failure(failure): return refuse("renumber-check", failure.messages)
        case let .success(found): read = found
        }
        guard let newest = FlowMapping.names(in: read.names).last else {
            return refuse("renumber-check", ["no RENUMBER_v<integer>.tsv in the directory"])
        }
        guard case let .data(approvals) = FlowDirectory.file(at: read.url.appendingPathComponent(FlowDirectory.approvalsFile)) else {
            return refuse("renumber-check", ["cannot read \(FlowDirectory.approvalsFile)"])
        }
        guard let mapping = FlowMapping.read(read.url, version: newest.version, name: newest.name) else {
            return refuse("renumber-check", ["cannot read \(newest.name)"])
        }
        let result = FlowRenumberCheck.check(read, mapping: mapping, approvals: FlowApprovals.entries(approvals))
        return CommandResult(stdout: result.lines, exitCode: result.holds ? 0 : 1)
    }

    public static func id(directory: String, id: String, fromVersion: Int?, workingDirectory: URL) -> CommandResult {
        guard FlowID.isPosition(id) else { return refuse("id", ["\(CiteOrder.visible(id)) is not a position id"]) }
        let read: FlowDirectory
        switch files(of: directory, workingDirectory) {
        case let .failure(failure): return refuse("id", failure.messages)
        case let .success(found): read = found
        }
        if let fromVersion, fromVersion > read.version { return refuse("id", ["the flow is at version \(read.version)"]) }
        if let fromVersion, fromVersion < 1 { return refuse("id", ["--from-version is an integer from 1 to \(read.version)"]) }
        let now = Set(read.positions.map(\.id))
        // The id of a position now is looked for in FLOW.md before a mapping file is looked at.
        if fromVersion == nil, !now.contains(id) {
            return CommandResult(stdout: ["\(id) is not a position of \(FlowDirectory.flowFile)"], exitCode: 1)
        }
        let names = FlowMapping.names(in: read.names)
        // A mapping file of a version the flow has not reached says nothing about this flow. It
        // is refused by its name, without being read.
        if let later = names.first(where: { $0.version > read.version }) {
            return refuse("id", ["\(later.name) is of version \(later.version); the flow is at version \(read.version)"])
        }
        let load: FlowIDLookup.Load = { FlowMapping.load(read.url, $0) }
        let answer = fromVersion.map { FlowIDLookup.forward(id, fromVersion: $0, names: names, now: now, load: load) }
            ?? FlowIDLookup.history(id, names: names, load: load)
        switch answer {
        case let .stopped(messages): return refuse("id", messages)
        case let .lines(lines, found): return CommandResult(stdout: lines, exitCode: found ? 0 : 1)
        }
    }
}
