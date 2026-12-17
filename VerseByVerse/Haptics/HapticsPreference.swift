//
//  HapticsPreference.swift
//  VerseByVerse
//

import Foundation

/// The Haptics setting (``StorageKeys/hapticsEnabled``), for code that can't hold
/// an `@AppStorage`. On unless turned off, so an unset key means on; the
/// Settings switch uses ``defaultValue`` too.
enum HapticsPreference {
    static let defaultValue = true

    static func isEnabled(in defaults: UserDefaults = .standard) -> Bool {
        defaults.object(forKey: StorageKeys.hapticsEnabled.rawValue) as? Bool ?? defaultValue
    }
}
