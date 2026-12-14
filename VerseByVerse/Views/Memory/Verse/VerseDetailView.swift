//
//  VerseDetailView.swift
//  VerseByVerse
//
//  Created by Jaden Zaleski on 7/10/26.
//

import SwiftData
import SwiftUI

/// Detail screen for a single tracked verse: live Memory Score, practice
/// entry point, the exact review-by-review retrievability history, the verse
/// text, and where the verse appears.
struct VerseDetailView: View {
    let verse: Verse

    @Environment(BibleStore.self) private var bibleStore
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var showPractice = false
    @State private var showDeleteConfirmation = false
    @State private var isStartButtonVisible = true

    private let scheduler = FSRSScheduler()
    private let log = AppLog.category("VerseDetailView")

    private var retentionScore: Double {
        verse.memoryScore(using: scheduler)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                MemoryScoreCard(
                    lastPracticed: verse.lastPracticed,
                    totalReps: verse.reps,
                    retentionScore: retentionScore,
                    lastResult: verse.lastResult,
                    nextPracticeDate: verse.nextPractice,
                    isNew: verse.isNew,
                )
                PracticeStartButton(isVisible: $isStartButtonVisible) { showPractice = true }

                SelectionTextCard(
                    title: "Verse",
                    translation: verse.translation,
                    key: verse.selectionKey,
                    verses: [verse],
                )
                historyCard

                appearsInCard()
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.bottom, AppSpacing.xxl)
        }
        .fullScreenCover(isPresented: $showPractice) {
            SessionView(verse: verse)
        }
        .navigationTitle(verse.reference)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            PracticeToolbar(
                deleteTitle: "Delete Verse",
                showsPractice: !isStartButtonVisible,
                onPractice: { showPractice = true },
                onDelete: { showDeleteConfirmation = true },
            )
        }
        .confirmationDialog(
            "Delete \(verse.reference)?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible,
        ) {
            Button(verse.deleteConfirmationLabel, role: .destructive) {
                deleteVerse()
            }
        } message: {
            Text(verse.deleteConfirmationMessage)
        }
    }

    // MARK: - Cards

    private var historyCard: some View {
        HistoryCard(isEmpty: (verse.reviews ?? []).isEmpty) {
            VerseMemoryScoreChart(verse: verse)
        }
    }

    @ViewBuilder
    private func appearsInCard() -> some View {
        let passages = verse.passages ?? []
        let sets = verse.studySets ?? []

        if !passages.isEmpty || !sets.isEmpty {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                Text("Appears In")
                    .font(.app(.title2))

                if !passages.isEmpty {
                    Text("Passage" + (passages.count > 1 ? "s" : ""))
                        .font(.app(.headline))
                    ForEach(passages) { passage in
                        NavigationLink(destination: PassageDetailView(passage: passage)) {
                            HStack {
                                Text(passage.reference)
                                    .font(.app(.subheadline, weight: .semibold))
                                Spacer()
                                Image("lucide.chevron.right")
                                    .font(.app(.caption))
                                    .foregroundStyle(.tertiary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if passages.last != passage {
                            Divider()
                        }
                    }
                }

                if !sets.isEmpty {
                    Text("Set" + (sets.count > 1 ? "s" : ""))
                        .font(.app(.headline))
                    ForEach(sets) { set in
                        NavigationLink(destination: SetDetailView(set: set)) {
                            HStack {
                                Text(set.name)
                                    .font(.app(.subheadline, weight: .semibold))
                                Spacer()
                                Image("lucide.chevron.right")
                                    .font(.app(.caption))
                                    .foregroundStyle(.tertiary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if sets.last != set {
                            Divider()
                        }
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: AppRadius.lg))
        }
    }

    // MARK: - Delete

    private func deleteVerse() {
        do {
            try verse.deleteFromLibrary(in: modelContext)
            dismiss()
        } catch {
            log.error("Failed to delete verse: \(error)")
        }
    }
}

#Preview {
    NavigationStack {
        VerseDetailView(verse: PreviewData.sampleVerse)
    }
    .modelContainer(PreviewData.container)
    .environment(PreviewData.bibleStore)
    .environment(\.font, .app())
}
