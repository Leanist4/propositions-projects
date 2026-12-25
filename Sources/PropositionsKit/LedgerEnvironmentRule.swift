import Foundation

/// R9 of the ledger validator: a proposition whose `containing_block` is a theorem-like environment stands
/// inside the lines of that environment.
extension LedgerValidator {
    /// What a label begins with when it names a theorem-like environment (docs/SCHEMA.md, Validator rules, R9).
    private static let labelPrefixes = ["thm", "lem", "prop", "cor", "def", "rem", "conj"]

    mutating func checkEnvironments() throws {
        var rule = CheckReport.Rule("R9", unit: .proposition)
        defer { rules.append(rule) }
        let files = input.files.map { TheoremEnvironments.lines($0.text) }
        let declared = Set(files.flatMap(TheoremEnvironments.declared)).subtracting([Array("proof".utf8)])
        let types = declared.isEmpty ? Set(TheoremEnvironments.fallback.map { Array($0.utf8) }) : declared.union([Array("proof".utf8)])
        let environments = files.map { TheoremEnvironments.read($0, types: types) }
        let byLabel = environments.map { TheoremEnvironments.byLabel($0.closed) }
        let count = byLabel.reduce(0) { $0 + $1.count }
        rule.scope = [filesScope, "the environments " + types.map { String(decoding: $0, as: UTF8.self) }.sorted().joined(separator: ", ")]
        guard count > 0 else {
            rule.notRun = "no theorem-like environment with a label in the files of the manuscript"
            lines.append("[SKIP] R9 env-consistency — no theorem-like envs in tex (or empty)")
            return
        }

        // The labels that would name an environment and do not: the one of an environment without an \end;
        // those of an environment whose first three lines have none; and those after the one that names it.
        // The label of another environment inside, an equation say, is among the last two. A label never
        // names a proof.
        var endless: Set<[UInt8]> = [], far: Set<[UInt8]> = [], further: Set<[UInt8]> = []
        for (lines, found) in zip(files, environments) {
            for environment in found.unclosed where environment.type != Array("proof".utf8) {
                if let label = environment.label { endless.insert(label) }
            }
            for environment in found.closed where environment.type != Array("proof".utf8) {
                let inside = lines[(environment.begin - 1)..<environment.end].flatMap(TheoremEnvironments.labels)
                if environment.label == nil { far.formUnion(inside) } else { further.formUnion(inside) }
            }
        }

        let filesByKey = Dictionary(uniqueKeysWithValues: input.files.indices.dropFirst().map { (JSONKey(input.files[$0].key!), $0) })
        let hasPrefixes = schema(isAtLeast: [1, 6])
        var outside = 0, checked = 0, otherFile = 0, malformed = 0
        for row in rows {
            guard row["containing_block"]?.isTrue == true else {
                rule.skipped.append(.init(row.unit, "it has no containing_block"))
                continue
            }
            let written = try row.text("location")
            if written == nil, row["containing_block"]?.string == nil {
                rule.skipped.append(.init(row.unit, "it has no location, and its containing_block is not a string"))
                continue
            }
            let block = try row.text("containing_block")!
            let (label, hasType) = TheoremEnvironments.label(ofBlock: block)
            guard byLabel.contains(where: { $0[label] != nil }) else {
                leave(row, block: block, label: label, isTheorem: hasType)
                continue
            }
            guard let written else {
                rule.skipped.append(.init(row.unit, "it has no location"))
                continue
            }
            guard let location = Location.parse(written) else {
                if written.utf8.starts(with: "main.tex:".utf8) { malformed += 1 } else { otherFile += 1 }
                rule.skipped.append(.init(row.unit, "its location \(PythonText.repr(row["location"])) cannot be read"))
                continue
            }
            var file = 0
            if let name = location.file, name != "main.tex" {
                guard hasPrefixes, let found = filesByKey[JSONKey(name)] else {
                    otherFile += 1
                    rule.skipped.append(.init(row.unit, hasPrefixes
                        ? "its location \(PythonText.repr(row["location"])) names a file that is not in the input tree"
                        : "its location \(PythonText.repr(row["location"])) names a file, which needs schema_version 1.6 or later"))
                    continue
                }
                file = found
            }
            checked += 1
            rule.examined.append(row.unit)
            let start = "R9: prop containing_block=\(PythonText.repr(.string(block))) location=\(written) "
            guard let allowed = byLabel[file][label] else {
                outside += 1
                warn(&rule, row.unit, Finding(row, start + "points at a file with no such env (env declared in another file of the input tree)"))
                continue
            }
            if !allowed.contains(where: { $0.begin <= location.start && location.end <= $0.end }) {
                outside += 1
                let ranges = allowed.map { "\(String(decoding: $0.type, as: UTF8.self)):L\($0.begin)-L\($0.end)" }.joined(separator: ", ")
                warn(&rule, row.unit, Finding(row, start + "outside env [\(ranges)]"))
            }
        }
        lines.append(outside > 0 ? "[WARN] R9 env-consistency — \(outside) prop(s) outside env boundaries (see #114 known drift)"
            : "[PASS] R9 env-consistency — all props within their declared theorem-like env boundaries (\(count) envs checked)")
        lines.append("[summary] R9 — checked=\(checked) skipped_non_main_tex=\(otherFile) skipped_malformed_loc=\(malformed)")
        // The Python version gives the counts alone (issue 63).
        if !rule.skipped.isEmpty {
            lines.append("[summary] R9 — \(rule.skipped.count) prop(s) not examined (skipped from env check, not a mismatch):")
            lines += rule.skipped.map { "    \($0.unit) — \($0.reason)" }
        }

        /// A proposition whose block no environment is bound to: R9 asks nothing of one in a section, and
        /// cannot examine one whose block is a theorem.
        func leave(_ row: LedgerRow, block: String, label: [UInt8], isTheorem: Bool) {
            let prefix = Array(label.prefix { $0 != UInt8(ascii: ":") })
            let quoted = PythonText.repr(.string(block))
            if endless.contains(label) {
                rule.skipped.append(.init(row.unit, "the environment with the label of its containing_block \(quoted) has no \\end"))
            } else if far.contains(label) {
                rule.skipped.append(.init(row.unit, "the label of its containing_block \(quoted) stands more than two lines after the \\begin of the environment around it"))
            } else if isTheorem || label.count > prefix.count
                        && (LedgerValidator.labelPrefixes.contains { $0.utf8.elementsEqual(prefix) } || types.contains(prefix)) {
                rule.skipped.append(.init(row.unit, further.contains(label)
                    ? "the environment around the label of its containing_block \(quoted) has another label before it"
                    : "no environment has the label of its containing_block \(quoted)"))
            } else {
                rule.nothingToCompare.append(row.unit)
            }
        }
    }
}
