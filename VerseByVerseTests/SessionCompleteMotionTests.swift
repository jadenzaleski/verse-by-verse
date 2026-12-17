//
//  SessionCompleteMotionTests.swift
//  VerseByVerseTests
//

import Testing
@testable import VerseByVerse

/// Pins how long the completion ring takes: longer for a better score.
struct SessionCompleteMotionTests {
    @Test func `a perfect score takes the full time`() {
        #expect(SessionCompleteMotion.ringDuration(score: 1) == SessionCompleteMotion.fullScoreFill)
    }

    @Test func `a better score takes longer`() {
        let sixtyOne = SessionCompleteMotion.ringDuration(score: 0.61)
        let ninety = SessionCompleteMotion.ringDuration(score: 0.9)
        let perfect = SessionCompleteMotion.ringDuration(score: 1)
        #expect(sixtyOne < ninety)
        #expect(ninety < perfect)
    }

    @Test func `the ring sweeps at the same pace whatever the score`() {
        // Duration per fraction of the circle is constant above the floor.
        let halfPace = SessionCompleteMotion.ringDuration(score: 0.5) / 0.5
        let fourFifthsPace = SessionCompleteMotion.ringDuration(score: 0.8) / 0.8
        #expect(abs(halfPace - fourFifthsPace) < 0.0001)
    }

    @Test func `a very low or empty score still gets a short fill`() {
        #expect(SessionCompleteMotion.ringDuration(score: 0) == SessionCompleteMotion.minimumFill)
        #expect(SessionCompleteMotion.ringDuration(score: 0.05) == SessionCompleteMotion.minimumFill)
    }

    @Test func `scores outside zero to one are clamped`() {
        #expect(SessionCompleteMotion.ringDuration(score: 2) == SessionCompleteMotion.fullScoreFill)
        #expect(SessionCompleteMotion.ringDuration(score: -1) == SessionCompleteMotion.minimumFill)
    }

    @Test func `the rumble envelope spans the whole fill and stays within bounds`() throws {
        let envelope = SessionCompleteMotion.rumbleEnvelope()
        #expect(try #require(envelope.first).time == 0)
        #expect(try abs(#require(envelope.last).time - 1) < 0.0001)
        #expect(envelope.count <= 16) // CoreHaptics limits a curve's control points
        for point in envelope {
            #expect(point.intensity >= SessionCompleteMotion.rumbleFloor - 0.0001)
            #expect(point.intensity <= 1.0001)
        }
        for (earlier, later) in zip(envelope, envelope.dropFirst()) {
            #expect(earlier.time < later.time)
        }
    }

    @Test func `the rumble peaks mid-fill and is gentler at both ends`() throws {
        let envelope = SessionCompleteMotion.rumbleEnvelope()
        let peak = try #require(envelope.max { $0.intensity < $1.intensity })
        #expect(peak.time > 0.3 && peak.time < 0.7)
        #expect(try #require(envelope.first).intensity < peak.intensity)
        #expect(try #require(envelope.last).intensity < peak.intensity)
    }
}
