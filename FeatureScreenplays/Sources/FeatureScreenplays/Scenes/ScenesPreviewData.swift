//
//  ScenesPreviewData.swift
//  FeatureScreenplays
//
//  Sample scenes shared by the Xcode previews for `ScenesListView` and
//  `SceneDetailView`. Debug-only: never compiled into a release build.
//

#if DEBUG
import Foundation
import Domain

enum ScenesPreviewData {

    static let screenplayID = "preview-screenplay"

    // MARK: Cast

    static let mara = Character(uuid: "char-mara", name: "Mara Vance", role: "Protagonist")
    static let dev = Character(uuid: "char-dev", name: "Dev Okafor", role: "Second Lead")
    static let ines = Character(uuid: "char-ines", name: "Inès Laurent", role: "Antagonist")
    static let theo = Character(uuid: "char-theo", name: "Theo", role: "Recurring")

    static let cast: [Character] = [mara, dev, ines, theo]

    // MARK: Scenes

    static let act1: [Domain.Scene] = [
        Domain.Scene(
            uuid: "prev-1",
            title: "Cold Open",
            sceneNumber: 1,
            header: "EXT. RAIN-SLICKED ROOFTOP — NIGHT",
            sceneDescription: "Mara watches the city she is about to leave behind.",
            dialogue: "MARA\nOne last look. Then we go.",
            action: "She pockets the drive and steps off the ledge onto the fire escape.",
            characters: "SECURITY GUARD",
            howPushesStory: "Establishes the stakes and the ticking clock.",
            notes: "Consider opening on the reflection in a puddle.",
            castIDs: [mara.uuid, dev.uuid],
            characterEngines: [
                mara.uuid: SceneCharacterEngine(
                    goal: "Get the drive off the roof before the guard's sweep.",
                    conflict: "Dev is late and the fire escape is rusted through.",
                    outcome: "She makes it — but drops her burner phone on the roof."
                ),
                dev.uuid: SceneCharacterEngine(
                    goal: "Prove to Mara he can still be trusted with a job."
                )
            ]
        ),
        Domain.Scene(
            uuid: "prev-2",
            title: "The Offer",
            sceneNumber: 2,
            header: "INT. NOODLE BAR — CONTINUOUS",
            sceneDescription: "Dev pitches the job Mara swore she'd never take.",
            characters: "WAITER",
            castIDs: [mara.uuid, dev.uuid, theo.uuid],
            characterEngines: [
                mara.uuid: SceneCharacterEngine(
                    goal: "Walk away without hearing the details.",
                    conflict: "Dev knows exactly which debt to mention."
                ),
                dev.uuid: SceneCharacterEngine(
                    goal: "Get Mara to say yes before the noodles arrive.",
                    conflict: "She's already paid the bill.",
                    outcome: "She says yes — on her terms."
                ),
                theo.uuid: SceneCharacterEngine(isDisabled: true)
            ]
        )
    ]

    static let act2: [Domain.Scene] = [
        Domain.Scene(
            uuid: "prev-3",
            title: "Crossing the Line",
            sceneNumber: 3,
            header: "INT. ARCHIVE VAULT — NIGHT",
            sceneDescription: "The heist goes sideways when the lights come back on."
        )
    ]

    static let act3: [Domain.Scene] = []

    /// Saved before per-character engines: the scene-wide answers wait
    /// here until someone is cast.
    static let legacyEngineScene = Domain.Scene(
        uuid: "prev-legacy",
        title: "The Handoff",
        sceneNumber: 4,
        header: "EXT. TRAIN PLATFORM — DAWN",
        goal: "Swap the drive without the tail noticing.",
        conflict: "The train is early.",
        outcome: "The swap happens — with the wrong bag."
    )

    @MainActor
    static func viewModel() -> ScenesViewModel {
        let viewModel = ScenesViewModel(
            screenplayID: screenplayID,
            act1: act1,
            act2: act2,
            act3: act3,
            repository: MockScreenplayRepository(seedSamples: false)
        )
        viewModel.castProvider = { cast }
        return viewModel
    }
}
#endif
