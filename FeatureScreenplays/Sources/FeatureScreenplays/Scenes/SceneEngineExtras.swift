import SwiftUI
import Domain
import DesignSystem

/// When an engine's bonus fields (Change, Lines to Land) show up.
/// They stay tucked away until Goal, Conflict and Outcome — including the
/// "Why" — are done, so a new engine reads as three steps, not five.
enum SceneEngineExtras {
    /// Earned once the required track is finished. Reads the *scored*
    /// engine so the reveal waits for a pause or tap-away, never mid-word.
    static func isEarned(_ engine: SceneCharacterEngine) -> Bool {
        !engine.goal.isBlankText
            && !engine.conflict.isBlankText
            && engine.verdict != nil
            && !engine.outcome.isBlankText
    }

    /// Anything already written keeps its field on screen.
    static func hasText(_ engine: SceneCharacterEngine) -> Bool {
        !engine.change.isBlankText || !engine.lines.isBlankText
    }
}

/// Small grey link under Outcome: "+ Change & Lines (Bonus)" opens the bonus
/// fields early; "– Hide Change & Lines" tucks empty ones away again.
struct SceneEngineExtrasLink: View {
    @Environment(\.appPalette) private var palette
    var isHide = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: isHide ? "minus" : "plus")
                    .font(.caption2.weight(.bold))
                Text(isHide ? L10n.SceneEngineCopy.extrasHideLink : L10n.SceneEngineCopy.extrasLink)
                    .font(.footnote.weight(.medium))
            }
            .foregroundStyle(palette.textMuted)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isHide ? L10n.SceneEngineCopy.extrasHideA11y : L10n.SceneEngineCopy.extrasLinkA11y)
    }
}

extension L10n.SceneEngineCopy {
    /// "Change" inside a character's engine (English first).
    static var changeTitle: String { L10n.string("scene.engine.change.title", default: "Change") }
    static func changePrompt(_ name: String) -> String {
        L10n.format("scene.engine.change.prompt", default: "How does this change %@?", name)
    }
    /// Lines to Land inside a character's engine (English first).
    static func linesPrompt(_ name: String) -> String {
        L10n.format("scene.engine.lines.prompt", default: "What does %@ need to say?", name)
    }
    static var optionalTag: String { L10n.string("scene.engine.lines.bonus", default: "(Bonus)") }
    static var unassignedTitle: String {
        L10n.string("scene.engine.lines.unassigned.bonusTitle", default: "Unassigned Lines (Bonus)")
    }
    static var unassignedPrompt: String {
        L10n.string(
            "scene.engine.lines.unassigned.prompt",
            default: "Written before lines belonged to characters. Move them into someone's engine, then clear this."
        )
    }
    static var extrasLink: String {
        L10n.string("scene.engine.extras.link", default: "Change & Lines (Bonus)")
    }
    static var extrasLinkA11y: String {
        L10n.string("scene.engine.extras.linkA11y", default: "Add Change and Lines to Land, bonus")
    }
    static var extrasHideLink: String {
        L10n.string("scene.engine.extras.hideLink", default: "Hide Change & Lines")
    }
    static var extrasHideA11y: String {
        L10n.string("scene.engine.extras.hideA11y", default: "Hide Change and Lines to Land")
    }
}
