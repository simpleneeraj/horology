import Foundation
import Testing
import FocusKit
@testable import StreakKit

// Test-first: the streak rules from the spec, written down BEFORE the
// engine exists. The golden invariant: records are UTC instants; *days* are
// derived at evaluation time in the CALLER's time zone — so travel can
// re-bucket days but can never corrupt or unfairly break a streak.

private func instant(_ iso: String) -> Date {
    ISO8601DateFormatter().date(from: iso)!
}

private func zone(_ id: String) -> TimeZone { TimeZone(identifier: id)! }

private let gregorian = Calendar(identifier: .gregorian)

/// A completed focus record of `minutes` starting at `start`.
private func focus(_ start: String, minutes: Int, completed: Bool = true) -> SessionRecord {
    let s = instant(start)
    return SessionRecord(
        startUTC: s,
        endUTC: s.addingTimeInterval(TimeInterval(minutes * 60)),
        kind: .focus,
        completed: completed,
        focusedSeconds: minutes * 60
    )
}

private func stats(
    _ records: [SessionRecord],
    tz: String,
    asOf: String
) -> StreakStats {
    StreakEngine.stats(
        records: records,
        timeZone: zone(tz),
        calendar: gregorian,
        asOf: instant(asOf)
    )
}

@Suite("Day qualification rules")
struct QualificationTests {

    @Test("A completed 25-minute session qualifies the day (level 2)")
    func completedPomodoroQualifies() {
        let s = stats(
            [focus("2026-07-10T05:00:00Z", minutes: 25)],
            tz: "Asia/Kolkata",
            asOf: "2026-07-10T15:00:00Z"
        )
        let day = DayKey(year: 2026, month: 7, day: 10)
        #expect(s.days[day]?.qualifies == true)
        #expect(s.days[day]?.level == 2)
        #expect(s.todayQualifies)
    }

    @Test("A completed 10-minute session qualifies on its own")
    func tenMinuteCompletedQualifies() {
        let s = stats(
            [focus("2026-07-10T05:00:00Z", minutes: 10)],
            tz: "Asia/Kolkata",
            asOf: "2026-07-10T15:00:00Z"
        )
        #expect(s.days[DayKey(year: 2026, month: 7, day: 10)]?.qualifies == true)
    }

    @Test("An abandoned 20-minute session does NOT qualify (level 1 though)")
    func abandonedTwentyDoesNot() {
        let s = stats(
            [focus("2026-07-10T05:00:00Z", minutes: 20, completed: false)],
            tz: "Asia/Kolkata",
            asOf: "2026-07-10T15:00:00Z"
        )
        let day = s.days[DayKey(year: 2026, month: 7, day: 10)]
        #expect(day?.qualifies == false)
        #expect(day?.level == 1)
    }

    @Test("Abandoned scraps totaling ≥25 minutes DO qualify (rule B)")
    func scrapsTotaling25Qualify() {
        let s = stats(
            [
                focus("2026-07-10T05:00:00Z", minutes: 15, completed: false),
                focus("2026-07-10T09:00:00Z", minutes: 12, completed: false),
            ],
            tz: "Asia/Kolkata",
            asOf: "2026-07-10T15:00:00Z"
        )
        let day = s.days[DayKey(year: 2026, month: 7, day: 10)]
        #expect(day?.qualifies == true)
        #expect(day?.focusedMinutes == 27)
        #expect(day?.sessionCount == 2)
    }

    @Test("Two tiny completed sessions (< 10 min each, < 25 total) do not qualify")
    func tinySessionsDoNot() {
        let s = stats(
            [
                focus("2026-07-10T05:00:00Z", minutes: 5),
                focus("2026-07-10T09:00:00Z", minutes: 5),
            ],
            tz: "Asia/Kolkata",
            asOf: "2026-07-10T15:00:00Z"
        )
        #expect(s.days[DayKey(year: 2026, month: 7, day: 10)]?.qualifies == false)
    }

