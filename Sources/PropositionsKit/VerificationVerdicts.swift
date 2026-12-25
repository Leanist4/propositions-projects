/// Which verdicts on a proposition count now (issue 62): the one rule that `records:not-refuted` applies
/// and that the outcome rules of the obligations table (issue 71) are to use.
///
/// Verdicts are kept apart by proposition, by method and by reading, that is, by the set of checks the
/// record covers; a judgement on a warning is kept apart by the warning it judges. So a walk of the
/// derivation cannot hide what a walk of the data found. Within one of these:
///
/// 1. A record that another one names in `supersedes` is replaced. It stays replaced when that other
///    record is replaced or out of date later on.
/// 2. `unresolved` and `not_attempted` are no verdicts: they do not count and they replace nothing.
/// 3. A record with an input that has changed since it was read is out of date and does not count.
/// 4. Of the records of the earlier format only the latest verdict counts: the greatest `checked_at`, and
///    on the same day the later line. It is picked before the replaced records are left out, so that an
///    earlier one does not come back when the latest is replaced. Nothing else goes by date.
/// 5. Of the verdicts that are left the unfavourable one stands: `refuted`, then `partial`, then `supported`.
///
/// A record that does not show whether its inputs are the present ones counts when it is unfavourable;
/// when it is `supported` it stands, and `isCurrent` says that nothing shows it to be about the present version.
public enum VerificationVerdicts {
    public enum Currency: Equatable, Sendable {
        /// Every input is as it was read, and the proposition itself is one of them.
        case current
        /// At least one input has changed, or is no longer there.
        case outdated
        /// The record does not say what it read, or a file it names cannot be read.
        case unknown
    }

    /// The verdict of one method, by one reading, on one proposition.
    public struct Verdict: Sendable {
        public let propID: String
        public let method: String
        public let covers: [String]
        public let judges: VerificationRecord.Judged?
        /// The status that stands, or nil when no record counts.
        public let status: String?
        /// The records with that status.
        public let records: [VerificationRecord]
        /// Whether one of them was made on the present inputs.
        public let isCurrent: Bool
        /// The unfavourable records that no longer count because an input has changed, each when no record
        /// on the present inputs that carries the verdict lists every input it lists: a reading that leaves
        /// one out does not show that it read the present version of what was found wrong.
        public let outdated: [VerificationRecord]

        public var isAgainst: Bool { status == "refuted" || status == "partial" }
    }

    /// `records` are the valid records of a sidecar in the order of the file. The verdicts come in the
    /// order in which their propositions are first named, and for one proposition by method and reading.
    public static func verdicts(_ records: [VerificationRecord], currency: (VerificationRecord) -> Currency) -> [Verdict] {
        struct Scope: Hashable {
            let method: JSONKey, covers: [JSONKey], judged: [JSONKey]
        }
        var propositions: [JSONKey] = []
        var groups: [JSONKey: [Scope: [VerificationRecord]]] = [:]
        for record in records {
            let id = JSONKey(record.propID)
            if groups[id] == nil { propositions.append(id) }
            let scope = Scope(method: JSONKey(record.method), covers: record.covers.map { JSONKey($0) },
                              judged: record.judges.map { [JSONKey($0.check), JSONKey($0.finding)] } ?? [])
            groups[id, default: [:]][scope, default: []].append(record)
        }
        let replaced = replacedDigests(records)
        return propositions.flatMap { id in
            groups[id]!.values.map { verdict(of: $0, replaced: replaced, currency: currency) }.sorted {
                ($0.method, $0.covers.joined(separator: " "), $0.judges?.check ?? "", $0.judges?.finding ?? "")
                    < ($1.method, $1.covers.joined(separator: " "), $1.judges?.check ?? "", $1.judges?.finding ?? "")
            }
        }
    }

    /// The digests of the records that a record with a verdict replaces.
    static func replacedDigests(_ records: [VerificationRecord]) -> Set<String> {
        Set(records.filter(\.hasVerdict).flatMap(\.supersedes))
    }

    private static func verdict(of group: [VerificationRecord], replaced: Set<String>,
                                currency: (VerificationRecord) -> Currency) -> Verdict {
        let withVerdict = group.filter(\.hasVerdict)
        var latest: VerificationRecord?
        for record in withVerdict where record.isPlain && latest.map({ $0.checkedAt <= record.checkedAt }) ?? true { latest = record }
        let judged = withVerdict.filter { !replaced.contains($0.digest) && (!$0.isPlain || $0.line == latest?.line) }
            .map { (record: $0, currency: currency($0)) }
        let counted = judged.filter { $0.currency != .outdated }
        let status = ["refuted", "partial", "supported"].first { status in counted.contains { $0.record.status == status } }
        let carriers = counted.filter { $0.record.status == status }
        let current = carriers.filter { $0.currency == .current }.map(\.record)
        let outdated = judged.filter { $0.currency == .outdated && $0.record.isAgainst }.map(\.record)
        return Verdict(propID: group[0].propID, method: group[0].method, covers: group[0].covers, judges: group[0].judges,
                       status: status, records: carriers.map(\.record), isCurrent: !current.isEmpty,
                       outdated: outdated.filter { old in !current.contains { $0.lists(everyInputOf: old) } })
    }

    /// Each `cross_model` record that names its model, with the `proofread` records whose reading it
    /// repeats: on the same proposition, sharing a check with it, naming their model, and neither replaced
    /// nor out of date. A judgement on a warning is no reading of a proposition.
    static func secondReadings(_ records: [VerificationRecord], currency: (VerificationRecord) -> Currency)
        -> [(second: VerificationRecord, first: [VerificationRecord])]
    {
        let replaced = replacedDigests(records)
        let named = records.filter { $0.model != nil && $0.judges == nil }
        let first = Dictionary(grouping: named.filter { $0.method == "proofread" && $0.hasVerdict && !replaced.contains($0.digest) }) {
            JSONKey($0.propID)
        }
        return named.filter { $0.method == "cross_model" }.map { second in
            (second, (first[JSONKey(second.propID)] ?? []).filter { first in
                (first.covers.isEmpty && second.covers.isEmpty || !Set(first.covers).isDisjoint(with: second.covers))
                    && currency(first) != .outdated
            })
        }
    }

    /// The `cross_model` records that are no second reading, because a first one names the same model.
    public static func sameModel(_ records: [VerificationRecord], currency: (VerificationRecord) -> Currency)
        -> [(second: VerificationRecord, first: VerificationRecord)]
    {
        secondReadings(records, currency: currency).compactMap { second, first in
            first.first { JSONKey($0.model!) == JSONKey(second.model!) }.map { (second, $0) }
        }
    }
}
