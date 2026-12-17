//
//  SessionCompleteMotion.swift
//  VerseByVerse
//

import SwiftUI

/// Timing for the completion celebration. Done is available throughout, so it
/// never blocks anything.
nonisolated enum SessionCompleteMotion {
    /// How long the ring takes to fill a whole circle (a perfect score).
    static let fullScoreFill: Double = 1.6
    /// The shortest fill, so even a very low score still reads as a fill.
    static let minimumFill: Double = 0.4

    /// How long the ring takes to fill to `score` (0...1). It scales with the
    /// score, so a 61 finishes sooner than a 100.
    static func ringDuration(score: Double) -> Double {
        max(minimumFill, fullScoreFill * min(max(score, 0), 1))
    }

    /// Gap between one stat tile appearing and the next.
    static let tileStagger: Double = 0.08
    /// The ring's easing as cubic Bézier control points: slow, fast, slow.
    private static let ringCurve = (x1: 0.65, y1: 0.0, x2: 0.35, y2: 1.0)

    /// The ring and the percentage share this curve (ease in, ease out).
    static func ringAnimation(duration: Double) -> Animation {
        .timingCurve(ringCurve.x1, ringCurve.y1, ringCurve.x2, ringCurve.y2, duration: duration)
    }

    /// The rumble's weakest strength (a fraction of full), so it's always felt.
    static let rumbleFloor: Double = 0.4

    /// Rumble strength over the fill as (time fraction, strength) control points
    /// following the ring's speed, from `rumbleFloor` to 1.
    static func rumbleEnvelope(samples: Int = 12) -> [(time: Double, intensity: Double)] {
        let curve = ringCurve
        // One coordinate of the Bézier (endpoints 0 and 1) at `param`.
        func bezier(_ param: Double, _ first: Double, _ second: Double) -> Double {
            let inverse = 1 - param
            let start = 3 * inverse * inverse * param * first
            let middle = 3 * inverse * param * param * second
            return start + middle + param * param * param
        }
        // A point on the curve: x is time, y is progress.
        func point(_ param: Double) -> (x: Double, y: Double) {
            (bezier(param, curve.x1, curve.x2), bezier(param, curve.y1, curve.y2))
        }

        let points = (0 ... samples).map { point(Double($0) / Double(samples)) }
        // Speed over each segment: how much progress per unit of time.
        let speeds = (0 ..< samples).map { index in
            (points[index + 1].y - points[index].y) / (points[index + 1].x - points[index].x)
        }
        let fastest = speeds.max() ?? 1
        return points.indices.map { index in
            // The last point reuses the final segment's speed.
            let speed = speeds[min(index, samples - 1)]
            return (points[index].x, rumbleFloor + (1 - rumbleFloor) * speed / fastest)
        }
    }

    /// How long after the tiles finish the heatmap washes over the text.
    static let heatmapDelay: Double = 0.5
    /// Seconds for the halo to make one lap of the star.
    static let haloPeriod: Double = 6
    /// How long after the morph starts its haptic thud plays, so it doesn't
    /// land on top of the sharp landing tap.
    static let starThudDelay: Double = 0.075
}
