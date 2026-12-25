import Foundation

/// Paragraphs of which only some will stay (issue 99): the groups of `outline-choices.jsonl`.
///
/// A group holds two or more options, each a list of paragraph ids, and `chosen`, the number of the
/// option the author took, once the author did. The paragraph records say nothing about it: which
/// of them are in the article is worked out here, from the groups, and nowhere else.
public struct OutlineChoices: Sendable {
    /// Where one paragraph record stands in the groups.
    struct Place {
        let group: String
        /// From 1, as `chosen` counts.
        let option: Int
        let chosen: Int?
    }

    struct Group {
        let id: String
        let options: [[String]]
        let chosen: Int?
    }

    let groups: [Group]
    private let places: [JSONKey: Place]

    /// Reads what can be read: a line `outline check` reports is passed over here.
    init(_ lines: [OutlineLine]) {
        var groups: [Group] = [], places: [JSONKey: Place] = [:]
        for record in lines.compactMap(\.value) {
            guard let id = record["id"]?.string, let options = record["options"]?.array else { continue }
            let chosen = OutlineLength.count(record["chosen"])
            let ids = options.map { ($0.array ?? []).compactMap(\.string) }
            groups.append(Group(id: id, options: ids, chosen: chosen))
            for (index, option) in ids.enumerated() {
                for paragraph in option where places[JSONKey(paragraph)] == nil {
                    places[JSONKey(paragraph)] = Place(group: id, option: index + 1, chosen: chosen)
                }
            }
        }
        self.groups = groups
        self.places = places
    }

    func place(_ paragraph: String?) -> Place? { paragraph.flatMap { places[JSONKey($0)] } }

    /// The group that decides whether the paragraph stays, while the author has not chosen.
    func waiting(_ paragraph: String?) -> String? {
        place(paragraph).flatMap { $0.chosen == nil ? $0.group : nil }
    }

    /// Whether the paragraph is in an option the author did not choose, and so not in the article.
    func isOut(_ paragraph: String?) -> Bool {
        place(paragraph).map { $0.chosen != nil && $0.chosen != $0.option } ?? false
    }

    /// Whether the two are in different options of one group: at most one of them stays.
    func excludeEachOther(_ a: String?, _ b: String?) -> Bool {
        guard let a = place(a), let b = place(b) else { return false }
        return JSONKey(a.group) == JSONKey(b.group) && a.option != b.option
    }

    var open: [Group] { groups.filter { $0.chosen == nil } }

    /// How many of `paragraphs` the article has, at least and at most, over every choice still open.
    func count(_ paragraphs: [String]) -> (least: Int, most: Int) {
        let settled = paragraphs.filter { !isOut($0) && waiting($0) == nil }.count
        return open.reduce((settled, settled)) { sum, group in
            let sizes = group.options.map { option in option.filter { id in paragraphs.contains { JSONKey($0) == JSONKey(id) } }.count }
            return (sum.0 + (sizes.min() ?? 0), sum.1 + (sizes.max() ?? 0))
        }
    }

    // MARK: records of groups, as the approvals keep them

    /// The group records with an option that holds one of `paragraphs`, in the order of their ids.
    static func records(_ groups: [JSONValue], naming paragraphs: [JSONValue]) -> [JSONValue] {
        groups.filter { group in
            (group["options"]?.array ?? []).contains { ($0.array ?? []).contains(where: paragraphs.contains) }
        }.sorted { ($0["id"]?.string ?? "").unicodeScalars.lexicographicallyPrecedes(($1["id"]?.string ?? "").unicodeScalars) }
    }

    /// Whether the groups now are those that were approved. A choice made since is no difference: the
    /// approval covered every option. A choice that was approved and is another now is one.
    static func stand(approved: [JSONValue], now: [JSONValue]) -> Bool {
        func rest(_ group: JSONValue) -> JSONValue { .object((group.members ?? []).filter { $0.key != "chosen" }) }
        return approved.count == now.count && zip(approved, now).allSatisfy { old, new in
            rest(old) == rest(new) && (!old.has("chosen") || old["chosen"] == new["chosen"])
        }
    }
}

extension Outline {
    /// The groups, worked out anew from the lines: keep the result when it is used more than once.
    var groups: OutlineChoices { OutlineChoices(choices ?? []) }

    /// The paragraph records that are in the article: not dropped, and not in an option that was
    /// not chosen. Those of a group that waits for the choice are among them.
    var kept: [JSONValue] {
        let groups = groups
        return paragraphs.compactMap(\.value).filter { !$0.has("dropped") && !groups.isOut($0["id"]?.string) }
    }
}
