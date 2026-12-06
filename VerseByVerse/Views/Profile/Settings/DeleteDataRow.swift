//
//  DeleteDataRow.swift
//  VerseByVerse
//

import SwiftData
import SwiftUI

/// The last row of Settings → General: delete everything the app keeps, with
/// the option to put the synced preferences (name, accent, theme, avatar) back
/// to their defaults too.
struct DeleteDataRow: View {
    private let log = AppLog.category("DeleteData")

    @Environment(BibleStore.self) private var bibleStore
    @Environment(\.modelContext) private var modelContext

    @State private var showConfirm = false
    @State private var isDeleting = false
    @State private var showFailed = false

    var body: some View {
        Button {
            showConfirm = true
        } label: {
            HStack {
                Label("Delete All Data", image: "lucide.trash")
                Spacer()
                if isDeleting {
                    ProgressView()
                        .accessibilityLabel("Deleting")
                }
            }
        }
        .disabled(isDeleting)
        .confirmationDialog("Delete All Data", isPresented: $showConfirm) {
            Button("Delete All Data", role: .destructive) {
                Task { await deleteAll(resettingPreferences: false) }
            }
            Button("Delete All Data & Reset Preferences", role: .destructive) {
                Task { await deleteAll(resettingPreferences: true) }
            }
        } message: {
            Text("""
            This permanently deletes your passages, sets and practice history, \
            everywhere. Resetting your preferences restores the app to its initial state. \
            This can not be undone.
            """)
        }
        .alert("Couldn't Delete Your Data", isPresented: $showFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Something went wrong, and some of your data may remain. Please try again.")
        }
    }

    /// The deletes run on the main actor (the models live there) and are
    /// saved before the cache is cleared and the reminders are re-planned
    /// against the now-empty library.
    private func deleteAll(resettingPreferences: Bool) async {
        isDeleting = true
        defer { isDeleting = false }
        log.info("Delete all data: started (reset preferences: \(resettingPreferences))")
        do {
            try LibraryReset.deleteEverything(in: modelContext)
            if resettingPreferences {
                SettingsSync.shared.resetSyncedSettings()
            }
            await bibleStore.clearCache()
            NotificationScheduler.shared.refresh()
            log.info("Delete all data: finished")
        } catch {
            log.error("Delete all data failed: \(error)")
            showFailed = true
        }
    }
}

#Preview {
    NavigationStack {
        List {
            DeleteDataRow()
        }
    }
    .environment(BibleStore.shared)
    .environment(\.font, .app())
    .modelContainer(PreviewData.container)
}
