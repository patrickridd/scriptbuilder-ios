//
//  SceneCharacterEngine.swift
//  Domain
//
//  Goal → Conflict → Outcome for one cast member in one scene. Every
//  character in a scene gets their own engine; the writer can switch it off
//  for anyone it doesn't fit. Answers are keyed by `Character.uuid` and are
//  kept when a character leaves the scene, so re-adding them restores them.
//

import Foundation

/// The Yes / No answer to "Does [name] get it?". Stored as "yes" / "no".
public enum OutcomeVerdict: String, Hashable, Sendable, Codable, CaseIterable {
    case gotIt = "yes"
    case missesIt = "no"
}

public struct SceneCharacterEngine: Hashable, Sendable, Codable {
    /// What this character wants in the scene.
    public var goal: String
    /// What stands in their way.
    public var conflict: String
    /// "Does [name] get it?" — the Yes / No answer. Nil = not picked yet.
    public var verdict: OutcomeVerdict?
    /// "Why — what happens?": the story behind the verdict.
    public var outcome: String
    /// "Change": how the scene changes this character. Optional — it never
    /// counts toward the "x of 3" answers.
    public var change: String
    /// "Lines to Land": dialogue this character has to say. Optional — it
    /// never counts toward the "x of 3" answers.
    public var lines: String
    /// Switched off by the writer: hidden from progress, Next up and export.
    public var isDisabled: Bool
    /// The writer tucked Change & Lines away with "Hide". Remembered until
    /// they reopen them with the "+ Change & Lines" link. Only applies while
    /// both are empty — written bonus text always shows.
    public var extrasHidden: Bool

    public init(
        goal: String = "",
        conflict: String = "",
        verdict: OutcomeVerdict? = nil,
        outcome: String = "",
        change: String = "",
        lines: String = "",
        isDisabled: Bool = false,
        extrasHidden: Bool = false
    ) {
        self.goal = goal
        self.conflict = conflict
        self.verdict = verdict
        self.outcome = outcome
        self.change = change
        self.lines = lines
        self.isDisabled = isDisabled
        self.extrasHidden = extrasHidden
    }

    private enum CodingKeys: String, CodingKey {
        case goal, conflict, verdict, outcome, change, lines, isDisabled, extrasHidden
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        func text(_ key: CodingKeys) -> String {
            (try? container.decodeIfPresent(String.self, forKey: key)) ?? ""
        }
        goal = text(.goal)
        conflict = text(.conflict)
        verdict = OutcomeVerdict(rawValue: text(.verdict))
        outcome = text(.outcome)
        change = text(.change)
        lines = text(.lines)
        isDisabled = (try? container.decodeIfPresent(Bool.self, forKey: .isDisabled)) ?? false
        extrasHidden = (try? container.decodeIfPresent(Bool.self, forKey: .extrasHidden)) ?? false
    }

    private static func isBlank(_ text: String) -> Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Outcome has two halves: Yes / No and the "why". It counts once both
    /// are in.
    public var hasOutcome: Bool { verdict != nil && !Self.isBlank(outcome) }

    private var answered: [Bool] { [!Self.isBlank(goal), !Self.isBlank(conflict), hasOutcome] }

    /// Nothing written yet, change and lines included (the switch doesn't
    /// count as content).
    public var isEmpty: Bool {
        !answered.contains(true) && Self.isBlank(change) && Self.isBlank(lines)
    }

    /// Has at least one line to land.
    public var hasLines: Bool { !Self.isBlank(lines) }

    /// All three answers filled in.
    public var isComplete: Bool { !answered.contains(false) }

    /// How many of the three answers are filled in.
    public var filledCount: Int { answered.filter { $0 }.count }

    /// Worth persisting: has text, was switched off, or had its bonus
    /// fields hidden.
    public var isMeaningful: Bool { !isEmpty || isDisabled || extrasHidden }
}

public extension Scene {

    /// This character's engine in the scene (blank and switched on by default).
    func engine(for characterID: String) -> SceneCharacterEngine {
        characterEngines[characterID] ?? SceneCharacterEngine()
    }

    /// True while the old scene-wide Goal / Conflict / Outcome still hold text.
    var hasLegacyEngine: Bool {
        ![goal, conflict, outcome].allSatisfy {
            $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    /// Moves the old scene-wide engine onto the first cast member. Nothing is
    /// lost: if that character already has an answer, the old text is
    /// appended beneath it. With nobody cast yet the old answers stay put
    /// until someone is added. Returns true when anything moved.
    @discardableResult
    mutating func adoptLegacyEngine(liveCastIDs: Set<String>? = nil) -> Bool {
        guard hasLegacyEngine else { return false }
        let candidates = castIDs.filter { liveCastIDs?.contains($0) ?? true }
        guard let targetID = candidates.first else { return false }
        var engine = engine(for: targetID)
        engine.goal = Self.merged(engine.goal, goal)
        engine.conflict = Self.merged(engine.conflict, conflict)
        engine.outcome = Self.merged(engine.outcome, outcome)
        characterEngines[targetID] = engine
        goal = ""
        conflict = ""
        outcome = ""
        return true
    }

    private static func merged(_ existing: String, _ legacy: String) -> String {
        let old = legacy.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !old.isEmpty else { return existing }
        let current = existing.trimmingCharacters(in: .whitespacesAndNewlines)
        if current.isEmpty { return legacy }
        if current == old { return existing }
        return existing + "\n\n" + legacy
    }
}
