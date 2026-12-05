import SwiftUI
import Domain
import DesignSystem

/// One character's engine: a folded header (avatar, name, "2 of 3") that
/// opens into the Goal → Conflict → Outcome track plus the on/off switch.
struct SceneCharacterEnginePanel: View {
    @Environment(\.appPalette) private var palette
    let name: String
    @Binding var engine: SceneCharacterEngine
    /// What the badge shows: the engine as progress scores it, so "2 of 3"
    /// moves when the writer finishes an answer, not on its first letter.
    var scoredEngine: SceneCharacterEngine?
    let characterID: String
    let isExpanded: Bool
    var focused: FocusState<EngineFocus?>.Binding
    let onToggleExpanded: () -> Void
    let onDisable: () -> Void
    /// Set when the bonus fields were opened early or earned; never reset
    /// while the panel lives, so they don't vanish mid-edit.
    @State private var extrasRevealed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerButton
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(FieldHeaderBackground())
            if isExpanded {
                expandedSection
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(palette.cardSurface, in: panelShape)
        .clipShape(panelShape)
        .overlay(panelShape.stroke(palette.cardStroke, lineWidth: 1))
        // Once shown, the bonus fields stay for the rest of the visit.
        .onChange(of: extrasEarned, initial: true) { _, earned in
            if earned { extrasRevealed = true }
        }
    }

