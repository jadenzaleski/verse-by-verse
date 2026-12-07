//
//  DeduplicationTests.swift
//  VerseByVerseTests
//

import Foundation
import SwiftData
import Testing
@testable import VerseByVerse

/// Duplicates arrive when two devices add the same verse or passage
/// separately and then sync. The sweep must keep the same copy on every
/// device, move everything onto it, and never lose a review.
@MainActor
struct DeduplicationTests {
    private let container = AppModelContainer.make(inMemory: true)
    private let scheduler = FSRSScheduler()
    private let base = Date(timeIntervalSinceReferenceDate: 800_000_000)

    private var context: ModelContext {
        container.mainContext
    }

    private func day(_ offset: Double) -> Date {
        base.addingTimeInterval(offset * 86400)
    }

    /// A John 3:16 card created at `created`, practiced at `reviewDays`
    /// through the real write path (state + review snapshot).
    @discardableResult
    private func insertVerse(created: Double, reviewDays: [Double] = [], score: Double = 0.95) -> Verse {
        let verse = Verse(translation: "KJV", book: "John", chapter: 3, number: 16)
        verse.createdAt = day(created)
        context.insert(verse)
        for reviewDay in reviewDays {
            let outcome = scheduler.processReview(state: verse.memoryState, score: score, at: day(reviewDay))
            let review = VerseReview(reviewedAt: day(reviewDay))
            review.score = score
            review.rating = outcome.rating
            review.stabilityAfter = outcome.state.stability ?? 0
            review.difficultyAfter = outcome.state.difficulty ?? 0
            review.stateAfter = outcome.state.state
            review.verse = verse
            verse.memoryState = outcome.state
        }
        return verse
    }

    private func verses() throws -> [Verse] {
        try context.fetch(FetchDescriptor<Verse>())
    }

    @Test func `nothing to merge changes nothing`() throws {
        insertVerse(created: 0, reviewDays: [1])
        try context.save()
        #expect(try LibraryDeduplicator.run(in: context).isEmpty)
        #expect(try verses().count == 1)
    }

    @Test func `the survivor keeps its stats id, or adopts the loser's when it has none`() throws {
        let kept = insertVerse(created: 2)
        let other = insertVerse(created: 5)
        let keptID = kept.ensureStatsCardID()
        other.ensureStatsCardID()
        try context.save()
        _ = try LibraryDeduplicator.run(in: context)
        #expect(try verses().first?.statsCardID == keptID)

        // The survivor never had an id; the loser did.
        let bare = insertVerse(created: 1)
        let carrying = insertVerse(created: 3)
        let carriedID = carrying.ensureStatsCardID()
        bare.book = "Psalms"
        carrying.book = "Psalms"
        try context.save()
        _ = try LibraryDeduplicator.run(in: context)
        let psalms = try verses().filter { $0.book == "Psalms" }
        #expect(psalms.count == 1)
        #expect(psalms.first?.statsCardID == carriedID)
    }

    @Test func `the earliest copy survives whatever order they arrived in`() throws {
        let later = insertVerse(created: 5)
        let earlier = insertVerse(created: 2)
        try context.save()
        // After the save: before it, the IDs are temporary.
        let earlierID = earlier.persistentModelID
        let laterID = later.persistentModelID

        let result = try LibraryDeduplicator.run(in: context)
        #expect(result.mergedVerses == 1)
        let remaining = try verses()
        #expect(remaining.count == 1)
        #expect(remaining.first?.persistentModelID == earlierID)
        #expect(remaining.first?.createdAt == day(2))
        #expect(remaining.first?.persistentModelID != laterID)
    }

    @Test func `reviews from both copies end up on the survivor`() throws {
        insertVerse(created: 0, reviewDays: [1, 4])
        insertVerse(created: 1, reviewDays: [2, 10])
        try context.save()

        try LibraryDeduplicator.run(in: context)
        let survivor = try #require(try verses().first)
        #expect(survivor.reviews?.count == 4)
        #expect(try context.fetchCount(FetchDescriptor<VerseReview>()) == 4)
    }

