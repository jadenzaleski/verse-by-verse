//
//  SettingsView.swift
//  VerseByVerse
//
//  Created by Jaden Zaleski on 11/27/25.
//

import SwiftData
import SwiftUI

/// The Settings screen. Each section is its own view in this folder, with
/// its own state and alerts.
struct SettingsView: View {
    var body: some View {
        List {
            ProfileSection()
            SyncSection()
            GeneralSection()
            NotificationsSection()
            SupportSection()
            AboutSection()

            #if DEBUG || BETA
                developerSection
            #endif // DEBUG || BETA
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Developer

    #if DEBUG || BETA
        private var developerSection: some View {
            Section {
                NavigationLink {
                    DeveloperView()
                } label: {
                    Label("Developer", image: "lucide.engine")
                }
            }
        }
    #endif // DEBUG || BETA
}

#Preview {
    NavigationStack {
        SettingsView()
            .environment(BibleStore.shared)
            .environment(\.font, .app())
    }
    .modelContainer(PreviewData.container)
}
