//
//  CloudSyncMonitor.swift
//  VerseByVerse
//

import CloudKit
import CoreData
import Foundation

/// Why the last sync didn't finish, in terms the user can act on.
nonisolated enum CloudSyncIssue: Equatable, Sendable {
    case offline
    case storageFull
    case other

    init(_ error: Error?) {
        switch (error as? CKError)?.code {
        case .networkUnavailable, .networkFailure, .serviceUnavailable, .requestRateLimited, .zoneBusy:
            self = .offline
        case .quotaExceeded:
            self = .storageFull
        default:
            self = .other
        }
    }
}

/// What Settings shows about library sync. Pure, so the wording is testable.
nonisolated struct CloudSyncStatus: Equatable, Sendable {
    /// `nil` until the account has been checked.
    var account: CKAccountStatus?
    var isSyncing = false
    var lastSync: Date?
    /// Set by a failed sync, cleared by the next one that succeeds.
    var issue: CloudSyncIssue?

    /// Something the user should fix: full storage, an account needing
    /// attention, or an unexplained failure. Being offline or signed out
    /// isn't one of them.
    var needsAttention: Bool {
        switch account {
        case .available: issue == .storageFull || issue == .other
        case .temporarilyUnavailable: true
        default: false
        }
    }

    /// The row's value.
    var title: String {
        switch account {
        case nil: "Checking…"
        case .available:
            switch issue {
            case .offline: "Waiting"
            case .storageFull: "iCloud Full"
            case .other: "Problem"
            case nil: isSyncing ? "Syncing…" : "On"
            }
        case .noAccount: "Off"
        case .restricted: "Restricted"
        case .temporarilyUnavailable: "Unavailable"
        default: "Unknown"
        }
    }

    /// The explanation under the row; `nil` when ``lastSync`` says it all.
    var message: String? {
        switch account {
        case nil: nil
        case .available:
            switch issue {
            case .offline:
                "Changes are saved on this device and sync when you're back online."
            case .storageFull:
                "Your iCloud storage is full, so changes stay on this device. "
                    + "Free up space in iCloud to sync again."
            case .other:
                "Sync ran into a problem and will try again. Your changes are saved on this device."
            case nil:
                lastSync == nil ? "Your library syncs with your other devices through iCloud." : nil
            }
        case .noAccount:
            "To sync your library across your devices, sign in to iCloud and turn on iCloud "
                + "for Verse by Verse in the Settings app. If you turned it off, your library is "
                + "still in iCloud and comes back when you turn it on again."
        case .restricted:
            "iCloud is restricted on this device, for example by Screen Time or a device "
                + "management profile, so your library can't sync."
        case .temporarilyUnavailable:
            "Your iCloud account needs attention. Open the Settings app to check it. "
                + "Your library syncs again once it's fixed."
        default:
            "Couldn't check your iCloud account. Your library is saved on this device."
        }
    }
}

/// Watches the iCloud account and the library's sync activity for Settings.
///
/// The account comes from CloudKit (rechecked whenever iOS reports it
/// changed); activity from the events `NSPersistentCloudKitContainer`, which
/// SwiftData syncs through, posts as each setup, import and export starts and
/// ends. Nothing is persisted: sync runs at every launch, so the first
/// import or export sets ``CloudSyncStatus/lastSync`` again.
@MainActor
@Observable
final class CloudSyncMonitor {
    static let shared = CloudSyncMonitor()

    private(set) var status = CloudSyncStatus()

    @ObservationIgnored private let log = AppLog.category("CloudSync")
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    /// Events that have started and not yet ended.
    @ObservationIgnored private var inFlight: Set<UUID> = []

    func start() {
        guard observers.isEmpty else { return }
        observers.append(NotificationCenter.default.addObserver(
            forName: NSPersistentCloudKitContainer.eventChangedNotification, object: nil, queue: .main,
        ) { [weak self] note in
            guard let event = note.userInfo?[NSPersistentCloudKitContainer.eventNotificationUserInfoKey]
                as? NSPersistentCloudKitContainer.Event else { return }
            let id = event.identifier, type = event.type, ended = event.endDate, succeeded = event.succeeded
            let error = event.error
            MainActor.assumeIsolated {
                self?.record(id: id, type: type, endedAt: ended, succeeded: succeeded, error: error)
            }
        })
        observers.append(NotificationCenter.default.addObserver(
            forName: .CKAccountChanged, object: nil, queue: .main,
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkAccount() }
        })
        checkAccount()
    }

    /// Folds one sync event into the status.
    func record(
        id: UUID,
        type: NSPersistentCloudKitContainer.EventType,
        endedAt endDate: Date?,
        succeeded: Bool,
        error: Error?,
    ) {
        guard let endDate else {
            inFlight.insert(id)
            status.isSyncing = true
            return
        }
        inFlight.remove(id)
        status.isSyncing = !inFlight.isEmpty
        if succeeded {
            status.issue = nil
            if type == .import || type == .export {
                status.lastSync = endDate
            }
        } else {
            status.issue = CloudSyncIssue(error)
            log.error("iCloud \(String(describing: type)) failed: \(String(describing: error))")
        }
    }

    private func checkAccount() {
        Task {
            let account: CKAccountStatus
            do {
                account = try await CKContainer(identifier: AppModelContainer.cloudKitContainerID).accountStatus()
            } catch {
                log.error("Couldn't check the iCloud account: \(error)")
                account = .couldNotDetermine
            }
            if account != status.account {
                log.info("iCloud account status: \(account.rawValue)")
                status.account = account
            }
        }
    }
}
