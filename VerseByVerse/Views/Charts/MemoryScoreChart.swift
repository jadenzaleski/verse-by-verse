//
//  MemoryScoreChart.swift
//  VerseByVerse
//
//  Created by Jaden Zaleski on 12/13/26.
//

import Charts
import SwiftData
import SwiftUI

/// One practice dot on a Memory Score chart: a completed session for a passage, a
/// single review for a verse. Reduced to plain values so the chart doesn't care which.
struct MemoryScorePractice: Identifiable, Equatable {
    let id: PersistentIdentifier
    let startDate: Date
    let endDate: Date?
    /// What the practice itself scored (0…1), shown while its dot is selected.
    let score: Double
}

/// The Memory Score over time for one or more verses. The curve is recomputed from each
/// verse's review snapshots with the same function the Memory Score card uses
/// (``MemoryScoreHistory``), so the two always agree and the line starts at what you
/// actually scored. The numbers come from ``MemoryScoreChartData``; this view only
/// draws them.
///
/// Both History charts are thin wrappers around this view (``PassageMemoryScoreChart``
/// and ``VerseMemoryScoreChart``), so they look and behave identically.
struct MemoryScoreChart: View {
    let practices: [MemoryScorePractice]
    let verses: [Verse]

    private typealias ChartData = MemoryScoreChartData<PersistentIdentifier>

    private let scheduler = FSRSScheduler()

    /// What the chart data depends on: the picker, the practices, and the review count
    /// (which changes whenever any verse is practiced, even from another screen).
    private struct RefreshKey: Equatable {
        let duration: ChartDuration
        let practices: [MemoryScorePractice]
        let reviewCount: Int
    }

    @State private var selectedPractice: MemoryScorePractice?
    @State private var selectedDuration: ChartDuration = .month
    @State private var selectedDate: Date?
    /// What `chartXSelection` reports; `selectedDate` is that snapped to a dot or clamped to the curve.
    @State private var rawSelectedDate: Date?

    /// Built once per refresh, not per body evaluation or drag frame — rebuilding the
    /// review snapshots faults every `VerseReview`.
    @State private var data: ChartData?

    private var activeRetention: Double {
        score(at: selectedDate ?? Date())
    }

    /// The relationship order behind `practices` isn't stable, and `RefreshKey` compares
    /// arrays in order, so an unordered list could refresh the chart for nothing.
    private var orderedPractices: [MemoryScorePractice] {
        practices.sorted { $0.startDate < $1.startDate }
    }

    private var reviewCount: Int {
        verses.reduce(0) { $0 + ($1.reviews?.count ?? 0) }
    }

    /// Against every review, so it is right even when the latest practice is outside
    /// the window. Before the first refresh it falls back to a direct computation.
    private func score(at date: Date) -> Double {
        if let data {
            return data.score(at: date)
        }
        return MemoryScoreHistory.score(at: date, verses: verses.map(\.reviewSnapshots), scheduler: scheduler)
    }

    private func refreshData() {
        data = ChartData(
            duration: selectedDuration,
            now: Date(),
            sessions: practices.map {
                ChartData.SessionInput(id: $0.id, startDate: $0.startDate, endDate: $0.endDate)
            },
            snapshots: verses.map(\.reviewSnapshots),
            scheduler: scheduler,
        )
    }

    private var lineGradient: LinearGradient {
        guard let span = data?.gradientSpan else {
            // Flat (or empty): one colour, the score it sits at.
            return LinearGradient(
                colors: [.score(data?.curve.last?.score ?? 0)], startPoint: .bottom, endPoint: .top,
            )
        }
        // Hard stops at the shared score bands, so the line's colour at any height is `Color.score`
        // of that height — the same as the readout above it.
        return LinearGradient(
            stops: [
                .init(color: .red, location: 0),
                .init(color: .red, location: ScoreBand.orange),
                .init(color: .orange, location: ScoreBand.orange),
                .init(color: .orange, location: ScoreBand.green),
                .init(color: .green, location: ScoreBand.green),
                .init(color: .green, location: 1),
            ],
            startPoint: UnitPoint(x: 0, y: span.startY),
            endPoint: UnitPoint(x: 0, y: span.endY),
        )
    }

    private func select(at date: Date) {
        switch data?.selection(at: date) {
        case let .marker(marker):
            selectedDate = marker.date
            selectedPractice = practices.first { $0.id == marker.id }
        case let .moment(moment):
            selectedDate = moment
            selectedPractice = nil
        case nil:
            break
        }
    }

    var body: some View {
        VStack {
            Picker("Duration", selection: $selectedDuration) {
                ForEach(ChartDuration.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)

            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(Int(activeRetention * 100))%")
                        .font(.app(.largeTitle, weight: .semibold))
                        .contentTransition(.numericText())
                        .foregroundStyle(Color.score(activeRetention))

                    Text(selectedDate?.formatted(.dateTime.month().day().hour().minute()) ?? "CURRENT MEMORY SCORE")
                        .font(.app(.caption))
                        .foregroundColor(.secondary)
                }

                Spacer()
                if let practice = selectedPractice {
                    VStack(alignment: .trailing) {
                        Text("\(Int(practice.score * 100))%")
                            .font(.app(.largeTitle, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Text("PRACTICE SCORE")
                            .font(.app(.caption))
                            .foregroundColor(.secondary)
                    }
                    .transition(.opacity.combined(with: .move(edge: .trailing)))
                }
            }
            .animation(.spring(), value: selectedPractice)
            .animation(.easeOut(duration: 0.1), value: activeRetention)

            Chart {
                // Retention Curve (Line)
                ForEach(data?.curve ?? []) { point in
                    LineMark(
                        x: .value("Date", point.date),
                        y: .value("Memory Score", point.score),
                    )
                    .foregroundStyle(lineGradient)
                }

                // Practices (Points, on the line)
                ForEach(data?.markers ?? []) { marker in
                    PointMark(
                        x: .value("Date", marker.date),
                        y: .value("Memory Score", marker.score),
                    )
                    .symbol {
                        let isSelected = selectedPractice?.id == marker.id
                        HollowChartDot(
                            color: .score(marker.score),
                            diameter: isSelected ? 14 : 10,
                            isFilled: isSelected,
                        )
                    }
                }

                if let selectedDate {
                    RuleMark(x: .value("Date", selectedDate))
                        .foregroundStyle(.secondary)
                        .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 5]))
                }
            }
            .chartYScale(domain: 0 ... 1)
            .chartXAxis {
                AxisMarks()
            }
            .chartYAxis {
                AxisMarks(
                    values: [0, 0.5, 1],
                ) {
                    AxisValueLabel(format: Decimal.FormatStyle.Percent.percent)
                }

                AxisMarks(
                    values: [0, 0.25, 0.5, 0.75, 1.0],
                ) {
                    AxisGridLine()
                }
            }
            .compositingGroup() // lets HollowChartDot knock its centre out of the line
            // Apple's selection gesture: horizontal drags scrub, vertical swipes still scroll the page.
            .chartXSelection(value: $rawSelectedDate)
            .onChange(of: rawSelectedDate) { _, date in
                if let date {
                    select(at: date)
                } else {
                    selectedPractice = nil
                    selectedDate = nil
                }
            }
            .frame(height: 220)
            .padding(.top, AppSpacing.md)
        }
        .task(id: RefreshKey(duration: selectedDuration, practices: orderedPractices, reviewCount: reviewCount)) {
            refreshData()
        }
    }
}
