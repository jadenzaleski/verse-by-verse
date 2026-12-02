//
//  NotificationsSection.swift
//  VerseByVerse
//

import SwiftUI

/// Settings: the daily and streak reminders and the due-count badge.
struct NotificationsSection: View {
    @Environment(\.openURL) private var openURL
    @AppStorage(.dailyReminderEnabled) private var dailyReminderEnabled = false
    @AppStorage(.dailyReminderMinutes) private var dailyReminderMinutes = NotificationPreferences
        .defaultDailyReminderMinutes
    @AppStorage(.streakReminderEnabled) private var streakReminderEnabled = false
    @AppStorage(.dueBadgeEnabled) private var dueBadgeEnabled = false

    private let scheduler = NotificationScheduler.shared

    @State private var showNotificationsDenied = false

    var body: some View {
        section
            .task {
                await scheduler.refreshAuthorizationStatus()
            }
            .onChange(of: dailyReminderMinutes) {
                scheduler.refresh()
            }
            .alert("Notifications Are Off", isPresented: $showNotificationsDenied) {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                        openURL(url)
                    }
                }
                Button("Not Now", role: .cancel) {}
            } message: {
                Text("Turn on notifications for Verse by Verse in the Settings app to get reminders.")
            }
    }

    private var section: some View {
        Section {
            notificationToggle(
                "Daily Reminder",
                image: "lucide.bell",
                isOn: $dailyReminderEnabled,
                hint: "Reminds you once a day when reviews are due",
            )
            if dailyReminderEnabled {
                HStack {
                    Label("Time", image: "lucide.clock")
                    Spacer()
                    DatePicker("", selection: reminderTime, displayedComponents: .hourAndMinute)
                }
            }

            notificationToggle(
                "Streak Reminder",
                image: "lucide.flame",
                isOn: $streakReminderEnabled,
                hint: "Reminds you at 8 PM when your streak is about to end",
            )

            notificationToggle(
                "Due Count Badge",
                image: "lucide.bell.dot",
                isOn: $dueBadgeEnabled,
                hint: "Shows how many reviews are due on the app icon",
            )
        } header: {
            Text("NOTIFICATIONS")
                .font(Font.app(.footnote, weight: .semibold))
        } footer: {
            Text("""
            Daily Reminder only goes out on days when something is due.
            """)
            .font(.app(.caption2))
        }
    }

    /// The reminder time as a `Date` for the picker; stored as minutes after midnight.
    private var reminderTime: Binding<Date> {
        Binding {
            let calendar = Calendar.current
            return calendar.date(
                bySettingHour: dailyReminderMinutes / 60,
                minute: dailyReminderMinutes % 60,
                second: 0,
                of: .now,
            ) ?? .now
        } set: { newValue in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            dailyReminderMinutes = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        }
    }

    /// A switch that asks for notification permission the first time it is
    /// turned on, and turns itself back off if the answer is no.
    private func notificationToggle(
        _ title: String,
        image: String,
        isOn: Binding<Bool>,
        hint: String,
    ) -> some View {
        Toggle(isOn: Binding(
            get: { isOn.wrappedValue },
            set: { newValue in
                isOn.wrappedValue = newValue
                Task { await notificationSettingChanged(isOn, enabled: newValue) }
            },
        )) {
            Label(title, image: image)
        }
        .accessibilityHint(hint)
    }

    private func notificationSettingChanged(_ setting: Binding<Bool>, enabled: Bool) async {
        if enabled, await !scheduler.requestAuthorizationIfNeeded() {
            setting.wrappedValue = false
            showNotificationsDenied = true
        }
        scheduler.refresh()
    }
}
