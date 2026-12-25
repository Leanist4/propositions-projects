import Foundation

/// The rules of the ledger validator that compare the text of a proposition with the manuscript: R1 looks
/// for it in the whole input tree, R13 at its `location`.
extension LedgerValidator {
    static let mechanisms = ["comment_env", "line_comment", "removed"]
    /// The ways to disable a passage after which R1 no longer finds its text.
    static let absentMechanisms = ["line_comment", "removed"]

    enum Retirement: Equatable {
        case none
        case wellFormed(mechanism: String, since: String)
        /// It buys no exemption: the proposition is checked like one that is not retired.
        case malformed(String)
    }

    static func retirement(_ value: JSONValue?) -> Retirement {
        guard let value, value != .null else { return .none }
        guard value.isObject else { return .malformed("`retired` must be an object") }
        let missing = ["since", "mechanism", "match", "reason"].filter { !value.has($0) }
        guard missing.isEmpty else { return .malformed("`retired` missing required key(s): \(missing.joined(separator: ", "))") }
        guard let since = value["since"]?.string, ReviseLedger.isDate(since), !since.hasPrefix("0000") else {
            return .malformed("`retired.since` \(PythonText.repr(value["since"])) is not a YYYY-MM-DD date")
        }
        guard let mechanism = value["mechanism"]?.string, mechanisms.contains(mechanism) else {
            return .malformed("`retired.mechanism` \(PythonText.repr(value["mechanism"])) not in \(mechanisms.joined(separator: "/"))")
        }
        guard let match = value["match"]?.string, ReviseLedger.matches.contains(match) else {
            return .malformed("`retired.match` \(PythonText.repr(value["match"])) not in \(ReviseLedger.matches.joined(separator: "/"))")
        }
        guard let reason = value["reason"]?.string, !PythonText.stripped(reason).utf8.isEmpty else {
            return .malformed("`retired.reason` must be a non-blank string")
        }
        return .wellFormed(mechanism: mechanism, since: since)
    }

    /// R1: the text of each proposition is in the manuscript, or, for one retired as `line_comment` or
    /// `removed`, is not.
    mutating func checkText() {
        var rule = CheckReport.Rule("R1", unit: .proposition)
        rule.scope = [filesScope, "each text is looked for in all the files at once, not at its location, which is what R13 looks at"]
        // With more files than one, a text may run from the end of one into the next.
        let manuscript = normalFiles.count == 1 ? normalFiles[0]
            : MatchText.normalized(input.files.map(\.text).joined(separator: "\n"))
        var retired: [Finding] = []
        let before = errors.count
        for (index, row) in rows.enumerated() {
            let text = row["text"]!.string!
            let location = row["location"]?.pythonText ?? "?"
            let retirement = LedgerValidator.retirement(row["retired"])
            if case let .wellFormed(mechanism, since) = retirement, LedgerValidator.absentMechanisms.contains(mechanism) {
                let words = MatchText.uncommented(text)
                if !words.isEmpty, ByteNeedle(words).isIn(manuscript) {
                    rule.examined.append(row.unit)
                    warn(&rule, row.unit, Finding(row, "retired as \(mechanism) but its text is live in the .tex — stale retirement marker? (location=\(location))"))
                    continue
                }
                let finding = Finding(row, "retired (\(mechanism), since \(since)): text expected absent")
                retired.append(finding)
                expectedAbsent.insert(index)
                if words.isEmpty {
                    rule.skipped.append(.init(row.unit, "it is retired as \(mechanism) and its text has no words, so R1 cannot tell whether it is live again"))
                } else {
                    rule.examined.append(row.unit)
                    rule.findings.append(.init(row.unit, "info", finding.message))
                }
                continue
            }
            rule.examined.append(row.unit)
            var needle = texts[index]
            if needle.bytes.isEmpty { needle = ByteNeedle(MatchText.uncommented(text)) }
            if needle.bytes.isEmpty {
                fail(&rule, row.unit, Finding(row, "prop text is empty after normalization, so R1 cannot check it (location=\(location))"))
                continue
            }
            let isPresent = needle.isIn(manuscript)
            if case let .malformed(problem) = retirement {
                if isPresent {
                    warn(&rule, row.unit, Finding(row, "\(problem) (text present, so R1 passes)"))
                } else {
                    fail(&rule, row.unit, Finding(row, "text not found in .tex (location=\(location)); \(problem) — no retired exemption applied"))
                }
            } else if !isPresent {
                fail(&rule, row.unit, Finding(row, "text not found in .tex (location=\(location))"))
            }
        }
        if errors.count == before {
            lines.append("[PASS] R1 prop-subset-check — all prop.text found in .tex"
                + (retired.isEmpty ? "" : " except \(retired.count) retired prop(s) listed below") + " (Phase 1; see #77 for full bijection)")
        }
        if !retired.isEmpty {
            lines.append("[INFO] R1 retired — \(retired.count) prop(s) expected-absent (retired as line_comment/removed); not counted as errors")
            lines += retired.map { "  [R1-retired] \($0.on): \($0.message)" }
        }
        rules.append(rule)
    }

