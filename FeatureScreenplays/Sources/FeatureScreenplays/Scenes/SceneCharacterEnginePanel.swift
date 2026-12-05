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
                    Text(name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(1)
                    preview
                }
                Spacer(minLength: 8)
                progressBadge
                Image(systemName: "chevron.down")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(palette.textMuted)
                    .rotationEffect(.degrees(isExpanded ? 180 : 0))
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(L10n.SceneLayout.engineOpen)
        .accessibilityAddTraits(isExpanded ? .isSelected : [])
    }

    /// Their goal at a glance, or the question that starts it.
    private var preview: some View {
        let goal = engine.goal.trimmingCharacters(in: .whitespacesAndNewlines)
        return Text(goal.isEmpty ? L10n.SceneEngineCopy.goalPrompt(name) : goal)
            .font(.caption)
            .foregroundStyle(goal.isEmpty ? palette.textMuted.opacity(0.8) : palette.textMuted)
            .lineLimit(1)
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
            step(.outcome, prompt: L10n.SceneEngineCopy.outcomePrompt(name), text: $engine.outcome, isLast: true)
            Divider().overlay(palette.cardStroke).padding(.vertical, 12)
            engineSwitch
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
                answerField(prompt, text: text, field: field, tint: tint)
            }
            .padding(.bottom, isLast ? 0 : 14)
        }
    }

    /// Vertical field whose prompt wraps instead of truncating.
    private func answerField(_ prompt: String, text: Binding<String>, field: SceneField, tint: Color) -> some View {
        let focusKey = EngineFocus(characterID: characterID, field: field)
        return ZStack(alignment: .topLeading) {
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
                .accessibilityLabel("\(name), \(field.title)")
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
        default: return .green
        }
    }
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
