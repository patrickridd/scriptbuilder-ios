import Foundation

/// The kinds of line a screenplay is made of.
public enum ScriptElementKind: String, CaseIterable, Sendable {
    case heading
    case action
    case character
    case parenthetical
    case dialogue
    case transition

    /// What Return creates after this element (Final Draft conventions).
    public var next: ScriptElementKind {
        switch self {
        case .heading: return .action
        case .action: return .action
        case .character: return .dialogue
        case .parenthetical: return .dialogue
        case .dialogue: return .action
        case .transition: return .heading
        }
    }

    /// What Tab switches the current element to.
    public var tabbed: ScriptElementKind {
        switch self {
        case .action: return .character
        case .character: return .transition
        case .transition: return .action
        case .dialogue: return .parenthetical
        case .parenthetical: return .dialogue
        case .heading: return .action
        }
    }

    /// Shown in caps on the page.
    public var isUppercased: Bool {
        self == .heading || self == .character || self == .transition
    }
}

/// One block on the page. `id` is local to an editing session.
public struct ScriptElement: Identifiable, Hashable, Sendable {
    public var id: UUID
    public var kind: ScriptElementKind
    public var text: String

    public init(id: UUID = UUID(), kind: ScriptElementKind, text: String = "") {
        self.id = id
        self.kind = kind
        self.text = text
    }

    /// Text as it appears on the page.
    public var displayText: String {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        switch kind {
        case .parenthetical:
            let inner = trimmed.trimmingCharacters(in: CharacterSet(charactersIn: "()"))
            return inner.isEmpty ? "" : "(\(inner))"
        case .heading, .character, .transition:
            return trimmed.uppercased()
        case .action, .dialogue:
            return text
        }
    }
}

/// Reads and writes the Fountain plain-text screenplay format
/// (https://fountain.io). Our own small implementation, covering the
/// elements the Write tab produces plus forced-element markers.
public enum Fountain {

    private static let headingPrefixes = ["INT.", "EXT.", "EST.", "INT/EXT", "I/E", "INT ", "EXT "]

    public static func looksLikeHeading(_ line: String) -> Bool {
        let upper = line.trimmingCharacters(in: .whitespaces).uppercased()
        return headingPrefixes.contains { upper.hasPrefix($0) }
    }

    private static func isAllCaps(_ line: String) -> Bool {
        line.rangeOfCharacter(from: .letters) != nil && line == line.uppercased()
    }

    private static func looksLikeTransition(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        return isAllCaps(trimmed) && trimmed.hasSuffix("TO:")
    }

    // MARK: Writing

    public static func serialize(_ elements: [ScriptElement]) -> String {
        var paragraphs: [String] = []
        var index = 0
        while index < elements.count {
            let element = elements[index]
            if element.kind == .character {
                // Character + its parentheticals/dialogue form one paragraph.
                var lines = [characterLine(element)]
                index += 1
                while index < elements.count,
                      [.parenthetical, .dialogue].contains(elements[index].kind) {
                    let line = elements[index].displayText
                    if !line.isEmpty { lines.append(line) }
                    index += 1
                }
                paragraphs.append(lines.joined(separator: "\n"))
                continue
            }
            let line = blockLine(element)
            if !line.isEmpty { paragraphs.append(line) }
            index += 1
        }
        return paragraphs.joined(separator: "\n\n")
    }

    private static func characterLine(_ element: ScriptElement) -> String {
        let name = element.displayText
        // "@" forces names Fountain wouldn't recognise (no letters etc.).
        return name.rangeOfCharacter(from: .letters) == nil ? "@\(name)" : name
    }

    private static func blockLine(_ element: ScriptElement) -> String {
        let text = element.displayText
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return "" }
        switch element.kind {
        case .heading:
            return looksLikeHeading(text) ? text : ".\(text)"
        case .transition:
            return looksLikeTransition(text) ? text : "> \(text)"
        case .action:
            // "!" keeps an all-caps action line from reading as a character.
            let first = text.components(separatedBy: "\n").first ?? text
            let ambiguous = isAllCaps(first) || looksLikeHeading(first)
            return ambiguous ? "!\(text)" : text
        case .parenthetical, .dialogue:
            return text
        case .character:
            return characterLine(element)
        }
    }

    // MARK: Reading

    public static func parse(_ source: String) -> [ScriptElement] {
        let normalized = source.replacingOccurrences(of: "\r\n", with: "\n")
        let paragraphs = normalized.components(separatedBy: "\n\n")
        var elements: [ScriptElement] = []
        for paragraph in paragraphs {
            let lines = paragraph.components(separatedBy: "\n")
                .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            guard let first = lines.first else { continue }
            elements.append(contentsOf: parseParagraph(first: first, lines: lines))
        }
        return elements
    }

    private static func parseParagraph(first: String, lines: [String]) -> [ScriptElement] {
        let trimmed = first.trimmingCharacters(in: .whitespaces)
        let whole = lines.joined(separator: "\n")
        if trimmed.hasPrefix("!") {
            return [ScriptElement(kind: .action, text: String(whole.trimmingCharacters(in: .whitespaces).dropFirst()))]
        }
        if trimmed.hasPrefix("."), !trimmed.hasPrefix("..") {
            return [ScriptElement(kind: .heading, text: String(trimmed.dropFirst()))]
        }
        if lines.count == 1, looksLikeHeading(trimmed) {
            return [ScriptElement(kind: .heading, text: trimmed)]
        }
        if trimmed.hasPrefix(">"), !trimmed.hasSuffix("<") {
            let text = trimmed.dropFirst().trimmingCharacters(in: .whitespaces)
            return [ScriptElement(kind: .transition, text: text)]
        }
        if lines.count == 1, looksLikeTransition(trimmed) {
            return [ScriptElement(kind: .transition, text: trimmed)]
        }
        let forcedName = trimmed.hasPrefix("@")
        if lines.count > 1, forcedName || isAllCaps(trimmed) {
            let name = forcedName ? String(trimmed.dropFirst()) : trimmed
            var result = [ScriptElement(kind: .character, text: name)]
            for line in lines.dropFirst() {
                let body = line.trimmingCharacters(in: .whitespaces)
                let isParen = body.hasPrefix("(") && body.hasSuffix(")")
                result.append(ScriptElement(kind: isParen ? .parenthetical : .dialogue, text: body))
            }
            return result
        }
        return [ScriptElement(kind: .action, text: whole)]
    }

    /// Character names spoken in a script, uppercased, without extensions
    /// like "(V.O.)" or "(CONT'D)".
    public static func speakers(in source: String) -> [String] {
        var seen: [String] = []
        for element in parse(source) where element.kind == .character {
            let name = baseName(element.text)
            if !name.isEmpty, !seen.contains(name) { seen.append(name) }
        }
        return seen
    }

    public static func baseName(_ name: String) -> String {
        let upper = name.uppercased()
        let base = upper.components(separatedBy: "(").first ?? upper
        return base.trimmingCharacters(in: .whitespaces)
    }
}
