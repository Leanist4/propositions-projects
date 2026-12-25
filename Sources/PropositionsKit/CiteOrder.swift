import Foundation

/// One citation that points to a proposition later in reading order.
public struct ForwardCitation: Equatable, Sendable {
    public let from: String
    public let fromLocation: String
    public let to: String
    public let toLocation: String
}

/// The result of the citation-order check.
public struct CiteOrderReport: Equatable, Sendable {
    /// How many citations were compared.
    public let checked: Int
    public let forward: [ForwardCitation]
    /// The forward citations that the sentence making them announces, because it opens a plan or an
    /// announcement; nil when no discourse file was given, so that none was looked for.
    public let announced: [ForwardCitation]?
    /// The forward citations made in the abstract, announced ones included; nil when the section list
    /// was not there or could not be used, so that the abstract is not known.
    public let abstract: [ForwardCitation]?
    /// What could not be read. When this is not empty the check is incomplete.
    public let unreadable: [String]
    /// Which propositions were examined and which were not, for the report file (issue 68).
    let units: CheckReport.Rule

    public var isComplete: Bool { unreadable.isEmpty }
}

/// The check behind the obligation `dependence.cites-backward`: every proposition a
/// proposition cites comes earlier in reading order. A roadmap or a promissory note may point
/// forward, and so may the abstract, which states results before the article gives them. Which
/// sentence is a roadmap or a note is read from the discourse sidecar, when it is given: a sentence
/// that opens a `plan` or an `announcement` (issue 93). Which propositions the abstract holds is read
/// from the structure sidecar, when it is there (issue 235). Any other forward citation is a warning.
public enum CiteOrder {
    /// `abstract` holds the ids of the propositions of the abstract; nil when they are not known.
    public static func check(ledger: Ledger, order: ReadingOrder, announcers: Announcers? = nil,
                             abstract: Set<String>? = nil) -> CiteOrderReport {
        var unreadable = ledger.unreadable + (announcers?.unreadable ?? [])
        var units = Units(ledger)
        var positions: [String: [Int]] = [:]
        var shown: [String: String] = [:]
        // Each proposition is judged from where it stands itself. An id used a second time is
        // R8's concern: citations of that id are judged against the first proposition that has it.
        var active: [(proposition: LedgerProposition, position: [Int], unit: String)] = []

        for (index, proposition) in ledger.propositions.enumerated() {
            let unit = units.names[index]
            if proposition.retired {
                units.rule.skipped.append(.init(unit, "it is retired"))
                continue
            }
            guard let location = proposition.location else {
                let raw = proposition.rawLocation.map { "'\($0)'" } ?? "missing"
                units.rule.skipped.append(.init(unit, "its location is \(raw), not [<file>.tex:]L<a>[-L<b>]"))
                unreadable.append(
                    "line \(proposition.ledgerLine): the location of \(proposition.id) is \(raw), not [<file>.tex:]L<a>[-L<b>]")
                continue
            }
            guard let position = order.position(file: location.file, line: location.start) else {
                units.rule.skipped.append(.init(unit, "its location names \(location.file ?? order.mainName), which the input tree does not hold"))
                unreadable.append(
                    "line \(proposition.ledgerLine): the location of \(proposition.id) names \(location.file ?? order.mainName), which the input tree does not hold")
                continue
            }
            if positions[proposition.id] == nil {
                positions[proposition.id] = position
                shown[proposition.id] = proposition.rawLocation ?? ""
            }
            active.append((proposition, position, unit))
        }

        var checked = 0
        var forward: [ForwardCitation] = []
        var announced: [ForwardCitation] = []
        var inAbstract: [ForwardCitation] = []
        for (proposition, here, unit) in active {
            var compared = 0
            var findings: [CheckReport.Finding] = []
            var notCompared: [String] = []
            for cited in proposition.cites {
                // An id the ledger does not hold, a retired one, or one whose position is unknown.
                guard let there = positions[cited] else {
                    notCompared.append("the cited \(cited) \(units.whyNoPlace(cited))")
                    continue
                }
                checked += 1
                if here == there {
                    notCompared.append("the cited \(cited) starts on the same line, so its location does not say which comes first")
                    continue
                }
                compared += 1
                if let note = units.sharedID(cited) { notCompared.append(note) }
                if ReadingOrder.precedes(here, there) {
                    let citation = ForwardCitation(
                        from: proposition.id, fromLocation: proposition.rawLocation ?? "",
                        to: cited, toLocation: shown[cited] ?? "")
                    if abstract?.contains(proposition.id) == true {
                        inAbstract.append(citation)
                        findings.append(units.later(citation, unit, "info", ", in a citation made in the abstract"))
                    } else if announcers?.ids.contains(proposition.id) == true {
                        announced.append(citation)
                        findings.append(units.later(citation, unit, "info", ", and the sentence announces what comes later"))
                    } else {
                        forward.append(citation)
                        findings.append(units.later(citation, unit, "warning", ""))
                    }
                }
            }
            if proposition.citesUnreadable {
                units.rule.skipped.append(.init(unit, "its cites is not a list of strings"))
            } else if proposition.cites.isEmpty {
                units.rule.nothingToCompare.append(unit)
            } else if compared == 0 {
                units.rule.skipped.append(.init(unit, "no citation was compared: " + notCompared.joined(separator: "; ")))
            } else {
                units.rule.examined.append(unit)
                units.rule.findings += findings + notCompared.map { .init(unit, "warning", "not compared: \($0)") }
            }
        }
        units.rule.scope = order.skippedImports.map(CheckReport.unreadImport)
            + (announcers?.unreadable ?? []).map { "an announcement would not be known: \($0)" }
        return CiteOrderReport(checked: checked, forward: forward,
                               announced: announcers == nil ? nil : announced,
                               abstract: abstract == nil ? nil : inAbstract, unreadable: unreadable, units: units.rule)
    }

