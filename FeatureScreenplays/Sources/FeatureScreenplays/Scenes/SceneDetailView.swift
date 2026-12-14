import SwiftUI
import Domain
import DesignSystem

/// The full editor for a single scene: a metadata card (Act picker, Scene #,
/// Heading) plus the six free-form sections, each an auto-growing
/// `ExpandableTextField`. All editing logic (draft, act relocation, scene-number
/// cascade, debounced autosave, flush-on-exit) lives in `SceneDetailViewModel`;
/// this view is purely declarative.
struct SceneDetailView: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: SceneDetailViewModel
    @State private var showDeleteConfirm = false
    @State private var showHeadingSheet = false
    @State private var showPlacementSheet = false
    @State private var showScriptFullScreen = false
    @State private var showStageSheet = false
    @State private var focusRequest: AnyHashable?
    @State private var selectedTab: SceneDetailTab = .plan
    @State private var scriptBarHost = ScriptBarHost()
    @FocusState private var titleFocused: Bool

    init(scene: Domain.Scene, act: Act, viewModel: ScenesViewModel, initialTab: SceneDetailTab = .plan) {
        _viewModel = State(initialValue: SceneDetailViewModel(scene: scene, act: act, viewModel: viewModel))
        _selectedTab = State(initialValue: initialTab)
    }

    /// Gap between the line being typed and the element bar above the keyboard.
    private static let scriptBarGap: CGFloat = 24
    private static let contentTopPadding: CGFloat = 4

    private var showsScriptBar: Bool {
        selectedTab == .write && scriptBarHost.content != nil
    }

    var body: some View {
        ZStack {
            AppBackground()
            // Read synchronously during layout (no state round trip), so the
            // Write page always knows how far down the screen goes. The bottom
            // safe area is ignored here and added back as padding per tab.
            GeometryReader { geometry in
                ScrollViewReader { proxy in
                    scrollContent(proxy: proxy, screen: geometry)
                }
            }
            .ignoresSafeArea(.container, edges: .bottom)
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { moreMenu } }
        .sheet(isPresented: $showHeadingSheet) {
            SceneHeadingSheet(heading: $viewModel.heading)
        }
        .sheet(isPresented: $showPlacementSheet) {
            ScenePlacementSheet(act: $viewModel.act, numberText: $viewModel.sceneNumberText)
        }
        .fullScreenCover(isPresented: $showScriptFullScreen) { scriptFullScreen }
        .onAppear {
            if viewModel.shouldFocusTitle { titleFocused = true }
        }
        .onDisappear { Task { await viewModel.flush() } }
        // A field counts as done once the writer leaves it.
        .onEndEditing { viewModel.commitScore() }
        // Fully custom pop-up so every destructive action shares one look.
        .deleteDialog(
            isPresented: $showDeleteConfirm,
            title: L10n.SceneUI.deleteTitle,
            message: viewModel.deleteConfirmMessage,
            deleteTitle: L10n.Action.delete,
            cancelTitle: L10n.Action.cancel
        ) {
            viewModel.requestDelete()
            dismiss()
        }
    }

    // MARK: - Scroll content

    /// Only Write stretches: the whole column is offered the screen's height
    /// below the nav bar, and its one flexible child (the page) takes what's
    /// left. Write ends 16pt above the screen edge, like the sides; other
    /// tabs keep the home-indicator inset plus 32pt.
    /// Gap under the Write page, matching the 16pt side margins.
    private static let writeBottomGap: CGFloat = 16
    /// How much shorter than the screen the Write page is (user's call).
    private static let writePageTrim: CGFloat = 24

    private func scrollContent(proxy: ScrollViewProxy, screen: GeometryProxy) -> some View {
        let isWrite = selectedTab == .write
        let homeInset = screen.safeAreaInsets.bottom
        let bottomPadding = isWrite ? Self.writeBottomGap : 32 + homeInset
        // The ScrollView still adds the home-indicator inset below its
        // content, so leave that out or the 16pt gap scrolls off screen.
        // Also take the 16pt bottom padding off, so the page itself stops
        // short of the edge instead of the padding being pushed off screen.
        let writeMinHeight = max(screen.size.height - homeInset - Self.writePageTrim, 0)
        return ScrollView {
            StretchToMinHeight(minHeight: isWrite ? writeMinHeight : 0) {
                VStack(spacing: 16) {
                    progressHeader(proxy: proxy)
                    SceneTabBar(selection: $selectedTab, progress: viewModel.progress)
                    tabContent(proxy: proxy)
                }
                .padding(.horizontal, 16)
                .padding(.top, Self.contentTopPadding)
                .padding(.bottom, bottomPadding)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        // Breathing room so the line being typed never sits under the bar.
        .safeAreaInset(edge: .bottom, spacing: showsScriptBar ? Self.scriptBarGap : 0) {
            if showsScriptBar, let bar = scriptBarHost.content {
                ScriptKeyboardBarChrome { bar }
            }
        }
    }

    // MARK: - Progress header

    /// The heading comes first: it counts toward progress and leads "Next up".
    /// Each cast member with their engine on adds one step.
    private func progressHeader(proxy: ScrollViewProxy) -> some View {
        let chip = ScenePlacementChip(act: viewModel.act, number: viewModel.draft.sceneNumber) {
            showPlacementSheet = true
        }
        let progress = viewModel.progress
        // The label counts sections (tabs); the ring still fills per field.
        let sectionsText = L10n.Outline.sectionsComplete(
            progress.completedSections, SceneProgress.sectionTabs.count
        )
        return ProgressHeader(
            title: viewModel.navigationTitle,
            // Clapperboard = the scene itself; the film strip belongs to the heading.
            systemImage: "movieclapper.fill",
            titleBinding: $viewModel.draft.title,
            titlePlaceholder: L10n.SceneLayout.titlePlaceholder,
            titleAccessibilityLabel: L10n.SceneLayout.titleAccessibility,
            titleFocus: $titleFocused,
            titleAccessory: AnyView(chip),
            filled: progress.filled,
            total: progress.total,
            completeText: L10n.SceneUI.progressComplete,
            progressText: sectionsText
        )
        .padding(.horizontal, 8)
    }

    /// The tab's own progress strip and "Next up". Write has no scored
    /// steps yet, so it shows none.
    @ViewBuilder
    private func sectionStrip(_ tab: SceneDetailTab, proxy: ScrollViewProxy) -> some View {
        let progress = viewModel.progress
        let nextStep = progress.next(on: tab)
        SceneSectionStrip(
            tab: tab,
            filled: progress.filled(on: tab),
            total: progress.total(on: tab),
            nextTitle: nextStep.map(progress.title(of:)),
            intro: L10n.SceneSections.intro(for: tab),
            showsCount: !(tab == .cast && viewModel.draft.isSettingOnly)
        ) {
            guard let nextStep else { return }
            openNext(nextStep, proxy: proxy)
        }
    }

    /// "Next up": the step always lives on the current tab, so just focus and
    /// scroll to it. The heading opens its sheet; an empty cast scrolls to
    /// the cast picker.
    private func openNext(_ step: SceneStep, proxy: ScrollViewProxy) {
        let request: AnyHashable
        switch step {
        case .heading:
            showHeadingSheet = true
            return
        case .field(.characters):
            request = viewModel.draft.isSettingOnly
                ? AnyHashable(SceneSettingOnlyControl.focusID)
                : AnyHashable(Self.castPickerID)
        case .field(let field):
            request = AnyHashable(field)
        case .engine:
            // The engines card opens, scrolls and focuses it itself.
            focusRequest = AnyHashable(step)
            return
        case .turn:
            request = AnyHashable(step)
        }
        focusRequest = request
        withAnimation(.easeInOut(duration: 0.35)) {
            proxy.scrollTo(request, anchor: .top)
        }
    }

    private static let castPickerID = "scene.castPicker"

    /// Adding someone opens their engine and puts the cursor in their first
    /// blank answer (the engines card handles the request, also on first appear).
    private func castToggled(_ character: Character) {
        let wasCast = viewModel.isCast(character)
        viewModel.toggleCast(character)
        guard !wasCast, viewModel.isCast(character),
              !viewModel.draft.engine(for: character.uuid).isDisabled else { return }
        focusRequest = AnyHashable(SceneStep.engine(character.uuid))
    }

    // MARK: - More menu

    /// Rarely-used scene actions live here so the page never ends on a red button.
    private var moreMenu: some View {
        Menu {
            Button { showHeadingSheet = true } label: {
                Label(L10n.SceneLayout.editHeading, systemImage: "film")
            }
            Button { showPlacementSheet = true } label: {
                Label(L10n.SceneLayout.editPlacement, systemImage: "square.stack.3d.up")
            }
            Divider()
            Button(role: .destructive) { showDeleteConfirm = true } label: {
                Label(L10n.SceneUI.deleteButton, systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis")
                .accessibilityLabel(L10n.SceneLayout.more)
        }
    }

    // MARK: - Tabs

    @ViewBuilder
    private func tabContent(proxy: ScrollViewProxy) -> some View {
        switch selectedTab {
        case .plan:
            VStack(spacing: 16) {
                sectionStrip(.plan, proxy: proxy)
                    .padding(.leading, 2)
                    .padding(.bottom, 4)
                SceneSluglineRow(heading: viewModel.heading) { showHeadingSheet = true }
                textField(.sceneDescription)
                SceneTurnCard(scene: $viewModel.draft, focusRequest: $focusRequest)
                    .id(SceneStep.turn)
                textField(
                    .howPushesStory,
                    title: L10n.SceneLayout.progressionTitle,
                    prompt: L10n.SceneLayout.progressionPrompt
                )
                textField(.action)
                textField(.notes, title: L10n.SceneLayout.notesOptionalTitle)
            }
        case .cast:
            castTab(proxy: proxy)
        case .write:
            VStack(spacing: 16) {
                writeHeadline
                scriptEditor
            }
        }
    }

    /// "Put It on the Page" with the writing-stage chip trailing it once
    /// there's script. The chip opens the stage sheet. The plan lives only in
    /// full screen; the expand button sits on the page itself (user's call).
    private var writeHeadline: some View {
        let hasScript = viewModel.draft.hasScript
        // The chip hugs the headline with a 4pt gap (user's call).
        return HStack(alignment: .center, spacing: 8) {
            SceneTabIntro(text: L10n.SceneSections.writeIntro, hugsContent: true)
            if hasScript {
                ScriptStageChip(status: viewModel.draft.writingStatus) {
                    showStageSheet = true
                }
                .transition(.scale(scale: 0.6).combined(with: .opacity))
            }
            Spacer(minLength: 0)
        }
        .animation(.smooth(duration: 0.25), value: hasScript)
        .sheet(isPresented: $showStageSheet) {
            ScriptStageSheet(scene: $viewModel.draft)
        }
    }

    private var scriptEditor: some View {
        SceneScriptEditor(
            scene: $viewModel.draft,
            heading: viewModel.heading,
            cast: viewModel.cast,
            barHost: scriptBarHost,
            onEditHeading: { showHeadingSheet = true },
            onOpenPlan: { withAnimation(.snappy(duration: 0.28)) { selectedTab = .plan } },
            onCast: { character in
                withAnimation(.snappy(duration: 0.28)) { viewModel.toggleCast(character) }
            },
            onToggleFullScreen: { showScriptFullScreen = true },
            earlierScripts: viewModel.earlierScripts
        )
    }

    private var scriptFullScreen: some View {
        SceneScriptFullScreen(
            scene: $viewModel.draft,
            heading: $viewModel.heading,
            cast: viewModel.cast,
            earlierScripts: viewModel.earlierScripts,
            onOpenPlan: { selectedTab = .plan },
            onCast: { character in
                if !viewModel.isCast(character) { viewModel.toggleCast(character) }
            }
        )
    }

    private func castTab(proxy: ScrollViewProxy) -> some View {
        VStack(spacing: 16) {
            sectionStrip(.cast, proxy: proxy)
            if viewModel.draft.isSettingOnly {
                settingOnlyControl
            } else {
                castPickerGroup
            }
            if !viewModel.castInScene.isEmpty {
                // Engines only make sense once someone is in the scene.
                SceneCharacterEnginesCard(
                    scene: $viewModel.draft,
                    castInScene: viewModel.castInScene,
                    focusRequest: $focusRequest,
                    scoredScene: viewModel.scoredDraft
                )
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
            if hasUnassignedLines {
                // Older scene-wide lines: kept visible until moved or cleared.
                textField(
                    .dialogue,
                    title: L10n.SceneEngineCopy.unassignedTitle,
                    prompt: L10n.SceneEngineCopy.unassignedPrompt
                )
            }
            textField(.characters, title: L10n.SceneCraft.extrasOptionalTitle)
                .padding(.top, 4)
        }
    }

    /// Cast box with the "No characters" link tucked tight under it, so the
    /// link reads as part of the box rather than the field below.
    private var castPickerGroup: some View {
        VStack(spacing: 8) {
            SceneCastCard(
                cast: viewModel.cast,
                isCast: { viewModel.isCast($0) },
                onToggle: { castToggled($0) }
            )
            .id(Self.castPickerID)
            if viewModel.castInScene.isEmpty {
                settingOnlyControl
            }
        }
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private var settingOnlyControl: some View {
        SceneSettingOnlyControl(
            isSettingOnly: viewModel.draft.isSettingOnly,
            note: $viewModel.draft.settingNote,
            focusRequest: $focusRequest
        ) { isOn in
            viewModel.setSettingOnly(isOn)
        }
    }

    /// Scene-wide lines from before they moved into engines. Stays up while
    /// the writer is clearing it, and goes once the empty box is scored.
    private var hasUnassignedLines: Bool {
        !viewModel.draft.dialogue.isEmpty || !viewModel.scoredDraft.dialogue.isEmpty
    }

    /// How many Close-Up sections have something in them.
    private var roughIdeaCount: Int {
        SceneField.roughIdeas.filter { $0.isFilled(in: viewModel.draft) }.count
    }

    // MARK: - Free-form sections

    private func textField(_ field: SceneField, title: String? = nil, prompt: String? = nil) -> some View {
        ExpandableTextField(
            title: title ?? field.title,
            prompt: prompt ?? field.prompt,
            placeholder: L10n.SceneCraft.placeholder(field),
            placeholderHint: L10n.SceneCraft.placeholderHint(field),
            systemImage: field.systemImage,
            focusRequest: $focusRequest,
            focusID: AnyHashable(field),
            // Bonus fields on the Cast tab get the short, grow-as-you-type box.
            isCompact: field == .characters || field == .dialogue,
            text: binding(for: field)
        )
        .id(field)
    }

    /// Real state-backed bindings — hand-made `Binding(get:set:)` closures go
    /// stale inside `fullScreenCover` and drop writes.
    private func binding(for field: SceneField) -> Binding<String> {
        switch field {
        case .sceneDescription: return $viewModel.draft.sceneDescription
        case .goal: return $viewModel.draft.goal
        case .conflict: return $viewModel.draft.conflict
        case .outcome: return $viewModel.draft.outcome
        case .characters: return $viewModel.draft.characters
        case .dialogue: return $viewModel.draft.dialogue
        case .action: return $viewModel.draft.action
        case .howPushesStory: return $viewModel.draft.howPushesStory
        case .notes: return $viewModel.draft.notes
        }
    }
}

// MARK: - Previews

#if DEBUG
private struct SceneDetailPreview: View {
    let scene: Domain.Scene
    var act: Act = .one
    var initialTab: SceneDetailTab = .plan
    @State private var viewModel = ScenesPreviewData.viewModel()

    var body: some View {
        NavigationStack {
            SceneDetailView(scene: scene, act: act, viewModel: viewModel, initialTab: initialTab)
        }
    }
}

#Preview("Scene Detail — Filled") {
    SceneDetailPreview(scene: ScenesPreviewData.act1[0])
}

#Preview("Scene Detail — Cast") {
    SceneDetailPreview(scene: ScenesPreviewData.act1[0], initialTab: .cast)
}

#Preview("Scene Detail — Cast, Dark") {
    SceneDetailPreview(scene: ScenesPreviewData.act1[1], initialTab: .cast)
        .preferredColorScheme(.dark)
}

#Preview("Scene Detail — Nobody Cast") {
    SceneDetailPreview(scene: ScenesPreviewData.act2[0], act: .two, initialTab: .cast)
}

#Preview("Scene Detail — Dark") {
    SceneDetailPreview(scene: ScenesPreviewData.act1[1])
        .preferredColorScheme(.dark)
}
#endif
