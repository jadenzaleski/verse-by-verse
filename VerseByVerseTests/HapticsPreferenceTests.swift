//
//  HapticsPreferenceTests.swift
//  VerseByVerseTests
//

import Foundation
import Testing
@testable import VerseByVerse

/// Pins the Haptics setting: on until someone turns it off, and per device.
@MainActor
struct HapticsPreferenceTests {
    private let suite = "HapticsPreferenceTests"

    @Test func `haptics are on when the setting was never touched`() throws {
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        #expect(HapticsPreference.isEnabled(in: defaults))
    }

    @Test func `turning haptics off, and back on, is honored`() throws {
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        defaults.set(false, forKey: StorageKeys.hapticsEnabled.rawValue)
        #expect(!HapticsPreference.isEnabled(in: defaults))

        defaults.set(true, forKey: StorageKeys.hapticsEnabled.rawValue)
        #expect(HapticsPreference.isEnabled(in: defaults))
    }

    @Test func `haptics stay on this device and are left alone by a reset`() {
        #expect(!StorageKeys.hapticsEnabled.syncsAcrossDevices)
        #expect(StorageKeys.hapticsEnabled.resetValue == nil)
    }
}
