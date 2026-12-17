//
//  SessionStatGrid.swift
//  VerseByVerse
//

import SwiftUI

/// One stat on the completion screen.
struct StatTile {
    let image: String
    let value: String
    let label: LocalizedStringKey
    /// A friendlier reading for VoiceOver when `value` is terse (`2:41`).
    let spoken: String?

    /// The tiles for a finished session: time, verses, and, when there is one,
    /// the streak and the next review.
    static func session(duration: TimeInterval, verseCount: Int, streak: Int, nextReview: Date?) -> [StatTile] {
        var items = [
            StatTile(
                image: "lucide.clock",
                value: SessionDuration.display(duration),
                label: "Time",
                spoken: SessionDuration.spoken(duration),
            ),
            StatTile(
                image: "lucide.quote",
                value: "\(verseCount)",
                label: verseCount == 1 ? "Verse" : "Verses",
                spoken: nil,
            ),
        ]
        if streak > 0 {
            items.append(StatTile(
                image: "lucide.flame",
                value: "\(streak)",
                label: "Day streak",
                spoken: nil,
            ))
        }
        if let nextReview {
            items.append(StatTile(
                image: "lucide.calendar",
                value: nextReview.formatted(.dateTime.month(.abbreviated).day()),
                label: "Next review",
                spoken: nextReview.formatted(.dateTime.month(.wide).day().year()),
            ))
        }
        return items
    }
}

/// The stat tiles in two columns. The first `shown` of them are visible; the
/// parent raises it to bring them in one after another.
struct SessionStatGrid: View {
    let tiles: [StatTile]
    let shown: Int

    var body: some View {
        let columns = [GridItem(.flexible(), spacing: AppSpacing.md), GridItem(.flexible(), spacing: AppSpacing.md)]
        LazyVGrid(columns: columns, spacing: AppSpacing.md) {
            ForEach(Array(tiles.enumerated()), id: \.offset) { index, tile in
                tileView(tile)
                    .opacity(shown > index ? 1 : 0)
                    .offset(y: shown > index ? 0 : 16)
            }
        }
    }

    private func tileView(_ tile: StatTile) -> some View {
        VStack(spacing: AppSpacing.xs) {
            Image(tile.image)
                .foregroundStyle(Color.appAccent)
                .accessibilityHidden(true)
            Text(tile.value)
                .font(.app(.title3, weight: .semibold))
                .monospacedDigit()
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text(tile.label)
                .font(.app(.caption))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.lg)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: AppRadius.md))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(tile.label)
        .accessibilityValue(tile.spoken ?? tile.value)
    }
}
