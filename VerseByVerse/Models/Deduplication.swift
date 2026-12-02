//
//  Deduplication.swift
//  VerseByVerse
//

import CoreData
import Foundation
import SwiftData

/// Merges library records that exist twice.
///
/// CloudKit can't enforce uniqueness, so two devices that each add John 3:16
/// (KJV) while offline (or with sync off) end up with two `Verse` cards once
/// they sync; likewise two copies of the same `Passage`. `findOrCreate` only
/// sees one device's store, so this sweep repairs it afterwards.
///
/// **It must converge.** Every device runs it independently, so every device
/// has to keep the *same* copy, or they delete each other's survivors. The
/// survivor is chosen from synced data alone: the earliest `createdAt`, never
/// local insertion order or the current clock. The sweep is idempotent.
///
/// **Nothing is lost.** The losers' reviews, sessions, passage and set
/// memberships move to the survivor before the losers are deleted, and that
/// move is saved first: `Verse.reviews` cascades, so deleting a card whose
/// reviews hadn't moved yet would delete them, here and, via sync, everywhere.
/// When more than one copy has reviews, the merged log is replayed through the
/// scheduler so the memory state and each review's snapshots match a card that
/// was practiced on one device all along.
///
/// Study sets are not merged: two sets with the same name may be intentional.
enum LibraryDeduplicator {
    struct Result: Equatable {
        var mergedVerses = 0
        var mergedPassages = 0

        var isEmpty: Bool {
            mergedVerses == 0 && mergedPassages == 0
        }
    }

    @discardableResult
    static func run(in context: ModelContext, scheduler: MemoryScheduler = FSRSScheduler()) throws -> Result {
        var result = Result()
        var losers: [any PersistentModel] = []

        let sessions = try context.fetch(FetchDescriptor<PracticeSession>())

        for group in try duplicateGroups(of: context.fetch(FetchDescriptor<Verse>()), by: VerseKey.init) {
            losers += mergeVerses(group, sessions: sessions, scheduler: scheduler)
            result.mergedVerses += group.count - 1
        }
        for group in try duplicateGroups(of: context.fetch(FetchDescriptor<Passage>()), by: PassageKey.init) {
            losers += mergePassages(group)
            result.mergedPassages += group.count - 1
        }

        guard !losers.isEmpty else { return result }
        // Two saves on purpose: the moves must be stored (and sync) before
        // the deletes, so a cascade can never take moved records with it.
        try context.save()
        for loser in losers {
            context.delete(loser)
        }
        try context.save()
        return result
    }

    // MARK: - Grouping

    private struct VerseKey: Hashable {
        let translation: String, book: String, chapter: Int, number: Int

        init(_ verse: Verse) {
            translation = verse.translation
            book = verse.book
            chapter = verse.chapter
            number = verse.number
        }
    }

    private struct PassageKey: Hashable {
        let translation: String, book: String
        let startChapter: Int, startVerse: Int, endChapter: Int, endVerse: Int

        init(_ passage: Passage) {
            translation = passage.translation
            book = passage.book
            startChapter = passage.startChapter
            startVerse = passage.startVerse
            endChapter = passage.endChapter
            endVerse = passage.endVerse
        }
    }

    /// Groups of two or more records sharing a key, each sorted survivor-first.
    private static func duplicateGroups<Model: PersistentModel & Created>(
        of records: [Model],
        by key: (Model) -> some Hashable,
    ) -> [[Model]] {
        Dictionary(grouping: records, by: key).values
            .filter { $0.count > 1 }
            .map { copies in copies.sorted { $0.createdAt < $1.createdAt } }
    }

    // MARK: - Verses

