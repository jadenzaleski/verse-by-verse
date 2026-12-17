//
//  ScoreRingView.swift
//  VerseByVerse
//

import SwiftUI

/// The completion screen's score ring: an arc filling to the score with the
/// percentage inside, counting up and changing color. A perfect score closes
/// the ring, then reshapes it into a glowing gold star with a halo chasing
/// around it. The parent drives the animated values; this view only draws them.
struct ScoreRingView: View {
    /// 0 → 1 progress of the fill.
    let progress: Double
    let correct: Int
    let total: Int
    /// A perfect ring has closed (the star is about to form).
    let ringLanded: Bool
    /// 0 → 1: a perfect ring reshaping from a circle into a star.
    let starMorph: Double
    /// 0 → 1: the star's glow and chasing halo fading in, once it has formed.
    let starGlow: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let lineWidth: CGFloat = 14

    private var isPerfect: Bool {
        correct == total
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(.quaternary, lineWidth: lineWidth)
                // Hidden outright (not faded) once a perfect ring closes, so no
                // circle is left behind the star.
                .opacity(isPerfect && ringLanded ? 0 : 1)
                .transaction(value: ringLanded) { $0.animation = nil }

            if total > 0 {
                // Redrawn every frame, so the arc and percentage count up and change color.
                AnimatedScore(progress: progress, correct: correct, total: total) { live in
                    ZStack {
                        stroke(live)
                            // Fades in only once the morph is done, never around a circle.
                            .shadow(color: .yellow.opacity(0.75 * starGlow), radius: 8)
                            .background {
                                // Present but invisible until the glow fades in (inserting it would pop).
                                if isPerfect, ringLanded {
                                    chasingHalo
                                        .opacity(starGlow)
                                }
                            }

                        Text("\(Int((live.fraction * 100).rounded()))%")
                            .monospacedDigit()
                            .font(.app(.largeTitle, weight: .bold))
                            .foregroundStyle(live.color)
                            // A little smaller, to sit inside the star's body.
                            .scaleEffect(1 - 0.25 * starMorph)
                    }
                }
            } else {
                Image("lucide.circle.check")
                    .font(.system(size: 56))
                    .foregroundStyle(.green)
            }
        }
        .frame(width: 168, height: 168)
        .accessibilityHidden(true)
    }

    /// The arc while it fills; once a perfect ring closes, a closed shape that
    /// can reshape into a star.
    @ViewBuilder
    private func stroke(_ live: LiveScore) -> some View {
        if isPerfect, live.progress >= 1 {
            StarMorph(morph: starMorph)
                .stroke(live.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
        } else {
            Circle()
                .trim(from: 0, to: live.fraction)
                .stroke(live.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }

    /// A bright arc with a fading tail running around the star's outline. Still
    /// with Reduce Motion on.
    private var chasingHalo: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let turn = context.date.timeIntervalSinceReferenceDate / SessionCompleteMotion.haloPeriod
            let angle = Angle.degrees(turn.truncatingRemainder(dividingBy: 1) * 360)
            let comet = Gradient(stops: [
                .init(color: .yellow.opacity(0), location: 0),
                .init(color: .yellow.opacity(0), location: 0.5),
                .init(color: .yellow, location: 1),
            ])
            StarMorph(morph: starMorph)
                .stroke(
                    AngularGradient(gradient: comet, center: .center, angle: angle),
                    style: StrokeStyle(lineWidth: lineWidth + 6, lineCap: .round, lineJoin: .round),
                )
                .blur(radius: 8)
        }
    }
}
