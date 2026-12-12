import SwiftUI
import DesignSystem
import Domain

/// The inline blank page's "Start with what we see" box. Taller than a plain
/// button: it carries a faint, correctly indented sample (Action → Character
/// → Dialogue) so the empty page teaches the format while filling the space.
struct ScriptStartCard: View {
    let pageWidth: CGFloat
    let action: () -> Void
    @Environment(\.appPalette) private var palette

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 18) {
                header
                sample
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 22)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(PressableScaleStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.ScriptCopy.startWriting)
        .accessibilityHint(L10n.ScriptCopy.startHint)
        .accessibilityAddTraits(.isButton)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "pencil.line")
                .font(.body.weight(.semibold))
                .foregroundStyle(palette.accent)
                .frame(width: 40, height: 40)
                .background(Circle().fill(palette.accent.opacity(0.14)))
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.ScriptCopy.startWriting)
                    .font(.headline)
                    .foregroundStyle(palette.accent)
                Text(L10n.ScriptCopy.startHint)
                    .font(.caption)
                    .foregroundStyle(palette.textMuted)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// A ghosted three-line scene using roughly the page's real indents.
    private var sample: some View {
        let boxWidth = max(pageWidth - 36, 160)
        return VStack(alignment: .leading, spacing: 10) {
            sampleLine(L10n.ScriptCopy.sampleAction, kind: L10n.ScriptCopy.sampleActionLabel)
            sampleLine(L10n.ScriptCopy.sampleCharacter, kind: L10n.ScriptCopy.sampleCharacterLabel)
                .padding(.leading, boxWidth * 0.34)
            sampleLine(L10n.ScriptCopy.sampleDialogue, kind: L10n.ScriptCopy.sampleDialogueLabel)
                .padding(.leading, boxWidth * 0.14)
                .padding(.trailing, boxWidth * 0.12)
        }
        .padding(.top, 14)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(palette.accent.opacity(0.15))
                .frame(height: 1)
        }
        .accessibilityHidden(true)
    }

    private func sampleLine(_ text: String, kind: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(kind.uppercased())
                .font(.caption2.weight(.heavy))
                .tracking(0.6)
                .foregroundStyle(palette.textMuted.opacity(0.7))
            Text(text)
                .font(ScriptFont.font)
                .foregroundStyle(palette.textPrimary.opacity(0.32))
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
