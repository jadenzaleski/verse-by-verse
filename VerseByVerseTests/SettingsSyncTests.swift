//
//  SettingsSyncTests.swift
//  VerseByVerseTests
//

import Foundation
import Testing
@testable import VerseByVerse

/// iCloud key-value storage, in memory.
private final class FakeCloudStore: CloudKeyValueStore {
    var values: [String: Any] = [:]
    var writes: [String] = []

    func object(forKey key: String) -> Any? {
        values[key]
    }

    func set(_ value: Any?, forKey key: String) {
        values[key] = value
        writes.append(key)
    }

    func synchronize() -> Bool {
        true
    }
}

@MainActor
struct SettingsSyncTests {
    private let suite = "SettingsSyncTests.\(UUID().uuidString)"
    private let cloud = FakeCloudStore()

    private func makeSync(_ defaults: UserDefaults, onRemoteChange: @escaping () -> Void = {}) -> SettingsSync {
        SettingsSync(defaults: defaults, cloud: cloud, onRemoteChange: onRemoteChange)
    }

    private func key(_ key: StorageKeys) -> String {
        key.rawValue
    }

    @Test func `iCloud's values replace this device's at launch`() throws {
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(111, forKey: key(.avatarColorSeed))
        cloud.values[key(.avatarColorSeed)] = 222
        var reloaded = false

        makeSync(defaults) { reloaded = true }.reconcile()
        #expect(defaults.integer(forKey: key(.avatarColorSeed)) == 222)
        #expect(reloaded)
        #expect(cloud.writes.isEmpty)
    }

    @Test func `settings iCloud lacks are sent up`() throws {
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set("Jaden", forKey: key(.displayName))

        makeSync(defaults).reconcile()
        #expect(cloud.values[key(.displayName)] as? String == "Jaden")
    }

    @Test func `a local change is sent, once`() throws {
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let sync = makeSync(defaults)
        sync.reconcile()

        defaults.set("dark", forKey: key(.theme))
        sync.sendLocalChanges()
        sync.sendLocalChanges()
        #expect(cloud.values[key(.theme)] as? String == "dark")
        #expect(cloud.writes == [key(.theme)])
    }

    @Test func `a remote change is applied and not echoed back`() throws {
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var reloads = 0
        let sync = makeSync(defaults) { reloads += 1 }
        sync.reconcile()

        cloud.values[key(.accentColor)] = "Pink"
        sync.applyRemoteChanges(to: [key(.accentColor)])
        sync.sendLocalChanges()
        #expect(defaults.string(forKey: key(.accentColor)) == "Pink")
        #expect(reloads == 1)
        #expect(cloud.writes.isEmpty)
    }

    @Test func `an unrelated local change doesn't resend a value`() throws {
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set("Old", forKey: key(.displayName))
        let sync = makeSync(defaults)
        sync.reconcile()
        cloud.writes = []

        // Another device renamed; this one hasn't applied it yet.
        cloud.values[key(.displayName)] = "New"
        defaults.set(true, forKey: key(.sortReversed))
        sync.sendLocalChanges()
        #expect(cloud.values[key(.displayName)] as? String == "New")
        #expect(cloud.writes.isEmpty)
    }

    @Test func `device-only settings never sync`() throws {
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(true, forKey: key(.dailyReminderEnabled))
        defaults.set("abc", forKey: key(.fumsDeviceId))
        cloud.values[key(.memorySort)] = "name"
        let sync = makeSync(defaults)

        sync.reconcile()
        sync.sendLocalChanges()
        sync.applyRemoteChanges(to: [key(.memorySort)])
        #expect(cloud.writes.isEmpty)
        #expect(defaults.object(forKey: key(.memorySort)) == nil)
    }

    @Test func `settings iCloud discarded before the first download are sent again`() throws {
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set("Jaden", forKey: key(.displayName))
        defaults.set(111, forKey: key(.avatarColorSeed))
        var reloads = 0
        let sync = makeSync(defaults) { reloads += 1 }
        sync.reconcile()

        // The download replaces this device's early writes with what iCloud
        // holds: another device's seed, and no name.
        cloud.values = [key(.avatarColorSeed): 222]
        sync.handleExternalChange(reason: NSUbiquitousKeyValueStoreInitialSyncChange, keys: nil)
        #expect(defaults.integer(forKey: key(.avatarColorSeed)) == 222)
        #expect(cloud.values[key(.displayName)] as? String == "Jaden")
        #expect(reloads == 1)
    }

    @Test func `a new account gets this device's settings`() throws {
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set("dark", forKey: key(.theme))
        let sync = makeSync(defaults)
        sync.reconcile()

        cloud.values = [:]
        sync.handleExternalChange(reason: NSUbiquitousKeyValueStoreAccountChange, keys: nil)
        #expect(cloud.values[key(.theme)] as? String == "dark")
    }
}
