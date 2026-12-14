import SwiftUI
import Domain
import DesignSystem

/// The Write page on its own, edge to edge. Edits a local copy of the scene
/// (so typing never re-renders the presenting screen and tears the cover
/// down) and writes the script back on close or when the app backgrounds.
struct SceneScriptFullScreen: View {
    @Binding var scene: Domain.Scene
    @Binding var heading: SceneHeading
    let cast: [Character]
    let earlierScripts: [String]
    let onOpenPlan: () -> Void
    let onCast: (Character) -> Void

    @State private var working: Domain.Scene
    @State private var barHost = ScriptBarHost()
    @State private var showHeadingSheet = false
    @State private var showPlan = false
    @State private var wantsPlanTab = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.appPalette) private var palette

    private static let barGap: CGFloat = 24

    init(
        scene: Binding<Domain.Scene>,
        heading: Binding<SceneHeading>,
        cast: [Character],
        earlierScripts: [String] = [],
        onOpenPlan: @escaping () -> Void,
        onCast: @escaping (Character) -> Void
    ) {
        _scene = scene
        _heading = heading
        self.cast = cast
        self.earlierScripts = earlierScripts
        self.onOpenPlan = onOpenPlan
        self.onCast = onCast
        _working = State(initialValue: scene.wrappedValue)
    }

    var body: some View {
        NavigationStack {
            scroller
                .background(Self.paper.ignoresSafeArea())
                .navigationTitle(navigationTitle)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    planButton
                    closeButton
                }
        }
        // Solid paper so nothing underneath shows through the cover.
        .presentationBackground(Self.paper)
        .sheet(isPresented: $showHeadingSheet) {
            SceneHeadingSheet(heading: $heading)
        }
        .sheet(isPresented: $showPlan, onDismiss: openPlanIfAsked) { planSheet }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { commit() }
        }
        .onDisappear { commit() }
    }

    /// White in light mode, black in dark.
    private static let paper = Color(uiColor: .systemBackground)

    private var planSheet: some View {
        ScrollView {
            ScriptCribSheet(scene: scene) {
                wantsPlanTab = true
                showPlan = false
            }
            .padding(16)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func openPlanIfAsked() {
        guard wantsPlanTab else { return }
        wantsPlanTab = false
        close()
        onOpenPlan()
    }

    private var navigationTitle: String {
        let title = scene.title.trimmingCharacters(in: .whitespaces)
        return title.isEmpty ? L10n.ScriptCopy.elementName(.heading) : title
    }

    private var scroller: some View {
        let showsBar = barHost.content != nil
        return ScrollView {
            editor
                .padding(.top, 4)
                .padding(.bottom, 32)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: showsBar ? Self.barGap : 0) {
            if let bar = barHost.content {
                ScriptKeyboardBarChrome { bar }
            }
        }
    }

    private var editor: some View {
        SceneScriptEditor(
            scene: $working,
            heading: heading,
            cast: cast,
            barHost: barHost,
            onEditHeading: { showHeadingSheet = true },
            onOpenPlan: {
                close()
                onOpenPlan()
            },
            onCast: castTapped,
            isFullScreen: true,
            onToggleFullScreen: close,
            earlierScripts: earlierScripts
        )
    }

    @ToolbarContentBuilder
    private var planButton: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button {
                showPlan = true
            } label: {
                Image(systemName: "list.bullet.clipboard")
            }
            .tint(palette.accent)
            .accessibilityLabel(L10n.ScriptCopy.showPlan)
        }
    }

    @ToolbarContentBuilder
    private var closeButton: some ToolbarContent {
        ToolbarItem(placement: .confirmationAction) {
            Button(action: close) {
                Image(systemName: "checkmark")
            }
            .font(.body.weight(.semibold))
            .tint(palette.accent)
            .accessibilityLabel(L10n.ScriptCopy.collapse)
        }
    }

    /// Casting goes to the real scene; the local copy mirrors it so the
    /// "Add to cast?" prompt clears straight away.
    private func castTapped(_ character: Character) {
        onCast(character)
        if !working.castIDs.contains(character.uuid) {
            working.castIDs.append(character.uuid)
        }
    }

    private func commit() {
        if scene.script != working.script { scene.script = working.script }
        if scene.scriptStage != working.scriptStage { scene.scriptStage = working.scriptStage }
    }

    private func close() {
        commit()
        dismiss()
    }
}
