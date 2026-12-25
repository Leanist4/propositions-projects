import Foundation

/// Where the texts of propositions stand in one manuscript file, by lines: the port of the windowed
/// locator of refresh-prop-locations.py. A window is a run of lines normalized as one text, so that a
/// comment or a command that crosses a line end is read as it is in the whole file.
final class LocationFinder {
    typealias Bytes = MatchText.Bytes
    typealias Span = (start: Int, end: Int)

    /// The lines of a window. A proposition that takes more lines cannot be placed.
    static let maxSpan = 40

    /// A text to look for: the text of a proposition, and what stands before its first and after its last
    /// printed character.
    struct Wanted {
        let normalized: Bytes
        /// The same as characters.
        let printed: [Unicode.Scalar]
        let before: [LocationDelimiter]
        let after: [LocationDelimiter]

        /// nil when nothing of the text is printed.
        init?(_ text: String) {
            normalized = MatchText.normalized(text)
            guard !normalized.isEmpty else { return nil }
            let scan = LocationScan(text.unicodeScalars.split(separator: "\n", omittingEmptySubsequences: false).map { Array($0) })
            let mapped = MappedText(scan.text)
            printed = mapped.scalars
            guard let first = mapped.places.first, let last = mapped.places.last else { return nil }
            before = LocationDelimiter.outwards(scan, 0..<first, before: true, isOwn: true)
            after = LocationDelimiter.outwards(scan, (last + 1)..<max(last + 1, scan.text.count), before: false, isOwn: true)
        }
    }

    private struct Sighting {
        var isInText = false
        /// The first line, counted from 1, of each window that holds the text.
        var starts: [Int] = []
        /// Whether some window holds it twice.
        var isRepeated = false
    }

    private let lines: [Bytes]
    private let wanted: [Bytes: Int]
    private var sightings: [Sighting]
    private var places: [Int: [Span]] = [:]
    /// For each text that some window holds twice, the last line of each of its places and the first.
    private lazy var repeated = placesOfRepeated()
    private lazy var scan = LocationScan(lines.map { Array(String(decoding: $0, as: UTF8.self).unicodeScalars) })

    /// `texts` are the normalized texts that will be asked for.
    init(_ content: String, texts: some Sequence<Bytes>) {
        var lines = LatexLine.splitLines(content)
        // The empty line after the last line end is a line here: a comment before it ends in that line end.
        if content.unicodeScalars.last.map({ $0 == "\n" || $0 == "\r" }) ?? true { lines.append("") }
        self.lines = lines.map { Bytes($0.utf8) }
        let texts = Array(Set(texts))
        wanted = Dictionary(uniqueKeysWithValues: texts.enumerated().map { ($0.element, $0.offset) })
        var sightings = [Sighting](repeating: Sighting(), count: texts.count)
        let finder = TextFinder(texts)
        finder.occurrences(in: MatchText.normalized(Self.joined(self.lines[...]))) { sightings[$0].isInText = true }
        for start in self.lines.indices {
            let window = MatchText.normalized(Self.joined(self.lines[start..<min(start + Self.maxSpan, self.lines.count)]))
            finder.occurrences(in: window) { index in
                if sightings[index].starts.last == start + 1 {
                    sightings[index].isRepeated = true
                } else {
                    sightings[index].starts.append(start + 1)
                }
            }
        }
        self.sightings = sightings
    }

    private static func joined(_ lines: ArraySlice<Bytes>) -> Bytes { Bytes(lines.joined(separator: [0x0A])) }

    /// Whether the normalized text stands in the normalized file.
    func holds(_ text: Bytes) -> Bool { wanted[text].map { sightings[$0].isInText } ?? false }

    /// The normalized forms of the lines from `start` on, one line longer each time.
    private func grown(from start: Int) -> some Sequence<(end: Int, text: Bytes)> {
        (start...min(start + Self.maxSpan, lines.count)).lazy.map { end in
            (end, MatchText.normalized(Self.joined(self.lines[(start - 1)..<end])))
        }
    }

