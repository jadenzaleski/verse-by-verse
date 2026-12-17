//
//  LiveScore.swift
//  VerseByVerse
//

import SwiftUI

/// The score as it stands partway through the fill.
struct LiveScore {
    /// 0...1 progress of the fill.
    let progress: Double
    let correct: Int
    let total: Int

    /// The fraction of the circle filled so far.
    var fraction: Double {
        total > 0 ? progress * Double(correct) / Double(total) : 0
    }

    /// The count reached so far, from 0 up to `correct`.
    var count: Int {
        Int((progress * Double(correct)).rounded())
    }

    /// How far past a band boundary the color takes to blend into the next band's.
    private static let blendWidth = 0.1
    /// How far before the end a perfect score starts turning gold.
    private static let goldWidth = 0.1

    /// The score color for the ring's current position: red, blending into
    /// orange then green at `Color.score`'s boundaries, ending on the band the
    /// score is in. A perfect score instead blends green into gold over the
    /// last stretch.
    var color: Color {
        let target = total > 0 ? Double(correct) / Double(total) : 0
        var result = Color.red
        for (boundary, band) in [(ScoreBand.orange, Color.orange), (ScoreBand.green, Color.green)]
            where target >= boundary
        {
            let width = min(Self.blendWidth, target - boundary)
            let amount = width > 0 ? (fraction - boundary) / width : (fraction >= boundary ? 1 : 0)
            result = result.mix(with: band, by: min(max(amount, 0), 1))
        }
        if correct == total {
            let amount = (fraction - (1 - Self.goldWidth)) / Self.goldWidth
            result = result.mix(with: .yellow, by: min(max(amount, 0), 1))
        }
        return result
    }
}

/// Redraws its content every frame of the fill: only an animatable view sees
/// the in-between values (a count or color set from outside jumps to the end).
struct AnimatedScore<Content: View>: View, Animatable {
    var progress: Double
    let correct: Int
    let total: Int
    @ViewBuilder let content: (LiveScore) -> Content

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        content(LiveScore(progress: progress, correct: correct, total: total))
    }
}
