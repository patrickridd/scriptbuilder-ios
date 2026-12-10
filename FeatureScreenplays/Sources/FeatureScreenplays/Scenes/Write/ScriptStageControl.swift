import SwiftUI
import Domain
import DesignSystem

/// Sits under the page once there's script: the Drafting → Drafted →
/// Polished ladder plus one button for the next stage. The writer decides
/// when a scene is drafted; Drafted is what completes the Write tab.
struct ScriptStageControl: View {
    @Binding var scene: Domain.Scene
    /// Full screen draws it on the bare page instead of a card.
    var isCard = true
    @Environment(\.appPalette) private var palette

    private var status: SceneWritingStatus { scene.writingStatus }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ladder
            Text(hint)
                .font(.footnote)
                .foregroundStyle(palette.textMuted)
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.opacity)
            nextButton
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(StageCard(isCard: isCard, tint: status.tint))
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: status)
    }

    private var hint: String {
        switch status {
        case .notStarted, .drafting: return L10n.ScriptStageCopy.draftingHint
        case .drafted: return L10n.ScriptStageCopy.draftedHint
        case .polished: return L10n.ScriptStageCopy.polishedHint
        }
    }

    // MARK: - Ladder

    private var ladder: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(SceneWritingStatus.ladder, id: \.self) { rung in
                step(rung)
                if rung != SceneWritingStatus.ladder.last {
                    connector(reached: status > rung)
                }
            }
        }
    }

    private func step(_ rung: SceneWritingStatus) -> some View {
        let reached = status >= rung
        let isCurrent = status == rung
        return Button {
            set(rung)
        } label: {
            VStack(spacing: 6) {
                Image(systemName: rung.icon)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(reached ? Color.white : palette.textMuted)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(reached ? rung.tint : palette.textMuted.opacity(0.12)))
                    .scaleEffect(isCurrent ? 1.1 : 1)
                Text(rung.title)
                    .font(.caption.weight(isCurrent ? .bold : .medium))
                    .foregroundStyle(isCurrent ? rung.tint : palette.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(minWidth: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(rung.title)
        .accessibilityValue(isCurrent ? L10n.ScriptStageCopy.a11yStatus(rung.title) : "")
        .accessibilityHint(L10n.ScriptStageCopy.stepHint)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    private func connector(reached: Bool) -> some View {
        Capsule()
            .fill(reached ? status.tint.opacity(0.6) : palette.textMuted.opacity(0.18))
            .frame(height: 3)
            .frame(maxWidth: .infinity)
            .padding(.top, 14)
            .padding(.horizontal, 2)
    }

    // MARK: - Next stage button

    @ViewBuilder
    private var nextButton: some View {
        switch status {
        case .notStarted, .drafting:
            Button { set(.drafted) } label: {
                Label(L10n.ScriptStageCopy.markDrafted, systemImage: "checkmark.seal.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(palette.accent, in: Capsule())
            }
            .buttonStyle(PressableScaleStyle())
        case .drafted:
            Button { set(.polished) } label: {
                Label(L10n.ScriptStageCopy.markPolished, systemImage: "sparkles")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.accent)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(palette.accent.opacity(0.12), in: Capsule())
            }
            .buttonStyle(PressableScaleStyle())
        case .polished:
            EmptyView()
        }
    }

    private func set(_ rung: SceneWritingStatus) {
        guard rung != status else { return }
        if rung > status { Haptics.success() } else { Haptics.selection() }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            scene.scriptStage = rung.storedStage
        }
    }
}

/// Inline: a card with a faint stage-coloured edge. Full screen: bare.
private struct StageCard: ViewModifier {
    let isCard: Bool
    let tint: Color
    @Environment(\.appPalette) private var palette

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        if isCard {
            content
                .background(palette.cardSurface)
                .clipShape(shape)
                .overlay(shape.stroke(tint.opacity(0.35), lineWidth: 1.5))
        } else {
            content
                .background(tint.opacity(0.06), in: shape)
                .padding(.horizontal, 16)
        }
    }
}
