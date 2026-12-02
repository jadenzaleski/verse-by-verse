//
//  CloudKitSchemaTests.swift
//  VerseByVerseTests
//

import Foundation
import SwiftData
import Testing
@testable import VerseByVerse

/// The in-memory stores other tests use never sync, so they can't catch a
/// model CloudKit rejects (a relationship without an inverse, a unique
/// attribute). This opens a real store with sync on, which checks the
/// schema the way the app does at launch.
struct CloudKitSchemaTests {
    @Test func `the schema is one CloudKit accepts`() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "CloudKitSchemaTests-\(UUID())")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }

        let configuration = ModelConfiguration(
            schema: AppModelContainer.schema,
            url: folder.appending(path: "Test.store"),
            cloudKitDatabase: .private(AppModelContainer.cloudKitContainerID),
        )
        #expect(throws: Never.self) {
            _ = try ModelContainer(for: AppModelContainer.schema, configurations: [configuration])
        }
    }
}
