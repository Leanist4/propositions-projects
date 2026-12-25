import Foundation

/// What the rules S1 to S9 examined (issue 68). The rules are not run again: this reads what
/// `StructureCheck` worked out, and says of each unit whether a rule judged it.
///
/// A rule that judges units of several kinds has one block for each kind. A unit with a finding is examined.
/// One without a finding is `skipped` as soon as a part of what the rule asks of it was passed over, with that
/// part as the reason, so that `examined` without a finding says that the rule holds for the unit. For one with a
/// finding a warning names the part.
struct StructureReport {
    private let check: StructureCheck
    private let names: Names
    /// Why the tree of a paragraph was not judged whole, by the place of the paragraph; none when it was.
    private var unfinished: [Int: String] = [:]

    /// The rule and the kind of unit of each block, in the order of the report.
    static let blocks: [(id: String, unit: CheckReport.Unit)] = [
        ("S1", [.proposition, .record]), ("S2", [.proposition, .record, .paragraph]), ("S3", [.proposition, .record]),
        ("S4", [.proposition, .record]), ("S5", [.article, .section, .paragraph, .proposition, .record]), ("S6", [.proposition, .record]),
        ("S7", [.proposition, .record, .paragraph]), ("S8", [.proposition, .record]), ("S9", [.proposition, .record, .paragraph]),
    ].flatMap { (id: String, units: [CheckReport.Unit]) in units.map { (id, $0) } }

    /// The blocks, in the order of the rules.
    static func rules(_ check: StructureCheck) -> [CheckReport.Rule] {
        let report = StructureReport(check)
        return report.s1 + report.s2 + report.s3 + report.s4 + report.s5 + report.s6 + report.s7 + report.s8 + report.s9
    }

    private init(_ check: StructureCheck) {
        self.check = check
        names = Names(check)
        for (index, paragraph) in check.paragraphs.enumerated() {
            let end = index + 1 < check.paragraphs.count ? check.paragraphs[index + 1].first : check.ledger.live.count + 1
            for position in paragraph.first..<end {
                let reason: String
                if check.recordAt[position] == nil {
                    reason = "has no record"
                } else {
                    switch check.heads[position] {
                    case nil: reason = "has a head that is not usable"
                    case .pending?: reason = "has a head that is still `pending`"
                    case .root?, .at?: continue
                    }
                }
                unfinished[index] = "#\(position) of its paragraph \(reason)"
                break
            }
        }
    }

    // MARK: - Units

    /// How the report names a unit: a proposition as every report does, a section and a paragraph by its id when
    /// that singles it out and does not read like a place itself, and by its place in the list otherwise.
    private struct Names {
        let rows: [String]
        let sections: [String]
        let paragraphs: [String]

        init(_ check: StructureCheck) {
            rows = CheckReport.names(of: check.ledger.rows.map { row in
                (row.line, row.id.string, Ledger.retires(row.value["retired"]))
            })
            func entries(_ key: String, _ word: String) -> [String] {
                let ids = (check.structure[key]?.array ?? []).map { $0["id"]?.nonEmptyString }
                var counts: [JSONKey: Int] = [:]
                for id in ids { if let id { counts[JSONKey(id), default: 0] += 1 } }
                return ids.enumerated().map { index, id in
                    if let id, counts[JSONKey(id)] == 1, !CheckReport.readsAsPlace(id, word) { return id }
                    return "\(word) \(index + 1)"
                }
            }
            sections = entries("sections", "section")
            paragraphs = entries("paragraphs", "paragraph")
        }
    }

    private enum Verdict {
        case examined, nothing
        case skipped(String)
    }

    /// One block: every unit in one list, by its findings and, when it has none, by `verdict`. What the rule
    /// passed over of a unit with a finding is a warning.
    private func block(_ id: String, _ unit: CheckReport.Unit, _ units: [(name: String, findings: [StructureCheck.Problem], verdict: () -> Verdict)])
        -> CheckReport.Rule
    {
        var rule = CheckReport.Rule(id, unit: unit)
        for (name, findings, verdict) in units {
            let verdict = verdict()
            if !findings.isEmpty {
                rule.examined.append(name)
                rule.findings += findings.map { .init(name, $0.severity.rawValue, $0.message) }
                if case let .skipped(reason) = verdict { rule.findings.append(.init(name, "warning", "not judged: \(reason)")) }
                continue
            }
            switch verdict {
            case .examined: rule.examined.append(name)
            case .nothing: rule.nothingToCompare.append(name)
            case let .skipped(reason): rule.skipped.append(.init(name, reason))
            }
        }
        return rule
    }

