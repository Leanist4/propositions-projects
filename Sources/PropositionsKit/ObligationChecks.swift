import Foundation

/// Which command and which rule of its report stand behind each check id of the obligations table, and which
/// entry and which weight a finding has there (issue 71). Everything the outcome rules know about a single
/// check is in this file; a new check is one line in `all`, and a new layer of the proofread walk or a new
/// reading is one in `Reading`, with a line in `ToName` when its record has to name more than the proposition.
enum ObligationChecks {
    // MARK: - The commands

    /// A file of the article that a report has to have judged.
    enum Need { case ledger, meta, structure, discourse, records, main, tree }

    struct Command {
        let name: String
        /// What its `mode` may hold. Any other key says that the run asked for less than the rule does.
        var modes: Set<String> = []
        let needs: [Need]
        /// Whether it reads files that are not among the article's own: a bibliography, a vocabulary, the code.
        var readsOthers = false
    }

    static let commands = [
        // `strict` changes the exit code and no finding.
        Command(name: "validate ledger", modes: ["strict"], needs: [.ledger, .meta, .tree]),
        // `partial` accepts what a finished article may not have.
        Command(name: "validate structure", needs: [.ledger, .structure, .discourse], readsOthers: true),
        Command(name: "validate verification", needs: [.ledger, .records], readsOthers: true),
        // `lines` is always there; `ObligationOutcomes` asks for every line of the body. `ObligationReports` looks at `main`.
        Command(name: "validate coverage", modes: ["lines", "main"], needs: [.ledger]),
        // Without `tex` it goes by the line numbers alone, and has not judged the tree.
        Command(name: "ledger-order", modes: ["tex"], needs: [.ledger, .tree]),
        // The two files by which a forward citation is one that the criterion allows.
        Command(name: "cite-order", modes: ["discourse", "structure"], needs: [.ledger, .tree]),
        Command(name: "placement", needs: [.ledger, .structure]),
        Command(name: "placeholders", needs: [.tree]),
        Command(name: "audit symbols", needs: [.tree]),
        Command(name: "audit citations", needs: [.tree], readsOthers: true),
        // More places to look for labels turn an error into a warning, which still has to be judged.
        Command(name: "audit code", modes: ["latex-source-root"], needs: [.main], readsOthers: true),
        Command(name: "revise check", needs: [.ledger], readsOthers: true),
    ]

    // MARK: - The checks

    struct Check {
        let id: String
        let command: String
        /// The ids of its rules in the report of the command.
        let rules: [String]
    }

    static let all: [Check] = ledgerRules + structureRules + recordRules + auditRules + single

    private static let ledgerRules: [Check] = ["1", "1.5", "2", "3", "4", "7", "8", "9", "10", "11", "12", "13"].map { (rule: String) -> Check in
        Check(id: "ledger:R\(rule)", command: "validate ledger", rules: ["R\(rule)"])
    }
    private static let structureRules: [Check] = (1...9).map { (rule: Int) -> Check in
        Check(id: "structure:S\(rule)", command: "validate structure", rules: ["S\(rule)"])
    }
    private static let recordRules: [Check] = (1...6).map { (rule: Int) -> Check in
        Check(id: "records:V\(rule)", command: "validate verification", rules: ["V\(rule)"])
    }
    private static let auditRules: [Check] = [
        Check(id: "audit:R1", command: "audit symbols", rules: ["R1"]),
        Check(id: "audit:R2", command: "audit citations", rules: ["R2", "R2-bis"]),
        Check(id: "audit:R3", command: "audit code", rules: ["R3"]),
    ]
    private static let single: [Check] = [
        Check(id: "ledger:profile", command: "validate ledger", rules: ["PROFILE"]),
        Check(id: "records:not-refuted", command: "validate verification", rules: ["not-refuted"]),
        Check(id: "coverage:text", command: "validate coverage", rules: ["coverage:text"]),
        Check(id: "order:ledger", command: "ledger-order", rules: ["order:ledger"]),
        Check(id: "order:cites", command: "cite-order", rules: ["order:cites"]),
        Check(id: "ledger:replaced-by", command: "revise check", rules: ["ledger:replaced-by"]),
        Check(id: "placement:hypothesis", command: "placement", rules: ["placement:hypothesis"]),
        Check(id: "placement:interpretation", command: "placement", rules: ["placement:interpretation"]),
        Check(id: "placeholder:left", command: "placeholders", rules: ["placeholder:left"]),
    ]

