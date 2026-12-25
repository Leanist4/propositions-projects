import Foundation

/// The propositions that announce what comes later (issue 93): those whose record in the discourse
/// sidecar opens a `plan` or an `announcement`, the two kinds of `docs/STRUCTURE.md` that say what the
/// article will do. The sidecar does not say which section a proposition is in. In one that passes
/// check S5 no sentence of the abstract opens a commitment; in one that breaks S5, a sentence of the
/// abstract that opens a `plan` is in `ids` like any other. `CiteOrder` puts a citation made in the
/// abstract with those of the abstract when the section list is known. Blank lines are not records;
/// other lines that could not be read are reported, never guessed at.
public struct Announcers: Equatable, Sendable {
    static let kinds: Set<String> = ["plan", "announcement"]

    public let ids: Set<String>
    public let unreadable: [String]

    public init(jsonl text: String) {
        var ids: Set<String> = []
        var unreadable: [String] = []
        let lines = text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        for (index, line) in lines.enumerated() {
            let place = "discourse line \(index + 1)"
            if line.trimmingCharacters(in: .whitespaces).isEmpty { continue }
            guard let object = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any] else {
                unreadable.append("\(place): not a JSON object")
                continue
            }
            guard let id = object["prop_id"] as? String, !id.isEmpty else {
                unreadable.append("\(place): no string prop_id")
                continue
            }
            guard let opens = object["opens"] else { continue }
            guard let commitments = opens as? [[String: Any]] else {
                unreadable.append("\(place): the opens of \(id) is not a list of objects")
                continue
            }
            if commitments.contains(where: { ($0["kind"] as? String).map(Self.kinds.contains) == true }) {
                ids.insert(id)
            }
        }
        self.ids = ids
        self.unreadable = unreadable
    }
}
