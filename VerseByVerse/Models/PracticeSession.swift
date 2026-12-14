//
//  PracticeSession.swift
//  VerseByVerse
//
//  Created by Jaden Zaleski on 5/16/26.
//

import Foundation
import SwiftData

/// One completed (or abandoned mid-write) practice session for a passage.
///
/// Sessions are the append-only source of truth for practice history; the
/// passage's `MemoryState` is derived from them and can be rebuilt by replay.
/// CloudKit-compatible by design: defaults everywhere, optional relationships.
@Model
final class PracticeSession {
    var startDate: Date = Date()
    var endDate: Date?
    /// Overall score 0…1 across the session's activities.
    var score: Double?

    var passage: Passage?
    /// Set when the session practiced a single standalone verse.
    var standaloneVerse: Verse?

    @Relationship(deleteRule: .cascade, inverse: \PracticeActivity.session)
    var activities: [PracticeActivity]? = []

    /// One FSRS outcome per verse practiced in this session.
    @Relationship(deleteRule: .cascade, inverse: \VerseReview.session)
    var verseReviews: [VerseReview]? = []

    init(startDate: Date = Date()) {
        self.startDate = startDate
    }

    var isCompleted: Bool {
        endDate != nil
    }
}

/// One activity within a practice session (e.g. "Every Other Word", phase 0).
@Model
final class PracticeActivity {
    /// Order of this activity within its session.
    var position: Int = 0
    var type: String = ""
    var phase: Int?
    var isRetry: Bool = false
    var correctCount: Int = 0
    var totalCount: Int = 0
    var startDate: Date = Date()
    var endDate: Date = Date()

    var session: PracticeSession?

    init(
        position: Int = 0,
        type: String = "",
        phase: Int? = nil,
        isRetry: Bool = false,
        correctCount: Int = 0,
        totalCount: Int = 0,
        startDate: Date = Date(),
        endDate: Date = Date(),
    ) {
        self.position = position
        self.type = type
        self.phase = phase
        self.isRetry = isRetry
        self.correctCount = correctCount
        self.totalCount = totalCount
        self.startDate = startDate
        self.endDate = endDate
    }
}

extension Sequence<PracticeSession> {
    /// How many completed sessions started on each calendar day, keyed by the start of that day.
    ///
    /// Read every session once. Views that need this per day (the profile chart, the history
    /// calendar) must build it once per change to the sessions, never inside a per-day loop.
    func completedCountsByDay(calendar: Calendar = .current) -> [Date: Int] {
        var counts: [Date: Int] = [:]
        for session in self where session.isCompleted {
            counts[calendar.startOfDay(for: session.startDate), default: 0] += 1
        }
        return counts
    }
}