    static func check(_ id: String) -> Check? { all.first { $0.id == id } }

    // MARK: - What a reading has to have read

    /// What a favourable record has to name among its inputs besides the proposition itself. What the check
    /// compares the proposition with has to be there: else a change of it is not seen.
    struct ToName {
        /// Each proposition in `cites`, as `cited_proposition`.
        var cited = false
        /// An artifact, at least one.
        var artifact = false
        /// Each proposition of a comparison group that the proposition belongs to.
        var compared = false
        /// These files of the article, those of them that it has.
        var files: [Need] = []
    }

    /// The layers of the walk that are not here need the proposition alone. The readings are those of
    /// `docs/READINGS.md`, with the inputs that it lists.
    private static let toName: [String: ToName] = [
        "proofread:L4": ToName(cited: true),
        // The three layers that are read across the manuscript, where a change elsewhere can break the finding.
        "proofread:E6": ToName(artifact: true, files: [.tree]),
        "proofread:E8": ToName(artifact: true, files: [.tree]),
        "proofread:E10": ToName(artifact: true, files: [.tree]),
        "proofread:contradiction": ToName(compared: true, files: [.tree]),
        "proofread:structure": ToName(files: [.structure, .discourse, .tree]),
        "proofread:profile": ToName(files: [.meta, .tree]),
        "proofread:data-class": ToName(files: [.tree]),
        "proofread:interpretation": ToName(files: [.structure, .tree]),
    ]

    static func toName(_ check: String) -> ToName {
        toName[check] ?? ToName(artifact: Reading.empirical.checks.contains(check))
    }

    // MARK: - What a finding weighs

    enum Weight {
        /// It says that the criterion is broken.
        case against
        /// Someone has to say whether the criterion is broken.
        case toJudge
        /// It lists what the criterion allows.
        case none
    }

    /// The severity of the report decides, with three exceptions.
    static func weight(_ check: String, _ severity: String) -> Weight {
        switch (check, severity) {
        // A finished ledger leaves text outside every proposition that belongs there: a title, the bibliography.
        case ("coverage:text", "error"): .toJudge
        // The finding is itself a verdict that someone reached. A later record replaces it by naming it.
        case ("records:not-refuted", "warning"): .against
        // A retired text that is gone, a claim type that need not be cited, a forward citation that is announced.
        case ("ledger:R1", "info"), ("ledger:R3", "info"), ("order:cites", "info"): .none
        case (_, "error"): .against
        default: .toJudge
        }
    }

    // MARK: - Which entry a finding counts for

    /// A finding with what is needed to tell its entry.
    struct Located {
        let rule: String
        let unit: CheckReport.Unit
        let finding: CheckReport.Finding
        /// What the ledger says of the proposition the finding is on; nil when it is on something else.
        let retirement: LedgerValidator.Retirement?
        /// Whether the code pass has it from the names that the code defines.
        let isOfDefinition: Bool

        /// It says that the check left out a file or a part of one, so every entry of the check rests on less.
        var isUnread: Bool { finding.message.hasPrefix("not read: ") || finding.message.hasPrefix("no name taken from ") }
        fileprivate var isThesis: Bool { finding.message.hasPrefix("thesis ") }
        /// S4 writes the kind of the commitment after its id, which holds no space.
        fileprivate var isSetup: Bool { finding.message.contains("` (setup) opened here was never discharged") }
    }

    /// One of several entries that name one check.
    struct Route {
        let entry: String
        let check: String
        /// The rules that decide it, when they are not all those of the check.
        var rules: [String]?
        /// The kinds of unit it looks at, when they are not all.
        var units: Set<CheckReport.Unit>?
        let takes: @Sendable (Located) -> Bool
    }

