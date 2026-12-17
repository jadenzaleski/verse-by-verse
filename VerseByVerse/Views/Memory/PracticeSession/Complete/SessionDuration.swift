//
//  SessionDuration.swift
//  VerseByVerse
//

import Foundation

/// How a session's length reads on the stat tile.
nonisolated enum SessionDuration {
    /// `2:41` under an hour, `1:02:03` beyond it. Negative values clamp to zero.
    static func display(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 {
            return "\(hours):\(twoDigits(minutes)):\(twoDigits(secs))"
        }
        return "\(minutes):\(twoDigits(secs))"
    }

    private static func twoDigits(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }

    /// The spoken form, e.g. "2 minutes, 41 seconds", for VoiceOver.
    static func spoken(_ seconds: TimeInterval) -> String {
        Duration.seconds(max(0, Int(seconds.rounded())))
            .formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide))
    }
}
