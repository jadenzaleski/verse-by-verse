//
//  SessionCompleteView.swift
//  VerseByVerse
//
//  Created by Jaden Zaleski on 11/3/26.
//

import SwiftData
import SwiftUI

/// Where the practiced text comes from, for the heatmap card.
struct SessionTextSource {
    let title: String
    let translation: String
    let key: BibleSelectionKey
    let verses: [Verse]
}

/// The screen shown when a practice session finishes: a score ring that fills
/// in, stat tiles, and Done. Presentation only; `SessionView` has already saved
/// the session. This view runs the entrance sequence; ``ScoreRingView``,
/// ``SessionStatGrid``, ``SessionCompleteMotion`` and ``SessionCompleteHaptics``
/// hold the pieces.
struct SessionCompleteView: View {
    // MARK: - Input

    let nextReview: Date?
    let correct: Int
    let total: Int
    /// Time spent in activities, excluding time in the background.
    let duration: TimeInterval
    let verseCount: Int
    /// Consecutive practice days including today; 0 hides the tile.
    let streak: Int
    /// The text that was practiced, shown as a missed-word heatmap. Nil hides the card.
    var textSource: SessionTextSource?
    /// Called once Done has finished its work; the parent dismisses the session.
    let onDone: () -> Void

    // MARK: - State

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// 0 → 1 progress of the ring fill.
    @State private var progress: Double = 0
    /// How many tiles have appeared so far.
    @State private var tilesShown = 0
    @State private var ringLanded = false
    /// 0 → 1: a perfect ring reshaping from a circle into a star.
    @State private var starMorph: Double = 0
    /// 0 → 1: the star's glow and chasing halo fading in, once it has formed.
    @State private var starGlow: Double = 0
    /// Flips once the star is springing into shape, to play its haptic.
    @State private var starThud = false
    /// Bumped to rerun the entrance.
    @State private var replayCount = 0
    #if DEBUG
        /// A score a debug replay pretends the session got; nil is the real one.
        @State private var debugPreset: Int?
    #endif

    // MARK: - Body

    var body: some View {
        VStack(spacing: AppSpacing.lg) {
            ScrollView {
                VStack(spacing: AppSpacing.xxl) {
                    ScoreRingView(
                        progress: progress,
                        correct: shownCorrect,
                        total: shownTotal,
                        ringLanded: ringLanded,
                        starMorph: starMorph,
                        starGlow: starGlow,
                    )
                    .padding(.top, AppSpacing.xxl)

                    headline

                    SessionStatGrid(tiles: tiles, shown: tilesShown)

                    if let textSource {
                        SelectionTextCard(
                            title: textSource.title,
                            translation: textSource.translation,
                            key: textSource.key,
                            verses: textSource.verses,
                            revealsHeatmapAfter: heatmapRevealDelay,
                        )
                        .environment(\.font, .bible())
                        .id(replayCount)
                        // Not faded or offset in: animating those on a view holding
                        // `SelectionTextRenderer` text draws it off the main thread, which traps.
                    }
                }
                .padding(.horizontal, AppSpacing.xl)
            }
            .scrollBounceBehavior(.basedOnSize)

            Button("Done") {
                // After a finished session, ask once whether to remind them.
                // The system prompt only appears if iOS has never been asked.
                Task {
                    await NotificationScheduler.shared.offerRemindersAfterSession()
                    onDone()
                }
            }
            .buttonStyle(.primary)
            .padding(.horizontal, AppSpacing.xl)
            .padding(.bottom, AppSpacing.lg)
        }
        .task(id: replayCount) { await playEntrance() }
        // As the star springs into shape; see ``SessionCompleteMotion/starThudDelay``.
        .appHaptic(trigger: starThud) { _, thud in
            thud ? .starFormed : nil
        }
        #if DEBUG
        .overlay(alignment: .topTrailing) { SessionCompleteDebugMenu(replay: replay(preset:)) }
        #endif
    }

    // MARK: - Headline

