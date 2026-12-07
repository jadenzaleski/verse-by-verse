//
//  PracticeReviewReporterTests.swift
//  VerseByVerseTests
//

import Foundation
import SwiftData
import Testing
@testable import VerseByVerse

/// Anonymous practice stats: one review per verse, sent when a session completes.
@Suite("Practice review reporter")
@MainActor
struct PracticeReviewReporterTests {
    private final class Recorder: @unchecked Sendable {
        private let lock = NSLock()
        private var stored: [[PracticeReviewReport]] = []

        var batches: [[PracticeReviewReport]] {
            lock.withLock { stored }
        }

        func record(_ batch: [PracticeReviewReport]) {
            lock.withLock { stored.append(batch) }
        }
    }

    private func sample(verse: Int = 16, card: UUID = UUID()) -> PracticeReviewReport {
        PracticeReviewReport(
            cardId: card,
            reviewedAt: Date(timeIntervalSince1970: 1_800_000_000.123),
            rating: 3,
            score: 0.92,
            recited: true,
            translation: "KJV",
            book: "John",
            chapter: 3,
            verse: verse,
            passageVerseCount: 3,
            verseWordCount: 25,
            missedWordCount: 2,
            sessionSeconds: 180,
            appVersion: "1.0.0",
        )
    }

    @Test func `the body uses the snake_case keys the API expects, and nothing else`() throws {
        let data = try PracticeReviewReporter.body(for: [sample()])
        let root = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(Set(root.keys) == ["reviews"])
        let reviews = try #require(root["reviews"] as? [[String: Any]])
        let review = try #require(reviews.first)
        // Exactly the columns of the API's table (minus its own row id): a new
        // field here is a deliberate privacy decision, so this test says so.
        #expect(Set(review.keys) == [
            "card_id", "reviewed_at", "rating", "score", "recited", "translation", "book",
            "chapter", "verse", "passage_verse_count", "verse_word_count",
            "missed_word_count", "session_seconds", "app_version",
        ])
        #expect(review["book"] as? String == "John")
        #expect(review["recited"] as? Bool == true)
        #expect(review["passage_verse_count"] as? Int == 3)
    }

    @Test func `dates are ISO 8601 in UTC`() throws {
        let data = try PracticeReviewReporter.body(for: [sample()])
        let text = try #require(String(data: data, encoding: .utf8))
        #expect(text.contains("\"reviewed_at\":\"2027-01-15T08:00:00.123Z\""))
    }

    @Test func `card ids are written as UUID strings`() throws {
        let card = UUID()
        let data = try PracticeReviewReporter.body(for: [sample(card: card)])
        let text = try #require(String(data: data, encoding: .utf8))
        #expect(text.contains("\"card_id\":\"\(card.uuidString)\""))
    }

    @Test func `a batch is sent once, whole`() async throws {
        let recorder = Recorder()
        let reporter = PracticeReviewReporter { recorder.record($0) }
        let reviews = [sample(verse: 16), sample(verse: 17)]
        let task = try #require(reporter.report(reviews))
        await task.value
        #expect(recorder.batches == [reviews])
    }

    @Test func `nothing to report sends nothing`() {
        let recorder = Recorder()
        let reporter = PracticeReviewReporter { recorder.record($0) }
        #expect(reporter.report([]) == nil)
        #expect(recorder.batches.isEmpty)
    }

    @Test func `a verse gets one stats id and keeps it`() {
        let verse = Verse(translation: "KJV", book: "John", chapter: 3, number: 16)
        #expect(verse.statsCardID == nil)
        let first = verse.ensureStatsCardID()
        #expect(verse.ensureStatsCardID() == first)
        #expect(verse.statsCardID == first)
    }

    @Test func `different verses get different ids`() {
        let first = Verse(translation: "KJV", book: "John", chapter: 3, number: 16)
        let second = Verse(translation: "KJV", book: "John", chapter: 3, number: 17)
        #expect(first.ensureStatsCardID() != second.ensureStatsCardID())
    }

    @Test func `the version sent fits what the API accepts`() {
        let version = AppFunctions.marketingVersion
        #expect(!version.isEmpty)
        #expect(version.count <= 32)
    }
}
