import Foundation

/// A theorem-like environment of a LaTeX file, by its lines.
struct TheoremEnvironment: Equatable {
    let type: [UInt8]
    let begin: Int
    /// The line of its `\end`; 0 when it has none.
    var end = 0
    /// The first `\label` on its first three lines.
    var label: [UInt8]?
    /// The label that `\begin{proof}[Proof of Theorem~\ref{…}]` names.
    var proofTarget: [UInt8]?
}

/// The environments that rule R9 of the ledger validator compares a `location` with: those that the
/// manuscript declares with `\newtheorem`, and `proof`. The port of the environment part of
/// plugins/propositions/scripts/_lib/latex_env_parser.py. It reads the lines as Python's `str.splitlines`
/// ends them, as that tool does.
enum TheoremEnvironments {
    typealias Bytes = [UInt8]

    /// For a manuscript that declares none.
    static let fallback = ["theorem", "lemma", "proposition", "corollary", "definition", "remark", "conjecture", "proof"]
    static let typePrefixes = fallback

    static func lines(_ text: String) -> [Bytes] { PythonText.lines(text).map { Bytes($0.utf8) } }

    /// The names that `\newtheorem` declares, comments left out.
    static func declared(_ lines: [Bytes]) -> [Bytes] {
        var names: [Bytes] = []
        for line in lines where line.contains(UInt8(ascii: "\\")) {
            let code = Bytes(line.prefix { $0 != UInt8(ascii: "%") })
            for at in places(of: "\\newtheorem", in: code) {
                var next = at
                if next < code.count, code[next] == UInt8(ascii: "*") { next += 1 }
                next = MatchText.afterSpace(code, next)
                guard let name = braced(code, next) else { continue }
                let trimmed = Bytes(PythonText.stripped(String(decoding: name, as: UTF8.self)).utf8)
                if !trimmed.isEmpty { names.append(trimmed) }
            }
        }
        return names
    }

    /// The environments of a file in the order of their first lines, and those whose `\end` is not there.
    static func read(_ lines: [Bytes], types: Set<Bytes>) -> (closed: [TheoremEnvironment], unclosed: [TheoremEnvironment]) {
        var open: [TheoremEnvironment] = []
        var closed: [TheoremEnvironment] = []
        for (index, line) in lines.enumerated() {
            let start = MatchText.afterSpace(line, 0)
            guard start < line.count, line[start] == UInt8(ascii: "\\") else { continue }
            if let at = MatchText.holds(line, "\\begin", at: start), let type = braced(line, at), types.contains(type) {
                var found = TheoremEnvironment(type: type, begin: index + 1)
                if type == Bytes("proof".utf8) { found.proofTarget = proofTarget(line) }
                found.label = lines[index..<min(index + 3, lines.count)].lazy.compactMap(label).first
                open.append(found)
            } else if let at = MatchText.holds(line, "\\end", at: start), let type = braced(line, at), types.contains(type),
                      let last = open.lastIndex(where: { $0.type == type }) {
                var found = open.remove(at: last)
                found.end = index + 1
                closed.append(found)
            }
        }
        return (closed.sorted { $0.begin < $1.begin }, open)
    }

    /// Each label with its environment and the proofs that go with it: the proof that names the label, or
    /// else the one that begins at most 12 lines after the environment ends.
    static func byLabel(_ environments: [TheoremEnvironment]) -> [Bytes: [TheoremEnvironment]] {
        let proof = Bytes("proof".utf8)
        let statements = environments.filter { $0.type != proof && $0.label != nil }
        var found: [Bytes: [TheoremEnvironment]] = [:]
        for statement in statements { found[statement.label!] = [statement] }
        let byEnd = statements.sorted { $0.end < $1.end }
        for candidate in environments where candidate.type == proof {
            if let target = candidate.proofTarget, found[target] != nil {
                found[target]!.append(candidate)
                continue
            }
            var low = 0, high = byEnd.count
            while low < high {
                let middle = (low + high) / 2
                if byEnd[middle].end < candidate.begin { low = middle + 1 } else { high = middle }
            }
            guard low > 0, candidate.begin - byEnd[low - 1].end <= 12 else { continue }
            found[byEnd[low - 1].label!]!.append(candidate)
        }
        return found
    }

    /// Every label written on the line.
    static func labels(_ line: Bytes) -> [Bytes] {
        places(of: "\\label", in: line).compactMap { braced(line, $0) }
    }

    /// A `containing_block` as the label it names: without a type in front and without the part after a slash.
    static func label(ofBlock block: String) -> (label: Bytes, hasType: Bool) {
        var bytes = Bytes(block.utf8)[...]
        var hasType = false
        if let prefix = typePrefixes.first(where: { bytes.starts(with: "\($0):".utf8) }) {
            bytes = bytes.dropFirst(prefix.utf8.count + 1)
            hasType = true
        }
        return (Bytes(bytes.prefix { $0 != UInt8(ascii: "/") }), hasType)
    }

    // MARK: - One line

    private static func label(_ line: Bytes) -> Bytes? { labels(line).first }

    /// The index after each place where the word stands.
    private static func places(of word: StaticString, in line: Bytes) -> [Int] {
        line.indices.compactMap { line[$0] == word.utf8Start[0] ? MatchText.holds(line, word, at: $0) : nil }
    }

    /// What stands between the brace at the index and the first closing one, when that is not nothing.
    private static func braced(_ line: Bytes, _ at: Int) -> Bytes? {
        guard at < line.count, line[at] == UInt8(ascii: "{"), let end = line[at...].firstIndex(of: UInt8(ascii: "}")), end > at + 1
        else { return nil }
        return Bytes(line[(at + 1)..<end])
    }

    /// The first `\ref` in the title of a proof.
    private static func proofTarget(_ line: Bytes) -> Bytes? {
        let bracket = UInt8(ascii: "]")
        for start in places(of: "\\begin{proof}[", in: line) {
            var at = start
            while at < line.count, line[at] != bracket {
                if let brace = MatchText.holds(line, "\\ref", at: at), let target = braced(line, brace),
                   line[(brace + target.count + 2)...].contains(bracket) {
                    return target
                }
                at += 1
            }
        }
        return nil
    }
}
