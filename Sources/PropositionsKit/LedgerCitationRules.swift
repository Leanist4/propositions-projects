import Foundation

/// The rules of the ledger validator that read `cites`: R2, that each names a proposition, and R3, that they
/// make no circle and that a claim is cited.
extension LedgerValidator {
    /// The keys and the words of the citations of a proposition.
    private static func citations(_ row: LedgerRow) throws -> [(key: PythonKey, text: String)] {
        try row.items("cites").map {
            guard let key = PythonKey($0) else { throw row.stop("an item of `cites` is a list or an object") }
            return (key, $0.pythonText)
        }
    }

    mutating func checkCitations() throws {
        var rule = CheckReport.Rule("R2", unit: .proposition)
        let (kept, position) = byID(&rule)
        for row in kept {
            let cites = try LedgerValidator.citations(row)
            if cites.isEmpty { rule.nothingToCompare.append(row.unit) } else { rule.examined.append(row.unit) }
            for cite in cites where position[cite.key] == nil { fail(&rule, row.unit, Finding(row, "cites undefined \(cite.text)")) }
        }
        if rule.findings.isEmpty { lines.append("[PASS] R2 cite-resolve — all cites resolve") }
        rules.append(rule)
    }

    mutating func checkCycles() throws {
        var rule = CheckReport.Rule("R3", unit: .proposition)
        let (kept, position) = byID(&rule)
        rule.examined = kept.map(\.unit)
        var cited: Set<PythonKey> = []
        let graph = try kept.map { row in
            try LedgerValidator.citations(row).compactMap { cite -> Int? in
                cited.insert(cite.key)
                return position[cite.key]
            }
        }

        // Depth first, in the order of the ledger. Each citation that leads back into the path is one circle.
        enum Mark { case new, onPath(Int), done }
        var marks = [Mark](repeating: .new, count: kept.count)
        var named = Set<Int>()
        for root in kept.indices {
            guard case .new = marks[root] else { continue }
            var path = [(node: root, next: 0)]
            marks[root] = .onPath(0)
            while let (node, next) = path.last {
                guard next < graph[node].count else {
                    marks[node] = .done
                    path.removeLast()
                    continue
                }
                path[path.count - 1].next += 1
                let neighbour = graph[node][next]
                switch marks[neighbour] {
                case .done: continue
                case .new:
                    marks[neighbour] = .onPath(path.count)
                    path.append((neighbour, 0))
                case let .onPath(start):
                    let circle = path[start...].map { kept[$0.node].id.pythonText } + [kept[neighbour].id.pythonText]
                    fail(&rule, kept[neighbour].unit, Finding(kept[neighbour], "cycle: \(circle.joined(separator: " -> "))"))
                    named.insert(neighbour)
                }
            }
        }
        // A circle is printed once, at the proposition it leads back to. The report names the others on one too.
        for group in LedgerValidator.circles(graph) {
            for member in group where !named.contains(member) {
                rule.findings.append(.init(kept[member].unit, "error", "on a cycle of citations among: \(self.named(group.map { kept[$0] }))"))
            }
        }
        if named.isEmpty { lines.append("[PASS] R3 DAG — no cycles") }

        for row in kept where !cited.contains(row.key) {
            let type = row["claim_type"] ?? .string("claim")
            if type.array != nil || type.isObject { throw row.stop("`claim_type` is a list or an object") }
            if let name = type.string, LedgerVocabulary.structuralLeafTypes.contains(name) {
                rule.findings.append(.init(row.unit, "info", "not cited by any other prop, which claim_type=\(name) need not be"))
            } else {
                warn(&rule, row.unit, Finding(row, "orphan: not cited by any other prop (claim_type=\(type.pythonText))"))
            }
        }
        rules.append(rule)
    }

    /// The groups of nodes that each lead to one another (Tarjan's algorithm), a node that leads to itself
    /// included, each group in ascending order.
    static func circles(_ graph: [[Int]]) -> [[Int]] {
        var index = [Int?](repeating: nil, count: graph.count)
        var low = [Int](repeating: 0, count: graph.count)
        var isOpen = [Bool](repeating: false, count: graph.count)
        var open: [Int] = [], groups: [[Int]] = [], count = 0
        for root in graph.indices where index[root] == nil {
            var path = [(node: root, next: 0)]
            while let (node, next) = path.last {
                if next == 0 {
                    index[node] = count
                    low[node] = count
                    count += 1
                    open.append(node)
                    isOpen[node] = true
                }
                if next < graph[node].count {
                    path[path.count - 1].next += 1
                    let neighbour = graph[node][next]
                    if index[neighbour] == nil {
                        path.append((neighbour, 0))
                    } else if isOpen[neighbour] {
                        low[node] = min(low[node], index[neighbour]!)
                    }
                    continue
                }
                path.removeLast()
                if let parent = path.last { low[parent.node] = min(low[parent.node], low[node]) }
                guard low[node] == index[node] else { continue }
                var group: [Int] = []
                repeat {
                    group.append(open.removeLast())
                    isOpen[group.last!] = false
                } while group.last != node
                if group.count > 1 || graph[node].contains(node) { groups.append(group.sorted()) }
            }
        }
        return groups
    }
}
