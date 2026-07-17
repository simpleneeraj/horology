import Foundation
import UserNotifications
import FocusKit

/// Owns all interaction with the system notification center for focus
/// sessions: "your break starts now", "session complete".
///
/// Design notes:
///  - Notifications are scheduled at ABSOLUTE dates the moment a session
///    starts (the engine emits one effect per boundary), so they fire even
///    if the app is quit or the phone locked.
///  - Permission is requested lazily on the FIRST session start — never at
///    app launch (permission prompts at launch feel hostile and convert
///    terribly).
///  - iOS allows max 64 pending local notifications app-wide. A pomodoro
///    cycle schedules 8; the budget manager in CP10 coordinates the rest
///    (alarms, chimes).
@MainActor
final class NotificationScheduler {

    /// Prefix that identifies session notifications so we can cancel ONLY
    /// ours without touching alarms or chimes.
    private static let idPrefix = "focus-boundary-"

    private let center = UNUserNotificationCenter.current()

    /// Ask for permission if we never have. `.timeSensitive` interruption
    /// is requested in the content below; on a free developer team the
    /// entitlement is absent and the system silently treats it as `.active`
    /// — exactly the graceful degradation we want.
    func ensurePermission() async {
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
    }

    func scheduleBoundary(at date: Date, segment: FocusConfiguration.SegmentKind, index: Int) {
        let content = UNMutableNotificationContent()
        switch segment {
        case .work:
            content.title = String(localized: "Focus block done")
            content.body = String(localized: "Nice work — time for a break.")
        case .shortBreak:
            content.title = String(localized: "Break's over")
            content.body = String(localized: "Back to it. You've got this.")
        case .longBreak:
            content.title = String(localized: "Session complete")
            content.body = String(localized: "Full pomodoro cycle finished. 🎉")
        }
        content.sound = .default
        content.interruptionLevel = .timeSensitive

        // A calendar trigger at the exact boundary date.
        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second], from: date
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(
            identifier: Self.idPrefix + String(index),
            content: content,
            trigger: trigger
        )
        center.add(request)
    }

    /// Cancels ONLY session-boundary notifications (never alarms/chimes).
    func cancelBoundaries() {
        center.getPendingNotificationRequests { requests in
            let ours = requests
                .map(\.identifier)
                .filter { $0.hasPrefix(Self.idPrefix) }
            self.center.removePendingNotificationRequests(withIdentifiers: ours)
        }
    }
}