    private func notRun(_ id: String, _ unit: CheckReport.Unit, _ reason: String) -> CheckReport.Rule {
        var rule = CheckReport.Rule(id, unit: unit)
        rule.notRun = reason
        return rule
    }

    private func findings(_ rule: String, _ subject: StructureCheck.Subject) -> [StructureCheck.Problem] {
        check.problems(of: rule).filter { $0.subjects.contains(subject) }
    }

    /// The propositions of the ledger. `verdict` is asked for a live one that has a record, with its records.
    private func propositions(_ rule: String, more: (Int) -> [StructureCheck.Problem] = { _ in [] },
                              _ verdict: @escaping (Int, [StructureCheck.Record]) -> Verdict) -> CheckReport.Rule {
        let records = Dictionary(grouping: check.records.filter { $0.position != nil }) { $0.position! }
        let lines = check.ledger.live.map(\.line)
        return block(rule, .proposition, zip(check.ledger.rows, names.rows).map { row, name in
            guard let position = row.position else {
                let wellFormed = Ledger.retires(row.value["retired"])
                return (name, [], { .skipped(wellFormed ? "the ledger has it as retired"
                    : "its ledger row has a `retired` key, though not a well-formed one, and the structure rules pass over every such row") })
            }
            return (name, findings(rule, .position(position)) + more(position), {
                if rule == "S1", records[position] == nil, !findings(rule, .position(position)).isEmpty { return .examined }
                if let own = records[position] { return verdict(position, own) }
                if let last = row.id.string.flatMap({ check.ledger.positions[JSONKey($0)] }), last != position {
                    return .skipped("line \(lines[last - 1]) of the ledger has its id again, and the records are taken to be of that line")
                }
                return .skipped("it has no record in the discourse file (S1)")
            })
        })
    }

    /// The records that belong to no live proposition.
    private func strays(_ rule: String, _ verdict: @escaping (StructureCheck.Record) -> Verdict) -> CheckReport.Rule {
        block(rule, .record, check.records.filter { $0.position == nil }.map { record in
            ("discourse line \(record.line)", findings(rule, .record(record.index)), { verdict(record) })
        })
    }

    private func paragraphs(_ rule: String, _ verdict: @escaping (Int) -> Verdict) -> CheckReport.Rule {
        block(rule, .paragraph, names.paragraphs.enumerated().map { index, name in
            (name, findings(rule, .paragraph(index)), { verdict(index) })
        })
    }

    private static let noParagraphs = "the paragraph plan is invalid (see S5)"
    private static let noSections = "the section plan is invalid (see S5)"
    private static let stray = "it belongs to no live proposition, so it has no place in the article"

    // MARK: - The rules

    private var s1: [CheckReport.Rule] {
        [propositions("S1") { _, _ in .examined }, strays("S1") { _ in .examined }]
    }

    private func paragraph(of position: Int) -> Int { StructureCheck.unit(check.paragraphs.map(\.first), position) }

    /// The paragraphs that have a root, one or more.
    private var hasRoot: Set<Int> {
        Set(check.heads.filter { $0.value == .root }.keys.map { paragraph(of: $0) })
    }

    private var s2: [CheckReport.Rule] {
        let usable = !check.paragraphs.isEmpty
        let trees = check.paragraphs.indices.map { findings("S2", .paragraph($0)) }
        // A problem of a paragraph's tree is one of each of its propositions; it may be printed with one of them.
        let more: (Int) -> [StructureCheck.Problem] = { position in
            usable ? trees[paragraph(of: position)].filter { !$0.subjects.contains(.position(position)) } : []
        }
        let records = propositions("S2", more: more) { position, own in
            if !usable { return .skipped("\(Self.noParagraphs), so neither the paragraph of its head nor its tree was judged") }
            if own.count > 1 { return .skipped("it has \(own.count) records, and only the last one is in the tree that was judged") }
            if check.heads[position] == .pending { return .skipped("its head is `pending`, which --partial accepts") }
            return unfinished[paragraph(of: position)].map { .skipped("\($0), so its tree was not judged whole") } ?? .examined
        }
        let own = strays("S2") { _ in .skipped(Self.stray) }
        guard usable else { return [records, own, notRun("S2", .paragraph, Self.noParagraphs)] }
        let rooted = hasRoot
        return [records, own, paragraphs("S2") { index in
            if let reason = unfinished[index] { return .skipped("\(reason), so its tree was not judged whole") }
            return rooted.contains(index) ? .examined : .skipped("it has no root yet, which --partial accepts")
        }]
    }

