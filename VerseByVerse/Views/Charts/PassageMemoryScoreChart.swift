//
//  PassageMemoryScoreChart.swift
//  VerseByVerse
//
//  Created by Jaden Zaleski on 5/4/26.
//

import SwiftData
import SwiftUI

/// The passage's Memory Score over time, with a dot for each completed practice
/// session. The drawing lives in ``MemoryScoreChart``, shared with the verse chart.
struct PassageMemoryScoreChart: View {
    let sessions: [PracticeSession]
    let verses: [Verse]

    private var practices: [MemoryScorePractice] {
        sessions.filter(\.isCompleted).map {
            MemoryScorePractice(
                id: $0.id, startDate: $0.startDate, endDate: $0.endDate, score: $0.score ?? 0,
            )
        }
    }

    var body: some View {
        MemoryScoreChart(practices: practices, verses: verses)
    }
}

#Preview("All scenarios") {
    // Fixtures are built once here, not in the view body, so the models aren't recreated on every update.
    let fixtures = ChartPreviewData.passageScenarios.map { scenario in
        (
            name: scenario.name,
            fixture: ChartPreviewData.make(
                verseCount: scenario.verseCount, sessionCount: scenario.sessionCount, spanDays: scenario.spanDays,
            ),
        )
    }
    ScrollView {
        VStack(spacing: AppSpacing.lg) {
            ForEach(fixtures, id: \.name) { item in
                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    Text(item.name)
                        .font(.app(.headline))
                    HistoryCard(isEmpty: false) {
                        PassageMemoryScoreChart(sessions: item.fixture.sessions, verses: item.fixture.verses)
                    }
                }
                .modelContainer(item.fixture.container)
            }
        }
        .padding()
    }
    .environment(\.font, .app())
}
