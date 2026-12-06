//
//  SettingsSync.swift
//  VerseByVerse
//

import Foundation

/// The part of `NSUbiquitousKeyValueStore` that ``SettingsSync`` uses, so
/// tests can stand in for iCloud.
protocol CloudKeyValueStore: AnyObject {
    func object(forKey key: String) -> Any?
    func set(_ value: Any?, forKey key: String)
    @discardableResult func synchronize() -> Bool
}

extension NSUbiquitousKeyValueStore: CloudKeyValueStore {}

/// Mirrors the settings marked ``StorageKeys/syncsAcrossDevices`` between
/// `UserDefaults` and iCloud key-value storage, so the name, accent, theme
/// and avatar follow the user to their other devices.
///
/// `UserDefaults` stays the source every view reads (`@AppStorage` keeps
/// working); this only copies values across. iCloud wins: values found there
/// at launch or arriving later overwrite the local ones, and a write made
/// before a new device's first download is discarded by iCloud in favour of
/// what's already stored, so a fresh install can't overwrite the user's
/// settings with its defaults (the avatar seeds it rolled, say).
///
/// Only values this device changed are sent (tracked in `lastSynced`), so a
/// value arriving from iCloud is never echoed back, and an unrelated local
/// change can't send a stale value over a newer one. Removals aren't synced:
/// every setting is written, never deleted.
@MainActor
final class SettingsSync {
    static let shared = SettingsSync()

    private let log = AppLog.category("SettingsSync")
    private let defaults: UserDefaults
    private let cloud: CloudKeyValueStore
    private let onRemoteChange: () -> Void
    private let keys = StorageKeys.allCases.filter(\.syncsAcrossDevices).map(\.rawValue)
    /// Per key, the value last copied either way.
    private var lastSynced: [String: Any] = [:]
    private var observers: [NSObjectProtocol] = []

    init(
        defaults: UserDefaults = .standard,
        cloud: CloudKeyValueStore = NSUbiquitousKeyValueStore.default,
        onRemoteChange: @escaping () -> Void = { AppearanceStore.shared.reload() },
    ) {
        self.defaults = defaults
        self.cloud = cloud
        self.onRemoteChange = onRemoteChange
    }

    /// Reconciles once, then keeps both sides in step. Call at launch.
    func start() {
        guard observers.isEmpty else { return }
        cloud.synchronize()
        reconcile()
        observers.append(NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: cloud, queue: .main,
        ) { [weak self] note in
            let reason = note.userInfo?[NSUbiquitousKeyValueStoreChangeReasonKey] as? Int
            let changed = note.userInfo?[NSUbiquitousKeyValueStoreChangedKeysKey] as? [String]
            MainActor.assumeIsolated { self?.handleExternalChange(reason: reason, keys: changed) }
        })
        observers.append(NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification, object: defaults, queue: .main,
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.sendLocalChanges() }
        })
    }

    /// Handles a change iCloud reports. After a new device's first download,
    /// iCloud has discarded what this device wrote before it, and after an
    /// account switch the new account may hold nothing: both reconcile in
    /// full, so settings iCloud still lacks are sent (again). Anything else
    /// is another device's change: copy it down.
    func handleExternalChange(reason: Int?, keys changedKeys: [String]?) {
        switch reason {
        case NSUbiquitousKeyValueStoreInitialSyncChange, NSUbiquitousKeyValueStoreAccountChange:
            log.info("iCloud settings reset (reason \(reason ?? -1)); reconciling")
            reconcile()
        default:
            applyRemoteChanges(to: changedKeys)
        }
    }

    /// iCloud's values replace local ones; settings iCloud doesn't have yet
    /// are sent up.
    func reconcile() {
        var pulled = false
        for key in keys {
            if let remote = cloud.object(forKey: key) {
                pulled = write(remote, toDefaultsFor: key) || pulled
            } else if let local = defaults.object(forKey: key) {
                cloud.set(local, forKey: key)
                lastSynced[key] = local
            }
        }
        if pulled {
            onRemoteChange()
        }
    }

    /// Copies the changed synced keys from iCloud; `nil` means all of them.
    func applyRemoteChanges(to changedKeys: [String]?) {
        var pulled = false
        for key in changedKeys ?? keys where keys.contains(key) {
            guard let remote = cloud.object(forKey: key) else { continue }
            pulled = write(remote, toDefaultsFor: key) || pulled
        }
        if pulled {
            log.info("Applied settings from iCloud")
            onRemoteChange()
        }
    }

    /// Sends the synced settings this device changed since the last copy.
    func sendLocalChanges() {
        for key in keys {
            guard let local = defaults.object(forKey: key), !Self.same(local, lastSynced[key]) else { continue }
            cloud.set(local, forKey: key)
            lastSynced[key] = local
        }
    }

    /// Puts every synced setting back to its fresh-install value, here and in
    /// iCloud (Delete All Data → reset preferences). The values are written,
    /// not removed: another device ignores a key that disappears from iCloud
    /// (see the note above on removals), and the next launch would send its
    /// old value straight back. Written values reach the other devices like
    /// any other change. Per-device settings are left alone.
    func resetSyncedSettings() {
        for key in StorageKeys.allCases where key.syncsAcrossDevices {
            guard let value = key.resetValue else { continue }
            defaults.set(value, forKey: key.rawValue)
            cloud.set(value, forKey: key.rawValue)
            lastSynced[key.rawValue] = value
        }
        log.info("Reset synced settings")
        onRemoteChange()
    }

    /// Returns whether the local value changed.
    private func write(_ remote: Any, toDefaultsFor key: String) -> Bool {
        lastSynced[key] = remote
        guard !Self.same(remote, defaults.object(forKey: key)) else { return false }
        defaults.set(remote, forKey: key)
        return true
    }

    private static func same(_ lhs: Any?, _ rhs: Any?) -> Bool {
        switch (lhs, rhs) {
        case (nil, nil): true
        case let (lhs?, rhs?): (lhs as AnyObject).isEqual(rhs)
        default: false
        }
    }
}
