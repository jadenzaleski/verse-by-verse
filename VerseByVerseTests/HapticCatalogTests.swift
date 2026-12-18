//
//  HapticCatalogTests.swift
//  VerseByVerseTests
//

import CoreHaptics
import SwiftUI
import Testing
@testable import VerseByVerse

/// Pins the haptics the app plays: the preset each ``AppHaptic`` maps to, and
/// the shape of the Core Haptics events the custom ones are built from.
@MainActor
struct HapticCatalogTests {
    @Test func `preset haptics play the Apple impact they are named for`() {
        #expect(AppHaptic.streakDigitTick.feedback == .impact(weight: .light, intensity: 0.3))
        #expect(AppHaptic.streakDayPop(intensity: 0.7).feedback == .impact(flexibility: .rigid, intensity: 0.7))
        #expect(AppHaptic.starFormed.feedback == .impact(flexibility: .soft))
    }

    @Test func `practice and add haptics use their Apple presets`() {
        #expect(AppHaptic.typedWrong.feedback == .warning)
        #expect(AppHaptic.stepCompleted.feedback == .success)
        #expect(AppHaptic.memoryAdded.feedback == .success)
        #expect(AppHaptic.stepAdvanced.feedback == .selection)
        #expect(AppHaptic.sessionStarted.feedback == .impact(weight: .medium))
    }

    @Test func `a tap is one brief event at the given strength`() {
        let tap = CHHapticEvent.tap(intensity: 0.8, sharpness: 1, at: 0.25)
        #expect(tap.type == .hapticTransient)
        #expect(tap.relativeTime == 0.25)
        let values = Dictionary(uniqueKeysWithValues: tap.eventParameters.map { ($0.parameterID, $0.value) })
        #expect(values[.hapticIntensity] == 0.8)
        #expect(values[.hapticSharpness] == 1)
    }

    @Test func `a sustained event lasts as long as asked`() {
        let rumble = CHHapticEvent.sustained(sharpness: 0.15, duration: 1.5)
        #expect(rumble.type == .hapticContinuous)
        #expect(rumble.duration == 1.5)
        #expect(rumble.relativeTime == 0)
    }
}
