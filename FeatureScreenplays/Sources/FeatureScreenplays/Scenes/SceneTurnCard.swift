import SwiftUI
import Domain
import DesignSystem

/// Plan tab: the scene-wide Turn (the emotional value the scene opens and
/// closes on) and why the story needs the scene. Goal / Conflict / Outcome
/// belong to each character and live on the Cast tab.
struct SceneTurnCard: View {
    @Environment(\.appPalette) private var palette
    @Binding var scene: Domain.Scene
    /// "Next up" sets this to `SceneStep.turn`; the card focuses its first empty side.
    @Binding var focusRequest: AnyHashable?
    @FocusState private var focusedSide: TurnSide?

    private enum TurnSide: Hashable { case from, to }

    private let cardShape = RoundedRectangle(cornerRadius: 12, style: .continuous)

    var body: some View {
        // "Why it matters" lives in its own ExpandableTextField on the Plan tab;
        // this card only holds the Turn.
        turnSection
            .foregroundStyle(palette.textPrimary)
            .tint(palette.accent)
            .background(palette.cardSurface, in: cardShape)
            .clipShape(cardShape)
            .overlay(cardShape.stroke(palette.cardStroke, lineWidth: 1))
            .onChange(of: focusRequest) { _, request in applyFocus(request) }
    }

    private func applyFocus(_ request: AnyHashable?) {
        guard request == AnyHashable(SceneStep.turn) else { return }
        let fromIsEmpty = scene.turnFrom.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        focusedSide = fromIsEmpty ? .from : .to
        focusRequest = nil
    }

    // MARK: Section chrome

    /// A section heading on the shared header band, matching
    /// `ExpandableTextField` and the Cast tab's engine panels.
    private func sectionHeader(_ title: String, systemImage: String, prompt: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            // Same icon treatment as `ExpandableTextField`'s header:
            // accent-tinted, footnote semibold, beside a textPrimary title.
            Label {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
            } icon: {
                Image(systemName: systemImage)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(palette.accent)
            }
            if let prompt {
                Text(prompt)
                    .font(.footnote)
                    .foregroundStyle(palette.textMuted)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(FieldHeaderBackground())
    }

    private var hairline: some View {
        Rectangle()
            .fill(palette.cardStroke.opacity(0.7))
            .frame(height: 1)
            .accessibilityHidden(true)
    }

    // MARK: Turn

    private var turnSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionHeader(
                L10n.SceneCraft.turnTitle,
                systemImage: "arrow.triangle.2.circlepath",
                prompt: L10n.SceneCraft.turnPrompt
            )
            hairline
            turnContent
                .padding(14)
        }
    }

    private var turnContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Two equal flexible columns; the custom guide centres the arrow
            // on the fields rather than on the label + field stack.
            HStack(alignment: .turnFieldCenter, spacing: 8) {
                turnColumn(
                    label: L10n.SceneCraft.turnFromLabel,
                    placeholder: L10n.SceneCraft.turnFromPlaceholder,
                    text: $scene.turnFrom,
                    side: .from
                )
                Image(systemName: "arrow.right")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(palette.accent)
                    .accessibilityHidden(true)
                turnColumn(
                    label: L10n.SceneCraft.turnToLabel,
                    placeholder: L10n.SceneCraft.turnToPlaceholder,
                    text: $scene.turnTo,
                    side: .to,
                    trailing: true
                )
            }
            .frame(maxWidth: .infinity)
            if SceneTurn.isFlat(scene) {
                Label(L10n.SceneCraft.turnWarning, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.snappy, value: SceneTurn.isFlat(scene))
    }

    /// `trailing` mirrors the column so "Ends on…" hugs the card's right edge.
    private func turnColumn(
        label: String,
        placeholder: String,
        text: Binding<String>,
        side: TurnSide,
        trailing: Bool = false
    ) -> some View {
        let stackAlignment: HorizontalAlignment = trailing ? .trailing : .leading
        let frameAlignment: Alignment = trailing ? .trailing : .leading
        return VStack(alignment: stackAlignment, spacing: 6) {
            turnLabel(label)
            turnField(placeholder, label: label, text: text, trailing: trailing)
                .focused($focusedSide, equals: side)
                .alignmentGuide(.turnFieldCenter) { dimensions in
                    dimensions[VerticalAlignment.center]
                }
        }
        .frame(maxWidth: .infinity, alignment: frameAlignment)
    }

    private func turnLabel(_ title: String) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(palette.textMuted)
            .accessibilityHidden(true)
    }

    private func turnField(
        _ placeholder: String,
        label: String,
        text: Binding<String>,
        trailing: Bool
    ) -> some View {
        // Italic like every other example placeholder; no "e.g." here — the
        // boxes are tiny and the arrow already says what they mean.
        TextField(text: text, prompt: Text(placeholder).italic()) {
            Text(label)
        }
            .font(.subheadline)
            .textInputAutocapitalization(.words)
            .multilineTextAlignment(trailing ? .trailing : .leading)
            // Widen before styling so the bordered box itself fills the column.
            .frame(maxWidth: .infinity, alignment: trailing ? .trailing : .leading)
            .sceneInputStyle()
            .accessibilityLabel(label)
    }
}

private extension VerticalAlignment {
    /// Lines the Turn arrow up with the centre of the text fields.
    enum TurnFieldCenter: AlignmentID {
        static func defaultValue(in context: ViewDimensions) -> CGFloat {
            context[VerticalAlignment.center]
        }
    }

    static let turnFieldCenter = VerticalAlignment(TurnFieldCenter.self)
}