    /// How many lines are read from a line on to find where a text starts, and how far around the declared
    /// line it is looked for.
    static let maxSpan = 30
    /// How many lines the start of a text may be from the line declared without a finding.
    static let startTolerance = 2

    /// Whether a `location` names a range (`L3-L5`) and not where a text starts (`L3`).
    static func isRange(_ location: String) -> Bool {
        let scalars = Array(location.unicodeScalars)
        func line(_ start: Int) -> Int? {
            guard start < scalars.count, scalars[start] == "L" else { return nil }
            var at = start + 1
            while at < scalars.count, scalars[at].properties.numericType == .decimal { at += 1 }
            return at > start + 1 ? at : nil
        }
        return ([0] + scalars.indices.filter { scalars[$0] == ":" }.map { $0 + 1 }).contains { start in
            guard let end = line(start), end < scalars.count, scalars[end] == "-" else { return false }
            return line(end + 1) != nil
        }
    }

    /// R13: the text of each proposition stands where its `location` says.
    mutating func checkAnchoring() throws {
        var rule = CheckReport.Rule("R13", unit: .proposition)
        rule.scope = [filesScope, schemaScope,
                      "a location of one line passes when the text starts at most \(LedgerValidator.startTolerance) lines from it"]
        let filesByKey = Dictionary(uniqueKeysWithValues: input.files.indices.dropFirst().map { (JSONKey(input.files[$0].key!), $0) })
        let hasPrefixes = schema(isAtLeast: [1, 6])
        let absentIDs = Set(expectedAbsent.map { rows[$0].key })
        // The text from a line on, normalized: the same windows serve every proposition near them.
        var windows = input.files.map { [MatchText.Bytes?](repeating: nil, count: $0.lines.count) }
        var drifted: [Finding] = [], unanchored: [Finding] = [], failed = 0

        /// The line the text starts at, or nil when that cannot be told: the last line from which it is still
        /// found, unless it is found over more lines than one window has.
        func start(of needle: ByteNeedle, in file: Int, near declared: Int) -> Int? {
            let count = input.files[file].lines.count
            let low = max(1, declared - LedgerValidator.maxSpan)
            guard low <= count else { return nil }
            let high = min(count, declared + LedgerValidator.maxSpan)
            var first: Int?, last: Int?
            for line in low...high {
                if windows[file][line - 1] == nil { windows[file][line - 1] = normal(file, line, line + LedgerValidator.maxSpan - 1) }
                if needle.isIn(windows[file][line - 1]!) {
                    first = first ?? line
                    last = line
                }
            }
            guard let first, let last, last - first <= LedgerValidator.maxSpan else { return nil }
            return last
        }
        func normal(_ file: Int, _ start: Int, _ end: Int) -> MatchText.Bytes {
            let lines = input.files[file].lines
            guard start <= lines.count else { return [] }
            return MatchText.normalized(MatchText.Bytes(lines[(start - 1)..<min(end, lines.count)].joined(separator: [UInt8(ascii: "\n")])))
        }

        for (index, row) in rows.enumerated() {
            let needle = texts[index]
            if expectedAbsent.contains(index) {
                rule.nothingToCompare.append(row.unit)
                continue
            }
            guard !needle.bytes.isEmpty else {
                rule.skipped.append(.init(row.unit, "its text is empty after normalization"))
                continue
            }
            guard !absentIDs.contains(row.key) else {
                rule.skipped.append(.init(row.unit, "another proposition with its id is retired and its text gone"))
                continue
            }
            let written = try row.text("location")
            let location = written.flatMap(Location.parse)
            let shown = PythonText.repr(row["location"])
            var file = 0
            var path: String?
            if let name = location?.file, name != "main.tex" {
                path = name
                guard hasPrefixes else {
                    rule.examined.append(row.unit)
                    fail(&rule, row.unit, Finding(row, "file-qualified location \(shown) requires schema_version >= 1.6 (ledger is older) — upgrade the ledger's schema_version before using file prefixes"))
                    failed += 1
                    continue
                }
                guard let found = filesByKey[JSONKey(name)] else {
                    let tree = input.files.compactMap(\.key).joined(separator: ", ")
                    rule.examined.append(row.unit)
                    fail(&rule, row.unit, Finding(row, "location \(shown): file not in input tree (resolved tree: \(tree.isEmpty ? "main only" : tree))"))
                    failed += 1
                    continue
                }
                file = found
            }
            guard needle.isIn(normalFiles[file]) else {
                if let path {
                    rule.examined.append(row.unit)
                    let finding = Finding(row, "text not found in \(path) named by location \(written!) (may be present elsewhere in the input tree)")
                    drifted.append(finding)
                    warn(&rule, row.unit, finding)
                } else if normalFiles.dropFirst().contains(where: needle.isIn) {
                    rule.examined.append(row.unit)
                    let finding = Finding(row, "text not in the main file but found in an input-tree part — location \(shown) likely needs a file prefix")
                    drifted.append(finding)
                    warn(&rule, row.unit, finding)
                } else {
                    rule.skipped.append(.init(row.unit, "its text is in no file of the manuscript, which is what R1 judges"))
                }
                continue
            }
            func skip(_ reason: String) {
                unanchored.append(Finding(row, reason))
                rule.skipped.append(.init(row.unit, reason))
            }
            guard let location, let written else {
                skip("location missing or malformed (\(shown)) — skipped from drift check")
                continue
            }
            var problem: String?
            if LedgerValidator.isRange(written) {
                if !needle.isIn(normal(file, location.start, location.end)) {
                    problem = "text not within declared location range \(written) (present in .tex but outside L\(location.start)-L\(location.end))"
                }
            } else if let start = start(of: needle, in: file, near: location.start) {
                if abs(start - location.start) > LedgerValidator.startTolerance {
                    problem = "text starts at L\(start), declared L\(location.start) (single-line start-anchor drift)"
                }
            } else {
                skip("single-line location \(written): text un-anchorable within ±\(LedgerValidator.maxSpan) lines (source span exceeds the scan window, or drift exceeds the scan range) — skipped from drift check")
                continue
            }
            rule.examined.append(row.unit)
            if let problem {
                let finding = Finding(row, problem)
                drifted.append(finding)
                warn(&rule, row.unit, finding)
            }
        }
        if failed > 0 {
            lines.append("[FAIL] R13 location-anchoring — \(failed) prop(s) with invalid file-qualified location (schema < 1.6 with prefix, or file not in input tree)")
        }
        lines.append(drifted.isEmpty ? "[PASS] R13 location-anchoring — no location drift detected"
            : "[WARN] R13 location-anchoring — \(drifted.count) prop(s) with text outside their declared location range")
        if !unanchored.isEmpty {
            lines.append("[summary] R13 — \(unanchored.count) prop(s) un-anchorable (skipped from drift check, not drift):")
            lines += unanchored.map { "    \($0.on) — \($0.message)" }
        }
        rules.append(rule)
    }
}
