import Foundation

extension L10n {
    /// Copy for the per-character engines on the scene's Cast tab and the
    /// scene-wide Turn card on Plan. English fallbacks are baked in.
    enum SceneEngineCopy {
        static var sectionTitle: String { L10n.string("scene.engine.section.title", default: "Character Engines") }
        static var sectionCaption: String {
            L10n.string(
                "scene.engine.section.caption",
                default: "Everyone in the scene wants something. Tap a character to plan their goal, obstacle and result."
            )
        }
        static var sectionEmpty: String {
            L10n.string("scene.engine.section.empty", default: "Cast someone above to plan what they want in this scene.")
        }
        static var legacyNotice: String {
            L10n.string(
                "scene.engine.legacy",
                default: "Your earlier Goal, Conflict and Outcome will move to the first character you cast."
            )
        }

        static func goalPrompt(_ name: String) -> String {
            L10n.format("scene.engine.goal.prompt", default: "What does %@ want in this scene?", name)
        }
        static func conflictPrompt(_ name: String) -> String {
            L10n.format("scene.engine.conflict.prompt", default: "What's stopping %@?", name)
        }
        static func outcomePrompt(_ name: String) -> String {
            L10n.format("scene.engine.outcome.prompt", default: "Does %@ get it? Yes, no, yes-but or no-and?", name)
        }

        static func progress(_ filled: Int) -> String {
            L10n.format("scene.engine.progress", default: "%d of 3", filled)
        }
        static var complete: String { L10n.string("scene.engine.complete", default: "Planned") }
        static var switchLabel: String { L10n.string("scene.engine.switch", default: "Engine") }
        static func switchA11y(_ name: String) -> String {
            L10n.format("scene.engine.switch.a11y", default: "Engine for %@", name)
        }
        static var disable: String { L10n.string("scene.engine.disable", default: "Turn Off Engine") }
        static func disabledTitle(_ name: String) -> String {
            L10n.format("scene.engine.disabled.title", default: "%@ · Engine off", name)
        }
        static var disabledCaption: String {
            L10n.string("scene.engine.disabled.caption", default: "Not counted in progress. Answers are kept.")
        }
        static func nextUp(_ name: String) -> String {
            L10n.format("scene.engine.nextUp", default: "%@'s Engine", name)
        }
        static func exportHeader(_ name: String) -> String {
            L10n.format("scene.engine.export.header", default: "%@ — Scene Engine", name)
        }
    }
}