    /// Folds every copy into the first; returns the copies to delete.
    private static func mergeVerses(
        _ group: [Verse],
        sessions: [PracticeSession],
        scheduler: MemoryScheduler,
    ) -> [Verse] {
        let survivor = group[0]
        let losers = Array(group.dropFirst())
        let practiced = group.filter { !($0.reviews ?? []).isEmpty }
        // Read before the reviews move: afterwards the losers look unpracticed.
        let singleSourceState = practiced.count == 1 ? practiced[0].memoryState : nil

        for loser in losers {
            survivor.addedDirectly = survivor.addedDirectly || loser.addedDirectly
            for passage in loser.passages ?? [] {
                passage.verses = replacing(loser, with: survivor, in: passage.verses)
            }
            for set in loser.studySets ?? [] {
                set.verses = replacing(loser, with: survivor, in: set.verses)
            }
            for review in loser.reviews ?? [] {
                review.verse = survivor
            }
            for session in sessions where session.standaloneVerse === loser {
                session.standaloneVerse = survivor
            }
        }

        if practiced.count > 1 {
            replayReviews(of: survivor, scheduler: scheduler)
        } else if let singleSourceState {
            survivor.memoryState = singleSourceState
        }
        return losers
    }

    /// Rebuilds the card's memory state from its whole review log, rewriting
    /// each review's snapshot to match the interleaved history.
    private static func replayReviews(of verse: Verse, scheduler: MemoryScheduler) {
        let reviews = (verse.reviews ?? []).sorted {
            ($0.reviewedAt, $0.score) < ($1.reviewedAt, $1.score)
        }
        var state = MemoryState.new
        for review in reviews {
            let outcome = scheduler.processReview(state: state, score: review.score, at: review.reviewedAt)
            review.rating = outcome.rating
            review.stabilityAfter = outcome.state.stability ?? 0
            review.difficultyAfter = outcome.state.difficulty ?? 0
            review.stateAfter = outcome.state.state
            state = outcome.state
        }
        verse.memoryState = state
    }

    // MARK: - Passages

    private static func mergePassages(_ group: [Passage]) -> [Passage] {
        let survivor = group[0]
        let losers = Array(group.dropFirst())
        for loser in losers {
            for set in loser.studySets ?? [] {
                set.passages = replacing(loser, with: survivor, in: set.passages)
            }
            for session in loser.sessions ?? [] {
                session.passage = survivor
            }
            // Same range, so after the verse merge these are the same cards;
            // union anyway in case one copy is mid-sync.
            for verse in loser.verses ?? [] where !(survivor.verses ?? []).contains(where: { $0 === verse }) {
                survivor.verses = (survivor.verses ?? []) + [verse]
            }
        }
        return losers
    }

    // MARK: - Helpers

    /// `list` with `old` removed and `new` present exactly once.
    private static func replacing<T: AnyObject>(_ old: T, with new: T, in list: [T]?) -> [T] {
        var result = (list ?? []).filter { $0 !== old }
        if !result.contains(where: { $0 === new }) {
            result.append(new)
        }
        return result
    }
}

/// Records with a synced creation date, which picks the survivor.
protocol Created {
    var createdAt: Date { get }
}

extension Verse: Created {}
extension Passage: Created {}

/// Runs ``LibraryDeduplicator`` at launch and shortly after each batch of
/// changes arrives from iCloud. With CloudKit off no remote changes arrive,
/// so only the launch pass runs.
@MainActor
final class DuplicateSweeper {
    static let shared = DuplicateSweeper()

    private let log = AppLog.category("Deduplication")
    private var container: ModelContainer?
    private var observer: NSObjectProtocol?
    private var pending: Task<Void, Never>?

    func start(container: ModelContainer) {
        self.container = container
        sweepSoon(after: .zero)
        guard observer == nil else { return }
        observer = NotificationCenter.default.addObserver(
            forName: .NSPersistentStoreRemoteChange, object: nil, queue: .main,
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.sweepSoon() }
        }
    }

    /// Debounced: an import arrives as many small batches.
    private func sweepSoon(after delay: Duration = .seconds(3)) {
        pending?.cancel()
        pending = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            self?.sweep()
        }
    }

    private func sweep() {
        guard let container else { return }
        // Its own context: the main one may hold unsaved, undoable deletes
        // that a save here must not commit.
        let context = ModelContext(container)
        context.autosaveEnabled = false
        do {
            let result = try LibraryDeduplicator.run(in: context)
            if !result.isEmpty {
                log.info("Merged \(result.mergedVerses) duplicate verses, \(result.mergedPassages) passages")
            }
        } catch {
            log.error("Duplicate sweep failed: \(error)")
        }
    }
}
