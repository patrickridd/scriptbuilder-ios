import Foundation
import Observation
import Domain

/// Owns all editing logic for a single scene screen: the working `draft`, the
/// selected act (which drives cross-act relocation), debounced autosave, and the
/// final flush on exit. Extracted out of `SceneDetailView` so the view stays
/// declarative and the "when do we persist" ownership lives in one place.
@MainActor
@Observable
final class SceneDetailViewModel {

    /// The live working copy the form binds to. Mutating any field schedules a
    /// debounced save automatically via `didSet`.
    var draft: Scene {
        didSet {
            scheduleSave()
            noteScoredEdit()
        }
    }

    /// The copy progress is scored on. It trails `draft` while the writer is
    /// typing, so a field only counts once they leave it (or pause), never on
    /// the first keystroke. See `SceneDetailViewModel+Scoring`.
    var scoredDraft: Scene
    @ObservationIgnored var scoreTask: Task<Void, Never>?
    @ObservationIgnored let scorePause: Duration

    /// Structured slugline the heading builder edits. Kept as its own state
    /// (not a computed lens over `draft.header`) so half-typed locations keep
    /// their trailing spaces; every change writes the formatted line back.
    var heading: SceneHeading {
        didSet {
            let formatted = heading.formatted
            if formatted != draft.header { draft.header = formatted }
        }
    }

    /// The screenplay's cast, for the scene cast picker.
    var cast: [Character] { viewModel.cast }

    /// Scripts of every scene before this one, in screenplay order — so the
    /// Write page knows who has already appeared on the page.
    var earlierScripts: [String] {
        var scripts: [String] = []
        for act in Act.allCases {
            for scene in viewModel.scenes(in: act) {
                if scene.uuid == draft.uuid { return scripts }
                if !scene.script.isEmpty { scripts.append(scene.script) }
            }
        }
        return scripts
    }

    /// Toggle a cast member in or out of the scene. Also drops ids of
    /// characters that were deleted since, so stale picks don't linger.
    func toggleCast(_ character: Character) {
        let liveIDs = Set(cast.map(\.uuid))
        var ids = draft.castIDs.filter { liveIDs.contains($0) }
        if let index = ids.firstIndex(of: character.uuid) {
            ids.remove(at: index)
        } else {
            ids.append(character.uuid)
        }
        draft.castIDs = ids
        // Casting anyone means the scene isn't setting-only any more.
        if !ids.isEmpty { draft.isSettingOnly = false }
        // The first character cast inherits the old scene-wide engine.
        draft.adoptLegacyEngine(liveCastIDs: liveIDs)
    }

    /// "No characters in this scene": marks Cast done without casting anyone.
    /// Only offered while nobody is cast, so the two can't disagree.
    func setSettingOnly(_ isOn: Bool) {
        guard !isOn || castInScene.isEmpty else { return }
        draft.isSettingOnly = isOn
    }

    func isCast(_ character: Character) -> Bool {
        draft.castIDs.contains(character.uuid)
    }

    /// Characters in the scene, in the order they were cast. Engines of
    /// removed characters stay in the draft so re-casting restores them.
    var castInScene: [Character] { castInScene(of: draft) }

    func castInScene(of scene: Scene) -> [Character] {
        let byID = Dictionary(cast.map { ($0.uuid, $0) }, uniquingKeysWith: { first, _ in first })
        return scene.castIDs.compactMap { byID[$0] }
    }

    /// Completion for the ring, the tab checkmarks and "Next up" — scored on
    /// `scoredDraft`, so it settles when the writer finishes a field.
    var progress: SceneProgress {
        SceneProgress(scene: scoredDraft, heading: heading, castInScene: castInScene(of: scoredDraft))
    }

    /// The act this scene belongs to. Changing it relocates the scene across
    /// acts immediately (append last + renumber), mirroring the legacy Act #
    /// popover, and updates the draft's scene number to match.
    var act: Act {
        didSet {
            guard act != oldValue else { return }
            relocate(to: act)
        }
    }

    @ObservationIgnored private let viewModel: ScenesViewModel
    @ObservationIgnored private var saveTask: Task<Void, Never>?
    @ObservationIgnored private let debounce: Duration
    /// Set once the user asks to delete from the editor, so the exit `flush()`
    /// won't re-save (and resurrect) the row.
    @ObservationIgnored private var isDeleting = false

    init(
        scene: Scene,
        act: Act,
        viewModel: ScenesViewModel,
        debounce: Duration = .milliseconds(500),
        scorePause: Duration = .milliseconds(1500)
    ) {
        self.viewModel = viewModel
        self.debounce = debounce
        self.scorePause = scorePause
        var migrated = scene
        // Old scenes had one scene-wide engine; it moves to the first cast
        // member (saved with the next edit, and idempotent until then).
        migrated.adoptLegacyEngine(liveCastIDs: Set(viewModel.cast.map(\.uuid)))
        self.draft = migrated
        self.scoredDraft = migrated
        self.heading = SceneHeading(parsing: scene.header)
        self.act = act
    }

    /// Title shown in the navigation bar.
    var navigationTitle: String {
        let trimmed = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Scene \(draft.sceneNumber)" : trimmed
    }

    /// Whether the title field should grab focus when the detail view appears —
    /// true for a brand-new (still untitled) scene.
    var shouldFocusTitle: Bool {
        draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Bound to the Scene # text field. Parses to an Int and defaults to 1 on
    /// empty/invalid input so the collision cascade always has a valid number.
    var sceneNumberText: String {
        get { String(draft.sceneNumber) }
        set {
            let digits = newValue.filter(\.isNumber)
            draft.sceneNumber = max(1, Int(digits) ?? 1)
        }
    }

    /// Relocate the scene to a new act via the shared view model, then sync the
    /// draft's scene number to the appended value so the editor shows it live.
    private func relocate(to newAct: Act) {
        saveTask?.cancel()
        viewModel.moveScene(draft.uuid, to: newAct)
        // The scene was appended last; reflect its new number in the draft
        // without re-triggering a save loop.
        if let relocated = viewModel.scenes(in: newAct).first(where: { $0.uuid == draft.uuid }) {
            var updated = draft
            updated.sceneNumber = relocated.sceneNumber
            draft = updated
        }
    }

    /// Debounced autosave so inline edits persist as you type, not only on exit.
    private func scheduleSave() {
        saveTask?.cancel()
        let scene = draft
        saveTask = Task { [weak self, debounce] in
            try? await Task.sleep(for: debounce)
            guard !Task.isCancelled else { return }
            await self?.viewModel.update(scene)
        }
    }

    /// Confirmation-alert copy shown before deleting this scene.
    var deleteConfirmMessage: String {
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let subject = title.isEmpty ? L10n.SceneUI.deleteSubjectFallbackCapitalized : "“\(title)”"
        return L10n.SceneUI.deleteMessage(subject)
    }

    /// Delete this scene from the editor. Cancels any pending autosave (so it
    /// can't resurrect the row after removal) and deletes directly — called only
    /// after the user confirms on the detail screen's alert. The caller
    /// dismisses the screen.
    func requestDelete() {
        isDeleting = true
        saveTask?.cancel()
        saveTask = nil
        let scene = draft
        Task { await viewModel.delete(scene) }
    }

    /// Cancel any pending debounce and flush the latest state immediately.
    /// Called when the screen leaves so nothing is lost, and highlight the row.
    func flush() async {
        guard !isDeleting else { return }
        saveTask?.cancel()
        saveTask = nil
        let scene = draft
        await viewModel.update(scene)
        viewModel.highlight(scene.uuid)
    }
}
