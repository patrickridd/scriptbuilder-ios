import SwiftUI
import DesignSystem

extension L10n {
    /// Per-tab section progress and the "no characters" option. English only (TODO).
    enum SceneSections {
        static func tabProgress(_ tab: String, _ filled: Int, _ total: Int) -> String {
            String(format: L10n.string("scene.sections.tabProgress", default: "%@ · %d of %d"), tab, filled, total)
        }
        static var allSet: String { L10n.string("scene.sections.allSet", default: "All set") }
        static func allSetA11y(_ tab: String) -> String {
            String(format: L10n.string("scene.sections.allSetA11y", default: "%@ complete"), tab)
        }
        static var addSomeone: String { L10n.string("scene.sections.addSomeone", default: "Add someone to this scene") }
        static var markNoCast: String { L10n.string("scene.sections.noCast", default: "No characters in this scene") }
        static var markNoCastHint: String {
            L10n.string("scene.sections.noCastHint", default: "Marks Cast as done for a setting-only scene.")
        }
        static var settingOnlyTitle: String { L10n.string("scene.sections.settingOnly.title", default: "Setting only") }
        static var settingOnlyBody: String {
            L10n.string("scene.sections.settingOnly.body", default: "No characters appear in this scene.")
        }
        static var addAnyway: String { L10n.string("scene.sections.addAnyway", default: "Add someone anyway") }
        static var planIntro: String {
            L10n.string("scene.sections.planIntro", default: "Shape the Scene")
        }
    }
}

/// Slim progress line at the top of a scene tab: "Plan · 4 of 6", a thin bar
/// and that tab's own "Next up". Once the tab is done it collapses to a calm
/// "All set" line of the same height so the page doesn't jump.
struct SceneSectionStrip: View {
    @Environment(\.appPalette) private var palette
    let tab: SceneDetailTab
    let filled: Int
    let total: Int
    let nextTitle: String?
    /// Prominent one-line guide above the progress line. Trial: always shown
    /// until the tab is complete (was: only while nothing is filled).
    var intro: String?
    let onNext: () -> Void

    private var visibleIntro: String? { intro }

    private var isComplete: Bool { total > 0 && filled >= total }
    private var fraction: Double { total > 0 ? Double(filled) / Double(total) : 0 }

    var body: some View {
        Group {
            if isComplete { allSetLine } else { progressBlock }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
        .animation(.easeInOut(duration: 0.3), value: isComplete)
    }

    private var allSetLine: some View {
        Label(L10n.SceneSections.allSet, systemImage: "checkmark.circle.fill")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color.green)
            .frame(minHeight: 28, alignment: .leading)
            .accessibilityLabel(L10n.SceneSections.allSetA11y(tab.title))
            .transition(.opacity)
    }

    private var progressBlock: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let visibleIntro { introLine(visibleIntro) }
            HStack(spacing: 10) {
                Text(L10n.SceneSections.tabProgress(tab.title, filled, total))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(palette.textMuted)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .padding(.leading, 6)
                bar
            }
            if let nextTitle { nudge(nextTitle) }
        }
        .animation(.easeInOut(duration: 0.3), value: visibleIntro)
        .transition(.opacity)
    }

    private func introLine(_ text: String) -> some View {
        Text(text)
            .font(.title2.weight(.bold))
            .foregroundStyle(palette.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.bottom, 2)
            .accessibilityAddTraits(.isHeader)
            .transition(.opacity)
    }

    private var bar: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(palette.cardStroke.opacity(0.5))
                Capsule()
                    .fill(palette.accent.gradient)
                    .frame(width: max(4, proxy.size.width * fraction))
            }
        }
        .frame(height: 4)
        .padding(.trailing, 16)
        .animation(.snappy, value: fraction)
        .accessibilityHidden(true)
    }

    private func nudge(_ title: String) -> some View {
        Button {
            Haptics.selection()
            onNext()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "sparkles")
                    .font(.caption2.weight(.semibold))
                Text(L10n.Progress.nextUp(title))
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
                Image(systemName: "arrow.down.circle.fill")
                    .font(.caption2)
            }
            .foregroundStyle(palette.accent)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(palette.accent.opacity(0.12), in: Capsule())
        }
        .buttonStyle(PressableScaleStyle())
        .accessibilityHint(L10n.Progress.nextUpHint)
    }
}

/// Cast tab: the quiet "No characters in this scene" link while nobody is
/// cast, or the "Setting only" note (with undo) once it's chosen.
struct SceneSettingOnlyControl: View {
    @Environment(\.appPalette) private var palette
    let isSettingOnly: Bool
    let onChange: (Bool) -> Void

    var body: some View {
        if isSettingOnly { note } else { link }
    }

    private var link: some View {
        Button {
            Haptics.selection()
            withAnimation(.snappy) { onChange(true) }
        } label: {
            Label(L10n.SceneSections.markNoCast, systemImage: "mountain.2")
                .font(.footnote.weight(.medium))
                .foregroundStyle(palette.textMuted)
                .underline(color: palette.textMuted.opacity(0.4))
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
        .accessibilityHint(L10n.SceneSections.markNoCastHint)
    }

    private var note: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "mountain.2.fill")
                .font(.title3)
                .foregroundStyle(Color.green)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.SceneSections.settingOnlyTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                Text(L10n.SceneSections.settingOnlyBody)
                    .font(.footnote)
                    .foregroundStyle(palette.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                undoButton
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(noteBackground)
        .transition(.opacity.combined(with: .scale(scale: 0.98)))
    }

    private var undoButton: some View {
        Button {
            Haptics.selection()
            withAnimation(.snappy) { onChange(false) }
        } label: {
            Text(L10n.SceneSections.addAnyway)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(palette.accent)
        }
        .buttonStyle(.plain)
        .padding(.top, 4)
    }

    private var noteBackground: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(palette.cardSurface)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.green.opacity(0.35), lineWidth: 1)
            )
    }
}
