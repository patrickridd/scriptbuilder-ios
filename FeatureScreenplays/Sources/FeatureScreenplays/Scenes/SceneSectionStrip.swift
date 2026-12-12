import SwiftUI
import DesignSystem

extension L10n {
    /// Per-tab section progress and the "no characters" option. English only (TODO).
    enum SceneSections {
        static func tabProgress(_ tab: String, _ filled: Int, _ total: Int) -> String {
            String(format: L10n.string("scene.sections.tabProgress", default: "%@ · %d of %d"), tab, filled, total)
        }
        static var allSet: String { L10n.string("scene.sections.allSet", default: "All set") }
        /// Tab name once that tab is complete: "Planned · 6 of 6", "Fully cast · 3 of 3".
        static func completedTitle(for tab: SceneDetailTab) -> String {
            switch tab {
            case .plan: return L10n.string("scene.sections.planned", default: "Planned")
            case .cast: return L10n.string("scene.sections.fullyCast", default: "Fully cast")
            case .write: return tab.title
            }
        }
        static func allSetA11y(_ tab: String) -> String {
            String(format: L10n.string("scene.sections.allSetA11y", default: "%@ complete"), tab)
        }
        static var addSomeone: String { L10n.string("scene.sections.addSomeone", default: "Add someone to this scene") }
        static var describeSetting: String { L10n.string("scene.sections.describeSetting", default: "Describe the setting") }
        static var markNoCast: String { L10n.string("scene.sections.noCast", default: "No characters in this scene") }
        static var addCharacters: String {
            L10n.string("scene.sections.addCharacters", default: "Add characters")
        }
        static var addCharactersHint: String {
            L10n.string("scene.sections.addCharactersHint", default: "Shows the cast picker again.")
        }
        static var markNoCastHint: String {
            L10n.string("scene.sections.noCastHint", default: "Marks Cast as done for a setting-only scene.")
        }
        static var settingOnlyTitle: String { L10n.string("scene.sections.settingOnly.title", default: "Setting only") }
        static var settingOnlyPrompt: String {
            L10n.string(
                "scene.sections.settingOnly.prompt",
                default: "No one's here. What is the setting doing in this scene?"
            )
        }
        private static var settingOnlyExample: String {
            L10n.string(
                "scene.sections.settingOnly.example",
                default: "A storm rolls over the empty harbour; the lighthouse flickers, then goes dark…"
            )
        }
        static var settingOnlyPlaceholder: String {
            L10n.format("scene.craft.example.format", default: "e.g. %@", settingOnlyExample)
        }
        static var settingOnlyPlaceholderHint: String {
            L10n.format("scene.craft.example.a11y", default: "Example: %@", settingOnlyExample)
        }
        static var planIntro: String {
            L10n.string("scene.sections.planIntro", default: "Shape the Scene")
        }
        static var castIntro: String {
            L10n.string("scene.sections.castIntro", default: "Who’s in the Scene?")
        }
        static func intro(for tab: SceneDetailTab) -> String? {
            switch tab {
            case .plan: return planIntro
            case .cast: return castIntro
            case .write: return writeIntro
            }
        }
        static var writeIntro: String {
            L10n.string("scene.sections.writeIntro", default: "Put It on the Page")
        }
    }
}

/// Slim progress line at the top of a scene tab: "Plan · 4 of 6" with that
/// tab's own "Next up" on the same row (no bar — the header ring already shows
/// progress). Once the tab is done the trailing side becomes a green "All set".
struct SceneSectionStrip: View {
    @Environment(\.appPalette) private var palette
    let tab: SceneDetailTab
    let filled: Int
    let total: Int
    let nextTitle: String?
    /// Prominent one-line guide above the progress line. Always shown, even
    /// once the tab is complete (user's call).
    var intro: String?
    /// False for a setting-only Cast tab, where "Cast · 1 of 1" would be
    /// meaningless — the row shows just the green "All set".
    var showsCount: Bool = true
    let onNext: () -> Void

    private var visibleIntro: String? { intro }