    /// What the report file says of the propositions, and how it names them.
    private struct Units {
        var rule = CheckReport.Rule("order:cites", unit: .proposition)
        let names: [String]
        /// The lines of the propositions with an id, retired or not.
        private let holders: [String: [LedgerProposition]]

        init(_ ledger: Ledger) {
            names = CheckReport.names(of: ledger.propositions.map { ($0.ledgerLine, $0.id, $0.retired) })
            holders = Dictionary(grouping: ledger.propositions, by: \.id)
            rule.skipped = ledger.unreadLines.map { .init("line \($0.line)", $0.reason) }
        }

        func whyNoPlace(_ id: String) -> String {
            guard let found = holders[id] else { return "is no proposition of the ledger" }
            return found.allSatisfy(\.retired) ? "is retired" : "has a location that cannot be used"
        }

        /// A citation is compared with the first proposition of an id that several have.
        func sharedID(_ id: String) -> String? {
            let live = (holders[id] ?? []).filter { !$0.retired }
            guard live.count > 1 else { return nil }
            return "the cited \(id) is the id of \(live.count) propositions, on the lines \(live.map { "\($0.ledgerLine)" }.joined(separator: ", ")); only the first with a location that can be used was compared"
        }

        func later(_ citation: ForwardCitation, _ unit: String, _ severity: String, _ why: String) -> CheckReport.Finding {
            .init(unit, severity, "at \(citation.fromLocation) it cites \(citation.to) (\(citation.toLocation)), which comes later\(why)")
        }
    }

    /// The lines the command prints: one per unreadable item, one per warning, then the count.
    public static func render(_ report: CiteOrderReport) -> [String] {
        var lines = report.unreadable.map { "UNREADABLE cite-order: \(visible($0))" }
        for (word, citations) in [("WARN", report.forward), ("ANNOUNCED", report.announced ?? []),
                                  ("ABSTRACT", report.abstract ?? [])] {
            lines += citations.map {
                "\(word) cite-order: \(visible($0.from)) (\(visible($0.fromLocation))) cites \(visible($0.to)) (\(visible($0.toLocation))), which comes later"
            }
        }
        lines.append("cite-order: \(report.forward.count) forward citation(s) among \(report.checked) citation(s) checked")
        if let announced = report.announced {
            lines.append("cite-order: \(announced.count) more forward citation(s) announced by the sentence that makes them")
        }
        if let abstract = report.abstract {
            lines.append("cite-order: \(abstract.count) more forward citation(s) made in the abstract")
        }
        if !report.isComplete {
            lines.append("cite-order: incomplete, \(report.unreadable.count) item(s) could not be read")
        }
        return lines
    }

    /// Text from a ledger with its control characters written as escapes, so that an id or a
    /// location cannot start a line of its own in the output.
    static func visible(_ text: String) -> String {
        var out = ""
        for scalar in text.unicodeScalars {
            let hidden = scalar.properties.generalCategory == .control
                || scalar.properties.generalCategory == .format
                || scalar.properties.generalCategory == .lineSeparator
                || scalar.properties.generalCategory == .paragraphSeparator
            if hidden {
                out += "\\u{" + String(scalar.value, radix: 16, uppercase: true) + "}"
            } else {
                out.unicodeScalars.append(scalar)
            }
        }
        return out
    }

    /// The object the command prints with `--json`.
    public static func renderJSON(_ report: CiteOrderReport) throws -> String {
        func rows(_ citations: [ForwardCitation]) -> [[String: String]] {
            citations.map { ["from": $0.from, "fromLocation": $0.fromLocation, "to": $0.to, "toLocation": $0.toLocation] }
        }
        var object: [String: Any] = [
            "checked": report.checked, "forward": rows(report.forward), "unreadable": report.unreadable,
        ]
        if let announced = report.announced { object["announced"] = rows(announced) }
        if let abstract = report.abstract { object["abstract"] = rows(abstract) }
        let data = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes])
        return String(decoding: data, as: UTF8.self)
    }
}
