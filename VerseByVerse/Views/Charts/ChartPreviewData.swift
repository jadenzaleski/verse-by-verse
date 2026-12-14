//
//  ChartPreviewData.swift
//  VerseByVerse
//
//  Created by Jaden Zaleski on 12/13/26.
//

import SwiftData
import SwiftUI

#if DEBUG
    /// Sample libraries for the chart previews. In-memory, deterministic, so a preview
    /// looks the same every time it renders.
    @MainActor
    enum ChartPreviewData {
        /// The app-wide preview store. `AppModelContainer.schema` is a shared static, and
        /// SwiftData traps ("Invalid reuse after initialization failure") when a second
        /// container is built from it, so previews must share ``PreviewData/container``
        /// and never make their own.
        static var container: ModelContainer {
            PreviewData.container
        }

        /// Each fixture gets its own chapter so it never reuses another's verses (far above any seeded
        /// chapter, and so a canvas refresh doesn't double up reviews on verses an earlier run created).
        private static var nextChapter = 1000

        struct Fixture {
            let container: ModelContainer
            let verses: [Verse]
            let sessions: [PracticeSession]
        }

        /// One practice in a hand-written history.
        typealias Step = (daysAgo: Double, score: Double)

        /// Realistic single-verse histories. Gaps grow as the verse sticks, and a
        /// lapse drops the score and pulls the next review closer.
        enum Scenario {
            /// Learned in a week, then reviewed at widening gaps: the healthy sawtooth.
            static let steady: [Step] = [
                (120, 0.55), (119, 0.72), (117, 0.80), (113, 0.86), (106, 0.90),
                (95, 0.93), (78, 0.95), (55, 0.97), (28, 0.98), (6, 1.0),
            ]
            /// Strong start, a long gap, a bad relearn, then recovery.
            static let lapse: [Step] = [
                (150, 0.60), (148, 0.78), (143, 0.88), (130, 0.92), (95, 0.55),
                (93, 0.70), (90, 0.82), (82, 0.88), (66, 0.93), (40, 0.95), (9, 0.97),
            ]
            /// Hard verse: scores stay low and reviews stay frequent.
            static let struggling: [Step] = [
                (45, 0.30), (44, 0.42), (42, 0.38), (39, 0.55), (35, 0.48),
                (30, 0.62), (23, 0.58), (15, 0.70), (7, 0.66), (2, 0.74),
            ]
            /// Daily cramming this week.
            static let recent: [Step] = [
                (6, 0.50), (5, 0.68), (4, 0.74), (3, 0.82), (2, 0.85), (1, 0.92), (0.1, 0.95),
            ]

            /// Every verse scenario, for the single stacked preview.
            static let all: [(name: String, steps: [Step])] = [
                ("Steady, widening gaps", steady),
                ("Lapse and recovery", lapse),
                ("Struggling verse", struggling),
                ("This week", recent),
                ("One old review", [(60, 0.9)]),
                ("No reviews", []),
            ]
        }

        /// A passage-sized library to draw, for the single stacked preview.
        struct PassageScenario {
            let name: String
            let verseCount: Int
            let sessionCount: Int
            let spanDays: Double
        }

        static let passageScenarios = [
            PassageScenario(name: "Few sessions", verseCount: 1, sessionCount: 4, spanDays: 12),
            PassageScenario(name: "Three months, 5 verses", verseCount: 5, sessionCount: 24, spanDays: 90),
            PassageScenario(name: "A year, 12 verses", verseCount: 12, sessionCount: 60, spanDays: 365),
            PassageScenario(name: "No history", verseCount: 3, sessionCount: 0, spanDays: 0),
        ]

        /// A generated library: `sessionCount` sessions over `spanDays` with scores that
        /// climb with some wobble, each reviewing every one of `verseCount` verses.
        static func make(verseCount: Int, sessionCount: Int, spanDays: Double) -> Fixture {
            let steps: [Step] = (0 ..< sessionCount).map { index in
                let progress = sessionCount > 1 ? Double(index) / Double(sessionCount - 1) : 0
                // Sessions bunch up as the verses are learned.
                let daysAgo = max(spanDays * pow(1 - progress, 1.4), 1)
                let wobble = sin(Double(index) * 1.7) * 0.08
                return (daysAgo, min(max(0.55 + 0.4 * progress + wobble, 0.2), 1))
            }
            return make(verseCount: verseCount, steps: steps)
        }

        /// A library built from an explicit history, oldest first.
        static func make(verseCount: Int, steps: [Step]) -> Fixture {
            let container = Self.container
            let context = container.mainContext
            let chapter = Self.nextChapter
            Self.nextChapter += 1
            let scheduler = FSRSScheduler()
            let now = Date()

            let verses = (1 ... max(verseCount, 1)).compactMap { number in
                try? Verse.findOrCreate(
                    translation: "ESV", book: "Psalms", chapter: chapter, number: number, in: context,
                )
            }

            var sessions: [PracticeSession] = []
            for step in steps {
                let day = now.addingTimeInterval(-step.daysAgo * 86400)
                let session = PracticeSession(startDate: day.addingTimeInterval(-300))
                session.endDate = day
                session.score = step.score
                context.insert(session)
                sessions.append(session)

                for verse in verses {
                    let outcome = scheduler.processReview(state: verse.memoryState, score: step.score, at: day)
                    let review = VerseReview(reviewedAt: day)
                    review.score = step.score
                    review.rating = outcome.rating
                    review.stabilityAfter = outcome.state.stability ?? 0
                    review.difficultyAfter = outcome.state.difficulty ?? 0
                    review.stateAfter = outcome.state.state
                    review.verse = verse
                    review.session = session
                    verse.memoryState = outcome.state
                }
            }
            return Fixture(container: container, verses: verses, sessions: sessions)
        }
    }
#endif
