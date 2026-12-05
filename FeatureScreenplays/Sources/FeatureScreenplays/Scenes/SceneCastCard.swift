import SwiftUI
import Domain
import DesignSystem

/// Cast tab card: every character as a tappable chip — tap to put them in
/// the scene or take them out. Editing happens right here, no sheet.
struct SceneCastCard: View {
    @Environment(\.appPalette) private var palette
    let cast: [Character]
    let isCast: (Character) -> Bool
    let onToggle: (Character) -> Void

    private var selectedCount: Int { cast.filter(isCast).count }

    private let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)

    /// Same anatomy as `ExpandableTextField`: tinted header band (icon,
    /// title, subtitle), hairline, then the chips on cardSurface.
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerBand
            Rectangle()
                .fill(palette.cardStroke.opacity(0.7))
                .frame(height: 1)
            chips
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(palette.cardSurface)
        .clipShape(shape)
        .overlay(shape.stroke(palette.cardStroke, lineWidth: 1))
    }

    private var headerBand: some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                fieldLabel
                Text(L10n.SceneCraft.castSubtitle)
                    .font(.caption)
                    .foregroundStyle(palette.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if selectedCount > 0 { countBadge }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(FieldHeaderBackground())
    }

    private var fieldLabel: some View {
        Label {
            Text(L10n.SceneCraft.castTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.textPrimary)
        } icon: {
            Image(systemName: "person.2.fill")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(palette.accent)
        }
    }

    private var countBadge: some View {
        Text(L10n.SceneCraft.castCount(selectedCount))
            .font(.caption.weight(.semibold))
            .foregroundStyle(palette.accent)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(palette.accent.opacity(0.12), in: Capsule())
            .transition(.scale.combined(with: .opacity))
    }

    @ViewBuilder
    private var chips: some View {
        if cast.isEmpty {
            Label(L10n.SceneCraft.castEmpty, systemImage: "person.crop.circle.badge.plus")
                .font(.footnote)
                .foregroundStyle(palette.textMuted)
        } else {
            FlowLayout(spacing: 8, lineSpacing: 8) {
                ForEach(cast) { character in
                    chip(for: character)
                }
            }
        }
    }

    private func chip(for character: Character) -> some View {
        let selected = isCast(character)
        let name = SceneCastNames.display(character)
        return Button {
            Haptics.selection()
            withAnimation(.snappy) { onToggle(character) }
        } label: {
            HStack(spacing: 6) {
                SceneCastAvatar(name: name, selected: selected)
                Text(name)
                    .font(.subheadline.weight(selected ? .semibold : .regular))
                    .foregroundStyle(selected ? palette.accent : palette.textPrimary)
                    .lineLimit(1)
                if selected {
                    Image(systemName: "checkmark")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(palette.accent)
                }
            }
            .padding(.leading, 4)
            .padding(.trailing, 12)
            .padding(.vertical, 4)
            .background(chipBackground(selected))
        }
        .buttonStyle(PressableScaleStyle())
        .accessibilityLabel(name)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func chipBackground(_ selected: Bool) -> some View {
        Capsule()
            .fill(selected ? palette.accent.opacity(0.14) : palette.cardStroke.opacity(0.25))
            .overlay(Capsule().stroke(selected ? palette.accent.opacity(0.6) : palette.cardStroke, lineWidth: 1))
    }
}

/// Initial-letter avatar used by the cast chips.
struct SceneCastAvatar: View {
    @Environment(\.appPalette) private var palette
    let name: String
    let selected: Bool

    var body: some View {
        Text(String(name.prefix(1)).uppercased())
            .font(.caption.weight(.bold))
            .foregroundStyle(selected ? .white : palette.textMuted)
            .frame(width: 26, height: 26)
            .background(selected ? AnyShapeStyle(palette.accent.gradient) : AnyShapeStyle(palette.cardStroke), in: Circle())
            .accessibilityHidden(true)
    }
}

enum SceneCastNames {
    static func display(_ character: Character) -> String {
        let trimmed = character.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? L10n.Export.unnamedCharacter : trimmed
    }
}