    private var isComplete: Bool { total > 0 && filled >= total }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let visibleIntro { introLine(visibleIntro) }
            statusRow
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
        .animation(.easeInOut(duration: 0.3), value: isComplete)
    }

    /// "Plan · 4 of 6" leading, Next up (or All set) trailing. Falls back to
    /// stacking when a long Next up title won't fit beside the count.
    private var statusRow: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                if showsCount { countLabel }
                trailingStatus(lineLimit: 1)
            }
            VStack(alignment: .leading, spacing: 6) {
                if showsCount { countLabel }
                trailingStatus(lineLimit: 2)
            }
        }
        .padding(.leading, showsCount ? 0 : 6)
        .frame(minHeight: 30)
        .animation(.easeInOut(duration: 0.3), value: showsCount)
    }

    private var countLabel: some View {
        let name = isComplete ? L10n.SceneSections.completedTitle(for: tab) : tab.title
        return Text(L10n.SceneSections.tabProgress(name, filled, total))
            .font(.footnote.weight(.semibold))
            .foregroundStyle(palette.textMuted)
            .monospacedDigit()
            .contentTransition(.numericText())
            .lineLimit(1)
            .fixedSize()
            .padding(.leading, 6)
    }

    @ViewBuilder
    private func trailingStatus(lineLimit: Int) -> some View {
        if isComplete {
            allSetLabel
        } else if let nextTitle {
            nudge(nextTitle, lineLimit: lineLimit)
        }
    }

    private var allSetLabel: some View {
        Label(L10n.SceneSections.allSet, systemImage: "checkmark.seal.fill")
            .font(.headline)
            .foregroundStyle(Color.green)
            .lineLimit(1)
            .fixedSize()
            .accessibilityLabel(L10n.SceneSections.allSetA11y(tab.title))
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

    private func nudge(_ title: String, lineLimit: Int) -> some View {
        Button {
            Haptics.selection()
            onNext()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "sparkles")
                    .font(.caption2.weight(.semibold))
                Text(L10n.Progress.nextUp(title))
                    .font(.caption.weight(.medium))
                    .lineLimit(lineLimit)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: lineLimit == 1, vertical: true)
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

/// Write tab headline ("Put It on the Page"), styled like the Plan/Cast
/// intros. It stays put while writing — a script is never "done", so it
/// doesn't disappear the way the scored tabs' intros do.
struct SceneTabIntro: View {
    @Environment(\.appPalette) private var palette
    let text: String
    /// When true the headline only takes its own width (and drops its
    /// trailing inset) so something can sit right after it.
    var hugsContent = false

    var body: some View {
        Text(text)
            .font(.title2.weight(.bold))
            .foregroundStyle(palette.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: hugsContent ? nil : .infinity, alignment: .leading)
            .padding(hugsContent ? .leading : .horizontal, 6)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Cast tab: the quiet "No characters in this scene" link while nobody is
/// cast, or a "Setting only" field asking what the setting is doing once it's
/// chosen. Casting anyone from the picker clears setting-only.
struct SceneSettingOnlyControl: View {
    @Environment(\.appPalette) private var palette
    let isSettingOnly: Bool
    @Binding var note: String
    var focusRequest: Binding<AnyHashable?>?
    let onChange: (Bool) -> Void

    static let focusID = "scene.settingOnly.note"

    var body: some View {
        if isSettingOnly { noteField } else { link }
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

    private var noteField: some View {
        VStack(alignment: .leading, spacing: 6) {
            ExpandableTextField(
                title: L10n.SceneSections.settingOnlyTitle,
                prompt: L10n.SceneSections.settingOnlyPrompt,
                placeholder: L10n.SceneSections.settingOnlyPlaceholder,
                placeholderHint: L10n.SceneSections.settingOnlyPlaceholderHint,
                systemImage: "mountain.2.fill",
                focusRequest: focusRequest,
                focusID: AnyHashable(Self.focusID),
                text: $note
            )
            .id(Self.focusID)
            addCharactersButton
        }
        .transition(.opacity.combined(with: .scale(scale: 0.98)))
    }

    /// Turns setting-only off and brings the cast picker back. The note text
    /// is kept in case they switch back.
    private var addCharactersButton: some View {
        Button {
            Haptics.selection()
            withAnimation(.snappy) { onChange(false) }
        } label: {
            Label(L10n.SceneSections.addCharacters, systemImage: "person.crop.circle.badge.plus")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.accent)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(palette.accent.opacity(0.1), in: Capsule())
                .overlay(Capsule().stroke(palette.accent.opacity(0.35), lineWidth: 1))
        }
        .buttonStyle(PressableScaleStyle())
        .accessibilityHint(L10n.SceneSections.addCharactersHint)
    }
}
