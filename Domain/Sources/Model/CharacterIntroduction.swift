import Foundation

/// Screenplay convention: a character's name is written in CAPS the first
/// time they appear on the page. Only names we know — the screenplay's
/// characters and anyone who already speaks — are recognised, so ordinary
/// capitalised words ("Rain", "Tuesday") are never touched.
public enum CharacterIntroduction {

    /// One character's spellings. "Mara Lin" also answers to "Mara".
    public struct Person: Hashable, Sendable {
        public let key: String
        public let aliases: [String]

        public init(key: String, aliases: [String]) {
            self.key = key
            self.aliases = aliases
        }
    }

    public struct Result: Equatable, Sendable {
        public let text: String
        /// The words as now written, e.g. "MARA".
        public let introduced: [String]
        /// The `Person.key`s that were introduced.
        public let keys: [String]
    }

    private static let leadingWordsToSkip: Set<String> = [
        "THE", "MR", "MR.", "MRS", "MRS.", "MS", "MS.", "DR", "DR.", "MISS", "SIR", "LADY", "LORD", "OLD", "YOUNG", "LITTLE", "BIG"
    ]

    /// Builds the people to look for from character names plus speakers.
    public static func people(characterNames: [String], speakers: [String]) -> [Person] {
        var people: [Person] = []
        var seen = Set<String>()
        for name in characterNames + speakers {
            let full = Fountain.baseName(name)
            guard full.count >= 2, !seen.contains(full) else { continue }
            seen.insert(full)
            var aliases = [full]
            let words = full.split(separator: " ").map(String.init)
            if words.count > 1, let first = words.first,
               first.count >= 3, !leadingWordsToSkip.contains(first) {
                aliases.append(first)
            }
            people.append(Person(key: full, aliases: aliases))
        }
        // A speaker "MARA" and a character "Mara Lin" are the same person.
        return people.filter { person in
            !people.contains { other in other != person && other.aliases.dropFirst().contains(person.key) }
        }
    }

    /// Everyone who has already been on the page in `elements`: mentioned in
    /// an action line (any case) or given a character cue.
    public static func appeared(_ people: [Person], in elements: [ScriptElement]) -> Set<String> {
        var found = Set<String>()
        for element in elements {
            switch element.kind {
            case .character:
                let cue = Fountain.baseName(element.text)
                for person in people where person.aliases.contains(cue) { found.insert(person.key) }
            case .action:
                for person in people where firstMention(of: person, in: element.text) != nil {
                    found.insert(person.key)
                }
            default:
                continue
            }
        }
        return found
    }

    /// Capitalises the first mention of anyone not yet seen. Mentions already
    /// in caps are left alone (they still count as the introduction).
    public static func introduce(in text: String, people: [Person], skipping seen: Set<String>) -> Result {
        var output = text
        var introduced: [String] = []
        var keys: [String] = []
        for person in people where !seen.contains(person.key) {
            guard let range = firstMention(of: person, in: output) else { continue }
            let word = String(output[range])
            let upper = word.uppercased()
            if word != upper {
                output.replaceSubrange(range, with: upper)
                introduced.append(upper)
                keys.append(person.key)
            }
        }
        return Result(text: output, introduced: introduced, keys: keys)
    }

    /// The earliest whole-word mention of any alias (longest wins on a tie).
    static func firstMention(of person: Person, in text: String) -> Range<String.Index>? {
        var best: Range<String.Index>?
        for alias in person.aliases {
            var searchStart = text.startIndex
            while let range = text.range(
                of: alias, options: [.caseInsensitive, .diacriticInsensitive], range: searchStart..<text.endIndex
            ) {
                if isWholeWord(range, in: text) {
                    let isEarlier = best.map { range.lowerBound < $0.lowerBound } ?? true
                    let isLongerTie = best.map { range.lowerBound == $0.lowerBound && range.upperBound > $0.upperBound } ?? false
                    if isEarlier || isLongerTie { best = range }
                    break
                }
                searchStart = range.upperBound
            }
        }
        return best
    }

    private static func isWholeWord(_ range: Range<String.Index>, in text: String) -> Bool {
        let before = range.lowerBound > text.startIndex ? text[text.index(before: range.lowerBound)] : nil
        let after = range.upperBound < text.endIndex ? text[range.upperBound] : nil
        return !isWordCharacter(before) && !isWordCharacter(after)
    }

    private static func isWordCharacter(_ character: Swift.Character?) -> Bool {
        guard let character else { return false }
        return character.isLetter || character.isNumber
    }
}
