import Foundation
import FocusKit

/// One local calendar day, e.g. 2026-07-10 — *in whatever time zone the
/// stats were computed for*. Deliberately NOT a `Date`: a Date is an
/// instant; this is a box on a calendar.
public struct DayKey: Sendable, Hashable, Comparable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    public static func < (lhs: DayKey, rhs: DayKey) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    public var description: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }
}

/// Everything the heatmap needs to know about one day.
public struct DayStat: Sendable, Equatable {
    public let day: DayKey
    public let focusedMinutes: Int
    public let sessionCount: Int
    /// Did this day earn its streak mark?
    public let qualifies: Bool
    /// Heatmap intensity 0–4 (spec: 0 / 1–24 / 25–59 / 60–119 / ≥120 min).
    public let level: Int
}

/// The computed streak state — a pure function of (records, zone, now).
public struct StreakStats: Sendable, Equatable {
    public let currentStreak: Int
    public let longestStreak: Int
    public let todayQualifies: Bool
    public let days: [DayKey: DayStat]
}

/// The streak rules, spelled out (these ARE the spec):
///
///  • A day **qualifies** if it has a *completed* focus session of ≥10
///    minutes that ended that day, OR ≥25 total focused minutes.
///  • Sessions crossing local midnight split their minutes across both days.
///  • Records are UTC; days are derived HERE, in the caller's zone. Fly from
///    Delhi to New York and the same history is simply re-read through the
///    new lens — a streak can re-bucket but never unfairly break.
///  • An unfinished *today* never breaks the streak: the current streak is
///    counted from yesterday, and today only ever ADDS to it.
public enum StreakEngine {

    public static func stats(
        records: [SessionRecord],
        timeZone: TimeZone,
        calendar baseCalendar: Calendar,
        asOf now: Date
    ) -> StreakStats {
        var calendar = baseCalendar
        calendar.timeZone = timeZone

        // Pass 1 — attribute each focus record's minutes to local days.
        var secondsPerDay: [DayKey: Double] = [:]
        var sessionsPerDay: [DayKey: Int] = [:]
        var completionQualifiedDays: Set<DayKey> = []

        for record in records where record.kind == .focus {
            let span = record.endUTC.timeIntervalSince(record.startUTC)

            if span <= 0 {
                // Degenerate record: give everything to its start day.
                let day = dayKey(for: record.startUTC, calendar: calendar)
                secondsPerDay[day, default: 0] += Double(record.focusedSeconds)
                sessionsPerDay[day, default: 0] += 1
            } else {
                // Walk midnight to midnight, handing each slice its share
                // of the focused seconds (proportional to wall time).
                var cursor = record.startUTC
                while cursor < record.endUTC {
                    let nextMidnight = startOfNextDay(after: cursor, calendar: calendar)
                    let sliceEnd = min(nextMidnight, record.endUTC)
                    let fraction = sliceEnd.timeIntervalSince(cursor) / span
                    let day = dayKey(for: cursor, calendar: calendar)
                    secondsPerDay[day, default: 0] += Double(record.focusedSeconds) * fraction
                    sessionsPerDay[day, default: 0] += 1
                    cursor = sliceEnd
                }
            }

            // Rule A: a completed ≥10-minute session stamps the day it
            // ENDED on (that's the day you finished the work).
            if record.completed && record.focusedSeconds >= 10 * 60 {
                completionQualifiedDays.insert(dayKey(for: record.endUTC, calendar: calendar))
            }
        }

        // Pass 2 — fold into per-day stats.
        var days: [DayKey: DayStat] = [:]
        for (day, seconds) in secondsPerDay {
            let minutes = Int(seconds / 60)
            let qualifies = completionQualifiedDays.contains(day) || minutes >= 25
            days[day] = DayStat(
                day: day,
                focusedMinutes: minutes,
                sessionCount: sessionsPerDay[day] ?? 0,
                qualifies: qualifies,
                level: level(forMinutes: minutes)
            )
        }

        // Pass 3 — streaks.
        let today = dayKey(for: now, calendar: calendar)
        let todayQualifies = days[today]?.qualifies ?? false

        var currentStreak = 0
        // Count back from today if it already qualifies, else from
        // yesterday — an unfinished today must never break the run.
        var cursor = todayQualifies ? today : previousDay(of: today, calendar: calendar)
        while days[cursor]?.qualifies == true {
            currentStreak += 1
            cursor = previousDay(of: cursor, calendar: calendar)
        }

        // Longest run anywhere in history.
        var longestStreak = 0
        var run = 0
        var previous: DayKey?
        for day in days.keys.filter({ days[$0]!.qualifies }).sorted() {
            if let previous, previousDay(of: day, calendar: calendar) == previous {
                run += 1
            } else {
                run = 1
            }
            longestStreak = max(longestStreak, run)
            previous = day
        }

        return StreakStats(
            currentStreak: max(currentStreak, 0),
            longestStreak: max(longestStreak, currentStreak),
            todayQualifies: todayQualifies,
            days: days
        )
    }

    /// The spec's intensity buckets.
    static func level(forMinutes minutes: Int) -> Int {
        switch minutes {
        case ..<1: 0
        case 1..<25: 1
        case 25..<60: 2
        case 60..<120: 3
        default: 4
        }
    }

    // MARK: Calendar helpers (all zone-aware via the passed calendar)

    public static func dayKey(for date: Date, calendar: Calendar) -> DayKey {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return DayKey(year: c.year!, month: c.month!, day: c.day!)
    }

    static func date(of day: DayKey, calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day))!
    }

    public static func previousDay(of day: DayKey, calendar: Calendar) -> DayKey {
        let d = calendar.date(byAdding: .day, value: -1, to: date(of: day, calendar: calendar))!
        return dayKey(for: d, calendar: calendar)
    }

    static func startOfNextDay(after date: Date, calendar: Calendar) -> Date {
        // DST-safe: let the calendar find the next real midnight (which can
        // be 23 or 25 hours away on transition days).
        calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: date))!
    }
}
