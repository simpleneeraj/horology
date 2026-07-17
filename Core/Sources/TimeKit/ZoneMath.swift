import Foundation

/// Whether a remote city's calendar date differs from yours at one instant.
///
/// At 9 PM Wednesday in New York it is already 7:30 AM *Thursday* in Delhi.
/// The offset alone ("+10h 30m") doesn't tell you that — this does.
public enum DayShift: Sendable, Equatable {
    case yesterday
    case sameDay
    case tomorrow
}

/// The difference between two time zones at one specific instant.
///
/// "At one specific instant" is the key idea: offsets are NOT constant.
/// New York is 10h30m behind Delhi in January but only 9h30m behind in
/// July, because the US observes daylight saving and India doesn't.
/// That's why there is no plain `delta(home:remote:)` without a date.
public struct OffsetDelta: Sendable, Equatable {
    /// Remote minus home, in seconds. Positive = remote is ahead.
    public let seconds: Int
    /// Is the remote city on yesterday's/today's/tomorrow's calendar date?
    public let dayShift: DayShift

    public init(seconds: Int, dayShift: DayShift) {
        self.seconds = seconds
        self.dayShift = dayShift
    }
}

/// Pure time-zone arithmetic. Every function takes the instant and calendar
/// explicitly, so results are 100% deterministic and testable.
public enum ZoneMath {

    /// How far ahead (or behind) `remote` is compared to `home` at `instant`,
    /// and whether the remote calendar date differs.
    public static func delta(
        home: TimeZone,
        remote: TimeZone,
        at instant: Date,
        calendar: Calendar
    ) -> OffsetDelta {
        // `secondsFromGMT(for:)` already answers "what is this zone's UTC
        // offset AT THIS MOMENT?", with DST correctly applied by the system's
        // IANA database — never hand-roll DST rules.
        let seconds = remote.secondsFromGMT(for: instant) - home.secondsFromGMT(for: instant)

        // For the day shift, compare the calendar DATE of the same instant
        // as seen from each zone.
        var homeCalendar = calendar
        homeCalendar.timeZone = home
        var remoteCalendar = calendar
        remoteCalendar.timeZone = remote

        let homeDay = homeCalendar.dateComponents([.year, .month, .day], from: instant)
        let remoteDay = remoteCalendar.dateComponents([.year, .month, .day], from: instant)

        let shift: DayShift
        if homeDay == remoteDay {
            shift = .sameDay
        } else {
            // Turn both (year, month, day) triples back into comparable
            // dates in a fixed zone, so "which date is later?" is unambiguous.
            var utc = calendar
            utc.timeZone = TimeZone(identifier: "UTC")!
            let h = utc.date(from: homeDay) ?? instant
            let r = utc.date(from: remoteDay) ?? instant
            shift = r > h ? .tomorrow : .yesterday
        }

        return OffsetDelta(seconds: seconds, dayShift: shift)
    }
}
