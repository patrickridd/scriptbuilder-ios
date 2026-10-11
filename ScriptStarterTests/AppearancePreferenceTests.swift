//
//  AppearancePreferenceTests.swift
//  ScriptStarterTests
//
//  The light/dark choice must survive the trip Profile picker → UserDefaults
//  → SwiftUI, and a bad stored value must fall back to System.
//

import DesignSystem
import FeatureProfile
import Foundation
import SwiftUI
import Testing
@testable import ScriptStarter

@Suite("Appearance preference")
struct AppearancePreferenceTests {

    /// A throwaway defaults domain so tests never touch the real setting.
    private func makeDefaults() throws -> UserDefaults {
        let suiteName = "AppearancePreferenceTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }

    @Test("System hands control back; light and dark are forced")
    func colorSchemeMapping() {
        #expect(AppearancePreference.colorScheme(for: .defaultSelected) == nil)
        #expect(AppearancePreference.colorScheme(for: .lightModeSelected) == .light)
        #expect(AppearancePreference.colorScheme(for: .darkModeSelected) == .dark)
    }

    @Test("Profile picker choices round-trip", arguments: ProfileInterfaceStyle.allCases)
    func profileRoundTrip(profileStyle: ProfileInterfaceStyle) {
        let stored = AppearancePreference.interfaceStyle(for: profileStyle)
        #expect(AppearancePreference.profileStyle(for: stored) == profileStyle)
    }

    @Test("Nothing saved yet means System")
    func defaultsToSystem() throws {
        let defaults = try makeDefaults()
        #expect(AppearancePreference.load(from: defaults) == .defaultSelected)
    }

    @Test("Saved choice loads back")
    func saveThenLoad() throws {
        let defaults = try makeDefaults()
        AppearancePreference.save(.darkModeSelected, to: defaults)
        #expect(AppearancePreference.load(from: defaults) == .darkModeSelected)

        AppearancePreference.save(.lightModeSelected, to: defaults)
        #expect(AppearancePreference.load(from: defaults) == .lightModeSelected)
    }

    @Test("An unknown stored value falls back to System")
    func unknownValueFallsBack() throws {
        let defaults = try makeDefaults()
        defaults.set(99, forKey: InterfaceStyle.userDefaultsKey)
        #expect(AppearancePreference.load(from: defaults) == .defaultSelected)
    }

    @Test("Stays compatible with values written by older versions")
    func legacyRawValues() throws {
        let defaults = try makeDefaults()
        defaults.set(2, forKey: InterfaceStyle.userDefaultsKey)
        #expect(AppearancePreference.load(from: defaults) == .darkModeSelected)
    }
}