    @Test("Level thresholds: 24→1, 25→2, 60→3, 120→4")
    func levelBuckets() {
        for (minutes, expected) in [(24, 1), (25, 2), (60, 3), (120, 4)] {
            let s = stats(
                [focus("2026-07-10T02:00:00Z", minutes: minutes, completed: false)],
                tz: "Asia/Kolkata",
                asOf: "2026-07-10T15:00:00Z"
            )
            #expect(
                s.days[DayKey(year: 2026, month: 7, day: 10)]?.level == expected,
                "\(minutes) minutes should be level \(expected)"
            )
        }
    }
}

@Suite("Midnight-crossing sessions")
struct MidnightSplitTests {

    @Test("A 23:50–00:20 IST session splits 10/20 across the two days")
    func splitAcrossMidnight() {
        // 18:20 UTC = 23:50 IST July 10; ends 18:50 UTC = 00:20 IST July 11.
        let s = stats(
            [focus("2026-07-10T18:20:00Z", minutes: 30)],
            tz: "Asia/Kolkata",
            asOf: "2026-07-11T15:00:00Z"
        )
        let day1 = s.days[DayKey(year: 2026, month: 7, day: 10)]
        let day2 = s.days[DayKey(year: 2026, month: 7, day: 11)]
        #expect(day1?.focusedMinutes == 10)
        #expect(day2?.focusedMinutes == 20)
        // The completed ≥10-min session qualifies the day it ENDED on.
        #expect(day2?.qualifies == true)
        #expect(day1?.qualifies == false)
    }
}

@Suite("Streak counting")
struct StreakCountTests {

    /// Three consecutive days of one pomodoro each, July 8–10.
    private var threeDays: [SessionRecord] {
        [
            focus("2026-07-08T05:00:00Z", minutes: 25),
            focus("2026-07-09T05:00:00Z", minutes: 25),
            focus("2026-07-10T05:00:00Z", minutes: 25),
        ]
    }

    @Test("An unfinished today never breaks the streak")
    func unfinishedTodayKeepsStreak() {
        // asOf July 11 morning IST, no session yet today.
        let s = stats(threeDays, tz: "Asia/Kolkata", asOf: "2026-07-11T03:00:00Z")
        #expect(s.currentStreak == 3)
        #expect(s.todayQualifies == false)
    }

    @Test("Today's session extends the streak to 4")
    func todayExtends() {
        let s = stats(
            threeDays + [focus("2026-07-11T05:00:00Z", minutes: 25)],
            tz: "Asia/Kolkata",
            asOf: "2026-07-11T15:00:00Z"
        )
        #expect(s.currentStreak == 4)
        #expect(s.todayQualifies)
    }

    @Test("A missed day two days ago resets the current streak, not the record")
    func gapResets() {
        // Sessions July 5, 6, then 8, 9 — asOf July 10 (nothing yet today).
        let s = stats(
            [
                focus("2026-07-05T05:00:00Z", minutes: 25),
                focus("2026-07-06T05:00:00Z", minutes: 25),
                focus("2026-07-08T05:00:00Z", minutes: 25),
                focus("2026-07-09T05:00:00Z", minutes: 25),
            ],
            tz: "Asia/Kolkata",
            asOf: "2026-07-10T03:00:00Z"
        )
        #expect(s.currentStreak == 2)
        #expect(s.longestStreak == 2)
    }

    @Test("Longest streak remembers a better past run")
    func longestRemembered() {
        let s = stats(
            [
                focus("2026-07-01T05:00:00Z", minutes: 25),
                focus("2026-07-02T05:00:00Z", minutes: 25),
                focus("2026-07-03T05:00:00Z", minutes: 25),
                focus("2026-07-08T05:00:00Z", minutes: 25),
            ],
            tz: "Asia/Kolkata",
            asOf: "2026-07-08T15:00:00Z"
        )
        #expect(s.currentStreak == 1)
        #expect(s.longestStreak == 3)
    }
}