    /// The commitments a record opens, and by whom each is discharged.
    private func opened(_ records: [StructureCheck.Record]) -> [StructureCheck.Commitment] {
        check.commitments.filter { commitment in records.contains { $0.index == commitment.opened.index } }
    }

    private func lost(_ records: [StructureCheck.Record]) -> String? {
        records.lazy.compactMap { check.lostCommitments[$0.index]?.first }.first.map { "\($0) (S3)" }
    }

    private var s3: [CheckReport.Rule] {
        func verdict(_ records: [StructureCheck.Record]) -> Verdict {
            let ids = records.flatMap { $0.data["discharges"]?.array ?? [] }.compactMap(\.string)
            if ids.isEmpty, records.allSatisfy({ $0.data["opens"]?.array?.isEmpty ?? true }) { return .nothing }
            for commitment in check.commitments where commitment.opened.position == nil && ids.contains(where: { JSONKey($0) == JSONKey(commitment.id) }) {
                return .skipped("it discharges `\(commitment.id)`, which only discourse line \(commitment.opened.line) opens, a record of no live proposition")
            }
            return .examined
        }
        return [propositions("S3") { verdict($1) }, strays("S3") { verdict([$0]) }]
    }

    private var s4: [CheckReport.Rule] {
        func verdict(_ records: [StructureCheck.Record]) -> Verdict {
            if let lost = lost(records) { return .skipped(lost) }
            let owed = opened(records).filter { $0.kind != "future_work" }
            if owed.isEmpty { return .nothing }
            for commitment in owed where !commitment.dischargedBy.isEmpty && commitment.dischargedBy.allSatisfy({ $0.position == nil }) {
                return .skipped("`\(commitment.id)` is discharged only by discourse line \(commitment.dischargedBy[0].line), a record of no live proposition")
            }
            return .examined
        }
        return [propositions("S4") { verdict($1) }, strays("S4") { verdict([$0]) }]
    }

    private var s5: [CheckReport.Rule] {
        let usable = !check.plan.isEmpty
        var article = CheckReport.Rule("S5", unit: .article)
        article.scope = ["the thesis", "the list of sections", "the list of paragraphs"]
        article.examined = [CheckReport.article]
        // The article's plans are well formed when each entry is; what the abstract opens is judged by proposition.
        article.findings = check.problems(of: "S5").filter { $0.position == nil && $0.line == nil }
            .map { .init(CheckReport.article, $0.severity.rawValue, $0.message) }

        var sections = notRun("S5", .section, "structure.json has no list of sections")
        if !names.sections.isEmpty {
            sections = block("S5", .section, names.sections.enumerated().map { index, name in
                (name, findings("S5", .section(index)), {
                    if !usable { return .skipped("the section list is not usable, so its parent and its paragraphs were not judged") }
                    if check.paragraphs.isEmpty { return .skipped("\(Self.noParagraphs), so its boundary and its root paragraph were not judged") }
                    if let bad = check.paragraphs.first(where: { $0.section == index && $0.headIsUnusable }) {
                        return .skipped("its paragraph `\(bad.id)` has a head that is not usable, so its tree was not judged whole")
                    }
                    return .examined
                })
            })
        }
        var paragraphs = notRun("S5", .paragraph, "structure.json has no list of paragraphs")
        if !names.paragraphs.isEmpty {
            paragraphs = self.paragraphs("S5") { index in
                if check.paragraphs.isEmpty { return .skipped("the paragraph list is not usable, so its head was not judged") }
                if !usable { return .skipped("\(Self.noSections), so neither the section of its head nor its tree was judged") }
                if let bad = check.paragraphs.first(where: { $0.section == check.paragraphs[index].section && $0.headIsUnusable }) {
                    return .skipped("paragraph `\(bad.id)` of its section has a head that is not usable, so its tree was not judged whole")
                }
                return .examined
            }
        }
        let abstract = propositions("S5") { position, own in
            if !usable { return .skipped("\(Self.noSections), so whether it is in the abstract is not known") }
            guard let end = check.endOfAbstract, position < end else { return .nothing }
            for record in own {
                guard let opens = record.data["opens"] else { continue }
                guard let items = opens.array else { return .skipped("its `opens` is not a list (S3)") }
                if !items.isEmpty, !items.contains(where: \.isObject) { return .skipped("no item of its `opens` is an object (S3)") }
            }
            return .examined
        }
        return [article, sections, paragraphs, abstract, strays("S5") { _ in .skipped(Self.stray) }]
    }

