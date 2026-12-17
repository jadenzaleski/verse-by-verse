//
//  StorageKeys.swift
//  VerseByVerse
//
//  Created by Jaden Zaleski on 1/28/26.
//

import SwiftUI

enum StorageKeys: String, CaseIterable {
    /// Set once the welcome sheet has been dismissed.
    case hasSeenWelcome
    case lastUsedTranslation
    case displayName
    case fumsDeviceId
    case memorySort
    case setSort
    case sortReversed
    case filterDueOnly
    case filterTestament
    case dailyReminderEnabled
    /// Minutes after midnight, local time.
    case dailyReminderMinutes
    case streakReminderEnabled
    case dueBadgeEnabled
    /// Whether the app plays haptics. On unless turned off; see ``HapticsPreference``.
    case hapticsEnabled
    /// `AccentChoice.rawValue`: a preset name or `#RRGGBB`.
    case accentColor
    /// `AppTheme.rawValue`: system, light or dark.
    case theme
    /// `MeshTheme.rawValue` for the profile avatar.
    case avatarTheme
    /// Random per install (`AvatarSeeds`); together they shape the avatar mesh.
    case avatarPositionSeed
    case avatarColorSeed

    /// Whether ``SettingsSync`` mirrors this setting to the user's other
    /// devices. A switch, so every new key has to decide.
    var syncsAcrossDevices: Bool {
        switch self {
        case .hasSeenWelcome, .lastUsedTranslation, .displayName,
             .accentColor, .theme, .avatarTheme, .avatarPositionSeed, .avatarColorSeed:
            true
        // Per device: a reporting ID, how this screen is sorted, reminders,
        // whose permission is granted per device, and haptics, which depend on
        // the hardware in hand.
        case .fumsDeviceId, .memorySort, .setSort, .sortReversed, .filterDueOnly, .filterTestament,
             .dailyReminderEnabled, .dailyReminderMinutes, .streakReminderEnabled, .dueBadgeEnabled,
             .hapticsEnabled:
            false
        }
    }

    /// What Delete All Data's "reset preferences" writes for a synced setting
    /// (``SettingsSync/resetSyncedSettings()``); `nil` for per-device ones,
    /// which a reset leaves alone. A switch, so every new key has to decide.
    /// The avatar seeds are re-rolled, so this isn't the same value each call.
    var resetValue: Any? {
        switch self {
        case .hasSeenWelcome: false
        case .lastUsedTranslation: "KJV"
        case .displayName: ""
        case .accentColor: AccentChoice.default.rawValue
        case .theme: AppTheme.system.rawValue
        case .avatarTheme: MeshTheme.ocean.rawValue
        case .avatarPositionSeed, .avatarColorSeed: AvatarSeeds.randomSeed()
        case .fumsDeviceId, .memorySort, .setSort, .sortReversed, .filterDueOnly, .filterTestament,
             .dailyReminderEnabled, .dailyReminderMinutes, .streakReminderEnabled, .dueBadgeEnabled,
             .hapticsEnabled:
            nil
        }
    }
}

extension AppStorage {
    // MARK: - String Support

    init(wrappedValue: Value, _ key: StorageKeys) where Value == String {
        self.init(wrappedValue: wrappedValue, key.rawValue)
    }

    init(_ key: StorageKeys) where Value == String? {
        self.init(key.rawValue)
    }

    // MARK: - Bool Support

    init(wrappedValue: Value, _ key: StorageKeys) where Value == Bool {
        self.init(wrappedValue: wrappedValue, key.rawValue)
    }

    init(_ key: StorageKeys) where Value == Bool? {
        self.init(key.rawValue)
    }

    // MARK: - RawRepresentable (String) Support

    init(wrappedValue: Value, _ key: StorageKeys) where Value: RawRepresentable, Value.RawValue == String {
        self.init(wrappedValue: wrappedValue, key.rawValue)
    }

    // MARK: - Int Support

    init(wrappedValue: Value, _ key: StorageKeys) where Value == Int {
        self.init(wrappedValue: wrappedValue, key.rawValue)
    }

    init(_ key: StorageKeys) where Value == Int? {
        self.init(key.rawValue)
    }
}
