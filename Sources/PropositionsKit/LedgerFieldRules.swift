import Foundation

/// The rules of the ledger validator that read the fields of a proposition and of `_meta.json` alone: the
/// profile, R7, R8, R10, R11, R12, and the `source.parts` snapshot.
extension LedgerValidator {
    mutating func checkProfile() {
        var rule = CheckReport.Rule("PROFILE", unit: .file)
        defer { rules.append(rule) }
        guard let declared = input.meta["profile"] else {
            if metaName == nil, input.meta["propositions"] == nil {
                rule.notRun = "no _meta.json was read; the profile is default"
            } else {
                rule.nothingToCompare = ["_meta.json"]
                rule.scope = ["no profile is declared, which is read as default"]
            }
            return
        }
        rule.examined = ["_meta.json"]
        let accepted = LedgerVocabulary.profiles.map(\.name).joined(separator: ", ")
        let problem: String
        if let found = LedgerVocabulary.profiles.first(where: { declared == .string($0.name) }) {
            if schema(isAtLeast: [1, 7]) {
                profile = found
                lines.append("[INFO] profile: \(found.name)")
                return
            }
            problem = "profile=\(PythonText.repr(declared)) is declared but schema_version is "
                + "\(writtenVersion.utf8.isEmpty ? "(missing)" : writtenVersion); declaring a profile requires schema_version >= 1.7 — raise schema_version first"
        } else {
            problem = "profile=\(PythonText.repr(declared)) is not an accepted ledger profile; accepted: {\(accepted)} (SCHEMA.md §Profiles (v1.7+))"
        }
        profile = nil
        fail(&rule, "_meta.json", Finding("_meta.json", problem))
        lines.append("[FAIL] profile — \(problem)")
    }

    mutating func checkIDFormat() throws {
        var rule = CheckReport.Rule("R7", unit: .proposition)
        defer { rules.append(rule) }
        rule.scope = [schemaScope]
        guard LedgerInput.version(try schemaVersion(), isAtLeast: [1, 2]) else {
            rule.notRun = "schema_version is below 1.2, missing or not a version"
            lines.append("[SKIP] R7 id-format — schema_version < 1.2 (backward compat during migration)")
            return
        }
        for row in rows {
            rule.examined.append(row.unit)
            let name: JSONValue = row.id.isTrue ? row.id : .string("?")
            if row.id.string.map(LedgerValidator.isUUID7) != true {
                fail(&rule, row.unit, Finding(name, "id field \(PythonText.repr(row.id)) is not a canonical UUID v7 (schema v1.2+ requires lowercased 8-4-4-4-12 hex with version field `7`)"))
            }
            for field in ["display_id", "P_id", "ordinal", "serial"] where row[field] != nil {
                fail(&rule, row.unit, Finding(name, "forbidden parallel identifier field '\(field)' present (schema v1.2+ stores only `id`; display ordinals are derived at view time)"))
            }
        }
        if rule.findings.isEmpty { lines.append("[PASS] R7 id-format — every prop.id is canonical UUID v7, no parallel id field") }
    }

    /// A UUID v7 in lower case, which one line feed may follow, as Python's `$` has it.
    static func isUUID7(_ text: String) -> Bool {
        TschemaCheck.isUUID7(text.utf8.last == 0x0A ? String(decoding: text.utf8.dropLast(), as: UTF8.self) : text)
    }

    mutating func checkUniqueIDs() {
        var rule = CheckReport.Rule("R8", unit: .proposition)
        rule.examined = rows.map(\.unit)
        var seen: [PythonKey: Int] = [:]
        for row in rows {
            if let first = seen[row.key] {
                fail(&rule, row.unit, Finding(row, "duplicate proposition id (also seen at entry \(first); current entry \(row.entry))"))
            } else {
                seen[row.key] = row.entry
            }
        }
        if rule.findings.isEmpty { lines.append("[PASS] R8 unique-ids — every prop.id is unique within file") }
        rules.append(rule)
    }

    mutating func checkAsserts() throws {
        var rule = CheckReport.Rule("R10", unit: .proposition)
        for row in rows {
            guard let type = row["claim_type"], type != .null else {
                rule.skipped.append(.init(row.unit, "it has no claim_type"))
                continue
            }
            if type.array != nil || type.isObject { throw row.stop("`claim_type` is a list or an object") }
            guard let name = type.string, LedgerVocabulary.typesWithoutAsserts.contains(name) else {
                rule.nothingToCompare.append(row.unit)
                continue
            }
            rule.examined.append(row.unit)
            guard let value = row["asserts"], value.isTrue else { continue }
            let count = try row.items("asserts").count
            fail(&rule, row.unit, Finding(row, "R10: claim_type=\(name) requires empty asserts (got \(count) assert(s))"))
        }
        lines.append(rule.findings.isEmpty
            ? "[PASS] R10 claim-type-asserts — connective/reference props all have empty asserts (scope_qualifier exempt)"
            : "[FAIL] R10 claim-type-asserts — \(rule.findings.count) prop(s) violate must_be_empty contract (connective/reference must have empty asserts)")
        rules.append(rule)
    }

