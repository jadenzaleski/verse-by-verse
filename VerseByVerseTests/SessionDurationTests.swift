//
//  SessionDurationTests.swift
//  VerseByVerseTests
//

import Testing
@testable import VerseByVerse

/// Pins how a session's length reads on the completion screen.
struct SessionDurationTests {
    @Test func `under a minute shows zero minutes`() {
        #expect(SessionDuration.display(0) == "0:00")
        #expect(SessionDuration.display(7) == "0:07")
    }

    @Test func `minutes and seconds are padded`() {
        #expect(SessionDuration.display(161) == "2:41")
        #expect(SessionDuration.display(600) == "10:00")
    }

    @Test func `an hour or more adds the hours`() {
        #expect(SessionDuration.display(3723) == "1:02:03")
    }

    @Test func `fractions round and negatives clamp`() {
        #expect(SessionDuration.display(59.6) == "1:00")
        #expect(SessionDuration.display(-5) == "0:00")
    }
}
