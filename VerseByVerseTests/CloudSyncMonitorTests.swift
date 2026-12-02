//
//  CloudSyncMonitorTests.swift
//  VerseByVerseTests
//

import CloudKit
import CoreData
import Foundation
import Testing
@testable import VerseByVerse

@MainActor
struct CloudSyncMonitorTests {
    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)

    @Test func `an import shows syncing, then when it finished`() {
        let monitor = CloudSyncMonitor()
        let id = UUID()
        monitor.record(id: id, type: .import, endedAt: nil, succeeded: false, error: nil)
        #expect(monitor.status.isSyncing)

        monitor.record(id: id, type: .import, endedAt: start, succeeded: true, error: nil)
        #expect(!monitor.status.isSyncing)
        #expect(monitor.status.lastSync == start)
    }

    @Test func `setup doesn't count as a sync`() {
        let monitor = CloudSyncMonitor()
        monitor.record(id: UUID(), type: .setup, endedAt: start, succeeded: true, error: nil)
        #expect(monitor.status.lastSync == nil)
    }

    @Test func `still syncing while another event is running`() {
        let monitor = CloudSyncMonitor()
        let importID = UUID(), exportID = UUID()
        monitor.record(id: importID, type: .import, endedAt: nil, succeeded: false, error: nil)
        monitor.record(id: exportID, type: .export, endedAt: nil, succeeded: false, error: nil)
        monitor.record(id: importID, type: .import, endedAt: start, succeeded: true, error: nil)
        #expect(monitor.status.isSyncing)
    }

    @Test func `a failure is shown until a sync succeeds`() {
        let monitor = CloudSyncMonitor()
        monitor.record(
            id: UUID(), type: .export, endedAt: start, succeeded: false,
            error: CKError(.quotaExceeded),
        )
        #expect(monitor.status.issue == .storageFull)

        monitor.record(id: UUID(), type: .import, endedAt: start, succeeded: true, error: nil)
        #expect(monitor.status.issue == nil)
    }

    @Test func `errors map to what the user can do`() {
        #expect(CloudSyncIssue(CKError(.networkUnavailable)) == .offline)
        #expect(CloudSyncIssue(CKError(.quotaExceeded)) == .storageFull)
        #expect(CloudSyncIssue(CKError(.internalError)) == .other)
        #expect(CloudSyncIssue(nil) == .other)
    }

    @Test func `wording follows the account and the last sync`() {
        var status = CloudSyncStatus()
        #expect(status.title == "Checking…")

        status.account = .available
        #expect(status.title == "On")
        #expect(status.message != nil)
        status.lastSync = start
        #expect(status.message == nil)

        status.issue = .offline
        #expect(status.title == "Waiting")
        #expect(!status.needsAttention)
        status.issue = .storageFull
        #expect(status.needsAttention)

        status.account = .noAccount
        #expect(status.title == "Off")
        #expect(!status.needsAttention)
        status.account = .temporarilyUnavailable
        #expect(status.needsAttention)
    }
}