    @Test func `merged history replays to the state of one card practiced all along`() throws {
        insertVerse(created: 0, reviewDays: [1, 4])
        insertVerse(created: 1, reviewDays: [2, 10])
        try context.save()
        try LibraryDeduplicator.run(in: context)
        let survivor = try #require(try verses().first)

        var expected = MemoryState.new
        var stabilities: [Double] = []
        for reviewDay in [1.0, 2, 4, 10] {
            expected = scheduler.processReview(state: expected, score: 0.95, at: day(reviewDay)).state
            stabilities.append(expected.stability ?? 0)
        }
        #expect(survivor.memoryState == expected)
        #expect(survivor.reps == 4)
        let snapshots = (survivor.reviews ?? []).sorted { $0.reviewedAt < $1.reviewedAt }.map(\.stabilityAfter)
        #expect(snapshots == stabilities)
    }

    @Test func `an unpracticed survivor takes the practiced copy's state`() throws {
        insertVerse(created: 0)
        let practiced = insertVerse(created: 1, reviewDays: [2, 5])
        let practicedState = practiced.memoryState
        try context.save()

        try LibraryDeduplicator.run(in: context)
        let survivor = try #require(try verses().first)
        #expect(survivor.memoryState == practicedState)
        #expect(survivor.reviews?.count == 2)
    }

    @Test func `memberships and standalone sessions move to the survivor`() throws {
        let first = insertVerse(created: 0)
        let second = insertVerse(created: 1)
        second.addedDirectly = true
        let set = StudySet(name: "Gospel")
        context.insert(set)
        set.verses = [second]
        let session = PracticeSession(startDate: day(3))
        context.insert(session)
        session.standaloneVerse = second
        try context.save()

        try LibraryDeduplicator.run(in: context)
        #expect(try verses().count == 1)
        #expect(first.addedDirectly)
        #expect(set.verses?.count == 1 && set.verses?.first === first)
        #expect(session.standaloneVerse === first)
    }

    @Test func `duplicate passages merge with their sets and sessions`() throws {
        let verse = insertVerse(created: 0)
        let keep = Passage(book: "John", startChapter: 3, endChapter: 3, startVerse: 16, endVerse: 16)
        keep.translation = "KJV"
        keep.createdAt = day(0)
        let copy = Passage(book: "John", startChapter: 3, endChapter: 3, startVerse: 16, endVerse: 16)
        copy.translation = "KJV"
        copy.createdAt = day(1)
        for passage in [keep, copy] {
            context.insert(passage)
            passage.verses = [verse]
        }
        let set = StudySet(name: "Favorites")
        context.insert(set)
        set.passages = [copy]
        let session = PracticeSession(startDate: day(2))
        context.insert(session)
        session.passage = copy
        try context.save()

        let result = try LibraryDeduplicator.run(in: context)
        #expect(result.mergedPassages == 1)
        #expect(try context.fetchCount(FetchDescriptor<Passage>()) == 1)
        #expect(set.passages?.first === keep)
        #expect(session.passage === keep)
        #expect(keep.verses?.count == 1)
    }

    @Test func `a different translation or range is not a duplicate`() throws {
        insertVerse(created: 0)
        let esv = Verse(translation: "ESV", book: "John", chapter: 3, number: 16)
        context.insert(esv)
        let next = Verse(translation: "KJV", book: "John", chapter: 3, number: 17)
        context.insert(next)
        try context.save()

        #expect(try LibraryDeduplicator.run(in: context).isEmpty)
        #expect(try verses().count == 3)
    }

    @Test func `running twice changes nothing the second time`() throws {
        insertVerse(created: 0, reviewDays: [1])
        insertVerse(created: 1, reviewDays: [3])
        try context.save()
        try LibraryDeduplicator.run(in: context)
        let state = try #require(try verses().first).memoryState

        #expect(try LibraryDeduplicator.run(in: context).isEmpty)
        #expect(try verses().first?.memoryState == state)
    }
}
