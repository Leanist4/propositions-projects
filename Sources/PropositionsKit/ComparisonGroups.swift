import ArgumentParser
import Foundation

/// `propositions comparison-groups`: the propositions worth reading against each other, in groups, each with
/// what its members have in common (issue 61, specification `obligation-readings`). Whether two of them
/// contradict each other is for a reader to say (docs/READINGS.md); this only narrows what has to be read.
///
/// The number of groups follows the length of the ledger's lists, not the number of pairs: a group is made
/// for a thing that a proposition lists. A group too large to be read as one is left out and named.
enum ComparisonGroups {
    /// What the members of a group have in common, in the order in which it is said.
    enum Kind: String, CaseIterable {
        /// An entry of `mathematical_objects` or `introduces`, as it is written.
        case object
        /// A proposition that the members cite; it is a member itself.
        case cited
        /// The `path` of an entry of `artifacts`.
        case artifact
    }

    struct Group: Equatable {
        /// `object: f`, `cited: <id>` or `artifact: <path>`.
        var reasons: [String]
        /// Places in the list of propositions, in the ledger's order.
        let members: [Int]
    }

    struct Result {
        var propositions: [SectionPlacement.Proposition] = []
        /// The groups to read, the smallest first: what few propositions share says most about them.
        var listed: [Group] = []
        /// The groups with more members than `largest`.
        var leftOut: [Group] = []
        /// How many groups lie whole in a listed one.
        var inside = 0
        /// The names of the units, by the place of the proposition.
        var units: [String] = []
        var rule = CheckReport.Rule("comparison-groups", unit: .proposition)

        var lines: [String] {
            func name(_ place: Int) -> String { propositions[place].name }
            func text(_ place: Int) -> String { CiteOrder.visible(ProofreadRecords.collapsed(propositions[place].value["text"]?.string ?? "")) }
            var out: [String] = []
            for (number, group) in listed.enumerated() {
                out.append("GROUP \(number + 1) (\(group.members.count) propositions) \(shown(group.reasons))")
                out += group.members.map { "  \(name($0)): \(text($0))" }
            }
            out += leftOut.map {
                "LEFT OUT (\($0.members.count) propositions) \(shown($0.reasons)): \($0.members.map(name).joined(separator: ", "))"
            }
            let places = Dictionary(uniqueKeysWithValues: zip(units.map { JSONKey($0) }, propositions.indices))
            out += rule.findings.filter { $0.message.hasPrefix("not read") }.map {
                "NOT READ \(name(places[JSONKey($0.unit)]!)): \(CiteOrder.visible($0.message))"
            }
            var notCompared: [String] = []
            for skipped in rule.skipped {
                let place = places[JSONKey(skipped.unit)]!
                if !propositions[place].retiredIsWellFormed { notCompared.append("NOT COMPARED \(name(place)): \(CiteOrder.visible(skipped.reason))") }
            }
            out += notCompared
            // The reader says whether that is so (docs/READINGS.md).
            for unit in rule.nothingToCompare {
                let place = places[JSONKey(unit)]!
                out.append("ASSERTS NOTHING \(name(place)): \(text(place))")
            }
            let listing: String = "\(listed.count) group(s) of \(rule.examined.count) proposition(s), \(inside) more inside one of them"
            let left: String = "\(leftOut.count) left out"
            let rest: String = "\(notCompared.count) proposition(s) not compared, \(rule.nothingToCompare.count) that assert nothing"
            out.append("comparison-groups: \(listing); \(left); \(rest)")
            return out
        }

        private func shown(_ reasons: [String]) -> String { reasons.map(CiteOrder.visible).joined(separator: "; ") }
    }

    /// A connective or a reference without `asserts` says nothing that another sentence could deny.
    static func assertsNothing(_ value: JSONValue) -> Bool {
        guard let type = value["claim_type"]?.string, ["connective", "reference"].contains(type) else { return false }
        return value["asserts"].map { $0.array?.isEmpty == true } ?? true
    }

    /// The things of one kind that a proposition lists, and the fields of it that cannot be read.
    static func listed(_ kind: Kind, by value: JSONValue) -> (names: [String], unread: [String]) {
        var names: [String] = [], unread: [String] = []
        func read(_ field: String, _ what: String, _ name: (JSONValue) -> String?) {
            guard let content = value[field] else { return }
            let items = content.array?.map(name)
            let found: [String] = (items ?? []).compactMap { $0 }
            names += found.filter { !$0.isEmpty }
            if items == nil || items!.contains(nil) { unread.append("not read: its \(field) is not a list of \(what)") }
            if found.contains("") { unread.append("not read: an entry of its \(field) is empty") }
        }
        switch kind {
        case .object: for field in ["mathematical_objects", "introduces"] { read(field, "strings") { $0.string.map(ProofreadRecords.collapsed) } }
        case .cited: read("cites", "strings") { $0.string }
        case .artifact: read("artifacts", "objects with a path") { $0["path"]?.string }
        }
        return (names, unread)
    }

