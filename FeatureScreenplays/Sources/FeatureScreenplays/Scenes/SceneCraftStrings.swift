import Foundation
import Domain

extension L10n {
    /// Copy for the structured heading, cast picker and scene-engine cards.
    /// English fallbacks are baked in, so untranslated keys still read well.
    enum SceneCraft {
        /// Cast tab title for the free-text extras box; it isn't scored, so it
        /// says so. Exports keep the plain title.
        static var extrasOptionalTitle: String {
            L10n.string("scene.craft.extras.optionalTitle", default: "Others in Scene (optional)")
        }

        static func title(_ field: SceneField) -> String {
            switch field {
            case .goal: return L10n.string("scene.craft.goal.title", default: "Goal")
            case .conflict: return L10n.string("scene.craft.conflict.title", default: "Conflict")
            case .outcome: return L10n.string("scene.craft.outcome.title", default: "Outcome")
            case .characters: return L10n.string("scene.craft.extras.title", default: "Others in the Scene")
            case .action: return L10n.string("scene.craft.moments.title", default: "Key Moments")
            case .dialogue: return L10n.string("scene.craft.lines.title", default: "Lines to Land")
            default: return L10n.Scene.title(field)
            }
        }

        /// In-field placeholder. Real example sentences get a translated
        /// "e.g." lead so they never read as text the writer already typed;
        /// generic prompts ("Start writing…") stay bare.
        static func placeholder(_ field: SceneField) -> String {
            guard let example = example(field) else {
                return L10n.string("scene.craft.placeholder.default", default: "Start writing…")
            }
            return L10n.format("scene.craft.example.format", default: "e.g. %@", example)
        }

        /// VoiceOver hint for the empty field: "Example: …" for examples.
        static func placeholderHint(_ field: SceneField) -> String {
            guard let example = example(field) else { return placeholder(field) }
            return L10n.format("scene.craft.example.a11y", default: "Example: %@", example)
        }

        /// The bare example sentence for a field, or nil when it has none.
        private static func example(_ field: SceneField) -> String? {
            switch field {
            case .sceneDescription:
                return L10n.string(
                    "scene.craft.description.placeholder",
                    default: "Mara finally confronts her brother about the missing money…"
                )
            case .action:
                return L10n.string("scene.craft.moments.placeholder", default: "A glance, a slammed door, the reveal…")
            case .dialogue:
                return L10n.string("scene.craft.lines.placeholder", default: "\u{201C}You were never going to stay, were you?\u{201D}")
            case .howPushesStory:
                return L10n.string("scene.craft.why.placeholder", default: "It's the first time she lies to him…")
            default:
                return nil
            }
        }

        static func prompt(_ field: SceneField) -> String {
            switch field {
            case .goal:
                return L10n.string("scene.craft.goal.prompt", default: "What does the point-of-view character want right now?")
            case .conflict:
                return L10n.string("scene.craft.conflict.prompt", default: "Who or what stands in their way?")
            case .outcome:
                return L10n.string("scene.craft.outcome.prompt", default: "Do they get it? Yes, no, or yes-but / no-and?")
            case .characters:
                return L10n.string("scene.craft.extras.prompt", default: "Extras or minor parts not in your cast, e.g. WAITER, CROWD")
            case .action:
                return L10n.string("scene.craft.moments.prompt", default: "The moments you can already picture.")
            case .dialogue:
                return L10n.string("scene.craft.lines.prompt", default: "Any lines you don't want to lose, even half-formed ones")
            default:
                return L10n.Scene.prompt(field)
            }
        }

        // Heading builder
        static var headingSetting: String { L10n.string("scene.craft.heading.setting", default: "Setting") }
        static var headingLocation: String { L10n.string("scene.craft.heading.location", default: "Location") }
        static var headingLocationPlaceholder: String {
            L10n.string("scene.craft.heading.location.placeholder", default: "e.g. KITCHEN, MARA'S CAR")
        }
        static var headingTime: String { L10n.string("scene.craft.heading.time", default: "Time of Day") }
        static var headingTimePlaceholder: String { L10n.string("scene.craft.heading.time.placeholder", default: "DAY, NIGHT…") }
        static var headingPreviewEmpty: String {
            L10n.string("scene.craft.heading.preview.empty", default: "INT. LOCATION - DAY")
        }
        static var settingInterior: String { L10n.string("scene.craft.setting.int", default: "Inside") }
        static var settingExterior: String { L10n.string("scene.craft.setting.ext", default: "Outside") }
        static var settingBoth: String { L10n.string("scene.craft.setting.both", default: "Both") }

        // Cast
        static var castTitle: String { L10n.string("scene.craft.cast.title", default: "Cast") }
        static var castPrompt: String { L10n.string("scene.craft.cast.prompt", default: "Who's in this scene? Tap to cast them.") }
        static var castSubtitle: String {
            L10n.string("scene.craft.cast.subtitle", default: "Tap a character to put them in this scene.")
        }
        static var castEmpty: String {
            L10n.string("scene.craft.cast.empty", default: "No characters yet. Add some in the Characters tab and they'll show up here.")
        }
        static func castCount(_ count: Int) -> String {
            count == 1
                ? L10n.string("scene.craft.cast.count.one", default: "1 in scene")
                : L10n.format("scene.craft.cast.count.other", default: "%d in scene", count)
        }

