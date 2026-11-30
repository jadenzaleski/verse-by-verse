//
//  StrictSafetyTests.swift
//  VerseByVerseTests
//

import Foundation
import Testing
@testable import VerseByVerse

/// Pins values that were produced by code since rewritten without raw
/// pointers or C-variadic formatting, so the rewrite can't silently change them.
struct StrictSafetyTests {
    @Test func `hex string is two lowercase digits per byte`() {
        #expect([UInt8]([0x00, 0x0F, 0xAB, 0xFF]).hexString == "000fabff")
        #expect([UInt8]().hexString.isEmpty)
    }
}