    private var s6: [CheckReport.Rule] {
        if check.plan.isEmpty { return [.proposition, .record].map { notRun("S6", $0, Self.noSections) } }
        func verdict(_ records: [StructureCheck.Record]) -> Verdict {
            if let lost = lost(records) { return .skipped(lost) }
            let announcements = opened(records).filter { $0.kind == "announcement" }
            if announcements.isEmpty { return .nothing }
            for commitment in announcements {
                guard let first = commitment.dischargedBy.first else { return .skipped("its announcement `\(commitment.id)` is never discharged (S4)") }
                if commitment.opened.position == nil { return .skipped(Self.stray) }
                if first.position == nil {
                    return .skipped("its announcement `\(commitment.id)` is first discharged by discourse line \(first.line), a record of no live proposition")
                }
            }
            return .examined
        }
        return [propositions("S6") { verdict($1) }, strays("S6") { verdict([$0]) }]
    }

    private var s7: [CheckReport.Rule] {
        if check.paragraphs.isEmpty { return [.proposition, .record, .paragraph].map { notRun("S7", $0, Self.noParagraphs) } }
        let sentences = propositions("S7") { position, own in
            if own.count > 1 { return .skipped("it has \(own.count) records, and only the head of the last one was compared") }
            switch check.heads[position] {
            case .root?: return .nothing
            case .pending?: return .skipped("its head is `pending`, so it has no arc yet")
            case nil: return .skipped("its head is not usable (S2)")
            case .at?:
                return unfinished[paragraph(of: position)].map { .skipped("\($0), so its arc was not compared with every arc of the paragraph") } ?? .examined
            }
        }
        return [sentences, strays("S7") { _ in .skipped(Self.stray) }, paragraphs("S7") { index in
            let paragraph = check.paragraphs[index]
            if paragraph.head == nil { return paragraph.headIsUnusable ? .skipped("its head is not usable (S5)") : .nothing }
            if let bad = check.paragraphs.first(where: { $0.section == paragraph.section && $0.head == nil && $0.headIsUnusable }) {
                return .skipped("paragraph `\(bad.id)` has a head that is not usable, so its arc was not compared with every arc of the section")
            }
            return .examined
        }]
    }

    private var s8: [CheckReport.Rule] {
        let relations = Set(StructureVocabulary.relations)
        return [propositions("S8") { position, own in
            var compared = false
            for record in own {
                if let also = record.data["also"], also != .null, also.array == nil { return .skipped("its `also` is not a list (S2)") }
                let head = record.data["head"], relation = record.data["relation"]
                let edges = (head == nil ? [] : [(head, relation, "its head")]) + (record.data["also"]?.array ?? []).map { ($0["to"], $0["relation"], "a target of its `also`") }
                for (target, relation, what) in edges {
                    if target?.string == "pending", what == "its head", relation == nil { continue }
                    guard let name = relation?.string, relations.contains(name) else { return .skipped("the relation of \(what) is not one of the ten (S2)") }
                    guard name == "basis" else { continue }
                    guard target?.string.flatMap({ check.ledger.positions[JSONKey($0)] }) != nil else {
                        return .skipped("\(what), with the relation `basis`, names no live proposition")
                    }
                    compared = true
                }
            }
            guard compared else { return .nothing }
            let line = check.ledger.live[position - 1].line
            if let id = own[0].id, let cites = check.ledger.cites[JSONKey(id)], cites.line != line {
                return .skipped("the `cites` it was compared with are those of line \(cites.line) of the ledger, which has the same id")
            }
            return .examined
        }, strays("S8") { _ in .skipped(Self.stray) }]
    }

    private var s9: [CheckReport.Rule] {
        func verdict(_ records: [StructureCheck.Record]) -> Verdict { records.contains { $0.data.has("move") } ? .examined : .nothing }
        let entries = check.structure["paragraphs"]?.array ?? []
        let types = entries.isEmpty ? notRun("S9", .paragraph, "structure.json has no list of paragraphs") : paragraphs("S9") { index in
            if !entries[index].isObject { return .skipped("it is not an object (S5)") }
            return entries[index].has("type") ? .examined : .nothing
        }
        return [propositions("S9") { verdict($1) }, strays("S9") { verdict([$0]) }, types]
    }
}
