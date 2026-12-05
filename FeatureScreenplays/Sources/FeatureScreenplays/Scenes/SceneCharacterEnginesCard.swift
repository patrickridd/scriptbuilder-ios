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
    /// The scene as progress scores it (trails typing); drives the badges.
    var scoredScene: Domain.Scene?
    @State private var expanded: Set<String> = []
    @FocusState private var focused: EngineFocus?

    /// Room left above an engine scrolled to the top, so a sliver of what's
    /// above it (the Cast box) stays in view.
    private nonisolated static let topScrollGap: CGFloat = 56

    var body: some View {
        // A reader inside the content still drives the enclosing ScrollView.
        ScrollViewReader { proxy in
            VStack(alignment: .leading, spacing: 12) {
                header
                if castInScene.isEmpty {
                    emptyState
                } else {
                    ForEach(castInScene) { character in
                        row(for: character, proxy: proxy)
                            .id(SceneStep.engine(character.uuid))
                            .overlay(alignment: .top) { topMarker(for: character.uuid) }
                    }
                }
            }
            .sceneCardSurface()
            .animation(.snappy(duration: 0.25), value: expanded)
            .onChange(of: focusRequest) { _, request in applyFocus(request, proxy: proxy) }
            .onAppear { applyFocus(focusRequest, proxy: proxy) }
        }
    }

    /// Invisible point sitting `topScrollGap` above the row; scrolling it to
    /// the top leaves that gap above the engine.
    private func topMarker(for characterID: String) -> some View {
        Color.clear
            .frame(height: 1)
            .alignmentGuide(.top) { _ in Self.topScrollGap }
            .id(TopMarker(characterID: characterID))
            .accessibilityHidden(true)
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
    private func row(for character: Character, proxy: ScrollViewProxy) -> some View {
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
                scoredEngine: scoredScene?.engine(for: character.uuid),
                characterID: character.uuid,
                isExpanded: expanded.contains(character.uuid),
                focused: $focused,
                onToggleExpanded: { toggleExpanded(character.uuid, proxy: proxy) },
                onDisable: {
                    withAnimation(.snappy) { setDisabled(true, for: character.uuid) }
                }
            )
        }
    }

    /// Opening by tap scrolls only as far as needed to show the panel
    /// (nothing moves if it already fits). Other open panels stay open.
    private func toggleExpanded(_ characterID: String, proxy: ScrollViewProxy) {
        Haptics.selection()
        if expanded.contains(characterID) {
            expanded.remove(characterID)
            return
        }
        expanded.insert(characterID)
        Task { @MainActor in
            // Wait for the open animation so the full height is measured.
            try? await Task.sleep(for: .milliseconds(280))
            withAnimation(.easeInOut(duration: 0.3)) {
                proxy.scrollTo(SceneStep.engine(characterID), anchor: nil)
            }
        }
    }

    private func setDisabled(_ disabled: Bool, for characterID: String) {
        scene[engineOf: characterID].isDisabled = disabled
        if disabled { expanded.remove(characterID) }
    }

    /// Casting someone or "Next up" lands here: open the character's card,
    /// scroll it near the top (so the keyboard won't cover it) and focus
    /// their first blank answer.
    private func applyFocus(_ request: AnyHashable?, proxy: ScrollViewProxy) {
        let characterID: String
        let field: SceneField
        if let linesRequest = request?.base as? EngineLinesRequest {
            characterID = linesRequest.characterID
            field = .dialogue
        } else if let step = request?.base as? SceneStep, case .engine(let engineID) = step {
            characterID = engineID
            let engine = scene.engine(for: engineID)
            field = engine.goal.isBlankText ? .goal : (engine.conflict.isBlankText ? .conflict : .outcome)
        } else {
            return
        }
        focusRequest = nil
        expanded.insert(characterID)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(280))
            withAnimation(.easeInOut(duration: 0.35)) {
                proxy.scrollTo(TopMarker(characterID: characterID), anchor: .top)
            }
            try? await Task.sleep(for: .milliseconds(120))
            focused = EngineFocus(characterID: characterID, field: field)
        }
    }
}

/// Scroll target sitting a little above an engine row.
private struct TopMarker: Hashable {
    let characterID: String
}

/// "Next up" for Lines to Land: open this character's engine on their lines.
struct EngineLinesRequest: Hashable {
    let characterID: String
}

/// Which answer box has the keyboard.
struct EngineFocus: Hashable {
    let characterID: String
    let field: SceneField
    /// The optional "Change" box (it has no `SceneField` of its own).
    var isChange = false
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
