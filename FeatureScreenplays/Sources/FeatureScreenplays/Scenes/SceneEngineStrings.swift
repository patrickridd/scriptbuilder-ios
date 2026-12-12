import Foundation
import Domain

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
            L10n.format("scene.engine.outcome.question", default: "Does %@ get it?", name)
        }
        static var verdictYes: String { L10n.string("scene.engine.outcome.yes", default: "Yes") }
        static var verdictNo: String { L10n.string("scene.engine.outcome.no", default: "No") }
        static func verdictTitle(_ verdict: OutcomeVerdict) -> String {
            verdict == .gotIt ? verdictYes : verdictNo
        }
        static var whyPrompt: String {
            L10n.string("scene.engine.outcome.why", default: "Why — what happens?")
        }
        /// Export line: "Yes — She makes it…". Nothing until Yes / No is picked.
        static func outcomeSummary(_ engine: SceneCharacterEngine) -> String {
            let why = engine.outcome.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let verdict = engine.verdict else { return "" }
            let title = verdictTitle(verdict)
            return why.isEmpty ? title : "\(title) — \(why)"
        }

        static func progress(_ filled: Int) -> String {
            L10n.format("scene.engine.progress", default: "%d of 3", filled)
        }
        static var complete: String { L10n.string("scene.engine.complete", default: "Planned") }
        static var inProgress: String { L10n.string("scene.tab.inProgress", default: "In progress") }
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
