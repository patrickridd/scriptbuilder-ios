import SwiftUI
import Domain

/// Look and copy for each rung of the Drafting → Drafted → Polished ladder.
extension SceneWritingStatus {
    /// The rungs the writer can see (Not Started is just "no badge").
    static let ladder: [SceneWritingStatus] = [.drafting, .drafted, .polished]

    var title: String {
        switch self {
        case .notStarted: return L10n.ScriptStageCopy.notStarted
        case .drafting: return L10n.ScriptStageCopy.drafting
        case .drafted: return L10n.ScriptStageCopy.drafted
        case .polished: return L10n.ScriptStageCopy.polished
        }
    }

    var icon: String {
        switch self {
        case .notStarted: return "doc"
        case .drafting: return "pencil.line"
        case .drafted: return "checkmark.seal.fill"
        case .polished: return "sparkles"
        }
    }

    /// System hues adapt to light and dark mode.
    var tint: Color {
        switch self {
        case .notStarted: return .secondary
        case .drafting: return .orange
        case .drafted: return .green
        case .polished: return .purple
        }
    }

    /// The stored value that puts a scene on this rung.
    var storedStage: ScriptStage? {
        switch self {
        case .notStarted, .drafting: return nil
        case .drafted: return .drafted
        case .polished: return .polished
        }
    }
}

/// Small status capsule used on the Scenes list.
struct ScriptStageBadge: View {
    let status: SceneWritingStatus

    var body: some View {
        Label(status.title, systemImage: status.icon)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(status.tint)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(status.tint.opacity(0.14), in: Capsule())
            .accessibilityLabel(L10n.ScriptStageCopy.a11yStatus(status.title))
    }
}

extension L10n {
    /// Write-stage copy. English only for now (TODO: translate `scene.stage.*`).
    enum ScriptStageCopy {
        static var notStarted: String { L10n.string("scene.stage.notStarted", default: "Not Started") }
        static var drafting: String { L10n.string("scene.stage.drafting", default: "Drafting") }
        static var drafted: String { L10n.string("scene.stage.drafted", default: "Drafted") }
        static var polished: String { L10n.string("scene.stage.polished", default: "Polished") }
        static var markDrafted: String { L10n.string("scene.stage.markDrafted", default: "Mark Scene Drafted") }
        static var markPolished: String { L10n.string("scene.stage.markPolished", default: "Mark as Polished") }
        static var draftingHint: String {
            L10n.string(
                "scene.stage.drafting.hint",
                default: "Happy with this pass? Mark it drafted. You can keep editing after."
            )
        }
        static var draftedHint: String {
            L10n.string(
                "scene.stage.drafted.hint",
                default: "First pass done. Come back for a polish when you’re ready."
            )
        }
        static var polishedHint: String {
            L10n.string("scene.stage.polished.hint", default: "Polished and ready to read.")
        }
        static var sheetTitle: String { L10n.string("scene.stage.sheetTitle", default: "Where’s This Scene At?") }
        static var chipHint: String {
            L10n.string("scene.stage.chip.hint", default: "Opens the writing stage")
        }
        static var stepHint: String {
            L10n.string("scene.stage.step.hint", default: "Moves the scene to this stage")
        }
        static func a11yStatus(_ title: String) -> String {
            String(format: L10n.string("scene.stage.a11y", default: "Script: %@"), title)
        }
    }
}
