//
//  VerseByVerseApp.swift
//  VerseByVerse
//
//  Created by Jaden Zaleski on 11/22/25.
//

import SwiftData
import SwiftUI
import UIKit
import UserNotifications

@main
struct VerseByVerseApp: App {
    @State private var isReady = false
    @State private var statusText = "Loading…"
    @State private var showCorruptStoreAlert = false
    @Environment(\.scenePhase) private var scenePhase
    private let container = AppModelContainer.make(inMemory: AppFunctions.isRunningTests)
    private let bibleStore = BibleStore.shared
    private let networkMonitor = NetworkMonitor.shared
    private let log = AppLog.category("Init")

    init() {
        log.info("--- Verse By Verse \(AppFunctions.versionString() ?? "") ---")
        log.log("Log level: \(AppLog.minimumLevel)")
        let backImage = UIImage(named: "lucide.chevron.left")
        UINavigationBar.appearance().backIndicatorImage = backImage
        UINavigationBar.appearance().backIndicatorTransitionMaskImage = backImage
        showCorruptStoreAlert = AppModelContainer.didRecoverFromCorruptStore
        AvatarSeeds.ensure()
        // After the seeds: iCloud's values (another device's avatar, say)
        // replace this install's, and the appearance picks them up.
        SettingsSync.shared.start()
        // Early, so the first sync events after the store opens are seen.
        CloudSyncMonitor.shared.start()
        // Must be set before launch finishes so a tapped reminder reaches us.
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                if isReady {
                    ContentView()
                        .transition(.opacity)
                } else {
                    SplashView(statusText: $statusText, isDone: $isReady) {
                        await runStartup()
                    }
                    .transition(.opacity)
                }
            }
            .animation(.easeOut(duration: 0.35), value: isReady)
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    NotificationScheduler.shared.appBecameActive()
                } else {
                    commitPendingChanges()
                    // After the commit, so the schedule reflects what was just saved.
                    NotificationScheduler.shared.refresh()
                }
            }
            .appAppearance()
            .environment(\.font, .app())
            .environment(bibleStore)
            .environment(networkMonitor)
            .alert("Local Data Reset", isPresented: $showCorruptStoreAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Your local data couldn't be read and had to be reset.")
            }
        }
        .modelContainer(container)
    }

    /// Persists unsaved changes (e.g. deletes awaiting a possible undo) so
    /// nothing is lost if the app is suspended and then terminated.
    private func commitPendingChanges() {
        let context = container.mainContext
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            log.error("Failed to commit pending changes: \(error)")
        }
    }

    /// Warms the Bible metadata caches and takes the network monitor's first
    /// reading. The app is local-first: failures here are non-fatal (verse
    /// text simply loads on demand later, and the Home network widget picks
    /// up an offline/unreachable state), so startup is bounded by the
    /// network client's 15s timeout in the worst case.
    private func runStartup() async {
        // Hosted unit tests make their own stores and fakes; skip the live startup.
        guard !AppFunctions.isRunningTests else { return }
        await MainActor.run { statusText = "Fetching Bible data…" }
        NotificationScheduler.shared.configure(context: container.mainContext)
        NotificationScheduler.shared.appBecameActive()
        // Merge records that sync (or offline use on two devices) created twice.
        DuplicateSweeper.shared.start(container: container)
        // Verse text may be stored for at most 14 days. Entries expire lazily
        // when read, so sweep the ones nobody asked for again. Off the main
        // thread and not awaited: startup never waits on the sweep.
        Task { await Cache.shared.purgeExpired() }
        // Register (first launch) or refresh the App Attest session in the
        // background so the first verse fetch already has a token. Not
        // awaited: startup never waits on Apple's attestation service.
        Task { _ = await AppAttestClient.shared.token() }
        async let books: Void = bibleStore.loadBibleData()
        async let translations: Void = bibleStore.loadTranslations()
        async let network: Void = networkMonitor.start()
        _ = await (books, translations, network)
        await MainActor.run { statusText = "Launching…" }
    }
}
