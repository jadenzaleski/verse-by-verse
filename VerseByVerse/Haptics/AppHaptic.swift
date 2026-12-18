//
//  AppHaptic.swift
//  VerseByVerse
//

import SwiftUI

/// The app's haptics that use Apple's system presets. Add a case with the
/// preset it plays instead of calling `.sensoryFeedback` directly, so every
/// haptic follows the Haptics setting. Prefer a preset (`.success`,
/// `.selection`, `.impact`...) for its documented meaning; use ``HapticEngine``
/// only for what no preset can do.
enum AppHaptic: Equatable {
    /// A day in the streak row popping in; later days hit harder.
    case streakDayPop(intensity: Double)
    /// One digit of the streak count flipping in.
    case streakDigitTick
    /// A perfect score's ring springing into a star: a soft, rubbery thud to
    /// match the spring, distinct from the sharp tap as the ring lands.
    case starFormed
    /// A wrong letter in a typing step. A distinct warning, so it stands out
    /// from the system keyboard's own key tick (correct letters stay silent).
    case typedWrong
    /// The last letter of a typing step went in.
    case stepCompleted
    /// The session moving on to its next step.
    case stepAdvanced
    /// Start on the session overview.
    case sessionStarted
    /// A verse or passage was added to memory.
    case memoryAdded

    var feedback: SensoryFeedback {
        switch self {
        case .typedWrong:
            .warning
        case .stepCompleted, .memoryAdded:
            .success
        case .stepAdvanced:
            .selection
        case .sessionStarted:
            .impact(weight: .medium)
        case let .streakDayPop(intensity):
            .impact(flexibility: .rigid, intensity: intensity)
        case .streakDigitTick:
            .impact(weight: .light, intensity: 0.3)
        case .starFormed:
            .impact(flexibility: .soft)
        }
    }
}

extension View {
    /// Plays an ``AppHaptic`` when `trigger` changes, unless the Haptics setting
    /// is off. Return `nil` from `haptic` to stay silent for a change. The
    /// system skips it where it can't play (no hardware, app in background).
    func appHaptic<T: Equatable>(
        trigger: T,
        _ haptic: @escaping (_ oldValue: T, _ newValue: T) -> AppHaptic?,
    ) -> some View {
        modifier(AppHapticModifier(trigger: trigger, haptic: haptic))
    }
}

private struct AppHapticModifier<Trigger: Equatable>: ViewModifier {
    @AppStorage(.hapticsEnabled) private var hapticsEnabled = HapticsPreference.defaultValue

    let trigger: Trigger
    let haptic: (Trigger, Trigger) -> AppHaptic?

    func body(content: Content) -> some View {
        content.sensoryFeedback(trigger: trigger) { oldValue, newValue in
            hapticsEnabled ? haptic(oldValue, newValue)?.feedback : nil
        }
    }
}
