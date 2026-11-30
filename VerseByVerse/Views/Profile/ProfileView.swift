//
//  ProfileView.swift
//  VerseByVerse
//
//  Created by Jaden Zaleski on 11/25/25.
//

import SwiftData
import SwiftUI

struct ProfileView: View {
    private let log = AppLog.category("ProfileView")
    @AppStorage(.displayName) private var displayName = ""
    @Query private var passages: [Passage]
    @Query private var sessions: [PracticeSession]
    @State private var showSettings = false
    @Namespace private var namespace

    private var sinceDate: String? {
        let earliest = passages.map(\.createdAt).min()
        return earliest.map { "Memorizing since \($0.formatted(date: .long, time: .omitted))" }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.lg) {
                avatar

                if let sinceDate {
                    Text(sinceDate)
                        .font(.app(.footnote))
                        .foregroundStyle(.secondary)
                }

                lifetimeStats

                WeeklySessionsChart(sessions: sessions)
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: AppRadius.lg))
            }
            .padding(.horizontal)
        }
        .navigationTitle(displayName.isEmpty ? "Your Profile" : displayName)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showSettings = true
                } label: {
                    Image("lucide.settings")
                }
                .accessibilityLabel("Settings")
                .matchedTransitionSource(id: "settings", in: namespace)
            }
        }
        .toolbarTitleDisplayMode(.large)
        .sheet(isPresented: $showSettings) {
            NavigationStack {
                SettingsView()
            }
            .navigationTransition(.zoom(sourceID: "settings", in: namespace))
        }
    }

    // MARK: - Avatar

    /// Tapping the avatar opens the same picker as Settings → Avatar.
    private var avatar: some View {
        NavigationLink {
            AvatarPickerView()
        } label: {
            AvatarView()
                .glassEffect(.regular, in: Circle())
                .shadow(color: .black.opacity(0.35), radius: 6, x: 2, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Avatar")
        .accessibilityHint("Choose your avatar's colors")
    }

    // MARK: - Lifetime stats

    @ViewBuilder
    private var lifetimeStats: some View {
        let avgScore = PracticeStats.averageScore(sessions)

        LazyVGrid(
            columns: [GridItem(.flexible(), spacing: AppSpacing.md), GridItem(.flexible())],
            spacing: AppSpacing.md,
        ) {
            statCard(value: "\(passages.count)", label: "Passages", image: "lucide.book")
            statCard(value: "\(PracticeStats.completedCount(sessions))",
                     label: "Sessions", image: "lucide.circle.check")
            statCard(value: "\(PracticeStats.bestStreak(from: sessions))",
                     label: "Best Streak", image: "lucide.flame",
                     valueStyle: AnyShapeStyle(streakGradient))
            statCard(value: avgScore.map { "\(Int($0 * 100))%" } ?? "—",
                     label: "Avg Score", image: "lucide.chart.line",
                     valueStyle: avgScore.map { AnyShapeStyle(Color.score($0)) } ?? AnyShapeStyle(.primary))
        }
    }

    private func statCard(
        value: String,
        label: String,
        image: String,
        valueStyle: AnyShapeStyle = AnyShapeStyle(.primary),
    ) -> some View {
        VStack(spacing: AppSpacing.xs) {
            Image(image)
                .font(.app(.caption))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.app(.title2, weight: .bold))
                .foregroundStyle(valueStyle)
                .contentTransition(.numericText())
            Text(label)
                .font(.app(.caption))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: AppRadius.lg))
    }

    private var streakGradient: LinearGradient {
        LinearGradient(
            gradient: Gradient(colors: [.appPurple, .appGreen]),
            startPoint: .topLeading,
            endPoint: .bottomTrailing,
        )
    }
}

#Preview {
    NavigationStack {
        ProfileView()
            .modelContainer(PreviewData.container)
            .environment(\.font, .app())
    }
}
