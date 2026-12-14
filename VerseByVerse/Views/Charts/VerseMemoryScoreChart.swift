//
//  VerseMemoryScoreChart.swift
//  VerseByVerse
//
//  Created by Jaden Zaleski on 12/13/26.
//

import SwiftData
import SwiftUI

/// The verse's Memory Score over time, with a dot for each review. The drawing lives in
/// ``MemoryScoreChart``, shared with the passage chart, so the two look and behave alike.
struct VerseMemoryScoreChart: View {
    let verse: Verse

    private var practices: [MemoryScorePractice] {
        (verse.reviews ?? []).map {
            MemoryScorePractice(id: $0.persistentModelID, startDate: $0.reviewedAt, endDate: nil, score: $0.score)
        }
    }

    var body: some View {
        MemoryScoreChart(practices: practices, verses: [verse])
    }
}

#Preview("All scenarios") {
    // Fixtures are built once here, not in the view body, so the models aren't recreated on every update.
    let fixtures = ChartPreviewData.Scenario.all.map {
        (name: $0.name, fixture: ChartPreviewData.make(verseCount: 1, steps: $0.steps))
    }
    ScrollView {
        VStack(spacing: AppSpacing.lg) {
            ForEach(fixtures, id: \.name) { item in
                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    Text(item.name)
                        .font(.app(.headline))
                    HistoryCard(isEmpty: false) {
                        VerseMemoryScoreChart(verse: item.fixture.verses[0])
                    }
                }
                .modelContainer(item.fixture.container)
            }
        }
        .padding()
    }
    .environment(\.font, .app())
}
