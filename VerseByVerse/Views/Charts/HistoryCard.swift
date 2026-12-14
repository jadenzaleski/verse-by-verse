//
//  HistoryCard.swift
//  VerseByVerse
//
//  Created by Jaden Zaleski on 12/13/26.
//

import SwiftUI

/// The "History" card on the passage and verse detail screens. Both share it so the
/// title, spacing and glass background can't drift apart. Pass the chart as `content`;
/// it is replaced by a short note while there is nothing to chart.
struct HistoryCard<Content: View>: View {
    let isEmpty: Bool
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: isEmpty ? AppSpacing.sm : AppSpacing.lg) {
            Text("History")
                .font(.app(.title2))
            if isEmpty {
                Text("No practice history yet.")
                    .font(.app(.subheadline))
                    .foregroundStyle(.secondary)
            } else {
                content
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: AppRadius.lg))
    }
}

#Preview("With history and empty") {
    VStack(spacing: AppSpacing.lg) {
        HistoryCard(isEmpty: false) {
            Text("Chart goes here")
        }
        HistoryCard(isEmpty: true) {
            Text("Chart goes here")
        }
    }
    .padding()
}
