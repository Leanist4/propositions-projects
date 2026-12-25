import Foundation

/// The form in which texts are compared (`MatchText`), as scalars, with the place in the source of every one of
/// them. The coverage check needs the places.
struct MappedText {
    typealias Scalars = [Unicode.Scalar]

    let scalars: Scalars
    /// For each scalar the index of the source scalar it came from. Never decreasing.
    let places: [Int]

    init(_ source: Scalars) {
        var bytes = MatchText.Bytes(), index: [Int] = []
        for (place, scalar) in source.enumerated() {
            for byte in UTF8.encode(scalar)! {
                bytes.append(byte)
                index.append(place)
            }
        }
        let normal = MatchText.normalized(MatchText.Text(bytes: bytes, places: index))
        var scalars = Scalars(), places: [Int] = [], at = 0
        while at < normal.bytes.count {
            let (scalar, next) = MatchText.scalar(normal.bytes, at)
            scalars.append(scalar)
            places.append(normal.places![at])
            at = next
        }
        (self.scalars, self.places) = (scalars, places)
    }

    // MARK: - Characters

    /// The index after `word` when it stands at `start`.
    static func holds(_ s: Scalars, _ word: Scalars, at start: Int) -> Int? {
        guard start + word.count <= s.count else { return nil }
        for offset in word.indices where s[start + offset] != word[offset] { return nil }
        return start + word.count
    }

    static func afterSpace(_ s: Scalars, _ start: Int) -> Int {
        var at = start
        while at < s.count, PythonText.isSpace(s[at]) { at += 1 }
        return at
    }

    static func isLetter(_ scalar: Unicode.Scalar) -> Bool { ("a"..."z").contains(scalar) || ("A"..."Z").contains(scalar) }

    /// `str.isalnum()` of one character: a letter or a number, and no combining mark.
    static func isAlphanumeric(_ scalar: Unicode.Scalar) -> Bool {
        if scalar.value < 0x80 { return isLetter(scalar) || ("0"..."9").contains(scalar) }
        switch scalar.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter: return true
        default: return scalar.properties.numericType != nil
        }
    }

    /// What `\w` matches.
    static func isWord(_ scalar: Unicode.Scalar) -> Bool { scalar == "_" || isAlphanumeric(scalar) }
}

extension Collection where Element == Unicode.Scalar {
    /// The scalars as a string.
    var asText: String {
        var view = String.UnicodeScalarView()
        view.append(contentsOf: self)
        return String(view)
    }
}
