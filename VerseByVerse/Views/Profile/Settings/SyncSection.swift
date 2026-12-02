//
//  SyncSection.swift
//  VerseByVerse
//

import SwiftUI

/// Settings' iCloud row: whether the library is syncing, and what to do
/// when it isn't.
struct SyncSection: View {
    private let cloudSync = CloudSyncMonitor.shared

    var body: some View {
        let status = cloudSync.status
        Section {
            LabeledContent {
                Text(status.title)
                    .foregroundStyle(status.needsAttention ? Color.appDestructive : .secondary)
            } label: {
                Label("iCloud Sync", image: "lucide.cloud")
            }
            .accessibilityElement(children: .combine)
        } header: {
            Text("SYNC")
                .font(Font.app(.footnote, weight: .semibold))
        } footer: {
            Group {
                if let message = status.message {
                    Text(message)
                } else if let lastSync = status.lastSync {
                    // Redrawn each minute so "2 minutes ago" stays true.
                    TimelineView(.periodic(from: .now, by: 60)) { _ in
                        Text("Last synced \(lastSync.formatted(.relative(presentation: .named, unitsStyle: .wide))).")
                    }
                }
            }
            .font(.app(.caption2))
        }
    }
}
