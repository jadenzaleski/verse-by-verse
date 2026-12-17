//
//  HapticEngine.swift
//  VerseByVerse
//

import CoreHaptics

/// The app's one Core Haptics engine, for haptics no system preset can do (see
/// ``AppHaptic`` for those). A custom haptic builds its events and passes them
/// to ``play(events:curves:after:)``; see ``SessionCompleteHaptics``.
/// Silent without haptic hardware, when the Haptics setting is off, or if the
/// engine can't run.
@MainActor
final class HapticEngine {
    static let shared = HapticEngine()

    private var engine: CHHapticEngine?
    private let log = AppLog.category("HapticEngine")

    /// Whether a haptic would play: the setting is on and the hardware can.
    var isAvailable: Bool {
        HapticsPreference.isEnabled() && CHHapticEngine.capabilitiesForHardware().supportsHaptics
    }

    /// Starts the engine without blocking the main thread. Await it before an
    /// animation a haptic should start with, so the first play isn't delayed.
    func prepare() async {
        guard let engine = makeEngine() else { return }
        do {
            try await engine.start()
        } catch {
            log.error("Couldn't start the haptic engine: \(error)")
            self.engine = nil
        }
    }

    /// Plays `events` (shaped by `curves`) `delay` seconds from now. Events that
    /// need a different curve belong in a separate call.
    func play(events: [CHHapticEvent], curves: [CHHapticParameterCurve] = [], after delay: TimeInterval = 0) {
        guard let engine = makeEngine() else { return }
        do {
            // A no-op after `prepare()`, but restarts an engine that shut down.
            try engine.start()
            let pattern = try CHHapticPattern(events: events, parameterCurves: curves)
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: delay > 0 ? engine.currentTime + delay : CHHapticTimeImmediate)
        } catch {
            log.error("Couldn't play a haptic: \(error)")
            // A failed engine can't recover; the next play builds a fresh one.
            self.engine = nil
        }
    }

    /// The engine, created on first use; nil when haptics are off or unsupported.
    private func makeEngine() -> CHHapticEngine? {
        guard isAvailable else { return nil }
        if let engine {
            return engine
        }
        do {
            let engine = try CHHapticEngine()
            // Shuts down when idle; the next play restarts it.
            engine.isAutoShutdownEnabled = true
            self.engine = engine
            return engine
        } catch {
            log.error("Couldn't create the haptic engine: \(error)")
            return nil
        }
    }
}

extension CHHapticEvent {
    /// A brief tap. Sharpness runs from 0 (soft, rounded) to 1 (crisp).
    static func tap(intensity: Float = 1, sharpness: Float, at time: TimeInterval = 0) -> CHHapticEvent {
        CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness),
            ],
            relativeTime: time,
        )
    }

    /// A sustained vibration.
    static func sustained(
        intensity: Float = 1,
        sharpness: Float,
        duration: TimeInterval,
        at time: TimeInterval = 0,
    ) -> CHHapticEvent {
        CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness),
            ],
            relativeTime: time,
            duration: duration,
        )
    }
}