    private var headline: some View {
        VStack(spacing: AppSpacing.sm) {
            Text("Session Complete!")
                .font(.app(.title2, weight: .semibold))

            if shownTotal > 0 {
                // Counts up and changes color along with the ring.
                AnimatedScore(progress: progress, correct: shownCorrect, total: shownTotal) { live in
                    Text("\(live.count) of \(shownTotal) correct")
                        .monospacedDigit()
                        .foregroundStyle(live.color)
                }
                .font(.app(.title3))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(shownCorrect) of \(shownTotal) correct")
            }

            Text(scoreMessage)
                .font(.app(.subheadline))
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
    }

    private var scoreMessage: String {
        guard shownTotal > 0 else { return "Good work!" }
        let pct = Double(shownCorrect) / Double(shownTotal)
        switch pct {
        case 1.0...: return "Perfect recall!"
        case 0.7...: return "Great job!"
        case 0.5...: return "Keep it up!"
        default: return "Practice makes perfect."
        }
    }

    // MARK: - Score being shown

    /// `correct`, except in a debug replay with a preset ("N of 100").
    private var shownCorrect: Int {
        #if DEBUG
            debugPreset ?? correct
        #else
            correct
        #endif
    }

    /// The total being shown: `total`, or 100 for a debug preset.
    private var shownTotal: Int {
        #if DEBUG
            debugPreset == nil ? total : 100
        #else
            total
        #endif
    }

    private var isPerfect: Bool {
        shownCorrect == shownTotal
    }

    /// The fraction of the circle the ring ends at.
    private var ringTarget: Double {
        shownTotal > 0 ? Double(shownCorrect) / Double(shownTotal) : 1
    }

    /// How long the ring takes to reach this session's score.
    private var ringDuration: Double {
        SessionCompleteMotion.ringDuration(score: ringTarget)
    }

    private var tiles: [StatTile] {
        StatTile.session(duration: duration, verseCount: verseCount, streak: streak, nextReview: nextReview)
    }

    // MARK: - Entrance

    /// Fills the ring, then brings the tiles in one by one. With Reduce Motion,
    /// everything appears at its final value straight away.
    private func playEntrance() async {
        guard progress == 0 else { return }

        if reduceMotion {
            progress = 1
            tilesShown = tiles.count
            ringLanded = true
            if isPerfect {
                starMorph = 1
                starGlow = 1
            }
            // No rumble without motion, but the landing tap still marks the end.
            SessionCompleteHaptics.playTap()
            return
        }

        // Start the haptic engine first so the rumble and ring begin together.
        await SessionCompleteHaptics.prepare()
        guard !Task.isCancelled else { return }

        let duration = ringDuration
        SessionCompleteHaptics.playFill(duration: duration)
        withAnimation(SessionCompleteMotion.ringAnimation(duration: duration)) {
            progress = 1
        }
        try? await Task.sleep(for: .seconds(duration))
        guard !Task.isCancelled else { return }

        withAnimation(.spring(duration: 0.5, bounce: 0.5)) {
            ringLanded = true
        }

        // The star forms while the tiles come in.
        async let star: Void = playStar()

        for index in 1 ... tiles.count {
            withAnimation(.spring(duration: 0.45, bounce: 0.25)) {
                tilesShown = index
            }
            try? await Task.sleep(for: .seconds(SessionCompleteMotion.tileStagger))
            guard !Task.isCancelled else { return }
        }
        await star
    }

    /// A perfect ring reshapes into a star, which glows once it has formed.
    private func playStar() async {
        guard isPerfect else { return }
        try? await Task.sleep(for: .seconds(0.15))
        guard !Task.isCancelled else { return }
        withAnimation(.spring(duration: 0.4, bounce: 0.4)) {
            starMorph = 1
        }
        try? await Task.sleep(for: .seconds(SessionCompleteMotion.starThudDelay))
        guard !Task.isCancelled else { return }
        starThud = true
        // The glow waits until the star has completely settled.
        try? await Task.sleep(for: .seconds(0.5 - SessionCompleteMotion.starThudDelay))
        guard !Task.isCancelled else { return }
        withAnimation(.easeIn(duration: 1)) {
            starGlow = 1
        }
    }

    /// When the heatmap washes on: after the ring and tiles have landed.
    private var heatmapRevealDelay: Duration {
        guard !reduceMotion else { return .zero }
        let lead = ringDuration + Double(tiles.count) * SessionCompleteMotion.tileStagger
        return .seconds(lead + SessionCompleteMotion.heatmapDelay)
    }

    // MARK: - Debug

    #if DEBUG
        private func replay(preset: Int?) {
            debugPreset = preset
            progress = 0
            tilesShown = 0
            ringLanded = false
            starMorph = 0
            starGlow = 0
            starThud = false
            replayCount += 1
        }
    #endif
}

#Preview {
    SessionCompleteView(
        nextReview: Calendar.current.date(byAdding: .day, value: 3, to: .now),
        correct: 9,
        total: 10,
        duration: 161,
        verseCount: 3,
        streak: 5,
        onDone: {},
    )
}

#Preview("With heatmap") {
    let passage = PreviewData.samplePassage
    SessionCompleteView(
        nextReview: Calendar.current.date(byAdding: .day, value: 3, to: .now),
        correct: 9,
        total: 10,
        duration: 161,
        verseCount: passage.orderedVerses.count,
        streak: 5,
        textSource: SessionTextSource(
            title: passage.reference,
            translation: passage.selectionKey.translation,
            key: passage.selectionKey,
            verses: passage.orderedVerses,
        ),
        onDone: {},
    )
    .modelContainer(PreviewData.container)
    .environment(PreviewData.bibleStore)
    .environment(\.font, .app())
}

#Preview("Perfect") {
    SessionCompleteView(
        nextReview: Calendar.current.date(byAdding: .day, value: 7, to: .now),
        correct: 10,
        total: 10,
        duration: 3723,
        verseCount: 1,
        streak: 1,
        onDone: {},
    )
}
