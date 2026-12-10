//
//  Scene.swift
//  Domain
//
//  A single scene within an act.
//
//  Pure value type: identity is the `uuid`, equality/hashing are synthesized.
//  Persistence (RTDB key names, dictionary round-tripping) lives in the
//  Firebase data layer as a DTO — never here.
//

import Foundation

public struct Scene: Identifiable, Hashable, Sendable, Codable {

    public var id: String { uuid }

    public var uuid: String
    /// The slugline ("INT. KITCHEN - NIGHT"). Stays a single string so older
    /// clients keep reading it; `SceneHeading` parses and rebuilds it.
    public var header: String
    public var title: String
    public var sceneNumber: Int

    public var sceneDescription: String
    public var dialogue: String
    public var action: String
    /// Free-text extras who aren't in the cast list ("WAITER", "CROWD").
    public var characters: String
    public var howPushesStory: String
    public var notes: String

    // MARK: Scene engine

    /// What the point-of-view character wants in this scene.
    public var goal: String
    /// What stands in the way.
    public var conflict: String
    /// How the scene ends for the goal (win, loss, twist).
    public var outcome: String
    /// The emotional charge the scene opens on ("Hope").
    public var turnFrom: String
    /// The charge it closes on ("Despair").
    public var turnTo: String

    /// Cast members (`Character.uuid`) who appear in the scene.
    public var castIDs: [String]

    /// Per-character Goal / Conflict / Outcome, keyed by `Character.uuid`.
    /// The scene-wide `goal` / `conflict` / `outcome` above are legacy and
    /// get moved here by `adoptLegacyEngine`.
    public var characterEngines: [String: SceneCharacterEngine]

    /// The writer marked this scene as having no characters (a pure setting
    /// or establishing shot), so the Cast section counts as done. Casting
    /// anyone clears it.
    public var isSettingOnly: Bool
    /// What the setting is doing in a setting-only scene ("The storm rolls
    /// in over the empty harbour…"). Kept if the writer casts someone later.
    public var settingNote: String
    /// The scene's screenplay text in Fountain format, everything *under* the
    /// heading (the heading itself is `header`, shared with the Plan tab).
    public var script: String

    /// The stage the writer marked on the Write tab. `nil` = not marked yet
    /// (the scene is "Drafting" once it has any script).
    public var scriptStage: ScriptStage?

    /// True once anything has been written on the Write tab.
    public var hasScript: Bool {
        !script.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Where the scene sits on the Drafting → Drafted → Polished ladder.
    /// A marked stage only counts while there's script on the page.
    public var writingStatus: SceneWritingStatus {
        guard hasScript else { return .notStarted }
        switch scriptStage {
        case .none: return .drafting
        case .drafted: return .drafted
        case .polished: return .polished
        }
    }

    /// The Write tab counts as done once the writer marks it Drafted (or Polished).
    public var isDrafted: Bool { writingStatus >= .drafted }

    public init(
        uuid: String = UUID().uuidString,
        title: String,
        sceneNumber: Int,
        header: String = "",
        sceneDescription: String = "",
        dialogue: String = "",
        action: String = "",
        characters: String = "",
        howPushesStory: String = "",
        notes: String = "",
        goal: String = "",
        conflict: String = "",
        outcome: String = "",
        turnFrom: String = "",
        turnTo: String = "",
        castIDs: [String] = [],
        characterEngines: [String: SceneCharacterEngine] = [:],
        isSettingOnly: Bool = false,
        settingNote: String = "",
        script: String = "",
        scriptStage: ScriptStage? = nil
    ) {
        self.script = script
        self.scriptStage = scriptStage
        self.characterEngines = characterEngines
        self.isSettingOnly = isSettingOnly
        self.settingNote = settingNote
        self.uuid = uuid
        self.title = title
        self.sceneNumber = sceneNumber
        self.header = header
        self.sceneDescription = sceneDescription
        self.dialogue = dialogue
        self.action = action
        self.characters = characters
        self.howPushesStory = howPushesStory
        self.notes = notes
        self.goal = goal
        self.conflict = conflict
        self.outcome = outcome
        self.turnFrom = turnFrom
        self.turnTo = turnTo
        self.castIDs = castIDs
    }

    private enum CodingKeys: String, CodingKey {
        case uuid, header, title, sceneNumber, sceneDescription, dialogue, action
        case characters, howPushesStory, notes
        case goal, conflict, outcome, turnFrom, turnTo, castIDs, characterEngines
        case isSettingOnly, settingNote, script, scriptStage
    }

    /// Hand-written so scenes saved before a field existed still decode.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        func text(_ key: CodingKeys) -> String {
            (try? container.decodeIfPresent(String.self, forKey: key)) ?? ""
        }
        uuid = (try? container.decodeIfPresent(String.self, forKey: .uuid)) ?? UUID().uuidString
        header = text(.header)
        title = text(.title)
        sceneNumber = (try? container.decodeIfPresent(Int.self, forKey: .sceneNumber)) ?? 1
        sceneDescription = text(.sceneDescription)
        dialogue = text(.dialogue)
        action = text(.action)
        characters = text(.characters)
        howPushesStory = text(.howPushesStory)
        notes = text(.notes)
        goal = text(.goal)
        conflict = text(.conflict)
        outcome = text(.outcome)
        turnFrom = text(.turnFrom)
        turnTo = text(.turnTo)
        castIDs = (try? container.decodeIfPresent([String].self, forKey: .castIDs)) ?? []
        characterEngines = (try? container.decodeIfPresent(
            [String: SceneCharacterEngine].self, forKey: .characterEngines
        )) ?? [:]
        isSettingOnly = ((try? container.decodeIfPresent(Bool.self, forKey: .isSettingOnly)) ?? nil) ?? false
        settingNote = text(.settingNote)
        script = text(.script)
        scriptStage = ScriptStage(rawValue: text(.scriptStage))
    }
}

/// A stage the writer marks by hand on the Write tab.
public enum ScriptStage: String, Sendable, Codable, CaseIterable {
    case drafted
    case polished
}

/// The full writing ladder shown in the app (the first two are derived).
public enum SceneWritingStatus: Int, Sendable, Comparable, CaseIterable {
    case notStarted
    case drafting
    case drafted
    case polished

    public static func < (lhs: SceneWritingStatus, rhs: SceneWritingStatus) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