@Suite("Timezone travel — the streak survives flights")
struct TravelTests {

    /// Daily sessions at 15:00 UTC, March 1–3 2026. 15:00 UTC is the same
    /// calendar date in BOTH Delhi (20:30) and New York (10:00) — so the
    /// same records give a 3-day streak through either lens.
    private var dailyRecords: [SessionRecord] {
        [
            focus("2026-03-01T15:00:00Z", minutes: 25),
            focus("2026-03-02T15:00:00Z", minutes: 25),
            focus("2026-03-03T15:00:00Z", minutes: 25),
        ]
    }

    @Test("Same records, Delhi lens: streak 3")
    func delhiLens() {
        let s = stats(dailyRecords, tz: "Asia/Kolkata", asOf: "2026-03-04T03:00:00Z")
        #expect(s.currentStreak == 3)
    }

    @Test("Same records, New York lens after landing: still streak 3")
    func newYorkLens() {
        let s = stats(dailyRecords, tz: "America/New_York", asOf: "2026-03-04T03:00:00Z")
        #expect(s.currentStreak == 3)
    }

    @Test("Late-UTC sessions re-bucket across zones but keep streak length")
    func lateSessionsRebucket() {
        // 20:00 UTC = next day 01:30 in IST, same day 15:00 in NY.
        let records = [
            focus("2026-03-01T20:00:00Z", minutes: 25),
            focus("2026-03-02T20:00:00Z", minutes: 25),
            focus("2026-03-03T20:00:00Z", minutes: 25),
        ]
        // IST sees days Mar 2, 3, 4; NY sees Mar 1, 2, 3.
        let ist = stats(records, tz: "Asia/Kolkata", asOf: "2026-03-04T10:00:00Z")
        let ny = stats(records, tz: "America/New_York", asOf: "2026-03-04T10:00:00Z")
        #expect(ist.currentStreak == 3)
        #expect(ist.days[DayKey(year: 2026, month: 3, day: 4)]?.qualifies == true)
        #expect(ny.currentStreak == 3)
        #expect(ny.days[DayKey(year: 2026, month: 3, day: 3)]?.qualifies == true)
    }

    @Test("A session on the 23-hour spring-forward day still counts normally")
    func dstDayCounts() {
        // March 8 2026 has only 23 local hours in New York.
        let s = stats(
            [focus("2026-03-08T15:00:00Z", minutes: 25)],
            tz: "America/New_York",
            asOf: "2026-03-08T22:00:00Z"
        )
        #expect(s.days[DayKey(year: 2026, month: 3, day: 8)]?.qualifies == true)
        #expect(s.currentStreak == 1)
    }
}

@Suite("Heatmap grid")
struct HeatmapGridTests {

    @Test("Grid spans the requested weeks and flags today")
    func gridShape() {
        let asOf = "2026-07-10T15:00:00Z" // a Friday
        let s = stats(
            [focus("2026-07-10T05:00:00Z", minutes: 25)],
            tz: "Asia/Kolkata",
            asOf: asOf
        )
        let grid = StreakEngine.heatmap(
            s,
            weeks: 10,
            timeZone: zone("Asia/Kolkata"),
            calendar: gregorian,
            asOf: instant(asOf)
        )
        #expect(grid.weeks.count == 10)
        // Exactly one cell is "today", and it's in the final week.
        let todayCells = grid.weeks.flatMap { $0 }.compactMap { $0 }.filter(\.isToday)
        #expect(todayCells.count == 1)
        #expect(todayCells.first?.day == DayKey(year: 2026, month: 7, day: 10))
        #expect(todayCells.first?.stat?.level == 2)
        // Days after today exist in the final week but are nil (not drawn).
        let lastWeek = grid.weeks.last!
        #expect(lastWeek.contains { $0 == nil })
    }
}
