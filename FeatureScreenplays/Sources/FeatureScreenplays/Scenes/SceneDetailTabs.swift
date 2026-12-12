import SwiftUI
import Domain
import DesignSystem

/// The three pages of the scene editor: plan it, cast it, then write it.
enum SceneDetailTab: Int, CaseIterable, Identifiable {
    case plan
    case cast
    case write

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .plan: return L10n.SceneLayout.tabPlan
        case .cast: return L10n.SceneLayout.tabCast
        case .write: return L10n.SceneLayout.tabWrite
        }
    }

    var systemImage: String {
        switch self {
        case .plan: return "gearshape.2"
        case .cast: return "person.2"
        case .write: return "text.quote"
        }
    }
}

/// Capsule segmented control with a small check on finished tabs.
struct SceneTabBar: View {
    @Environment(\.appPalette) private var palette
    @Namespace private var selectionNamespace
    @Binding var selection: SceneDetailTab
    let progress: SceneProgress

    var body: some View {
        HStack(spacing: 4) {
            ForEach(SceneDetailTab.allCases) { tab in
                segment(tab)
            }
        }
        .padding(4)
        .background(palette.cardStroke.opacity(0.35), in: Capsule())
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L10n.SceneLayout.tabsA11y)
    }

    private func segment(_ tab: SceneDetailTab) -> some View {
        let isSelected = selection == tab
        let state = progress.state(of: tab)
        let iconColor = iconColor(for: state, isSelected: isSelected)
        return Button {
            Haptics.selection()
            withAnimation(.snappy(duration: 0.28)) { selection = tab }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: tab.systemImage)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(iconColor)
                    .animation(.easeInOut(duration: 0.25), value: state)
                Text(tab.title)
                    .font(.subheadline.weight(isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? palette.textPrimary : palette.textMuted)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 36)
            .background { selectionBackground(isSelected) }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityValue(accessibilityValue(for: state))
    }

    /// Green = done, orange = started (matches the "Drafting" chip), else the usual grey/accent.
    private func iconColor(for state: SceneTabState, isSelected: Bool) -> Color {
        switch state {
        case .complete: return SceneWritingStatus.drafted.tint
        case .inProgress: return SceneWritingStatus.drafting.tint
        case .notStarted: return isSelected ? palette.accent : palette.textMuted
        }
    }

    private func accessibilityValue(for state: SceneTabState) -> String {
        switch state {
        case .complete: return L10n.SceneEngineCopy.complete
        case .inProgress: return L10n.SceneEngineCopy.inProgress
        case .notStarted: return ""
        }
    }

    @ViewBuilder
    private func selectionBackground(_ isSelected: Bool) -> some View {
        if isSelected {
            Capsule()
                .fill(palette.cardSurface)
                .overlay(Capsule().stroke(palette.cardStroke, lineWidth: 1))
                .shadow(color: .black.opacity(0.08), radius: 4, y: 1)
                .matchedGeometryEffect(id: "sceneTab", in: selectionNamespace)
        }
    }
}
