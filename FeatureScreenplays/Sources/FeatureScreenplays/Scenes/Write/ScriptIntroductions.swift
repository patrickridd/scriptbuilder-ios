import SwiftUI
import Domain
import DesignSystem

/// A just-applied first-appearance cap, kept so it can be undone.
struct IntroductionNote: Equatable {
    let elementID: UUID
    /// The line as the writer typed it.
    let original: String
    /// The line with the names in caps.
    let text: String
    let names: [String]
    let keys: [String]
}

/// Works out first appearances for one Action line on the Write page.
enum ScriptIntroductions {
    /// Caps anyone appearing for the first time in the screenplay — counting
    /// earlier scenes (in screenplay order) and earlier lines of this one.
    static func note(
        for elements: [ScriptElement],
        at index: Int,
        characterNames: [String],
        earlierScripts: [String],
        declined: Set<String>
    ) -> IntroductionNote? {
        guard elements.indices.contains(index), elements[index].kind == .action else { return nil }
        let element = elements[index]
        guard !element.text.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        let earlierElements = earlierScripts.flatMap { Fountain.parse($0) } + elements[..<index]
        let speakers = (earlierElements + elements).compactMap { line -> String? in
            line.kind == .character ? Fountain.baseName(line.text) : nil
        }
        let people = CharacterIntroduction.people(characterNames: characterNames, speakers: speakers)
        guard !people.isEmpty else { return nil }
        let seen = CharacterIntroduction.appeared(people, in: earlierElements).union(declined)
        let result = CharacterIntroduction.introduce(in: element.text, people: people, skipping: seen)
        guard !result.introduced.isEmpty else { return nil }
        return IntroductionNote(
            elementID: element.id,
            original: element.text,
            text: result.text,
            names: result.introduced,
            keys: result.keys
        )
    }
}

/// "First appearance: MARA in caps · Undo", under the line it changed.
struct IntroductionBanner: View {
    let note: IntroductionNote
    let onUndo: () -> Void
    @Environment(\.appPalette) private var palette

    var body: some View {
        HStack(spacing: 8) {
            // Muted like the text: only Undo is blue, since blue means tappable.
            Image(systemName: "person.fill")
                .foregroundStyle(palette.textMuted)
                .accessibilityHidden(true)
            Text(L10n.ScriptCopy.introduced(note.names))
                .foregroundStyle(palette.textMuted)
            Spacer(minLength: 4)
            Button(L10n.ScriptCopy.undo, action: onUndo)
                .fontWeight(.semibold)
                .foregroundStyle(palette.accent)
                .accessibilityHint(L10n.ScriptCopy.undoHint)
        }
        .font(.caption)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(palette.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
    }
}
