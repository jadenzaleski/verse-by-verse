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
    /// `AccentChoice.rawValue`: a preset name or `#RRGGBB`.
    case accentColor
    /// `AppTheme.rawValue`: system, light or dark.
    case theme
    /// `MeshTheme.rawValue` for the profile avatar.
    case avatarTheme
    /// Random per install (`AvatarSeeds`); together they shape the avatar mesh.
    case avatarPositionSeed
    case avatarColorSeed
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
