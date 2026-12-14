//
//  WeeklySessionsChart.swift
//  VerseByVerse
//
//  Created by Jaden Zaleski on 6/10/26.
//

import Charts
import SwiftUI

/// One day's completed-session count. Its id is the day itself, so a re-render keeps the
/// same marks instead of treating every one as new.
struct SessionDayCount: Identifiable, Equatable {
    let date: Date
    let count: Int

    var id: Date {
        date
    }

    /// One entry per day from the earliest completed session (or `minimumDays` ago, whichever
    /// is earlier) through today, zero-filled so the line is continuous.
    static func days(
        from sessions: [PracticeSession], minimumDays: Int, calendar: Calendar = .current,
    ) -> [SessionDayCount] {
        let counts = sessions.completedCountsByDay(calendar: calendar)
        let today = calendar.startOfDay(for: Date())
        let earliest = counts.keys.min() ?? today
        let windowStart = calendar.date(byAdding: .day, value: -(minimumDays - 1), to: today) ?? today
        var day = min(earliest, windowStart)
        var result: [SessionDayCount] = []
        while day <= today {
            result.append(SessionDayCount(date: day, count: counts[day] ?? 0))
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return result
    }
}

/// A continuously-scrolling daily practice-sessions chart, modeled on the
/// Health app's Resting Heart Rate graph: a 7-day window that snaps to days,
/// with the visible window's average shown above. Tapping a day reveals a rule
/// line and that day's detail in the header.
///
/// This only turns the sessions into per-day counts, once per change to them. The
/// scroll position and selection change every frame while the chart is dragged, so they
/// live in ``WeeklySessionsChartContent``, which never touches a model object.
struct WeeklySessionsChart: View {
    let sessions: [PracticeSession]

    var body: some View {
        WeeklySessionsChartContent(days: SessionDayCount.days(from: sessions, minimumDays: 7))
    }
}

private struct WeeklySessionsChartContent: View {
    let days: [SessionDayCount]

    /// Leading (earliest) edge of the visible 7-day window. Drives the average.
    @State private var scrollPositionX: Date
    /// The day the user tapped, if any.
    @State private var rawSelectedDate: Date?

    private let calendar = Calendar.current
    private let visibleDayCount = 7

    init(days: [SessionDayCount]) {
        self.days = days
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        // Default to the most recent 7-day window.
        _scrollPositionX = State(initialValue: cal.date(byAdding: .day, value: -6, to: today) ?? today)
    }

    /// Consistent Y domain so busy windows visibly stand taller. The `+ 1`
    /// gives the topmost dot headroom so it isn't clipped at the edge.
    private var yDomain: ClosedRange<Double> {
        0 ... (Double(max(days.map(\.count).max() ?? 0, 3)) + 1)
    }

    private var windowStart: Date {
        calendar.startOfDay(for: scrollPositionX)
    }

    private var windowEnd: Date {
        calendar.date(byAdding: .day, value: visibleDayCount - 1, to: windowStart) ?? windowStart
    }

    private var visibleDays: [SessionDayCount] {
        days.filter { $0.date >= windowStart && $0.date <= windowEnd }
    }

    private var visibleAverage: Double {
        let visible = visibleDays
        guard !visible.isEmpty else { return 0 }
        return Double(visible.reduce(0) { $0 + $1.count }) / Double(visible.count)
    }

    private var selectedDay: SessionDayCount? {
        guard let rawSelectedDate else { return nil }
        let day = calendar.startOfDay(for: rawSelectedDate)
        return days.first { $0.date == day }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text("Practice Sessions")
                .font(.app(.title3))
                .padding(.horizontal)

            header
                .padding(.horizontal)

            chart
                .padding(.horizontal)
        }
        .padding(.vertical)
    }

    // MARK: - Header

    @ViewBuilder
    private var header: some View {
        if let selectedDay {
            statHeader(
                caption: selectedDay.date.formatted(.dateTime.weekday(.wide)).uppercased(),
                value: "\(selectedDay.count)",
                unit: selectedDay.count == 1 ? "session" : "sessions",
                subtitle: selectedDay.date.formatted(.dateTime.month(.wide).day().year()),
            )
        } else {
            statHeader(
                caption: "AVERAGE",
                value: averageString,
                unit: "sessions/day",
                subtitle: "\(windowStart.formatted(.dateTime.month(.abbreviated).day())) – "
                    + windowEnd.formatted(.dateTime.month(.abbreviated).day()),
            )
        }
    }

    private func statHeader(caption: String, value: String, unit: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xxs) {
            Text(caption)
                .font(.app(.caption, weight: .semibold))
                .foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: AppSpacing.xs) {
                Text(value)
                    .font(.app(.largeTitle, weight: .bold))
                    .contentTransition(.numericText())
                Text(unit)
                    .font(.app(.subheadline))
                    .foregroundStyle(.secondary)
            }
            Text(subtitle)
                .font(.app(.caption))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .animation(.easeOut(duration: 0.15), value: value)
    }

    private var averageString: String {
        let avg = visibleAverage
        return avg == avg.rounded() ? String(Int(avg)) : avg.formatted(.number.precision(.fractionLength(1)))
    }

    // MARK: - Chart

    private var chart: some View {
        Chart {
            ForEach(days) { day in
                LineMark(
                    x: .value("Day", day.date, unit: .day),
                    y: .value("Sessions", day.count),
                )
                .interpolationMethod(.linear)
                .foregroundStyle(Color.appAccent)

                PointMark(
                    x: .value("Day", day.date, unit: .day),
                    y: .value("Sessions", day.count),
                )
                .symbol {
                    HollowChartDot(color: .appAccent, diameter: 9, lineWidth: 2)
                }
            }

            if let selectedDay {
                RuleMark(x: .value("Day", selectedDay.date, unit: .day))
                    .foregroundStyle(Color.secondary.opacity(0.4))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))

                PointMark(
                    x: .value("Day", selectedDay.date, unit: .day),
                    y: .value("Sessions", selectedDay.count),
                )
                .foregroundStyle(Color.appAccent)
                .symbolSize(90)
            }
        }
        .chartYScale(domain: yDomain)
        .chartXVisibleDomain(length: 86400 * visibleDayCount)
        .chartScrollableAxes(.horizontal)
        .chartScrollPosition(x: $scrollPositionX)
        .chartScrollTargetBehavior(.valueAligned(matching: DateComponents(hour: 0)))
        .chartXSelection(value: $rawSelectedDate)
        .chartXAxis {
            AxisMarks(values: .stride(by: .day)) {
                AxisGridLine()
                AxisValueLabel(format: .dateTime.weekday(.abbreviated))
            }
        }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) {
                AxisGridLine()
                AxisValueLabel()
            }
        }
        .compositingGroup() // lets HollowChartDot knock its centre out of the line
        .frame(height: 200)
    }
}

#Preview {
    let now = Date()
    let cal = Calendar.current
    let sessions: [PracticeSession] = (0 ..< 80).map { _ in
        let day = cal.date(byAdding: .day, value: -Int.random(in: 0 ..< 60), to: now) ?? now
        let session = PracticeSession(startDate: day)
        session.endDate = day.addingTimeInterval(300)
        session.score = 0.8
        return session
    }

    WeeklySessionsChart(sessions: sessions)
        .environment(\.font, .app())
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: AppRadius.lg))
        .padding()
}
