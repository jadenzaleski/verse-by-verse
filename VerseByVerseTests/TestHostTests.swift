//
//  TestHostTests.swift
//  VerseByVerseTests
//
//  Created by Jaden Zaleski on 12/14/26.
//

import Foundation
import Testing
@testable import VerseByVerse

/// The app that hosts these tests skips its live startup (iCloud-backed store,
/// notification scheduling, App Attest, network) because it isn't under test and
/// it crashed the test host on Xcode Cloud. That relies on this flag, so pin it:
/// if the environment variable ever changes, the skip silently stops working.
@Suite("Test host")
struct TestHostTests {
    @Test func `the hosting app knows it is running tests`() {
        #expect(AppFunctions.isRunningTests)
    }
}
