//
//  FreeTierPolicy.swift
//  ScriptStarter
//
//  The free-tier rules in one pure, testable place. `AppModel` feeds it a
//  snapshot of the live `Store`; tests feed it hand-built snapshots.
//

import Foundation

/// What the user has unlocked, read from `Store` at the moment a gate asks.
struct Entitlements: Equatable, Sendable {
    var allAccess: Bool
    var characterFeature: Bool
    var sceneFeature: Bool

    static let free = Entitlements(allAccess: false, characterFeature: false, sceneFeature: false)
    static let allAccess = Entitlements(allAccess: true, characterFeature: false, sceneFeature: false)
}

/// Free tier: 1 screenplay, 1 character, 1 scene, 1 custom beat per act.
/// Moving template beats needs all-access. Feature entitlements (Character /
/// Scene Builder) unlock only their own feature.
enum FreeTierPolicy {
    static let freeScreenplays = 1
    static let freeCharacters = 1
    static let freeScenes = 1
    static let freeCustomBeatsPerAct = 1

    /// The first screenplay (rank 0) is always open; later ones are locked.
    static func isScreenplayLocked(rank: Int, _ entitlements: Entitlements) -> Bool {
        rank >= freeScreenplays && !entitlements.allAccess
    }

    static func canCreateScreenplay(existingCount: Int, _ entitlements: Entitlements) -> Bool {
        entitlements.allAccess || existingCount < freeScreenplays
    }

    static func canAddCharacter(existingCount: Int, _ entitlements: Entitlements) -> Bool {
        let unlocked = entitlements.allAccess || entitlements.characterFeature
        return unlocked || existingCount < freeCharacters
    }

    static func canAddScene(existingCount: Int, _ entitlements: Entitlements) -> Bool {
        let unlocked = entitlements.allAccess || entitlements.sceneFeature
        return unlocked || existingCount < freeScenes
    }

    static func canAddCustomBeat(existingCountInAct: Int, _ entitlements: Entitlements) -> Bool {
        entitlements.allAccess || existingCountInAct < freeCustomBeatsPerAct
    }

    static func canMoveTemplateBeats(_ entitlements: Entitlements) -> Bool {
        entitlements.allAccess
    }
}

extension Store {
    /// Snapshot of the current purchase state (honours the DEBUG Pro override,
    /// since the underlying flags already do).
    var entitlements: Entitlements {
        Entitlements(
            allAccess: allAccessEnabled,
            characterFeature: characterFeatureEnabled,
            sceneFeature: sceneFeatureEnabled
        )
    }
}