    /// The entries of each check that several of them name. A finding that none of them takes counts for all
    /// of them.
    static let routes = [
        // A malformed block retires nothing, so a text that is missing is one too few and the block is wrong as well.
        Route(entry: "index.text-in-manuscript", check: "ledger:R1") { located in
            if case .wellFormed = located.retirement { false } else { located.finding.severity == "error" }
        },
        Route(entry: "index.retirements-hold", check: "ledger:R1") { $0.retirement.map { $0 != .none } ?? false },
        Route(entry: "index.proposition-is-cited", check: "ledger:R3") { $0.finding.severity == "warning" },
        Route(entry: "dependence.cites-acyclic", check: "ledger:R3") { $0.finding.severity == "error" },
        Route(entry: "commitment.kept", check: "structure:S4") { !$0.isSetup && $0.finding.severity == "error" },
        Route(entry: "commitment.setups-used", check: "structure:S4") { $0.isSetup },
        // An id in the thesis that names no live proposition leaves the thesis unstated; the plans are in order.
        Route(entry: "completeness.thesis-stated", check: "structure:S5", units: [.article]) { $0.isThesis },
        Route(entry: "index.plans-well-formed", check: "structure:S5", units: [.article, .section, .paragraph]) { $0.unit != .article || !$0.isThesis },
        Route(entry: "index.abstract-opens-nothing", check: "structure:S5", units: [.proposition, .record]) { _ in true },
        Route(entry: "completeness.no-leaked-labels", check: "audit:R2", rules: ["R2"]) { _ in true },
        Route(entry: "truth.cited-keys-have-entries", check: "audit:R2", rules: ["R2-bis"]) { $0.finding.severity != "info" },
        Route(entry: "completeness.bibliography-entries-cited", check: "audit:R2", rules: ["R2-bis"]) { $0.finding.severity == "info" },
        // A document that names a label of the manuscript is asked about here too, as every other finding of the pass.
        Route(entry: "consistency.code-references-defined", check: "audit:R3") { !$0.isOfDefinition },
        Route(entry: "consistency.code-symbols-mentioned", check: "audit:R3") { $0.isOfDefinition },
    ]

    static func route(_ entry: ObligationTable.Entry) -> Route? { routes.first { $0.entry == entry.id && $0.check == entry.check } }

    /// The one warning for which each entry with `on_warning: info` was reviewed. Anything else that the check
    /// reports there has to be judged.
    private static let reviewed: [(entry: String, check: String, isIt: @Sendable (Located) -> Bool)] = [
        ("index.proposition-is-cited", "ledger:R3", { $0.finding.message.hasPrefix("orphan: ") }),
        ("index.arcs-do-not-cross", "structure:S7", { $0.finding.severity == "warning" && !$0.finding.message.hasPrefix("not judged: ") }),
        ("consistency.code-symbols-mentioned", "audit:R3", { $0.isOfDefinition }),
        ("completeness.bibliography-entries-cited", "audit:R2", { $0.finding.severity == "info" }),
    ]

    static func isReviewed(_ located: Located, under entry: ObligationTable.Entry) -> Bool {
        entry.isInformation && reviewed.contains { $0.entry == entry.id && $0.check == entry.check && $0.isIt(located) }
    }

    // MARK: - The table and this file

    /// Why the outcome of an entry could not be told, or nil: a check that is not known, an entry beside
    /// others of its check for which no route is written, or one whose warnings nobody reviewed as information.
    static func problem(of entries: [ObligationTable.Entry]) -> String? {
        for entry in entries {
            guard let id = entry.check else { continue }
            if entry.methods != nil {
                guard Reading.everyLayer.contains(id) else { return "entry '\(entry.id)': \(id) is no check that a reading covers" }
            } else if check(id) == nil {
                return "entry '\(entry.id)': this command does not know the check \(id)"
            }
            if entry.isInformation, !reviewed.contains(where: { $0.entry == entry.id && $0.check == id }) {
                return "entry '\(entry.id)': on_warning is info, and this command does not know for which warning"
            }
        }
        for id in all.map(\.id) {
            let known = Set(routes.filter { $0.check == id }.map(\.entry)), ids = Set(entries.filter { $0.check == id }.map(\.id))
            if known.isEmpty ? ids.count > 1 : !ids.isEmpty && ids != known {
                return "the entries of \(id) are \(ids.sorted().joined(separator: ", ")), and this command can tell the findings apart only for "
                    + (known.isEmpty ? "one entry" : known.sorted().joined(separator: ", "))
            }
        }
        return nil
    }
}
