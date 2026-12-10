import SwiftUI
import UIKit
import Domain
import DesignSystem

/// When does a field count as done? Not on the first keystroke: progress is
/// scored on `scoredDraft`, which catches up with `draft` when the writer
/// leaves a field (Done, tap out, next field) or pauses typing for
/// `scorePause`. Clearing a field, casting someone or toggling setting-only
/// scores immediately so progress never over-reports.
extension SceneDetailViewModel {

    /// Called on every draft change.
    func noteScoredEdit() {
        let liveMarks = marks(of: draft)
        let scoredMarks = marks(of: scoredDraft)
        let structureChanged = draft.castIDs != scoredDraft.castIDs
            || draft.isSettingOnly != scoredDraft.isSettingOnly
            || engineSwitches(of: draft) != engineSwitches(of: scoredDraft)
            || draft.scriptStage != scoredDraft.scriptStage
        if verdicts(of: draft) != verdicts(of: scoredDraft) {
            // A Yes / No tap is a finished answer — score it right away.
            commitScore(celebrate: true)
        } else if structureChanged || !scoredMarks.isSubset(of: liveMarks) {
            commitScore(celebrate: false)
        } else if liveMarks == scoredMarks {
            scoreTask?.cancel()
            scoreTask = nil
        } else {
            scheduleScoreCommit()
        }
    }

    /// Score the latest draft now — the writer just left a field.
    func commitScore(celebrate: Bool = true) {
        scoreTask?.cancel()
        scoreTask = nil
        let gained = !marks(of: draft).isSubset(of: marks(of: scoredDraft))
        guard gained || scoredDraft != draft else { return }
        if gained && celebrate {
            Haptics.lightImpact()
            withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) { scoredDraft = draft }
        } else {
            scoredDraft = draft
        }
    }

    private func scheduleScoreCommit() {
        scoreTask?.cancel()
        scoreTask = Task { [weak self, scorePause] in
            try? await Task.sleep(for: scorePause)
            guard !Task.isCancelled else { return }
            self?.commitScore()
        }
    }

    /// Everything that can read as "done": each scored step plus each
    /// engine answer (the engine badge counts those one by one).
    private func marks(of scene: Domain.Scene) -> Set<String> {
        let cast = castInScene(of: scene)
        let progress = SceneProgress(scene: scene, heading: heading, castInScene: cast)
        var result = Set(progress.orderedSteps.filter(progress.isDone).map { String(describing: $0) })
        for character in cast {
            let engine = scene.engine(for: character.uuid)
            let answers = [!engine.goal.isBlankText, !engine.conflict.isBlankText, engine.hasOutcome]
            for (index, answered) in answers.enumerated() where answered {
                result.insert("answer.\(character.uuid).\(index)")
            }
        }
        return result
    }

    private func engineSwitches(of scene: Domain.Scene) -> [Bool] {
        castInScene(of: scene).map { scene.engine(for: $0.uuid).isDisabled }
    }

    private func verdicts(of scene: Domain.Scene) -> [OutcomeVerdict?] {
        castInScene(of: scene).map { scene.engine(for: $0.uuid).verdict }
    }
}

extension View {
    /// Runs `action` whenever any text field or text view finishes editing.
    func onEndEditing(_ action: @escaping () -> Void) -> some View {
        let fieldEnded = NotificationCenter.default.publisher(for: UITextField.textDidEndEditingNotification)
        let viewEnded = NotificationCenter.default.publisher(for: UITextView.textDidEndEditingNotification)
        return onReceive(fieldEnded) { _ in action() }
            .onReceive(viewEnded) { _ in action() }
    }
}