    /// The schema version from which every proposition has a `claim_type`, and an `evidence_class` unless its
    /// type asserts nothing (issue 70). Ledgers of an older version are not asked for them.
    static let requiredFieldsSchema = [1, 10]
    private static let requiredFieldsVersion = "1.10"

    /// R11 and R12: the value of a field is one of the profile's.
    private mutating func checkVocabulary(
        _ id: String, _ name: String, field: String, passed: (LedgerVocabulary.Profile) -> String,
        values: (LedgerVocabulary.Profile) -> [String],
        whenMissing: (inout LedgerValidator, inout CheckReport.Rule, LedgerRow) -> Void
    ) {
        var rule = CheckReport.Rule(id, unit: .proposition)
        defer { rules.append(rule) }
        guard let profile else {
            rule.notRun = "the profile of the ledger is not valid"
            lines.append("[SKIP] \(id) \(name) — ledger profile is invalid (see profile error)")
            return
        }
        rule.scope = [schemaScope, "profile \(profile.name)"]
        guard schema(isAtLeast: [1, 2]) else {
            rule.notRun = "schema_version is below 1.2, missing or not a version"
            lines.append("[SKIP] \(id) \(name) — schema_version < 1.2 (backward compat)")
            return
        }
        let allowed = values(profile)
        let label = profile.name == "default" ? "canonical enum" : "enum of profile '\(profile.name)'"
        var wrong = 0
        for row in rows {
            guard let value = row[field] else {
                whenMissing(&self, &rule, row)
                continue
            }
            rule.examined.append(row.unit)
            if let text = value.string, allowed.contains(where: { $0.utf8.elementsEqual(text.utf8) }) { continue }
            wrong += 1
            fail(&rule, row.unit, Finding(row, "\(id): \(field)=\(PythonText.repr(value)) is not in the \(label) {\(allowed.joined(separator: ", "))}"))
        }
        lines.append(wrong > 0 ? "[FAIL] \(id) \(name) — \(wrong) prop(s) carry a non-canonical \(field) value"
            : "[PASS] \(id) \(name) — " + passed(profile))
    }

    mutating func checkEvidenceClass() {
        let isRequired = schema(isAtLeast: LedgerValidator.requiredFieldsSchema)
        var missing = 0
        checkVocabulary("R11", "evidence-class-enum", field: "evidence_class", passed: {
            $0.name == "default"
                ? "all props use a canonical evidence_class (\($0.evidenceClasses.joined(separator: "/")))"
                : "all props use an evidence_class of profile '\($0.name)'"
        }, values: \.evidenceClasses) { check, rule, row in
            if let type = row["claim_type"]?.string, LedgerVocabulary.typesWithoutEvidence.contains(type) {
                rule.nothingToCompare.append(row.unit)
            } else if isRequired {
                missing += 1
                rule.examined.append(row.unit)
                check.warn(&rule, row.unit, Finding(row, "R11: no evidence_class, which schema_version \(LedgerValidator.requiredFieldsVersion) and later require of every claim_type but \(LedgerVocabulary.typesWithoutEvidence.joined(separator: ", "))"))
            } else {
                rule.skipped.append(.init(row.unit, "it has no evidence_class, which schema_version \(LedgerValidator.requiredFieldsVersion) and later require"))
            }
        }
        if missing > 0 { lines.append("[WARN] R11 evidence-class-required — \(missing) prop(s) have no evidence_class") }
    }

    mutating func checkClaimType() {
        let isRequired = schema(isAtLeast: LedgerValidator.requiredFieldsSchema)
        var missing = 0
        checkVocabulary("R12", "claim-type-enum", field: "claim_type", passed: {
            $0.name == "default" ? "all props use a canonical claim_type (12-element enum per SCHEMA.md)"
                : "all props use a claim_type of profile '\($0.name)'"
        }, values: \.claimTypes) { check, rule, row in
            if isRequired {
                missing += 1
                rule.examined.append(row.unit)
                check.fail(&rule, row.unit, Finding(row, "R12: no claim_type, which schema_version \(LedgerValidator.requiredFieldsVersion) and later require"))
            } else {
                rule.skipped.append(.init(row.unit, "it has no claim_type, which schema_version \(LedgerValidator.requiredFieldsVersion) and later require"))
            }
        }
        if missing > 0 { lines.append("[FAIL] R12 claim-type-required — \(missing) prop(s) have no claim_type") }
    }

    /// The list of part files recorded in `_meta.json` is that of the input tree (issue 146).
    mutating func checkPartsSnapshot() {
        var rule = CheckReport.Rule("source.parts", unit: .file)
        defer { rules.append(rule) }
        guard let metaName else {
            rule.notRun = "no _meta.json was read"
            return
        }
        guard let snapshot = input.meta["source"]?["parts"], snapshot != .null else {
            rule.nothingToCompare = [metaName]
            rule.scope = ["_meta.json records no list of part files"]
            return
        }
        rule.examined = [metaName]
        let parts = input.files.compactMap(\.key)
        guard snapshot != .array(parts.map { .string($0) }) else { return }
        let message = "snapshot differs from the \\input tree; now: \(parts.isEmpty ? "the tree has no part files" : parts.joined(separator: ", ")) (edit _meta.json by hand; the validator does not write it)"
        warn(&rule, metaName, Finding(metaName, message))
        lines.append("[WARN] source.parts — \(message)")
    }
}
