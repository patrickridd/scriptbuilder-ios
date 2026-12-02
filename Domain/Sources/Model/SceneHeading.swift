//
//  SceneHeading.swift
//  Domain
//
//  Structured view of a scene's slugline: "INT. KITCHEN - NIGHT" →
//  setting `.interior`, location "KITCHEN", time "NIGHT". The scene still
//  persists the single `header` string, so this type is a lossless lens:
//  parse what's stored, rebuild it when a part changes.
//

import Foundation

public struct SceneHeading: Hashable, Sendable {

    public enum Setting: String, CaseIterable, Sendable, Identifiable {
        case interior = "INT."
        case exterior = "EXT."
        case interiorExterior = "INT./EXT."

        public var id: String { rawValue }
    }

    public var setting: Setting?
    public var location: String
    public var time: String

    /// Common time-of-day values offered as one-tap suggestions.
    public static let suggestedTimes = [
        "DAY", "NIGHT", "MORNING", "EVENING", "DAWN", "DUSK",
        "CONTINUOUS", "LATER", "MOMENTS LATER"
    ]

    public init(setting: Setting? = nil, location: String = "", time: String = "") {
        self.setting = setting
        self.location = location
        self.time = time
    }

    /// Parses a stored slugline. Anything that doesn't fit the pattern lands
    /// in `location` untouched, so free-form headings are never lost.
    public init(parsing header: String) {
        var rest = header.trimmingCharacters(in: .whitespacesAndNewlines)
        setting = nil
        let prefixes: [(String, Setting)] = [
            ("INT./EXT.", .interiorExterior), ("INT/EXT", .interiorExterior),
            ("EXT./INT.", .interiorExterior), ("I/E.", .interiorExterior), ("I/E", .interiorExterior),
            ("INT.", .interior), ("INT ", .interior),
            ("EXT.", .exterior), ("EXT ", .exterior)
        ]
        for (prefix, value) in prefixes where rest.uppercased().hasPrefix(prefix) {
            setting = value
            rest = String(rest.dropFirst(prefix.count)).trimmingCharacters(in: .whitespaces)
            break
        }
        let separators = [" - ", " – ", " — "]
        let splitRange = separators
            .compactMap { rest.range(of: $0, options: .backwards) }
            .max { $0.lowerBound < $1.lowerBound }
        if let splitRange {
            location = String(rest[..<splitRange.lowerBound]).trimmingCharacters(in: .whitespaces)
            time = String(rest[splitRange.upperBound...]).trimmingCharacters(in: .whitespaces)
        } else {
            location = rest
            time = ""
        }
    }

    /// The slugline as it appears on the page.
    public var formatted: String {
        let trimmedLocation = location.trimmingCharacters(in: .whitespaces)
        let trimmedTime = time.trimmingCharacters(in: .whitespaces)
        var parts: [String] = []
        if let setting { parts.append(setting.rawValue) }
        if !trimmedLocation.isEmpty { parts.append(trimmedLocation) }
        var line = parts.joined(separator: " ")
        if !trimmedTime.isEmpty {
            line += line.isEmpty ? trimmedTime : " - \(trimmedTime)"
        }
        return line
    }

    public var isEmpty: Bool { formatted.isEmpty }
}

public extension Scene {
    /// Read/write structured access to `header`.
    var heading: SceneHeading {
        get { SceneHeading(parsing: header) }
        set { header = newValue.formatted }
    }
}
