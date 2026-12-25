import Foundation

/// R4 of the ledger validator: two patterns of contradiction, each written for the words of one manuscript
/// (docs/SCHEMA.md, Validator rules, 4).
extension LedgerValidator {
    /// Whether the tokens stand in the text one after another with only white space between them, the first
    /// one at the start of a word.
    static func holds(_ tokens: [String], in text: String, ignoringCase: Bool = false) -> Bool {
        let scalars = Array(text.unicodeScalars)
        func same(_ a: Unicode.Scalar, _ b: Unicode.Scalar) -> Bool {
            // Python takes the long s for an s too when letter case does not count.
            a == b || ignoringCase && (a.properties.lowercaseMapping.unicodeScalars.elementsEqual([b]) || a == "\u{17F}" && b == "s")
        }
        return scalars.indices.contains { start in
            guard start == 0 || !MappedText.isWord(scalars[start - 1]) else { return false }
            var at = start
            for (number, token) in tokens.enumerated() {
                if number > 0 { while at < scalars.count, PythonText.isSpace(scalars[at]) { at += 1 } }
                for scalar in token.unicodeScalars {
                    guard at < scalars.count, same(scalars[at], scalar) else { return false }
                    at += 1
                }
            }
            return true
        }
    }

    private static let boundary = (["eta", "(", "1", ",", "s", ")", "=", "s"], ["η", "(", "1", ",", "s", ")", "=", "s"])
    private static let general = (["eta", "(", "lambda", ",", "s", ")", "=", "f", "(", "s", ")"],
                                  ["η", "(", "λ", ",", "s", ")", "=", "f", "(", "s", ")"])
    /// An axiom with one of these does not hold everywhere, but in the theorems that call for it.
    private static let conditionalPhrases = [
        "imposed locally", "invoked locally", "applied locally", "not part of universal", "not universal",
        "framework of \\citet{doblehsu", "per doblehsu2020", "per gselmanndoblehsu2025", "conditional boundary",
        "conditional in theorems",
    ]
    private static let extensionPhrases = ["f may be any", "any continuous map", "f-extended"]

    /// Whether one of the strings of `asserts` passes; the strings after it are not read.
    private static func asserts(_ row: LedgerRow, _ passes: (String) -> Bool) throws -> Bool {
        for item in try row.items("asserts") {
            guard let text = item.string else { throw row.stop("an item of `asserts` is not a string") }
            if passes(text) { return true }
        }
        return false
    }

    private static func says(_ text: String, _ phrases: [String]) -> Bool {
        let lower = text.lowercased()
        return phrases.contains { PythonText.contains(lower, $0) }
    }

    mutating func checkContradictions() throws {
        func states(_ row: LedgerRow, _ type: String, _ pattern: ([String], [String])) throws -> Bool {
            guard row["claim_type"] == .string(type) else { return false }
            return try LedgerValidator.asserts(row) {
                LedgerValidator.holds(pattern.0, in: $0, ignoringCase: true) || LedgerValidator.holds(pattern.1, in: $0)
            }
        }
        var rule = CheckReport.Rule("R4", unit: .article)
        var conditional: [LedgerRow] = []
        let axiom = try rows.first { row in
            guard try states(row, "axiom", LedgerValidator.boundary) else { return false }
            let isConditional = try LedgerValidator.asserts(row) { LedgerValidator.says($0, LedgerValidator.conditionalPhrases) }
            if isConditional { conditional.append(row) }
            return !isConditional
        }
        let hypothesis = try rows.first { try states($0, "hypothesis", LedgerValidator.general) }
        let extended = try rows.first { try LedgerValidator.asserts($0) { LedgerValidator.says($0, LedgerValidator.extensionPhrases) } }
        let introducers = try rows.filter { row in
            if let text = row["introduces"]?.string { return PythonText.contains(text, "H") }
            return try row.items("introduces").contains(.string("H"))
        }

        rule.scope = ["the claim_type, asserts and introduces of \(rows.count) proposition(s), against two patterns in the words of one manuscript: other words for the same contradiction are not found"]
        func part(_ row: LedgerRow?, _ what: String) -> String { row.map { "\(what): \($0.unit)" } ?? "\(what): none" }
        rule.scope.append("pattern A, " + [
            part(axiom, "an axiom that eta(1,s) = s"), part(hypothesis, "a hypothesis that eta(lambda,s) = f(s)"),
            part(extended, "a claim that f may be any map"),
        ].joined(separator: "; ") + (conditional.isEmpty ? "" : "; axioms stated for some theorems only: \(named(conditional))"))
        rule.scope.append("pattern C, " + part(introducers.first, "the first proposition that introduces H")
            + (introducers.count > 1 ? "; not examined, because they come later: \(named(Array(introducers.dropFirst())))" : ""))
        let hasSubject = axiom != nil || !conditional.isEmpty || hypothesis != nil || extended != nil || !introducers.isEmpty
        if hasSubject { rule.examined = [CheckReport.article] } else { rule.nothingToCompare = [CheckReport.article] }

        if axiom != nil, hypothesis != nil, extended != nil {
            fail(&rule, CheckReport.article, Finding("PATTERN-A", "boundary axiom η(1,s)=s + hypothesis η=f(s) + 'f may be any' claim → contradiction: boundary forces f=id (Iverson framework)"))
        }
        let hasContradiction = !rule.findings.isEmpty
        if let first = introducers.first, try !LedgerValidator.asserts(first, {
            PythonText.contains($0, "H(0) = 0") || LedgerValidator.says($0, ["boundary"])
        }) {
            let message = "H is introduced as bijection but no 'H(0) = 0' boundary asserted — potential #61-style incoherence"
            warnings.append(("R4", Finding(first, message)))
            rule.findings.append(.init(CheckReport.article, "warning", "\(first.unit): \(message)"))
        }
        if !hasContradiction { lines.append("[PASS] R4 mechanical-contradiction — no known pattern violations") }
        rules.append(rule)
    }
}
