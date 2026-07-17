import Foundation
import SwiftData

/// One alarm. Honesty note that shapes this whole feature: third-party
/// alarms on iOS are LOCAL NOTIFICATIONS — they ring like a notification,
/// and they cannot ring if notifications are denied or the phone is off.
/// The UI says so plainly instead of pretending to be the built-in Clock.
@Model
final class AlarmModel {
    var alarmID: UUID = UUID()
    var hour: Int = 7
    var minute: Int = 0
    var label: String = ""
    var enabled: Bool = true
    /// Repeat days as a bitmask using Calendar weekday numbers
    /// (bit 1 = Sunday … bit 7 = Saturday). 0 = one-shot alarm.
    var repeatDaysMask: Int = 0
    var createdAt: Date = Date.now

    init(hour: Int, minute: Int, label: String = "", repeatDaysMask: Int = 0) {
        self.hour = hour
        self.minute = minute
        self.label = label
        self.repeatDaysMask = repeatDaysMask
    }

    /// Calendar weekday numbers (1 = Sunday … 7 = Saturday) this alarm
    /// repeats on.
    var repeatWeekdays: [Int] {
        (1...7).filter { repeatDaysMask & (1 << $0) != 0 }
    }

    func togglesWeekday(_ weekday: Int) -> Bool {
        repeatDaysMask & (1 << weekday) != 0
    }

    func setWeekday(_ weekday: Int, on: Bool) {
        if on {
            repeatDaysMask |= (1 << weekday)
        } else {
            repeatDaysMask &= ~(1 << weekday)
        }
    }
}
