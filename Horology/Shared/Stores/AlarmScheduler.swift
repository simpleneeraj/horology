import Foundation
import UserNotifications

/// Turns `AlarmModel`s into scheduled local notifications, and keeps the
/// hourly chime topped up — all within iOS's hard limit of 64 pending
/// local notifications per app.
///
/// Identifier convention (prefixes let each feature cancel only its own):
///   focus-boundary-*   session segment ends   (NotificationScheduler)
///   timer-*            named timer endings    (TimersScreen)
///   alarm-*            alarms                 (here)
///   chime-*            hourly chime           (here)
///
/// Budget policy: alarms and timers are sacred (a missed alarm is a broken
/// promise); the chime is decorative, so IT absorbs any squeeze — we only
/// schedule as many chime notifications as the leftover budget allows.
@MainActor
enum AlarmScheduler {

    private static var center: UNUserNotificationCenter { .current() }

    // MARK: Alarms

    /// Re-syncs every notification to match the current set of alarms.
    /// Call after any alarm edit/toggle/delete.
    static func sync(alarms: [AlarmModel]) async {
        let pending = await center.pendingNotificationRequests()
        let old = pending.map(\.identifier).filter { $0.hasPrefix("alarm-") }
        center.removePendingNotificationRequests(withIdentifiers: old)

        for alarm in alarms where alarm.enabled {
            let content = UNMutableNotificationContent()
            content.title = alarm.label.isEmpty
                ? String(localized: "Alarm")
                : alarm.label
            content.body = String(localized: "It's time.")
            content.sound = .default
            content.interruptionLevel = .timeSensitive

            if alarm.repeatWeekdays.isEmpty {
                // One-shot: fire at the next occurrence of hour:minute.
                var components = DateComponents()
                components.hour = alarm.hour
                components.minute = alarm.minute
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                try? await center.add(UNNotificationRequest(
                    identifier: "alarm-\(alarm.alarmID)",
                    content: content,
                    trigger: trigger
                ))
            } else {
                // Repeating: one request per weekday (the API repeats
                // whatever components you give it).
                for weekday in alarm.repeatWeekdays {
                    var components = DateComponents()
                    components.weekday = weekday
                    components.hour = alarm.hour
                    components.minute = alarm.minute
                    let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
                    try? await center.add(UNNotificationRequest(
                        identifier: "alarm-\(alarm.alarmID)-\(weekday)",
                        content: content,
                        trigger: trigger
                    ))
                }
            }
        }
    }

    // MARK: Hourly chime

    struct ChimeSettings {
        var enabled: Bool
        var halfHourly: Bool
        /// Quiet hours: no chimes from `quietStart` up to `quietEnd`
        /// (wraps midnight, e.g. 22 → 8).
        var quietStart: Int
        var quietEnd: Int
    }

    /// Schedules the next ~24 h of chimes (fewer if the 64-slot budget is
    /// tight). Call on app foreground and whenever settings change —
    /// each call replaces the previous batch, so the window keeps rolling.
    static func refreshChime(_ settings: ChimeSettings, now: Date = .now) async {
        let pending = await center.pendingNotificationRequests()
        let oldChimes = pending.map(\.identifier).filter { $0.hasPrefix("chime-") }
        center.removePendingNotificationRequests(withIdentifiers: oldChimes)

        guard settings.enabled else { return }

        // Leave 8 slots of headroom for whatever the user does next
        // (starting a session schedules up to 8 boundaries at once).
        let used = pending.count - oldChimes.count
        let budget = max(64 - used - 8, 0)

        let calendar = Calendar.current
        var fireDates: [Date] = []
        // Start from the next full hour.
        var cursor = calendar.nextDate(
            after: now,
            matching: DateComponents(minute: 0, second: 0),
            matchingPolicy: .nextTime
        ) ?? now

        while fireDates.count < min(48, budget), cursor < now.addingTimeInterval(24 * 3600) {
            let hour = calendar.component(.hour, from: cursor)
            if !isQuiet(hour: hour, settings: settings) {
                fireDates.append(cursor)
                if settings.halfHourly {
                    fireDates.append(cursor.addingTimeInterval(1800))
                }
            }
            cursor = cursor.addingTimeInterval(3600)
        }

        for (index, date) in fireDates.prefix(budget).enumerated() {
            let content = UNMutableNotificationContent()
            content.title = String(localized: "🔔")
            content.body = Date.FormatStyle(date: .none, time: .shortened).format(date)
            content.sound = .default
            // Chimes are ambient — never time-sensitive, never urgent.
            content.interruptionLevel = .passive

            let components = calendar.dateComponents(
                [.year, .month, .day, .hour, .minute], from: date
            )
            try? await center.add(UNNotificationRequest(
                identifier: "chime-\(index)",
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            ))
        }
    }

    /// Is this hour inside the quiet window? Handles midnight wrap
    /// (22 → 8 means 22,23,0,…,7 are quiet).
    static func isQuiet(hour: Int, settings: ChimeSettings) -> Bool {
        if settings.quietStart == settings.quietEnd { return false }
        if settings.quietStart < settings.quietEnd {
            return hour >= settings.quietStart && hour < settings.quietEnd
        }
        return hour >= settings.quietStart || hour < settings.quietEnd
    }
}
