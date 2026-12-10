//
//  SceneDTO.swift
//  FirebaseData
//
//  Persistence shape for a `Scene`. All keys verified against the live
//  `Scene` model — every field name matches its Swift property name.
//
//  The scene-engine fields (goal/conflict/outcome/turn) and `castIDs` were
//  added later; they decode leniently so older saves load as empty.
//

import Foundation

struct SceneDTO: Codable, Sendable {

    let uuid: String
    let header: String
    let title: String
    let sceneNumber: Int
    let sceneDescription: String
    let dialogue: String
    let action: String
    let characters: String
    let howPushesStory: String
    let notes: String
    let goal: String
    let conflict: String
    let outcome: String
    let turnFrom: String
    let turnTo: String
    /// `Character.uuid`s. RTDB drops empty arrays, so a missing key = no cast.
    let castIDs: [String]
    /// `characterEngines/{characterUUID}: {goal, conflict, outcome, disabled}`.
    /// Missing key = no per-character engines yet.
    let characterEngines: [String: SceneEngineDTO]
    /// "No characters in this scene". Missing key (older saves) = false.
    let settingOnly: Bool
    /// What the setting is doing in a setting-only scene. Missing key = "".
    let settingNote: String
    /// Fountain text under the heading (Write tab). Missing key = "".
    let script: String
    /// Write-tab stage the writer marked: "drafted" / "polished".
    /// Missing key or "" = not marked yet.
    let scriptStage: String
    enum CodingKeys: String, CodingKey {
        case uuid             = "uuid"
        case header           = "header"
        case title            = "title"
        case sceneNumber      = "sceneNumber"
        case sceneDescription = "sceneDescription"
        case dialogue         = "dialogue"
        case action           = "action"
        case characters       = "characters"
        case howPushesStory   = "howPushesStory"
        case notes            = "notes"
        case goal             = "goal"
        case conflict         = "conflict"
        case outcome          = "outcome"
        case turnFrom         = "turnFrom"
        case turnTo           = "turnTo"
        case castIDs          = "castIDs"
        case characterEngines = "characterEngines"
        case settingOnly      = "settingOnly"
        case settingNote      = "settingNote"
        case script           = "script"
        case scriptStage      = "scriptStage"
    }

    init(
        uuid: String, header: String, title: String, sceneNumber: Int,
        sceneDescription: String, dialogue: String, action: String,
        characters: String, howPushesStory: String, notes: String,
        goal: String = "", conflict: String = "", outcome: String = "",
        turnFrom: String = "", turnTo: String = "", castIDs: [String] = [],
        characterEngines: [String: SceneEngineDTO] = [:],
        settingOnly: Bool = false,
        settingNote: String = "",
        script: String = "",
        scriptStage: String = ""
    ) {
        self.script = script
        self.scriptStage = scriptStage
        self.characterEngines = characterEngines
        self.settingOnly = settingOnly
        self.settingNote = settingNote
        self.uuid = uuid
        self.header = header
        self.title = title
        self.sceneNumber = sceneNumber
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

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        uuid             = container.lenientString(.uuid)
        header           = container.lenientString(.header)
        title            = container.lenientString(.title)
        sceneNumber      = container.lenientInt(.sceneNumber)
        sceneDescription = container.lenientString(.sceneDescription)
        dialogue         = container.lenientString(.dialogue)
        action           = container.lenientString(.action)
        characters       = container.lenientString(.characters)
        howPushesStory   = container.lenientString(.howPushesStory)
        notes            = container.lenientString(.notes)
        goal             = container.lenientString(.goal)
        conflict         = container.lenientString(.conflict)
        outcome          = container.lenientString(.outcome)
        turnFrom         = container.lenientString(.turnFrom)
        turnTo           = container.lenientString(.turnTo)
        castIDs          = Self.decodeCastIDs(from: container)
        characterEngines = (try? container.decodeIfPresent(
            [String: SceneEngineDTO].self, forKey: .characterEngines
        )) ?? [:]
        settingOnly = ((try? container.decodeIfPresent(Bool.self, forKey: .settingOnly)) ?? nil) ?? false
        settingNote      = container.lenientString(.settingNote)
        script           = container.lenientString(.script)
        scriptStage      = container.lenientString(.scriptStage)
    }

    /// Accepts an array, or the `{index: id}` map RTDB returns for sparse
    /// arrays; ignores anything else instead of failing the whole scene.
    private static func decodeCastIDs(from container: KeyedDecodingContainer<CodingKeys>) -> [String] {
        if let list = try? container.decodeIfPresent([String].self, forKey: .castIDs) {
            return list
        }
        if let map = try? container.decodeIfPresent([String: String].self, forKey: .castIDs) {
            return map.sorted { (Int($0.key) ?? 0) < (Int($1.key) ?? 0) }.map(\.value)
        }
        return []
    }
}

/// One character's engine inside a scene. Never throws: bad fields read empty.
struct SceneEngineDTO: Codable, Sendable {
    let goal: String
    let conflict: String
    /// "yes" / "no" for "Does [name] get it?" (missing = not picked).
    let verdict: String?
    let outcome: String
    /// "Change" for this character (optional; missing = none).
    let change: String
    /// "Lines to Land" for this character (optional; missing = none).
    let lines: String
    let disabled: Bool
    /// Writer tucked the bonus fields away (missing = shown as usual).
    let extrasHidden: Bool

    enum CodingKeys: String, CodingKey {
        case goal, conflict, verdict, outcome, change, lines, disabled, extrasHidden
    }

    init(
        goal: String,
        conflict: String,
        verdict: String? = nil,
        outcome: String,
        change: String = "",
        lines: String = "",
        disabled: Bool,
        extrasHidden: Bool = false
    ) {
        self.goal = goal
        self.conflict = conflict
        self.verdict = verdict
        self.outcome = outcome
        self.change = change
        self.lines = lines
        self.disabled = disabled
        self.extrasHidden = extrasHidden
    }

    init(from decoder: Decoder) throws {
        guard let container = try? decoder.container(keyedBy: CodingKeys.self) else {
            self.init(goal: "", conflict: "", outcome: "", disabled: false)
            return
        }
        let isDisabled = ((try? container.decodeIfPresent(Bool.self, forKey: .disabled)) ?? nil) ?? false
        let verdict = container.lenientString(.verdict)
        let extrasHidden = ((try? container.decodeIfPresent(Bool.self, forKey: .extrasHidden)) ?? nil) ?? false
        self.init(
            goal: container.lenientString(.goal),
            conflict: container.lenientString(.conflict),
            verdict: verdict.isEmpty ? nil : verdict,
            outcome: container.lenientString(.outcome),
            change: container.lenientString(.change),
            lines: container.lenientString(.lines),
            disabled: isDisabled,
            extrasHidden: extrasHidden
        )
    }
}
