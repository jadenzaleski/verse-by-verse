//
//  ContentView.swift
//  VerseByVerse
//
//  Created by Jaden Zaleski on 11/22/25.
//

import SwiftData
import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0
    @AppStorage(.hasSeenWelcome) private var hasSeenWelcome = false
    @State private var showWelcome = false

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                HomeView(onOpenMemory: { selectedTab = 1 })
            }
            .tabItem {
                Label("Home", image: "lucide.house")
            }
            .tag(0)

            NavigationStack {
                MemoryView()
            }
            .tabItem {
                Label("Memory", image: "lucide.brain")
            }
            .tag(1)

            NavigationStack {
                ProfileView()
            }
            .tabItem {
                Label("Profile", image: "lucide.user")
            }
            .tag(2)
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .supportsShakeToUndo()
        .onAppear {
            showWelcome = !hasSeenWelcome
        }
        // Swiping it away counts as seen too: it's a welcome, not a gate.
        .sheet(isPresented: $showWelcome, onDismiss: markWelcomeSeen) {
            WelcomeView()
        }
    }

    private func markWelcomeSeen() {
        hasSeenWelcome = true
    }
}

#Preview {
    ContentView()
        .modelContainer(PreviewData.container)
        .environment(\.font, .app())
        .environment(BibleStore.shared)
        .environment(NetworkMonitor.shared)
}