    /// For each line all texts are looked at together, so that no run of lines is normalized twice.
    private func placesOfRepeated() -> [Int: [Int: Int]] {
        var asked: [Int: [(text: Int, needle: ByteNeedle)]] = [:]
        for (text, index) in wanted where sightings[index].isRepeated {
            let needle = ByteNeedle(text)
            for start in sightings[index].starts { asked[start, default: []].append((index, needle)) }
        }
        var found: [Int: [Int: Int]] = [:]
        for (start, all) in asked {
            var left = all
            for (end, text) in grown(from: start) {
                left.removeAll { index, needle in
                    guard needle.isIn(text) else { return false }
                    found[index, default: [:]][end] = max(start, found[index]?[end] ?? 0)
                    return true
                }
                if left.isEmpty { break }
            }
        }
        return found
    }

    /// Every place at which the text stands.
    ///
    /// When no window holds it twice, the last of a run of windows that hold it begins on its first line;
    /// a run that is longer than that place accounts for holds the place before it too. When a window holds
    /// it twice, each window is taken for the first place in it, and of the windows that agree on the last
    /// line the latest begins on the first.
    func spans(of text: Bytes) -> [Span] {
        guard let index = wanted[text] else { return [] }
        if let known = places[index] { return known }
        let spans = sightings[index].isRepeated
            ? (repeated[index] ?? [:]).map { ($0.value, $0.key) }.sorted { $0 < $1 } : separateSpans(text, sightings[index].starts)
        places[index] = spans
        return spans
    }

    private func separateSpans(_ text: Bytes, _ starts: [Int]) -> [Span] {
        let needle = ByteNeedle(text)
        var runs: [Range<Int>] = []
        for start in starts {
            if let last = runs.last, start == last.upperBound { runs[runs.count - 1] = last.lowerBound..<(start + 1) } else { runs.append(start..<(start + 1)) }
        }
        var places: [Span] = []
        for run in runs.reversed() {
            var start = run.upperBound - 1
            while start >= run.lowerBound, let end = grown(from: start).first(where: { needle.isIn($0.text) })?.end {
                places.append((start, end))
                start = min(start - 1, end - Self.maxSpan)
            }
        }
        return places.reversed()
    }

    /// `span` grown over the delimiters that the proposition begins and ends with; nil when one of them is
    /// not there, or the lines would be more than a window.
    private func whole(_ span: Span, _ wanted: Wanted) -> Span? {
        if wanted.before.isEmpty, wanted.after.isEmpty { return span }
        let base = scan.lineStarts[span.start - 1]
        func end(ofLine line: Int) -> Int { line < scan.lineStarts.count ? scan.lineStarts[line] - 1 : scan.text.count }
        let mapped = MappedText(Array(scan.text[base..<end(ofLine: span.end)]))
        let low = scan.lineStarts[max(1, span.start - Self.maxSpan) - 1]
        let high = end(ofLine: min(lines.count, span.end + Self.maxSpan))
        var from = 0
        while let found = LocationScan.find(wanted.printed, in: mapped.scalars, from: from) {
            from = found + 1
            let first = base + mapped.places[found], last = base + mapped.places[found + wanted.printed.count - 1]
            guard let opening = LocationDelimiter.match(wanted.before, LocationDelimiter.outwards(scan, low..<first, before: true), before: true),
                  let closing = LocationDelimiter.match(wanted.after, LocationDelimiter.outwards(scan, (last + 1)..<max(last + 1, high), before: false), before: false)
            else { continue }
            let lines = (opening + closing).map { scan.line(of: $0.start) } + [span.start, span.end]
            if lines.max()! - lines.min()! < Self.maxSpan { return (lines.min()!, lines.max()!) }
        }
        return nil
    }

    /// Of the places `spans`, the one that starts nearest the line `claimed`, the first if there is no claim.
    /// A place that holds the delimiters of the proposition too comes before one that does not, and starts
    /// at the first of them (issue 248), but not when it starts a window or more from the nearest: what
    /// stands there is more likely the proposition with its delimiters changed than one that moved so far.
    func place(_ wanted: Wanted, among spans: [Span], claimed: Int?) -> Span {
        func distance(_ span: Span) -> Int { claimed.map { abs(span.start - $0) } ?? span.start }
        let spans = spans.enumerated().sorted { (distance($0.element), $0.offset) < (distance($1.element), $1.offset) }.map(\.element)
        var best: Span?
        for span in spans {
            // Delimiters move the start by less than a window.
            if let best, distance(span) - Self.maxSpan > distance(best) { break }
            if let whole = whole(span, wanted), best.map({ distance(whole) < distance($0) }) ?? true { best = whole }
        }
        guard let best, claimed == nil || abs(best.start - spans[0].start) < Self.maxSpan else { return spans[0] }
        return best
    }
}
