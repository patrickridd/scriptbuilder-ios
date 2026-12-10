import SwiftUI
import Domain
import DesignSystem

/// Quiet status chip in the page footer ("Drafting", "Drafted", "Polished").
/// Tapping it opens the stage sheet; it never interrupts typing.
struct ScriptStageChip: View {
    let status: SceneWritingStatus
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: status.icon)
                Text(status.title)
                    .contentTransition(.opacity)
            }
            .font(.caption2.weight(.semibold))
            .foregroundStyle(status.tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(status.tint.opacity(0.14), in: Capsule())
        }
        .buttonStyle(PressableScaleStyle())
        .accessibilityLabel(L10n.ScriptStageCopy.a11yStatus(status.title))
        .accessibilityHint(L10n.ScriptStageCopy.chipHint)
    }
}

/// The sheet behind the chip: the ladder plus the next-stage button.
/// Moving forward closes it shortly after, so the writer sees the chip change.
struct ScriptStageSheet: View {
    @Binding var scene: Domain.Scene
    @State private var contentHeight: CGFloat = 280
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.ScriptStageCopy.sheetTitle)
                .font(.headline)
                .foregroundStyle(palette.textPrimary)
                .padding(.horizontal, 20)
            ScriptStageControl(scene: $scene, isCard: false)
                .padding(.horizontal, 4)
        }
        .padding(.top, 24)
        .padding(.bottom, 12)
        .onGeometryChange(for: CGFloat.self) { proxy in proxy.size.height } action: { height in
            contentHeight = height
        }
        .presentationDetents([.height(contentHeight)])
        .presentationDragIndicator(.visible)
        .onChange(of: scene.writingStatus) { oldValue, newValue in
            guard newValue > oldValue else { return }
            Task {
                try? await Task.sleep(for: .milliseconds(700))
                dismiss()
            }
        }
    }
}