        // Engine
        static var engineTitle: String { L10n.string("scene.craft.engine.title", default: "Scene Engine") }
        static var engineCaption: String {
            L10n.string("scene.craft.engine.caption", default: "Every scene needs a want, an obstacle and a result.")
        }
        static var turnTitle: String { L10n.string("scene.craft.turn.title", default: "The Turn") }
        static var turnPrompt: String {
            L10n.string("scene.craft.turn.prompt", default: "How does the emotional charge flip from start to end?")
        }
        static var turnFromLabel: String { L10n.string("scene.craft.turn.from.label", default: "Opens on…") }
        static var turnToLabel: String { L10n.string("scene.craft.turn.to.label", default: "Ends on…") }
        static var turnFromPlaceholder: String { L10n.string("scene.craft.turn.from", default: "Hope") }
        static var turnToPlaceholder: String { L10n.string("scene.craft.turn.to", default: "Despair") }
        static var turnWarning: String {
            L10n.string("scene.craft.turn.flat", default: "Same charge at both ends. Does this scene need to exist?")
        }
    }
}

extension SceneHeading.Setting {
    /// Friendly label shown under the slug abbreviation in the picker.
    var friendlyName: String {
        switch self {
        case .interior: return L10n.SceneCraft.settingInterior
        case .exterior: return L10n.SceneCraft.settingExterior
        case .interiorExterior: return L10n.SceneCraft.settingBoth
        }
    }
}

extension L10n {
    /// Copy for the compact scene header, heading sheet and "…" menu.
    enum SceneLayout {
        static func placement(_ act: String, _ number: Int) -> String {
            String(format: L10n.string("scene.layout.placement", default: "%@ · Scene %d"), act, number)
        }
        static var titlePlaceholder: String { L10n.string("scene.layout.titlePlaceholder", default: "Name this scene") }
        static var titleAccessibility: String { L10n.string("scene.layout.titleA11y", default: "Scene title") }
        static var placementTitle: String { L10n.string("scene.layout.placementTitle", default: "Scene Placement") }
        static var placementHint: String {
            L10n.string("scene.layout.placementHint", default: "Moving to another act places the scene at the end of it.")
        }
        static var editHeading: String { L10n.string("scene.layout.editHeading", default: "Edit Heading") }
        static var editPlacement: String { L10n.string("scene.layout.editPlacement", default: "Act & Scene Number") }
        static var headingHint: String {
            L10n.string("scene.layout.headingHint", default: "Tap to set inside/outside, location and time")
        }
        /// Always-visible caption under "Scene Heading", like an `ExpandableTextField` prompt.
        static var headingCaption: String {
            L10n.string("scene.layout.headingCaption", default: "Where and when this scene takes place.")
        }
        static var more: String { L10n.string("scene.layout.more", default: "More") }
        static var done: String { L10n.string("scene.layout.done", default: "Done") }
        static var tabPlan: String { L10n.string("scene.layout.tab.plan", default: "Plan") }
        static var tabCast: String { L10n.string("scene.layout.tab.cast", default: "Cast") }
        static var castChoose: String { L10n.string("scene.layout.cast.choose", default: "Choose who's in the scene") }
        static var castNone: String { L10n.string("scene.layout.cast.none", default: "Who's in this scene? Tap to choose.") }
        static var castPickerTitle: String { L10n.string("scene.layout.cast.pickerTitle", default: "Scene Cast") }
        static var engineOpen: String { L10n.string("scene.layout.engine.open", default: "Opens the Scene Engine") }
        static var tabWrite: String { L10n.string("scene.layout.tab.write", default: "Write") }
        static var tabsA11y: String { L10n.string("scene.layout.tabsA11y", default: "Scene section") }
        /// Plan-tab title only; exports keep the plain "Notes" header.
        static var notesOptionalTitle: String {
            L10n.string("scene.layout.notes.optionalTitle", default: "Notes (optional)")
        }
        static var progressionTitle: String {
            L10n.string("scene.layout.progression.title", default: "Why It Matters")
        }
        static var progressionPrompt: String {
            L10n.string("scene.layout.progression.prompt", default: "How does this scene push the story forward?")
        }
    }
}

/// Formatting helpers for the scene's value shift.
enum SceneTurn {
    /// "Hope → Despair", or whichever half exists; empty when neither does.
    static func summary(of scene: Domain.Scene) -> String {
        let from = scene.turnFrom.trimmingCharacters(in: .whitespacesAndNewlines)
        let to = scene.turnTo.trimmingCharacters(in: .whitespacesAndNewlines)
        if from.isEmpty && to.isEmpty { return "" }
        return "\(from.isEmpty ? "…" : from) → \(to.isEmpty ? "…" : to)"
    }

    /// True when both ends are filled and identical — a flat scene.
    static func isFlat(_ scene: Domain.Scene) -> Bool {
        let from = scene.turnFrom.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let to = scene.turnTo.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return !from.isEmpty && from == to
    }
}
