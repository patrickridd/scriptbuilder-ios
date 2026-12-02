import SwiftUI
import Domain
import DesignSystem

/// Small "Act I · Scene 1" capsule under the scene title. Tapping it opens
/// `ScenePlacementSheet`, replacing the old full-width Title/Act card.
struct ScenePlacementChip: View {
    @Environment(\.appPalette) private var palette
    let act: Act
    let number: Int
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.selection()
            action()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "square.stack.3d.up.fill")
                    .font(.caption2.weight(.semibold))
                Text(L10n.SceneLayout.placement(act.title, number))
                    .font(.caption.weight(.semibold))
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
            }
            .foregroundStyle(palette.textPrimary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(palette.cardSurface, in: Capsule())
            .overlay(Capsule().stroke(palette.cardStroke, lineWidth: 1))
        }
        .buttonStyle(PressableScaleStyle())
        .accessibilityHint(L10n.SceneLayout.editPlacement)
    }
}

/// The slugline on its own, styled like it reads on the page. Tapping it
/// opens the full heading builder in a sheet.
struct SceneSluglineRow: View {
    @Environment(\.appPalette) private var palette
    let heading: SceneHeading
    let action: () -> Void

    private var line: String { heading.formatted }
    /// Until the heading names a location the row stays in its "do this" look.
    private var isSet: Bool { SceneField.isHeadingSet(heading) }

    private let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)

    var body: some View {
        Button {
            Haptics.selection()
            action()
        } label: {
            rowContent
                .background(palette.cardSurface)
                .clipShape(shape)
                .overlay(shape.stroke(borderColor, lineWidth: isSet ? 1 : 1.5))
                .contentShape(shape)
        }
        .buttonStyle(PressableScaleStyle())
        .accessibilityLabel(line.isEmpty ? L10n.SceneUI.fieldHeading : line)
        .accessibilityHint(L10n.SceneLayout.editHeading)
    }

    /// Unset headings keep an accent outline so the row never looks optional.
    private var borderColor: Color {
        isSet ? palette.cardStroke : palette.accent.opacity(0.6)
    }

    /// Same anatomy as `ExpandableTextField`: tinted header band, hairline,
    /// then the "field" on cardSurface — except tapping it opens the sheet.
    private var rowContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerBand
            Rectangle()
                .fill(palette.cardStroke.opacity(0.7))
                .frame(height: 1)
            VStack(alignment: .leading, spacing: 6) {
                sluglineText
                if !isSet { hintText }
            }
            .padding(16)
            .padding(.vertical, 4)
        }
    }

    private var headerBand: some View {
        VStack(alignment: .leading, spacing: 3) {
            fieldLabel
            Text(L10n.SceneLayout.headingCaption)
                .font(.caption)
                .foregroundStyle(palette.textMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(FieldHeaderBackground())
    }

    /// Same header treatment as `ExpandableTextField`: accent footnote icon
    /// beside a semibold textPrimary title.
    private var fieldLabel: some View {
        Label {
            Text(L10n.SceneUI.fieldHeading)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.textPrimary)
        } icon: {
            Image(systemName: "film")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(palette.accent)
        }
    }

    private var hintText: some View {
        Text(L10n.SceneLayout.headingHint)
            .font(.caption)
            .foregroundStyle(palette.textMuted)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var sluglineText: some View {
        Text(line.isEmpty ? L10n.SceneCraft.headingPreviewEmpty : line)
            .font(.system(.subheadline, design: .monospaced).weight(.bold))
            .foregroundStyle(line.isEmpty ? palette.textMuted : palette.textPrimary)
            .multilineTextAlignment(.leading)
            .lineLimit(line.isEmpty ? 1 : 3)
            .minimumScaleFactor(0.75)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Sheet hosting the full heading builder.
struct SceneHeadingSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var heading: SceneHeading

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView {
                    SceneHeadingCard(heading: $heading)
                        .padding(16)
                }
            }
            .navigationTitle(L10n.SceneUI.fieldHeading)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.SceneLayout.done) { dismiss() }
                }
            }
        }
        // Opens full height: the heading builder doesn't fit a half sheet.
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}

/// Sheet for moving a scene to another act or changing its number.
struct ScenePlacementSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @Binding var act: Act
    @Binding var numberText: String

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                content.padding(16)
            }
            .navigationTitle(L10n.SceneLayout.placementTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.SceneLayout.done) { dismiss() }
                }
            }
        }
        .presentationDetents([.height(320)])
        .presentationDragIndicator(.visible)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                SceneCardLabel(text: L10n.SceneUI.fieldAct, systemImage: "square.stack.3d.up")
                Picker(L10n.SceneUI.fieldAct, selection: $act) {
                    ForEach(Act.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                Text(L10n.SceneLayout.placementHint)
                    .font(.caption)
                    .foregroundStyle(palette.textMuted)
            }
            VStack(alignment: .leading, spacing: 8) {
                SceneCardLabel(text: L10n.SceneUI.fieldNumber, systemImage: "number")
                TextField("1", text: $numberText)
                    .font(.body.weight(.semibold))
                    .keyboardType(.numberPad)
                    .sceneInputStyle()
                    .frame(maxWidth: 120)
            }
            Spacer(minLength: 0)
        }
    }
}

#if DEBUG
// MARK: - Previews

private enum SluglineSamples {
    static let empty = SceneHeading()
    static let settingOnly = SceneHeading(setting: .interior)
    static let complete = SceneHeading(setting: .exterior, location: "Warehouse Rooftop", time: "Night")
    static let long = SceneHeading(
        setting: .interiorExterior,
        location: "Mara's Car — Speeding Across the Harbour Bridge",
        time: "Continuous"
    )
}

/// The row in each state it can be in, on the grouped page background.
private struct SluglineRowGallery: View {
    var headings: [SceneHeading] = [
        SluglineSamples.empty,
        SluglineSamples.settingOnly,
        SluglineSamples.complete,
        SluglineSamples.long
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ForEach(Array(headings.enumerated()), id: \.offset) { _, heading in
                    SceneSluglineRow(heading: heading, action: {})
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
    }
}

#Preview("Slugline — All States") {
    SluglineRowGallery()
}

#Preview("Slugline — Not Set") {
    SluglineRowGallery(headings: [SluglineSamples.empty])
}

#Preview("Slugline — Complete") {
    SluglineRowGallery(headings: [SluglineSamples.complete])
}

#Preview("Slugline — All States, Dark") {
    SluglineRowGallery()
        .preferredColorScheme(.dark)
}

#Preview("Slugline — Long, Large Text") {
    SluglineRowGallery(headings: [SluglineSamples.long])
        .dynamicTypeSize(.accessibility2)
}
#endif
