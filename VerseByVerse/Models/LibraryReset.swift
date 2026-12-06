//
//  LibraryReset.swift
//  VerseByVerse
//

import Foundation
import SwiftData

/// Settings → Delete All Data. Unlike the deletes in `Deletion.swift`, this
/// saves and is final.
enum LibraryReset {
    /// Deletes every passage, verse, study set, practice session and review,
    /// saves, and forgets the undo history so a shake can't bring it back.
    /// The deletions themselves are never registered for undo.
    ///
    /// Records are deleted one at a time through the context, never with a
    /// batch delete: a batch delete skips the change tracking CloudKit
    /// mirroring relies on, so the deletions might never reach iCloud or the
    /// user's other devices. They leave as ordinary deletions and iCloud
    /// keeps the tombstones for a while.
    @MainActor
    static func deleteEverything(in context: ModelContext) throws {
        let undoManager = context.undoManager
        undoManager?.disableUndoRegistration()
        let result = Result { try wipe(context) }
        // Re-enable before clearing: `removeAllActions()` re-enables
        // registration itself, so doing it afterwards would be unbalanced.
        undoManager?.enableUndoRegistration()
        try result.get()

        // Clearing mid-group would unbalance the manager's own grouping, so
        // only clear between groups (always the case when a button runs this).
        if let undoManager, undoManager.groupingLevel == 0 {
            undoManager.removeAllActions()
        }
    }

    @MainActor
    private static func wipe(_ context: ModelContext) throws {
        // Sessions first: they cascade to their activities and reviews. The
        // rest are swept by type so nothing unreferenced is left behind.
        try deleteAll(PracticeSession.self, in: context)
        try deleteAll(PracticeActivity.self, in: context)
        try deleteAll(VerseReview.self, in: context)
        try deleteAll(Passage.self, in: context)
        try deleteAll(StudySet.self, in: context)
        try deleteAll(Verse.self, in: context)
        try context.save()
    }

    @MainActor
    private static func deleteAll<Model: PersistentModel>(_: Model.Type, in context: ModelContext) throws {
        for model in try context.fetch(FetchDescriptor<Model>()) where !model.isDeleted {
            context.delete(model)
        }
    }
}
