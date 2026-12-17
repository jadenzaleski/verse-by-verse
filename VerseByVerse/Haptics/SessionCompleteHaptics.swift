//
//  SessionCompleteHaptics.swift
//  VerseByVerse
//

import CoreHaptics

/// The completion ring's feel: a rumble that follows the ring's speed, then one
/// sharp tap as it lands. No preset does this, so it's custom (``HapticEngine``).
/// Await ``prepare()`` first so the haptic and the animation start together.
enum SessionCompleteHaptics {
    /// The rumble stops this long before the tap, so the tap stays sharp.
    private static let quietGap: TimeInterval = 0.05

    static func prepare() async {
        await HapticEngine.shared.prepare()
    }

    /// A rumble for `duration` seconds, then the tap as it ends.
    static func playFill(duration: TimeInterval) {
        let rumbleLength = max(0.1, duration - quietGap)
        // Low sharpness reads as a rumble, not a buzz; the curve follows the ring.
        let swell = CHHapticParameterCurve(
            parameterID: .hapticIntensityControl,
            controlPoints: SessionCompleteMotion.rumbleEnvelope().map {
                .init(relativeTime: $0.time * rumbleLength, value: Float($0.intensity))
            },
            relativeTime: 0,
        )
        HapticEngine.shared.play(
            events: [.sustained(sharpness: 0.15, duration: rumbleLength)],
            curves: [swell],
        )
        playTap(after: duration)
    }

    /// Just the tap, straight away (Reduce Motion: no ring to rumble for).
    static func playTap(after delay: TimeInterval = 0) {
        // Its own pattern, so the rumble's curve can't turn it down.
        HapticEngine.shared.play(events: [.tap(sharpness: 1)], after: delay)
    }
}
