//
//  GeneralSection.swift
//  VerseByVerse
//

import SwiftData
import SwiftUI

/// Settings: haptics, export the library, clear the Bible text cache and delete all data.
struct GeneralSection: View {
    private let log = AppLog.category("SettingsView")

    @Environment(BibleStore.self) private var bibleStore
    @Environment(\.modelContext) private var modelContext

    @AppStorage(.hapticsEnabled) private var hapticsEnabled = HapticsPreference.defaultValue

    @State private var showConfirmClearCache = false
    /// True from tapping Export My Data until the share sheet is on screen;
    /// drives the spinner on the row.
    @State private var isExporting = false
    @State private var showExportFailed = false

    var body: some View {
        section
            .alert("Export Failed", isPresented: $showExportFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Your data couldn't be prepared. Please try again.")
            }
    }

    private var section: some View {
        Section {
            Toggle(isOn: $hapticsEnabled) {
                Label("Haptics", image: "lucide.vibrate")
            }
            .accessibilityHint("Vibration feedback, such as when you finish a practice session")

            ShareRow(
                "Export My Data",
                image: "lucide.share",
                isBusy: isExporting,
                hint: "Saves your passages, sets and practice history as a JSON file",
                action: exportData,
            )

            Button {
                showConfirmClearCache = true
            } label: {
                Label("Clear Cache", image: "lucide.package")
            }
            .confirmationDialog(
                "Clear Cache",
                isPresented: $showConfirmClearCache,
            ) {
                Button("Clear", role: .destructive) {
                    Task { await bibleStore.clearCache() }
                }
            } message: {
                Text("Are you sure you want to clear the cache?")
            }
            .accessibilityLabel("Clear Cache")

            DeleteDataRow()
        } header: {
            Text("GENERAL")
                .font(Font.app(.footnote, weight: .semibold))
        } footer: {
            Text("""
            Clear Cache removes downloaded Bible text.
            Your passages and practice history are not affected.
            Delete All Data removes your passages, sets and practice history, everywhere. \
            Export My Data first if you want a copy.
            """)
            .font(.app(.caption2))
        }
    }

    /// Snapshots the library on the main actor (the models live there), writes
    /// the JSON file off it, then presents the share sheet. The spinner shows
    /// for the whole stretch, including the share sheet's own start-up.
    private func exportData() async {
        isExporting = true
        log.info("Export: started")
        // Let the spinner render before any heavy work or presentation.
        try? await Task.sleep(for: .milliseconds(50))
        do {
            let export = try DataExport.make(from: modelContext)
            let url = try await Task.detached(priority: .userInitiated) {
                try export.writeTemporaryFile()
            }.value
            log.info("Export: file ready, presenting share sheet")
            ShareSheet.present(url) {
                log.info("Export: share sheet presented")
                isExporting = false
            }
        } catch {
            log.error("Could not prepare the data export: \(error)")
            isExporting = false
            showExportFailed = true
        }
    }
}
