import Foundation

/// Many texts looked for at once, in one pass over the text that may hold them. A ledger has thousands
/// of propositions and a manuscript thousands of windows; each looked for in each takes hours.
struct TextFinder {
    typealias Bytes = [UInt8]

    /// The texts of four bytes or more, in the order of their bytes, one after another in `bytes`.
    private var bytes = Bytes()
    private var ranges: [Range<Int>] = []
    /// The index in the caller's list of each text.
    private var names: [Int] = []
    /// For each text the longest other one that it begins with, or -1.
    private var parents: [Int] = []
    /// One bit for each hash of the first four bytes of a text.
    private var filter = [UInt64](repeating: 0, count: 1 << 14)
    private var short: [(bytes: Bytes, name: Int)] = []

    /// The texts have to differ from one another; an empty one is never found.
    init(_ texts: [Bytes]) {
        let sorted = texts.enumerated().sorted { $0.element.lexicographicallyPrecedes($1.element) }
        for (name, text) in sorted where !text.isEmpty {
            guard text.count >= 4 else { short.append((text, name)); continue }
            var parent = ranges.count - 1
            while parent >= 0, !text.starts(with: bytes[ranges[parent]]) { parent = parents[parent] }
            parents.append(parent)
            names.append(name)
            ranges.append(bytes.count..<(bytes.count + text.count))
            bytes += text
            let hash = text.withUnsafeBufferPointer { Self.hash($0, 0) }
            filter[hash >> 6] |= 1 << UInt64(hash & 63)
        }
    }

    @inline(__always)
    private static func hash(_ s: UnsafeBufferPointer<UInt8>, _ i: Int) -> Int {
        let word = UInt32(s[i]) | UInt32(s[i + 1]) << 8 | UInt32(s[i + 2]) << 16 | UInt32(s[i + 3]) << 24
        return Int((word &* 0x9E37_79B1) >> 12)
    }

    /// Calls `found` with the index of a text for every place at which it stands, also one that overlaps
    /// another.
    func occurrences(in text: Bytes, _ found: (Int) -> Void) {
        for (bytes, name) in short where bytes.count <= text.count {
            for start in 0...(text.count - bytes.count) where text[start] == bytes[0] {
                if text[start..<(start + bytes.count)].elementsEqual(bytes) { found(name) }
            }
        }
        guard !ranges.isEmpty, text.count >= 4 else { return }
        text.withUnsafeBufferPointer { text in
            bytes.withUnsafeBufferPointer { bytes in
                filter.withUnsafeBufferPointer { filter in
                    /// Below 0 when what stands at `start` comes before the text, 0 when it begins with it.
                    func compare(_ range: Range<Int>, _ start: Int) -> Int32 {
                        let count = min(range.count, text.count - start)
                        let order = memcmp(text.baseAddress! + start, bytes.baseAddress! + range.lowerBound, count)
                        return order != 0 ? order : count < range.count ? -1 : 0
                    }
                    for start in 0...(text.count - 4) {
                        let hash = Self.hash(text, start)
                        if filter[hash >> 6] & (1 << UInt64(hash & 63)) == 0 { continue }
                        // The last text that does not come after what stands here. Every text that stands here
                        // is that one or one it begins with.
                        var low = 0, high = ranges.count
                        while low < high {
                            let middle = (low + high) / 2
                            if compare(ranges[middle], start) < 0 { high = middle } else { low = middle + 1 }
                        }
                        var index = low - 1
                        while index >= 0 {
                            if compare(ranges[index], start) == 0 { found(names[index]) }
                            index = parents[index]
                        }
                    }
                }
            }
        }
    }
}