    /// Hairline under the header band, then the answers — same split as an
    /// `ExpandableTextField`.
    private var expandedSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Rectangle()
                .fill(palette.cardStroke.opacity(0.7))
                .frame(height: 1)
            expandedContent
                .padding(14)
        }
    }

    private var panelShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
    }

    // MARK: Header

    private var headerButton: some View {
        Button(action: onToggleExpanded) {
            HStack(spacing: 10) {
                SceneCastAvatar(name: name, selected: true)
                VStack(alignment: .leading, spacing: 2) {
                    nameText
                    preview
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                progressBadge
                chevron
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(L10n.SceneLayout.engineOpen)
        .accessibilityAddTraits(isExpanded ? .isSelected : [])
    }

    private var nameText: some View {
        Text(name)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(palette.textPrimary)
            .lineLimit(1)
    }

    private var chevron: some View {
        Image(systemName: "chevron.down")
            .font(.caption.weight(.bold))
            .foregroundStyle(palette.textMuted)
            .rotationEffect(.degrees(isExpanded ? 180 : 0))
            .accessibilityHidden(true)
    }

    /// Their goal at a glance, or the question that starts it.
    private var preview: some View {
        let goal = engine.goal.trimmingCharacters(in: .whitespacesAndNewlines)
        return Text(goal.isEmpty ? L10n.SceneEngineCopy.goalPrompt(name) : goal)
            .font(.caption)
            .foregroundStyle(goal.isEmpty ? palette.textMuted.opacity(0.8) : palette.textMuted)
            .lineLimit(2)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var progressBadge: some View {
        let shown = scoredEngine ?? engine
        if shown.isComplete {
            Image(systemName: "checkmark.circle.fill")
                .font(.subheadline)
                .foregroundStyle(.green)
                .accessibilityLabel(L10n.SceneEngineCopy.complete)
        } else {
            Text(L10n.SceneEngineCopy.progress(shown.filledCount))
                .font(.caption2.weight(.semibold).monospacedDigit())
                .foregroundStyle(palette.accent)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(palette.accent.opacity(0.12), in: Capsule())
        }
    }

    // MARK: Expanded

    private var expandedContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            step(.goal, prompt: L10n.SceneEngineCopy.goalPrompt(name), text: $engine.goal, isLast: false)
            step(.conflict, prompt: L10n.SceneEngineCopy.conflictPrompt(name), text: $engine.conflict, isLast: false)
            stepRow(.outcome, isLast: true) { outcomeContent }
            extrasSection
            Divider().overlay(palette.cardStroke).padding(.vertical, 12)
            engineSwitch
        }
        .animation(Self.extrasAnimation, value: showsExtras)
    }

    // MARK: Bonus fields

    /// Change + Lines to Land once earned, opened early, or already written;
    /// otherwise the "+ Change & Lines (bonus)" link.
    /// One link that flips between "+" and "–" in place, with the fields
    /// fading in underneath while the card grows — nothing slides.
    private var extrasSection: some View {
        let hasText = SceneEngineExtras.hasText(engine)
        let isOpen = showsExtras
        return VStack(alignment: .leading, spacing: 0) {
            if !hasText {
                SceneEngineExtrasLink(isHide: isOpen, action: isOpen ? hideExtras : openExtrasEarly)
            }
            if isOpen {
                VStack(alignment: .leading, spacing: 10) {
                    changeBlock
                    linesBlock
                }
                .padding(.top, hasText ? 0 : 20)
                .transition(.opacity)
            }
        }
        .padding(.top, 12)
    }

    /// Single, bounce-free curve for every bonus open/close.
    static let extrasAnimation = Animation.smooth(duration: 0.3)

    private var extrasEarned: Bool {
        SceneEngineExtras.isEarned(scoredEngine ?? engine)
    }

    /// Written bonus text always shows; otherwise a saved "Hide" wins over
    /// being earned or opened early.
    private var showsExtras: Bool {
        if SceneEngineExtras.hasText(engine) { return true }
        guard !engine.extrasHidden else { return false }
        return extrasRevealed || extrasEarned
    }

    private func hideExtras() {
        Haptics.selection()
        // Let the keyboard start closing first so the collapse and the
        // keyboard never fight over the scroll position.
        let hadFocus = focused.wrappedValue != nil
        focused.wrappedValue = nil
        Task { @MainActor in
            if hadFocus { try? await Task.sleep(for: .milliseconds(250)) }
            withAnimation(Self.extrasAnimation) {
                extrasRevealed = false
                engine.extrasHidden = true
            }
        }
    }

    private func openExtrasEarly() {
        Haptics.selection()
        withAnimation(Self.extrasAnimation) {
            extrasRevealed = true
            engine.extrasHidden = false
        }
        // Bring the keyboard up only once the fields have settled.
        let focusKey = EngineFocus(characterID: characterID, field: .outcome, isChange: true)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(350))
            focused.wrappedValue = focusKey
        }
    }

    /// Optional "Change": how the scene changes them. Off the track like
    /// Lines to Land, so it never reads as a fourth required step.
    private var changeBlock: some View {
        let focusKey = EngineFocus(characterID: characterID, field: .outcome, isChange: true)
        return optionalBlock(
            title: L10n.SceneEngineCopy.changeTitle,
            systemImage: "arrow.triangle.2.circlepath",
            tint: Self.changeTint
        ) {
            answerField(
                L10n.SceneEngineCopy.changePrompt(name),
                text: $engine.change,
                focusKey: focusKey,
                a11yTitle: L10n.SceneEngineCopy.changeTitle,
                tint: Self.changeTint
            )
        }
    }

    /// Optional "Lines to Land": sits off the Goal → Conflict → Outcome
    /// track (no connector) so it never reads as a fourth required step.
    private var linesBlock: some View {
        let tint = Self.tint(for: .dialogue)
        return optionalBlock(
            title: SceneField.dialogue.title,
            systemImage: SceneField.dialogue.systemImage,
            tint: tint
        ) {
            answerField(L10n.SceneEngineCopy.linesPrompt(name), text: $engine.lines, field: .dialogue, tint: tint)
        }
    }

    private func optionalBlock<Field: View>(
        title: String,
        systemImage: String,
        tint: Color,
        @ViewBuilder field: () -> Field
    ) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: systemImage)
                .font(.caption.weight(.bold))
                .foregroundStyle(tint)
                .frame(width: 28, height: 28)
                .background(tint.opacity(0.15), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                    Text(L10n.SceneEngineCopy.optionalTag)
                        .font(.caption)
                        .foregroundStyle(palette.textMuted)
                }
                field()
            }
        }
    }

    private var engineSwitch: some View {
        let isOn = Binding<Bool>(
            get: { true },
            set: { newValue in
                guard !newValue else { return }
                Haptics.selection()
                onDisable()
            }
        )
        return Toggle(isOn: isOn) {
            Label(L10n.SceneEngineCopy.switchLabel, systemImage: "power")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.textPrimary)
        }
        .tint(palette.accent)
        .accessibilityLabel(L10n.SceneEngineCopy.switchA11y(name))
    }

    private func step(_ field: SceneField, prompt: String, text: Binding<String>, isLast: Bool) -> some View {
        stepRow(field, isLast: isLast) {
            answerField(prompt, text: text, field: field, tint: Self.tint(for: field))
        }
    }

    private func stepRow<Content: View>(
        _ field: SceneField,
        isLast: Bool,
        @ViewBuilder content: () -> Content
    ) -> some View {
        let tint = Self.tint(for: field)
        return HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                Image(systemName: field.systemImage)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(tint.gradient, in: Circle())
                if !isLast {
                    Rectangle()
                        .fill(palette.cardStroke)
                        .frame(width: 2)
                        .frame(maxHeight: .infinity)
                }
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(field.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                content()
            }
            .padding(.bottom, isLast ? 0 : 14)
        }
    }

    // MARK: Outcome

    /// "Does [name] get it?" → Yes / No, then "Why — what happens?" opens.
    private var outcomeContent: some View {
        let showsWhy = engine.verdict != nil
        return VStack(alignment: .leading, spacing: 10) {
            Text(L10n.SceneEngineCopy.outcomePrompt(name))
                .font(.caption)
                .foregroundStyle(palette.textMuted)
                .fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .center, spacing: 8) {
                verdictButton(.gotIt)
                verdictButton(.missesIt)
            }
            if showsWhy {
                answerField(
                    L10n.SceneEngineCopy.whyPrompt,
                    text: $engine.outcome,
                    field: .outcome,
                    tint: Self.tint(for: .outcome)
                )
                .padding(.top, 10)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private func verdictButton(_ verdict: OutcomeVerdict) -> some View {
        let isSelected = engine.verdict == verdict
        let tint = Self.verdictTint(verdict)
        let title = L10n.SceneEngineCopy.verdictTitle(verdict)
        let size = VerdictSize(isSelected: isSelected, hasPick: engine.verdict != nil)
        return Button {
            pickVerdict(verdict)
        } label: {
            Label(title, systemImage: verdict == .gotIt ? "checkmark" : "xmark")
                .font(size.font)
                .foregroundStyle(isSelected ? Color.white : tint)
                .padding(.horizontal, size.horizontalPadding)
                .frame(minHeight: size.height)
                .background(isSelected ? AnyShapeStyle(tint.gradient) : AnyShapeStyle(tint.opacity(0.1)), in: Capsule())
                .overlay(Capsule().stroke(tint.opacity(isSelected ? 0 : 0.35), lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(PressableScaleStyle())
        .accessibilityLabel(title)
        .accessibilityHint(L10n.SceneEngineCopy.outcomePrompt(name))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// Tapping the picked answer again clears it. A fresh pick with no
    /// "why" yet drops the cursor straight into the field.
    /// Equal while nothing is picked; once one is, the pick grows a
    /// little and the other steps back.
    private struct VerdictSize {
        let font: Font
        let height: CGFloat
        let horizontalPadding: CGFloat

        init(isSelected: Bool, hasPick: Bool) {
            if !hasPick {
                font = .footnote.weight(.semibold)
                height = 32
                horizontalPadding = 16
            } else if isSelected {
                font = .subheadline.weight(.semibold)
                height = 38
                horizontalPadding = 20
            } else {
                font = .caption.weight(.semibold)
                height = 28
                horizontalPadding = 12
            }
        }
    }

    private func pickVerdict(_ verdict: OutcomeVerdict) {
        Haptics.selection()
        let newValue: OutcomeVerdict? = engine.verdict == verdict ? nil : verdict
        withAnimation(.snappy) { engine.verdict = newValue }
        guard newValue != nil, engine.outcome.isBlankText else { return }
        let focusKey = EngineFocus(characterID: characterID, field: .outcome)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(250))
            focused.wrappedValue = focusKey
        }
    }

    static func verdictTint(_ verdict: OutcomeVerdict) -> Color {
        verdict == .gotIt ? .green : .red
    }

    /// Vertical field whose prompt wraps instead of truncating.
    private func answerField(_ prompt: String, text: Binding<String>, field: SceneField, tint: Color) -> some View {
        answerField(
            prompt,
            text: text,
            focusKey: EngineFocus(characterID: characterID, field: field),
            a11yTitle: field.title,
            tint: tint
        )
    }

    private func answerField(
        _ prompt: String,
        text: Binding<String>,
        focusKey: EngineFocus,
        a11yTitle: String,
        tint: Color
    ) -> some View {
        ZStack(alignment: .topLeading) {
            if text.wrappedValue.isEmpty {
                Text(prompt)
                    .font(.body)
                    .foregroundStyle(palette.textMuted.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            TextField("", text: text, axis: .vertical)
                .font(.body)
                .lineLimit(2...8)
                .focused(focused, equals: focusKey)
                .tint(tint)
                .foregroundStyle(palette.textPrimary)
                .accessibilityLabel("\(name), \(a11yTitle)")
                .accessibilityHint(prompt)
        }
        .contentShape(Rectangle())
        .onTapGesture { focused.wrappedValue = focusKey }
    }

    static func tint(for field: SceneField) -> Color {
        switch field {
        // Indigo, not blue: the character avatar above uses the sky-blue accent,
        // and a blue Goal read as part of the avatar.
        case .goal: return .indigo
        case .conflict: return .orange
        case .dialogue: return .pink
        default: return .green
        }
    }

    /// Teal for the optional "Change" — clear of indigo, orange, green and pink.
    static let changeTint = Color.teal
}

// MARK: - Previews

#if DEBUG
private struct EnginePanelPreview: View {
    let character: Character
    @State private var engine: SceneCharacterEngine
    @State private var isExpanded: Bool
    @FocusState private var focused: EngineFocus?

    init(character: Character, engine: SceneCharacterEngine, expanded: Bool = false) {
        self.character = character
        _engine = State(initialValue: engine)
        _isExpanded = State(initialValue: expanded)
    }

    var body: some View {
        ScrollView {
            SceneCharacterEnginePanel(
                name: SceneCastNames.display(character),
                engine: $engine,
                characterID: character.uuid,
                isExpanded: isExpanded,
                focused: $focused,
                onToggleExpanded: { withAnimation(.snappy) { isExpanded.toggle() } },
                onDisable: { withAnimation(.snappy) { isExpanded = false } }
            )
            .padding()
        }
        .background(Color(.systemGroupedBackground))
    }
}

private enum EnginePanelSamples {
    static let complete = SceneCharacterEngine(
        goal: "Get the drive off the roof before the guard's sweep.",
        conflict: "Dev is late and the fire escape is rusted through.",
        verdict: .gotIt,
        outcome: "She makes it — but drops her burner phone on the roof."
    )
    static let partial = SceneCharacterEngine(
        goal: "Prove to Mara he can still be trusted with a job."
    )
}

#Preview("Panel — Folded, Empty") {
    EnginePanelPreview(character: ScenesPreviewData.theo, engine: SceneCharacterEngine())
}

#Preview("Panel — Folded, Partial") {
    EnginePanelPreview(character: ScenesPreviewData.dev, engine: EnginePanelSamples.partial)
}

#Preview("Panel — Folded, Complete") {
    EnginePanelPreview(character: ScenesPreviewData.mara, engine: EnginePanelSamples.complete)
}

#Preview("Panel — Open, Partial") {
    EnginePanelPreview(character: ScenesPreviewData.dev, engine: EnginePanelSamples.partial, expanded: true)
}

#Preview("Panel — Open, Complete, Dark") {
    EnginePanelPreview(character: ScenesPreviewData.mara, engine: EnginePanelSamples.complete, expanded: true)
        .preferredColorScheme(.dark)
}

#Preview("Panel — Open, Empty, Large Text") {
    EnginePanelPreview(character: ScenesPreviewData.ines, engine: SceneCharacterEngine(), expanded: true)
        .dynamicTypeSize(.accessibility2)
}
#endif
