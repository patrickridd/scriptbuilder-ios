import SwiftUI
import Domain
import DesignSystem

/// Builds the slugline from its three parts — INT./EXT., location, time of
/// day — with a live preview of how it reads on the page.
struct SceneHeadingCard: View {
    @Environment(\.appPalette) private var palette
    @Binding var heading: SceneHeading

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SceneCardLabel(text: L10n.SceneUI.fieldHeading, systemImage: "film")
            preview
            settingPicker
            locationField
            timeField
        }
        .sceneCardSurface()
    }

    // MARK: Preview

    private var preview: some View {
        let line = heading.formatted
        return Text(line.isEmpty ? L10n.SceneCraft.headingPreviewEmpty : line)
            .font(.system(.callout, design: .monospaced).weight(.bold))
            .foregroundStyle(line.isEmpty ? palette.textMuted : palette.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 12)
            .padding(.horizontal, 14)
            .background(palette.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .animation(.snappy, value: line)
            .accessibilityLabel(line)
    }

    // MARK: Setting

    private var settingPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            caption(L10n.SceneCraft.headingSetting)
            HStack(spacing: 8) {
                ForEach(SceneHeading.Setting.allCases) { option in
                    settingButton(option)
                }
            }
        }
    }

    private func settingButton(_ option: SceneHeading.Setting) -> some View {
        let isSelected = heading.setting == option
        return Button {
            Haptics.selection()
            withAnimation(.snappy) { heading.setting = isSelected ? nil : option }
        } label: {
            VStack(spacing: 2) {
                Text(option.rawValue)
                    .font(.system(.subheadline, design: .monospaced).weight(.bold))
                Text(option.friendlyName)
                    .font(.caption2)
                    .opacity(0.8)
            }
            .foregroundStyle(isSelected ? Color.white : palette.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                isSelected ? palette.accent : palette.cardSurface,
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isSelected ? Color.clear : palette.cardStroke, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: Location + time

    private var locationField: some View {
        VStack(alignment: .leading, spacing: 8) {
            caption(L10n.SceneCraft.headingLocation)
            TextField(L10n.SceneCraft.headingLocationPlaceholder, text: $heading.location)
                .font(.body.monospaced())
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .sceneInputStyle()
        }
    }

    private var timeField: some View {
        VStack(alignment: .leading, spacing: 8) {
            caption(L10n.SceneCraft.headingTime)
            TextField(L10n.SceneCraft.headingTimePlaceholder, text: $heading.time)
                .font(.body.monospaced())
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .sceneInputStyle()
            timeSuggestions
        }
    }

    private var timeSuggestions: some View {
        FlowLayout(spacing: 6, lineSpacing: 6) {
            ForEach(SceneHeading.suggestedTimes, id: \.self) { suggestion in
                timeChip(suggestion)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func timeChip(_ suggestion: String) -> some View {
        let isSelected = heading.time.trimmingCharacters(in: .whitespaces).uppercased() == suggestion
        return Button {
            Haptics.selection()
            heading.time = isSelected ? "" : suggestion
        } label: {
            Text(suggestion)
                .font(.caption.weight(.semibold))
                .foregroundStyle(isSelected ? Color.white : palette.accent)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(isSelected ? palette.accent : palette.accent.opacity(0.12), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(palette.textMuted)
            .textCase(.uppercase)
    }
}

// MARK: - Shared scene-card styling

/// Section label used by every scene editor card.
struct SceneCardLabel: View {
    @Environment(\.appPalette) private var palette
    let text: String
    let systemImage: String

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(palette.textPrimary)
    }
}

private struct SceneCardSurface: ViewModifier {
    @Environment(\.appPalette) private var palette

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(palette.cardSurface.opacity(0.6), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))
    }
}

private struct SceneInputStyle: ViewModifier {
    @Environment(\.appPalette) private var palette

    func body(content: Content) -> some View {
        content
            .foregroundStyle(palette.textPrimary)
            .tint(palette.accent)
            .padding(12)
            .background(palette.cardSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))
    }
}

extension View {
    /// The rounded translucent card every scene editor section sits on.
    func sceneCardSurface() -> some View { modifier(SceneCardSurface()) }
    /// The bordered input look shared by scene text fields.
    func sceneInputStyle() -> some View { modifier(SceneInputStyle()) }
}
