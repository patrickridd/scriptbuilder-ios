import Foundation
import Domain

/// Something the "Next up" nudge can point at.
enum SceneStep: Hashable {
    case heading
    /// The Turn: done once both "Opens on" and "Ends on" are written.
    case turn
    case field(SceneField)
    /// A cast member's engine, by `Character.uuid`.
    case engine(String)
}

/// Scene completion: the heading, every scoreable section, plus one step per
/// cast member whose engine is switched on (done once all three answers are in).
struct SceneProgress {
    let scene: Domain.Scene
    let heading: SceneHeading
    /// Cast members in the scene, in cast order (deleted characters excluded).
    let castInScene: [Character]

    /// Characters whose engine counts: in the scene and not switched off.
    var engineCharacters: [Character] {
        castInScene.filter { !scene.engine(for: $0.uuid).isDisabled }
    }

    var total: Int { orderedSteps.count }

    var filled: Int { orderedSteps.filter(isDone).count }

    /// Both sides of the Turn are written (a flat turn still counts; the card warns about it).
    static func isTurnSet(_ scene: Domain.Scene) -> Bool {
        let from = scene.turnFrom.trimmingCharacters(in: .whitespacesAndNewlines)
        let to = scene.turnTo.trimmingCharacters(in: .whitespacesAndNewlines)
        return !from.isEmpty && !to.isEmpty
    }

    /// Writing order follows the page: heading, description, the Turn, then
    /// the other sections, with the engines right after the cast is chosen
    /// and Lines to Land after the engines. Lines only count once someone
    /// with an engine is in the scene (setting-only scenes have none).
    var orderedSteps: [SceneStep] {
        var steps: [SceneStep] = [.heading]
        for field in SceneField.scoreable where field != .dialogue {
            steps.append(.field(field))
            if field == .sceneDescription {
                steps.append(.turn)
            }
            if field == .characters {
                steps += engineCharacters.map { .engine($0.uuid) }
                if !engineCharacters.isEmpty { steps.append(.field(.dialogue)) }
            }
        }
        return steps
    }

    func isDone(_ step: SceneStep) -> Bool {
        switch step {
        case .heading: return SceneField.isHeadingSet(heading)
        case .turn: return Self.isTurnSet(scene)
        case .field(let field): return field.isFilled(in: scene)
        case .engine(let characterID): return scene.engine(for: characterID).isComplete
        }
    }

    var next: SceneStep? { orderedSteps.first { !isDone($0) } }

    // MARK: - Sections (one per tab)

    /// Tabs that count as sections. Write joins once the script editor ships
    /// ("of 3"); until then nothing on it is scored.
    static let sectionTabs: [SceneDetailTab] = [.plan, .cast]

    func steps(on tab: SceneDetailTab) -> [SceneStep] {
        orderedSteps.filter { step in
            switch step {
            case .heading, .turn: return tab == .plan
            case .field(let field): return field.tab == tab
            case .engine: return tab == .cast
            }
        }
    }

    func total(on tab: SceneDetailTab) -> Int { steps(on: tab).count }

    func filled(on tab: SceneDetailTab) -> Int { steps(on: tab).filter(isDone).count }

    /// The tab's own "Next up", so the nudge never jumps to another tab.
    func next(on tab: SceneDetailTab) -> SceneStep? { steps(on: tab).first { !isDone($0) } }

    var completedSections: Int { Self.sectionTabs.filter(isComplete).count }

    func title(of step: SceneStep) -> String {
        switch step {
        case .heading: return L10n.SceneUI.fieldHeading
        case .turn: return L10n.SceneCraft.turnTitle
        case .field(.characters):
            return scene.isSettingOnly ? L10n.SceneSections.describeSetting : L10n.SceneSections.addSomeone
        case .field(.dialogue): return L10n.SceneEngineCopy.linesNextUp
        case .field(let field): return field.title
        case .engine(let characterID):
            let character = castInScene.first { $0.uuid == characterID }
            return L10n.SceneEngineCopy.nextUp(character.map(SceneCastNames.display) ?? "")
        }
    }

    /// True once every scored step on the tab is done (and there is one).
    func isComplete(_ tab: SceneDetailTab) -> Bool {
        let tabSteps = steps(on: tab)
        return !tabSteps.isEmpty && tabSteps.allSatisfy(isDone)
    }
}
