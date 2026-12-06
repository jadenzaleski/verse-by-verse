//
//  LibraryResetTests.swift
//  VerseByVerseTests
//

import Foundation
import SwiftData
import Testing
@testable import VerseByVerse

/// Settings → Delete All Data: every record goes, one by one so CloudKit
/// sees each deletion, the change is saved, and it can't be undone.
@MainActor
struct LibraryResetTests {
    private let container = AppModelContainer.make(inMemory: true)

    /// A passage with two reviewed verses and a session (activities and
    /// reviews), a study set holding the passage, and a standalone verse.
    private func fill(_ context: ModelContext) throws {
        let passage = Passage(book: "John", startChapter: 3, endChapter: 3, startVerse: 16, endVerse: 17)
        context.insert(passage)
        let verses = try (16 ... 17).map {
            try Verse.findOrCreate(translation: "KJV", book: "John", chapter: 3, number: $0, in: context)
        }
        passage.verses = verses

        let standalone = try Verse.findOrCreate(translation: "ESV", book: "Psalms", chapter: 23, number: 1, in: context)
        standalone.addedDirectly = true

        let set = StudySet(name: "Favorites")
        set.passages = [passage]
        set.verses = [standalone]
        context.insert(set)

        let session = PracticeSession()
        session.endDate = .now
        session.passage = passage
        context.insert(session)
        session.activities = [PracticeActivity(type: "everyWord")]
        for verse in verses {
            let review = VerseReview(reviewedAt: .now)
            review.verse = verse
            review.session = session
        }
        try context.save()
    }

    private func isEmpty(_ context: ModelContext) throws -> Bool {
        try context.fetchCount(FetchDescriptor<Passage>()) == 0
            && context.fetchCount(FetchDescriptor<Verse>()) == 0
            && context.fetchCount(FetchDescriptor<VerseReview>()) == 0
            && context.fetchCount(FetchDescriptor<StudySet>()) == 0
            && context.fetchCount(FetchDescriptor<PracticeSession>()) == 0
            && context.fetchCount(FetchDescriptor<PracticeActivity>()) == 0
    }

    @Test func `deleting everything empties every model`() throws {
        let context = container.mainContext
        try fill(context)
        #expect(try !isEmpty(context))

        try LibraryReset.deleteEverything(in: context)
        #expect(try isEmpty(context))
    }

    @Test func `the deletion is saved`() throws {
        let context = container.mainContext
        try fill(context)

        try LibraryReset.deleteEverything(in: context)
        #expect(!context.hasChanges)
        // A second context reads the persisted store, not this one's cache.
        #expect(try isEmpty(ModelContext(container)))
    }

    @Test func `deleting everything can't be undone`() throws {
        // Set up like `UndoTests`: no run loop turns in tests, so group
        // explicitly instead of per-event, and attach before filling.
        let undoManager = UndoManager()
        undoManager.groupsByEvent = false
        let context = container.mainContext
        context.undoManager = undoManager
        try fill(context)

        // An earlier, unsaved delete is on the undo stack, as after any swipe.
        let passage = try #require(context.fetch(FetchDescriptor<Passage>()).first)
        undoManager.beginUndoGrouping()
        try passage.delete(alsoDeleteVerses: true, in: context)
        undoManager.endUndoGrouping()
        #expect(undoManager.canUndo)

        try LibraryReset.deleteEverything(in: context)
        #expect(!undoManager.canUndo)
        #expect(try isEmpty(context))
    }

    @Test func `an empty library is a no-op`() throws {
        let context = container.mainContext
        try LibraryReset.deleteEverything(in: context)
        #expect(try isEmpty(context))
    }

    @Test func `the library can be filled again afterwards`() throws {
        let context = container.mainContext
        try fill(context)
        try LibraryReset.deleteEverything(in: context)

        try fill(context)
        #expect(try context.fetchCount(FetchDescriptor<Passage>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<Verse>()) == 3)
    }
}
