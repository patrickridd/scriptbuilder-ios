//
//  FreeTierPolicyTests.swift
//  ScriptStarterTests
//
//  Pins the free-tier limits the composition root hands to every gate:
//  screenplays, characters, scenes, custom beats and beat moves.
//

import Testing
@testable import ScriptStarter

@Suite("Free-tier policy")
struct FreeTierPolicyTests {

    private let characterOnly = Entitlements(allAccess: false, characterFeature: true, sceneFeature: false)
    private let sceneOnly = Entitlements(allAccess: false, characterFeature: false, sceneFeature: true)

    // MARK: - Screenplays

    @Test("First screenplay is always open, later ones lock on the free tier")
    func screenplayLocking() {
        #expect(!FreeTierPolicy.isScreenplayLocked(rank: 0, .free))
        #expect(FreeTierPolicy.isScreenplayLocked(rank: 1, .free))
        #expect(FreeTierPolicy.isScreenplayLocked(rank: 5, .free))
    }

    @Test("All-access unlocks every screenplay", arguments: [0, 1, 2, 50])
    func allAccessOpensEveryScreenplay(rank: Int) {
        #expect(!FreeTierPolicy.isScreenplayLocked(rank: rank, .allAccess))
    }

    @Test("Feature entitlements don't unlock extra screenplays")
    func featureEntitlementsKeepScreenplaysLocked() {
        #expect(FreeTierPolicy.isScreenplayLocked(rank: 1, characterOnly))
        #expect(FreeTierPolicy.isScreenplayLocked(rank: 1, sceneOnly))
    }

    @Test("Free users can create only their first screenplay")
    func screenplayCreation() {
        #expect(FreeTierPolicy.canCreateScreenplay(existingCount: 0, .free))
        #expect(!FreeTierPolicy.canCreateScreenplay(existingCount: 1, .free))
        #expect(FreeTierPolicy.canCreateScreenplay(existingCount: 10, .allAccess))
    }

    // MARK: - Characters & scenes

    @Test("One free character; Character Builder or all-access unlocks more")
    func characterLimit() {
        #expect(FreeTierPolicy.canAddCharacter(existingCount: 0, .free))
        #expect(!FreeTierPolicy.canAddCharacter(existingCount: 1, .free))
        #expect(FreeTierPolicy.canAddCharacter(existingCount: 8, characterOnly))
        #expect(FreeTierPolicy.canAddCharacter(existingCount: 8, .allAccess))
        #expect(!FreeTierPolicy.canAddCharacter(existingCount: 1, sceneOnly))
    }

    @Test("One free scene; Scene Builder or all-access unlocks more")
    func sceneLimit() {
        #expect(FreeTierPolicy.canAddScene(existingCount: 0, .free))
        #expect(!FreeTierPolicy.canAddScene(existingCount: 1, .free))
        #expect(FreeTierPolicy.canAddScene(existingCount: 8, sceneOnly))
        #expect(FreeTierPolicy.canAddScene(existingCount: 8, .allAccess))
        #expect(!FreeTierPolicy.canAddScene(existingCount: 1, characterOnly))
    }

    // MARK: - Outline structure

    @Test("One free custom beat per act; only all-access unlocks more")
    func customBeatLimit() {
        #expect(FreeTierPolicy.canAddCustomBeat(existingCountInAct: 0, .free))
        #expect(!FreeTierPolicy.canAddCustomBeat(existingCountInAct: 1, .free))
        #expect(!FreeTierPolicy.canAddCustomBeat(existingCountInAct: 1, characterOnly))
        #expect(!FreeTierPolicy.canAddCustomBeat(existingCountInAct: 1, sceneOnly))
        #expect(FreeTierPolicy.canAddCustomBeat(existingCountInAct: 6, .allAccess))
    }

    @Test("Moving template beats needs all-access")
    func templateBeatMoves() {
        #expect(!FreeTierPolicy.canMoveTemplateBeats(.free))
        #expect(!FreeTierPolicy.canMoveTemplateBeats(characterOnly))
        #expect(!FreeTierPolicy.canMoveTemplateBeats(sceneOnly))
        #expect(FreeTierPolicy.canMoveTemplateBeats(.allAccess))
    }
}
