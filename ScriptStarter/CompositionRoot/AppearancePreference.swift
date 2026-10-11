//
//  AppearancePreference.swift
//  ScriptStarter
//
//  Light/dark preference: conversions between the persisted `InterfaceStyle`,
//  the Profile picker's `ProfileInterfaceStyle` and SwiftUI's `ColorScheme`,
//  plus reading/writing it in `UserDefaults`. Pure, so it's unit-tested.
//

import DesignSystem
import FeatureProfile
import SwiftUI

enum AppearancePreference {

    /// nil hands control back to the system.
    static func colorScheme(for style: InterfaceStyle) -> ColorScheme? {
        switch style {
        case .defaultSelected: return nil
        case .lightModeSelected: return .light
        case .darkModeSelected: return .dark
        }
    }

    static func interfaceStyle(for profileStyle: ProfileInterfaceStyle) -> InterfaceStyle {
        switch profileStyle {
        case .system: return .defaultSelected
        case .light: return .lightModeSelected
        case .dark: return .darkModeSelected
        }
    }

    static func profileStyle(for style: InterfaceStyle) -> ProfileInterfaceStyle {
        switch style {
        case .defaultSelected: return .system
        case .lightModeSelected: return .light
        case .darkModeSelected: return .dark
        }
    }

    /// Unknown or missing values fall back to System.
    static func load(from defaults: UserDefaults) -> InterfaceStyle {
        let raw = defaults.integer(forKey: InterfaceStyle.userDefaultsKey)
        return InterfaceStyle(rawValue: raw) ?? .defaultSelected
    }

    static func save(_ style: InterfaceStyle, to defaults: UserDefaults) {
        defaults.set(style.rawValue, forKey: InterfaceStyle.userDefaultsKey)
    }
}
