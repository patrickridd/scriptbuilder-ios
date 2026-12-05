import Foundation
import Domain

/// The free-form sections of a `Scene`, paired with the section title,
/// guiding prompt, and SF Symbol used in the scene detail form.
///
/// `allCases` order is the writing order the "Next up" nudge follows:
/// describe the scene, plan its engine (goal → conflict → outcome), cast it,
/// then write it. The detail view groups `engine` into its own card.
enum SceneField: Int, CaseIterable, Identifiable {
    case sceneDescription
    case goal
    case conflict
    case outcome
    case howPushesStory
    case characters
    case action
    case dialogue
    case notes

    var id: Int { rawValue }

    /// Stable, locale-independent key used to build the localization lookup.
    var key: String {
        switch self {
        case .sceneDescription: return "description"
        case .goal: return "goal"
        case .conflict: return "conflict"
        case .outcome: return "outcome"
        case .characters: return "characters"
        case .dialogue: return "dialogue"
        case .action: return "action"
        case .howPushesStory: return "storyProgression"
        case .notes: return "notes"
        }
    }

    var title: String {
        switch self {
        case .goal, .conflict, .outcome, .characters, .action, .dialogue: return L10n.SceneCraft.title(self)
        default: return L10n.Scene.title(self)
        }
    }

    var prompt: String {
        switch self {
        case .goal, .conflict, .outcome, .characters, .action, .dialogue: return L10n.SceneCraft.prompt(self)
        default: return L10n.Scene.prompt(self)
        }
    }

    var systemImage: String {
        switch self {
        case .sceneDescription: return "text.alignleft"
        case .goal: return "scope"
        case .conflict: return "bolt.horizontal.fill"
        case .outcome: return "flag.checkered"
        case .characters: return "person.2.fill"
        case .dialogue: return "quote.bubble"
        case .action: return "figure.run"
        case .howPushesStory: return "arrow.forward.circle"
        case .notes: return "note.text"
        }
    }

    /// Goal → Conflict → Outcome. Each cast member answers these for
    /// themselves in the Cast tab (`SceneCharacterEngine`); the scene-wide
    /// fields are legacy and never scored.
    static let engine: [SceneField] = [.goal, .conflict, .outcome]

    /// Brainstorm section left on the Plan tab (persists as `action`).
    /// Lines to Land moved into each character's engine on the Cast tab;
    /// the scene-wide `dialogue` text stays as "Unassigned lines".
    /// The Write tab is reserved for the coming screenplay editor.
    static let roughIdeas: [SceneField] = [.action]

    /// Which detail tab hosts this section. Nothing lives on Write yet.
    var tab: SceneDetailTab {
        switch self {
        case .sceneDescription, .howPushesStory, .action, .notes: return .plan
        case .characters, .goal, .conflict, .outcome, .dialogue: return .cast
        }
    }

    /// The sections that count toward a scene's completion. `notes` is a
    /// free-form scratchpad and the scene-wide engine is legacy, so both are
    /// excluded; each cast member's engine is scored by `SceneProgress`.
    static var scoreable: [SceneField] {
        allCases.filter { $0 != .notes && !engine.contains($0) }
    }

    // MARK: - Heading

    /// A slugline counts as set once it names a location; "INT." alone isn't one.
    static func isHeadingSet(_ heading: SceneHeading) -> Bool {
        !heading.location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Characters counts as filled once anyone is picked in the Cast box, or
    /// the writer marked the scene as having no characters *and* described
    /// the setting (required then). The free-text "Others in Scene
    /// (optional)" box never counts.
    func isFilled(in scene: Scene) -> Bool {
        if self == .characters {
            if !scene.castIDs.isEmpty { return true }
            let note = scene.settingNote.trimmingCharacters(in: .whitespacesAndNewlines)
            return scene.isSettingOnly && !note.isEmpty
        }
        if self == .dialogue {
            // Any cast member with a line (engine on). Older unassigned lines
            // are optional and never count.
            return scene.castIDs.contains { characterID in
                let engine = scene.engine(for: characterID)
                return !engine.isDisabled && engine.hasLines
            }
        }
        return !value(in: scene).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func value(in scene: Scene) -> String {
        switch self {
        case .sceneDescription: return scene.sceneDescription
        case .goal: return scene.goal
        case .conflict: return scene.conflict
        case .outcome: return scene.outcome
        case .characters: return scene.characters
        case .dialogue: return scene.dialogue
        case .action: return scene.action
        case .howPushesStory: return scene.howPushesStory
        case .notes: return scene.notes
        }
    }
}