    static func find(_ propositions: [SectionPlacement.Proposition], largest: Int) -> Result {
        var result = Result()
        result.propositions = propositions
        result.units = CheckReport.names(of: propositions.map { ($0.line, $0.id, $0.retiredIsWellFormed) })
        let compared = propositions.indices.filter { propositions[$0].isLive && !assertsNothing(propositions[$0].value) }
        let places = Dictionary(uniqueKeysWithValues: compared.map { (JSONKey(propositions[$0].id), $0) })

        // Every group, in the order in which its thing is first listed.
        var groups: [(reason: String, members: Set<Int>)] = []
        var unread: [Int: [String]] = [:]
        for kind in Kind.allCases {
            var found: [JSONKey: Int] = [:]
            for place in compared {
                let (names, problems) = listed(kind, by: propositions[place].value)
                if !problems.isEmpty { unread[place, default: []] += problems }
                for name in names {
                    if found[JSONKey(name)] == nil {
                        found[JSONKey(name)] = groups.count
                        groups.append(("\(kind.rawValue): \(name)", kind == .cited ? Set(places[JSONKey(name)].map { [$0] } ?? []) : []))
                    }
                    groups[found[JSONKey(name)]!].members.insert(place)
                }
            }
        }

        // One group for the same members, whatever they have in common.
        var byMembers: [[Int]: Int] = [:]
        var whole: [Group] = []
        for group in groups where group.members.count > 1 {
            let members = group.members.sorted()
            if let same = byMembers[members] { whole[same].reasons.append(group.reason); continue }
            byMembers[members] = whole.count
            whole.append(Group(reasons: [group.reason], members: members))
        }
        func sorted(_ groups: [Group]) -> [Group] {
            func key(_ place: Int) -> (Int, Int, Int) { (groups[place].members.count, groups[place].members[0], place) }
            return groups.indices.sorted { (one: Int, other: Int) -> Bool in key(one) < key(other) }.map { groups[$0] }
        }
        result.leftOut = sorted(whole.filter { $0.members.count > largest })
        // A group inside a listed one is read with it.
        var holders: [Int: [Set<Int>]] = [:]
        var kept: [Group] = []
        for group in sorted(whole.filter { $0.members.count <= largest }).reversed() {
            if holders[group.members[0]]?.contains(where: { $0.isSuperset(of: group.members) }) == true { result.inside += 1; continue }
            kept.append(group)
            for member in group.members { holders[member, default: []].append(Set(group.members)) }
        }
        result.listed = kept.reversed()

        let read = Set(result.listed.flatMap(\.members)), candidates = Set(compared)
        var missed: [Int: [String]] = [:]
        for group in result.leftOut {
            for member in group.members { missed[member, default: []].append(group.reasons.joined(separator: "; ")) }
        }
        for (place, proposition) in propositions.enumerated() {
            let unit = result.units[place], unreadFields = unread[place] ?? []
            let tooLarge = missed[place].map { "only in groups of more than \(largest): \($0.joined(separator: "; "))" }
            if read.contains(place) {
                result.rule.examined.append(unit)
                result.rule.findings += unreadFields.map { .init(unit, "warning", $0) }
                result.rule.findings += (missed[place] ?? []).map { .init(unit, "warning", "not compared with all of a group of more than \(largest): \($0)") }
            } else if candidates.contains(place) {
                let reason = tooLarge ?? "it shares no object, no citation and no artifact with another proposition"
                result.rule.skipped.append(.init(unit, ([reason] + unreadFields).joined(separator: "; ")))
            } else if proposition.isLive {
                result.rule.nothingToCompare.append(unit)
            } else {
                result.rule.skipped.append(.init(unit, proposition.retiredIsWellFormed ? "it is retired" : "it has a retired key, whose block is not well formed"))
            }
        }
        result.rule.scope = ["mathematical_objects, introduces, cites and artifacts, as they are written: what two propositions share without listing it is not found"]
        return result
    }
}

/// The command.
struct ComparisonGroupsOptions: ResultCommand {
    static let largestByDefault = 20

    static let configuration = CommandConfiguration(
        commandName: "comparison-groups",
        abstract: "List the groups of propositions worth comparing for a contradiction, and why.",
        discussion: """
            A group is made of the live propositions that list the same entry of mathematical_objects or \
            introduces, of a proposition and those that cite it, or of those that name the same file in \
            artifacts. A group that lies whole in another one is not listed. The smallest come first. \
            The command does not say whether two propositions contradict each other: that is a reading.
            It names what is not compared: a group of more than --largest propositions (LEFT OUT), a \
            field that is no list of what it should hold or has an empty entry (NOT READ), and a proposition \
            that is in no listed group (NOT COMPARED). A connective or a reference without asserts is in no \
            group either and is listed with its text (ASSERTS NOTHING), for the reader to confirm.
            Exit codes: 0 the groups were listed; 2 the ledger cannot be read, or an argument is wrong.
            """)

    @Option(help: "The ledger.")
    var jsonl = CiteOrderRun.defaultLedger

    @Option(help: "The largest number of propositions in a listed group.")
    var largest = Self.largestByDefault

    @OptionGroup var report: ReportFileOption

    func validate() throws {
        if largest < 2 { throw ValidationError("--largest is at least 2") }
    }

    func result(workingDirectory: URL) -> CommandResult {
        let files = FilesRead(), url = ReviseRun.resolve(jsonl, workingDirectory)
        let mode = largest == Self.largestByDefault ? [:] : ["largest": "\(largest)"]
        func stop(_ message: String) -> CommandResult {
            let result = CommandResult(stderr: ["error: \(message)"], exitCode: 2)
            return result.reporting(.stopped("comparison-groups", mode: mode, rules: [("comparison-groups", .proposition)], reason: result.reason),
                                    to: report.path, workingDirectory: workingDirectory, inputs: files.asked)
        }
        guard let text = files.text(url) else { return stop("cannot read the ledger \(CiteOrder.visible(jsonl))") }
        do {
            let found = ComparisonGroups.find(try SectionPlacement.propositions(ledger: text), largest: largest)
            return CommandResult(stdout: found.lines, exitCode: 0)
                .reporting(CheckReport(command: "comparison-groups", mode: mode, inputs: files.inputs([(jsonl, url)]), rules: [found.rule]),
                           to: report.path, workingDirectory: workingDirectory, inputs: files.asked)
        } catch {
            return stop((error as? SectionPlacement.Failure)?.message ?? "\(error)")
        }
    }
}
