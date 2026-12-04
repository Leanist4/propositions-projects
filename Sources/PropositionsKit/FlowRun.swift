import Foundation

/// `propositions flow renumber`, `flow renumber-check` and `flow id`.
///
/// Exit codes of all three: 0 nothing to report, or written; 1 something is reported (ids that
/// would change in a dry run, a check that does not hold, an id that is not found); 2 a file
/// cannot be read or is not in the format, an argument is wrong, or a write is refused.
public enum FlowRun {
    private static func resolve(_ path: String, _ workingDirectory: URL) -> URL {
        path.hasPrefix("/") ? URL(fileURLWithPath: path) : workingDirectory.appendingPathComponent(path)
    }

    private static func refuse(_ command: String, _ messages: [String], stdout: [String] = []) -> CommandResult {
        CommandResult(stdout: stdout, stderr: messages.map { "flow \(command): \($0)" }, exitCode: 2)
    }

    public static func renumber(directory: String, write: Bool, all: Bool, workingDirectory: URL) -> CommandResult {
        let read: FlowDirectory
        switch FlowDirectory.read(resolve(directory, workingDirectory)) {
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

        guard approval.approved else { return refuse("renumber", ["not written: the flow does not stand as approved"], stdout: report) }
        guard read.version < Int.max else { return refuse("renumber", ["not written: the version \(read.version) has no next version"], stdout: report) }
        let version = read.version + 1
        let mappingName = FlowMapping.name(version: version)
        var info = stat()
        guard lstat(read.url.appendingPathComponent(mappingName).path, &info) != 0 else {
            return refuse("renumber", ["not written: \(mappingName) is already there"], stdout: report)
        }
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
        if let failure = FlowRenumberWrite.write(
            directory: read.url, flow: new.flow.data, sources: new.sources.data, mappingName: mappingName,
            mapping: FlowRenumberWrite.mapping(plan.entries), originalSources: read.sources.data) {
            return refuse("renumber", ["not written: \(failure)"], stdout: report)
        }
        return CommandResult(
            stdout: report + ["written: \(FlowDirectory.flowFile), \(FlowDirectory.sourcesFile) (version \(version)), \(mappingName)"], exitCode: 0)
    }

    public static func check(directory: String, workingDirectory: URL) -> CommandResult {
        let read: FlowDirectory
        switch FlowDirectory.read(resolve(directory, workingDirectory)) {
        case let .failure(failure): return refuse("renumber-check", failure.messages)
        case let .success(found): read = found
        }
        guard let newest = FlowMapping.names(in: read.url).last else {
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
        switch FlowDirectory.read(resolve(directory, workingDirectory)) {
        case let .failure(failure): return refuse("id", failure.messages)
        case let .success(found): read = found
        }
        if let fromVersion, fromVersion > read.version { return refuse("id", ["the flow is at version \(read.version)"]) }
        if let fromVersion, fromVersion < 1 { return refuse("id", ["--from-version is an integer from 1 to \(read.version)"]) }
        var mappings: [FlowMapping] = []
        for entry in FlowMapping.names(in: read.url) {
            guard let mapping = FlowMapping.read(read.url, version: entry.version, name: entry.name) else {
                return refuse("id", ["cannot read \(entry.name)"])
            }
            guard mapping.problems.isEmpty else { return refuse("id", mapping.problems) }
            mappings.append(mapping)
        }
        let now = Set(read.positions.map(\.id))
        if let fromVersion {
            let result = FlowIDLookup.forward(id, fromVersion: fromVersion, mappings: mappings, now: now)
            return CommandResult(stdout: [result.line], exitCode: result.found ? 0 : 1)
        }
        guard now.contains(id) else { return CommandResult(stdout: ["\(id) is not a position of \(FlowDirectory.flowFile)"], exitCode: 1) }
        return CommandResult(stdout: FlowIDLookup.history(id, mappings: mappings), exitCode: 0)
    }
}
