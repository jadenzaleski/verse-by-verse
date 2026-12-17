//
//  StarMorph.swift
//  VerseByVerse
//

import SwiftUI

/// A closed outline blending from a circle (`morph` 0) to a five-point star
/// (`morph` 1), point up, with the Lucide star icon's proportions and soft corners.
nonisolated struct StarMorph: Shape {
    var morph: Double

    var animatableData: Double {
        get { morph }
        set { morph = newValue }
    }

    private static let points = 5
    /// The star's inner radius, as a fraction of its outer radius (Lucide's is
    /// about 0.53).
    private static let innerRatio = 0.53
    /// Neighboring samples (1° apart) averaged to round the corners.
    private static let softness = 6
    /// The star's outer radius as a fraction of the circle's.
    private static let outerScale = 1.2

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let circleRadius = min(rect.width, rect.height) / 2
        let outer = circleRadius * Self.outerScale
        let steps = 360
        let star = (0 ..< steps).map { step in
            starRadius(at: Double(step) / Double(steps) * 2 * .pi - .pi / 2, outer: outer)
        }
        var path = Path()
        for step in 0 ... steps {
            let angle = Double(step) / Double(steps) * 2 * .pi - .pi / 2
            // Averaging neighbors rounds the tips and notches.
            let rounded = (-Self.softness ... Self.softness).reduce(0.0) { sum, offset in
                sum + star[(step + offset + steps) % steps]
            } / Double(2 * Self.softness + 1)
            let radius = circleRadius + (rounded - circleRadius) * morph
            let point = CGPoint(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle))
            if step == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }

    /// The star outline's distance from the center along `angle`.
    private func starRadius(at angle: Double, outer: Double) -> Double {
        let sector = 2 * Double.pi / Double(Self.points)
        // Fold the angle into the half-sector between an outer and an inner point.
        var local = (angle + .pi / 2).truncatingRemainder(dividingBy: sector)
        if local < 0 {
            local += sector
        }
        if local > sector / 2 {
            local = sector - local
        }

        let tip = (x: outer, y: 0.0)
        let notch = (x: outer * Self.innerRatio * cos(sector / 2), y: outer * Self.innerRatio * sin(sector / 2))
        let edge = (x: notch.x - tip.x, y: notch.y - tip.y)
        let direction = (x: cos(local), y: sin(local))
        // Where a ray along `direction` meets the edge from tip to notch.
        return (tip.x * edge.y - tip.y * edge.x) / (direction.x * edge.y - direction.y * edge.x)
    }
}

#Preview("Star morph") {
    HStack(spacing: 24) {
        ForEach([0.0, 0.5, 1.0], id: \.self) { morph in
            ZStack {
                StarMorph(morph: morph)
                    .stroke(.yellow, style: StrokeStyle(lineWidth: 14, lineCap: .round, lineJoin: .round))
                    .shadow(color: .yellow.opacity(0.6), radius: 12)
                Text("100%")
                    .font(.app(.largeTitle, weight: .bold))
                    .foregroundStyle(.yellow)
                    .scaleEffect(1 - 0.12 * morph)
            }
            .frame(width: 168, height: 168)
        }
    }
    .scaleEffect(0.5)
}
