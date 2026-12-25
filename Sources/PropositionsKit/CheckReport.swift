import CryptoKit
import Foundation

/// What each rule of a check looked at (issue 68). The printed output of a check names the units
/// with a finding; this report also names the units the rule examined, those that gave it nothing to
/// compare, and those it did not examine, with the reason.
public struct CheckReport: Equatable, Sendable {
    /// A file as it was read: the path as the command shows it, and the SHA-256 of the bytes that were
    /// judged. A file is told from a later one by its bytes, not by its date.
    public struct Input: Equatable, Sendable {
        public let path: String
        public let sha256: String

        public init(path: String, bytes: Data) {
            self.path = path
            sha256 = CheckReport.digest(bytes)
        }

        init(path: String, sha256: String) {
            self.path = path
            self.sha256 = sha256
        }
    }

    /// What a rule judges one of.
    public enum Unit: String, Sendable {
        case proposition, record, paragraph, section, article, file
        /// A name, as the code pass compares the names of the documents with those of the scripts.
        case name
    }

    /// A unit a rule did not examine, and why.
    public struct Skipped: Equatable, Sendable {
        public let unit: String
        public let reason: String

        public init(_ unit: String, _ reason: String) {
            self.unit = unit
            self.reason = reason
        }
    }

    /// A finding, on a unit the rule examined.
    public struct Finding: Equatable, Sendable {
        public let unit: String
        /// `error`, `warning` or `info`.
        public let severity: String
        public let message: String

        public init(_ unit: String, _ severity: String, _ message: String) {
            self.unit = unit
            self.severity = severity
            self.message = message
        }
    }

    /// One rule. A unit is in exactly one of `examined`, `nothingToCompare` and `skipped`.
    public struct Rule: Equatable, Sendable {
        public let id: String
        public let unit: Unit
        public var examined: [String] = []
        /// Examined, and the rule asks nothing of it: a proposition outside any theorem, for R9.
        public var nothingToCompare: [String] = []
        public var skipped: [Skipped] = []
        public var findings: [Finding] = []
        /// For a rule that judges a whole article or file: what it read of it, one phrase each.
        public var scope: [String] = []
        /// Why the rule did not run at all; then the other lists are empty.
        public var notRun: String?

        public init(_ id: String, unit: Unit) {
            self.id = id
            self.unit = unit
        }
    }

    /// The version of the tool that made the run.
    public var version: String = PropositionsVersion.current
    public let command: String
    /// The options that change what a rule asks for, as `name: value`; empty for the default.
    public var mode: [String: String]
    public var inputs: [Input]
    public var rules: [Rule]

    public init(command: String, mode: [String: String] = [:], inputs: [Input] = [], rules: [Rule] = []) {
        self.command = command
        self.mode = mode
        self.inputs = inputs
        self.rules = rules
    }

    public static func digest(_ bytes: Data) -> String {
        SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
    }

    /// What is wrong with the report itself: a unit in two of the lists of a rule or twice in one, a
    /// finding on a unit the rule did not examine, or a rule that did not run and still names a unit.
    var problems: [String] {
        rules.flatMap { rule -> [String] in
            var out: [String] = []
            var seen: Set<JSONKey> = []
            let units = rule.examined + rule.nothingToCompare + rule.skipped.map(\.unit)
            for unit in units where !seen.insert(JSONKey(unit)).inserted { out.append("\(rule.id): \(unit) is listed twice") }
            let examined = Set(rule.examined.map { JSONKey($0) })
            for finding in rule.findings where !examined.contains(JSONKey(finding.unit)) {
                out.append("\(rule.id): a finding on \(finding.unit), which was not examined")
            }
            if rule.notRun != nil, !units.isEmpty { out.append("\(rule.id): did not run and names units") }
            return out
        }
    }

    /// The report as JSON: one rule to a block, keys in a fixed order, so that two reports can be compared.
    public var json: [String] {
        func q(_ text: String) -> String { JSONValue.quoted(text) }
        func list(_ items: [String]) -> String { "[" + items.joined(separator: ", ") + "]" }
        func block(_ key: String, _ items: [String], last: Bool, indent: String) -> [String] {
            let end = last ? "" : ","
            if items.isEmpty { return ["\(indent)\(q(key)): []\(end)"] }
            return ["\(indent)\(q(key)): ["] + items.enumerated().map { "\(indent)  \($1)" + ($0 == items.count - 1 ? "" : ",") }
                + ["\(indent)]\(end)"]
        }
        var out = ["{", "  \"report\": 1,", "  \"tool\": \(q("propositions")),", "  \"version\": \(q(version)),",
                   "  \"command\": \(q(command)),",
                   "  \"mode\": {" + mode.sorted { $0.key < $1.key }.map { "\(q($0.key)): \(q($0.value))" }.joined(separator: ", ") + "},"]
        out += block("inputs", inputs.map { "{\"path\": \(q($0.path)), \"sha256\": \(q($0.sha256))}" }, last: false, indent: "  ")
        out.append(rules.isEmpty ? "  \"rules\": []" : "  \"rules\": [")
        for (index, rule) in rules.enumerated() {
            out += ["    {", "      \"id\": \(q(rule.id)),", "      \"unit\": \(q(rule.unit.rawValue)),"]
            if let reason = rule.notRun { out.append("      \"not_run\": \(q(reason)),") }
            if !rule.scope.isEmpty { out.append("      \"scope\": \(list(rule.scope.map(q))),") }
            out += block("examined", rule.examined.map(q), last: false, indent: "      ")
            out += block("nothing_to_compare", rule.nothingToCompare.map(q), last: false, indent: "      ")
            out += block("skipped", rule.skipped.map { "{\"unit\": \(q($0.unit)), \"reason\": \(q($0.reason))}" }, last: false, indent: "      ")
            out += block("findings", rule.findings.map {
                "{\"unit\": \(q($0.unit)), \"severity\": \(q($0.severity)), \"message\": \(q($0.message))}"
            }, last: true, indent: "      ")
            out.append(index == rules.count - 1 ? "    }" : "    },")
        }
        if !rules.isEmpty { out.append("  ]") }
        out.append("}")
        return out
    }
}
