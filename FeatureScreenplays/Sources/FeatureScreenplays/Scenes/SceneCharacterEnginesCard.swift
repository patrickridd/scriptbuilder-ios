import SwiftUI
import Domain
import DesignSystem

extension Domain.Scene {
    /// Key-path lens over one character's engine, so views get real
    /// state-backed bindings (`$scene[engineOf: id].goal`).
    subscript(engineOf characterID: String) -> SceneCharacterEngine {
        get { engine(for: characterID) }
        set { characterEngines[characterID] = newValue }
    }
}

/// Cast tab: one folded Goal → Conflict → Outcome card per character in the
/// scene. Tap to open; the switch inside turns a character's engine off.
struct SceneCharacterEnginesCard: View {
    @Environment(\.appPalette) private var palette
    @Binding var scene: Domain.Scene
    let castInScene: [Character]
    @Binding var focusRequest: AnyHashable?
    @State private var expanded: Set<String> = []
    @FocusState private var focused: EngineFocus?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            if castInScene.isEmpty {
                emptyState
            } else {
                ForEach(castInScene) { character in
                    row(for: character)
                        .id(SceneStep.engine(character.uuid))
                }
            }
        }
        .sceneCardSurface()
        .animation(.snappy(duration: 0.25), value: expanded)
        .onChange(of: focusRequest) { _, request in applyFocus(request) }
        .onAppear { applyFocus(focusRequest) }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            SceneCardLabel(text: L10n.SceneEngineCopy.sectionTitle, systemImage: "gearshape.2.fill")
            Text(L10n.SceneEngineCopy.sectionCaption)
                .font(.footnote)
                .foregroundStyle(palette.textMuted)
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        let text = scene.hasLegacyEngine ? L10n.SceneEngineCopy.legacyNotice : L10n.SceneEngineCopy.sectionEmpty
        Label(text, systemImage: scene.hasLegacyEngine ? "arrow.down.circle" : "person.crop.circle.badge.questionmark")
            .font(.footnote)
            .foregroundStyle(palette.textMuted)
    }

    @ViewBuilder
    private func row(for character: Character) -> some View {
        let name = SceneCastNames.display(character)
        if scene.engine(for: character.uuid).isDisabled {
            DisabledBeatRow(
                title: L10n.SceneEngineCopy.disabledTitle(name),
                caption: L10n.SceneEngineCopy.disabledCaption
            ) {
                Haptics.selection()
                withAnimation(.snappy) { setDisabled(false, for: character.uuid) }
            }
        } else {
            SceneCharacterEnginePanel(
                name: name,
                engine: $scene[engineOf: character.uuid],
                characterID: character.uuid,
                isExpanded: expanded.contains(character.uuid),
                focused: $focused,
                onToggleExpanded: { toggleExpanded(character.uuid) },
                onDisable: {
                    withAnimation(.snappy) { setDisabled(true, for: character.uuid) }
                }
            )
        }
    }

    private func toggleExpanded(_ characterID: String) {
        Haptics.selection()
        if expanded.contains(characterID) {
            expanded.remove(characterID)
        } else {
            expanded.insert(characterID)
        }
    }

    private func setDisabled(_ disabled: Bool, for characterID: String) {
        scene[engineOf: characterID].isDisabled = disabled
        if disabled { expanded.remove(characterID) }
    }

    /// "Next up" lands here: open the character's card and focus their first blank answer.
    private func applyFocus(_ request: AnyHashable?) {
        guard let step = request?.base as? SceneStep, case .engine(let characterID) = step else { return }
        focusRequest = nil
        expanded.insert(characterID)
        let engine = scene.engine(for: characterID)
        let field: SceneField = engine.goal.isBlankText ? .goal : (engine.conflict.isBlankText ? .conflict : .outcome)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(150))
            focused = EngineFocus(characterID: characterID, field: field)
        }
    }
}

/// Which answer box has the keyboard.
struct EngineFocus: Hashable {
    let characterID: String
    let field: SceneField
}

extension String {
    var isBlankText: Bool { trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}

// MARK: - Previews

#if DEBUG
private struct EnginesCardPreview: View {
    @State private var scene: Domain.Scene
    @State private var focusRequest: AnyHashable?

    init(scene: Domain.Scene, openOn characterID: String? = nil) {
        _scene = State(initialValue: scene)
        _focusRequest = State(initialValue: characterID.map { AnyHashable(SceneStep.engine($0)) })
    }

    private var castInScene: [Character] {
        ScenesPreviewData.cast.filter { scene.castIDs.contains($0.uuid) }
    }

    var body: some View {
        ScrollView {
            SceneCharacterEnginesCard(
                scene: $scene,
                castInScene: castInScene,
                focusRequest: $focusRequest
            )
            .padding()
        }
        .background(Color(.systemGroupedBackground))
    }
}

#Preview("Engines — Folded") {
    EnginesCardPreview(scene: ScenesPreviewData.act1[1])
}

#Preview("Engines — Open on Dev") {
    EnginesCardPreview(scene: ScenesPreviewData.act1[0], openOn: ScenesPreviewData.dev.uuid)
}

#Preview("Engines — Dark") {
    EnginesCardPreview(scene: ScenesPreviewData.act1[1], openOn: ScenesPreviewData.dev.uuid)
        .preferredColorScheme(.dark)
}

#Preview("Engines — Nobody Cast") {
    EnginesCardPreview(scene: ScenesPreviewData.act2[0])
}

#Preview("Engines — Legacy Engine") {
    EnginesCardPreview(scene: ScenesPreviewData.legacyEngineScene)
}
#endif
