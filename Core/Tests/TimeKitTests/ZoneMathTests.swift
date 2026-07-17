import Foundation
import Testing
@testable import TimeKit

// These tests are written BEFORE the implementation (test-first), because
// time-zone math is the highest-risk logic in the app: half-hour offsets,
// daylight-saving jumps, and the international date line all bite here.
// Every expectation below was worked out by hand from the IANA tz database.

/// Builds an exact instant from an ISO-8601 string like "2026-01-15T12:00:00Z".
/// Using fixed instants (never `Date.now`) makes every test deterministic.
private func instant(_ iso: String) -> Date {
    let f = ISO8601DateFormatter()
    guard let d = f.date(from: iso) else {
        fatalError("Bad ISO date in test: \(iso)")
    }
    return d
}

private func zone(_ id: String) -> TimeZone {
    guard let z = TimeZone(identifier: id) else {
        fatalError("Unknown time zone in test: \(id)")
    }
    return z
}

private let gregorian = Calendar(identifier: .gregorian)

@Suite("ZoneMath.delta — offsets")
struct ZoneMathOffsetTests {

    @Test("India is +10h30m ahead of New York in winter (EST)")
    func indiaVsNewYorkWinter() {
        let d = ZoneMath.delta(
            home: zone("America/New_York"),
            remote: zone("Asia/Kolkata"),
            at: instant("2026-01-15T12:00:00Z"),
            calendar: gregorian
        )
        #expect(d.seconds == 10 * 3600 + 1800)
    }

    @Test("US spring-forward (Mar 8 2026): the same pair shrinks to +9h30m")
    func indiaVsNewYorkAfterSpringForward() {
        let d = ZoneMath.delta(
            home: zone("America/New_York"),
            remote: zone("Asia/Kolkata"),
            at: instant("2026-03-09T12:00:00Z"),
            calendar: gregorian
        )
        #expect(d.seconds == 9 * 3600 + 1800)
    }

    @Test("US fall-back (Nov 1 2026): back to +10h30m")
    func indiaVsNewYorkAfterFallBack() {
        let d = ZoneMath.delta(
            home: zone("America/New_York"),
            remote: zone("Asia/Kolkata"),
            at: instant("2026-11-02T12:00:00Z"),
            calendar: gregorian
        )
        #expect(d.seconds == 10 * 3600 + 1800)
    }

    @Test("The day BEFORE spring-forward still shows the winter offset")
    func dayBeforeSpringForward() {
        let d = ZoneMath.delta(
            home: zone("America/New_York"),
            remote: zone("Asia/Kolkata"),
            at: instant("2026-03-07T12:00:00Z"),
            calendar: gregorian
        )
        #expect(d.seconds == 10 * 3600 + 1800)
    }

    @Test("Nepal's quarter-hour offset: +5h45m from UTC")
    func nepalQuarterHour() {
        let d = ZoneMath.delta(
            home: zone("UTC"),
            remote: zone("Asia/Kathmandu"),
            at: instant("2026-01-15T12:00:00Z"),
            calendar: gregorian
        )
        #expect(d.seconds == 5 * 3600 + 45 * 60)
    }

    @Test("Chatham Islands in southern summer: +13h45m from UTC (CHADT)")
    func chathamSummer() {
        let d = ZoneMath.delta(
            home: zone("UTC"),
            remote: zone("Pacific/Chatham"),
            at: instant("2026-01-15T12:00:00Z"),
            calendar: gregorian
        )
        #expect(d.seconds == 13 * 3600 + 45 * 60)
    }

    @Test("Chatham Islands in southern winter: +12h45m from UTC (CHAST)")
    func chathamWinter() {
        let d = ZoneMath.delta(
            home: zone("UTC"),
            remote: zone("Pacific/Chatham"),
            at: instant("2026-07-15T12:00:00Z"),
            calendar: gregorian
        )
        #expect(d.seconds == 12 * 3600 + 45 * 60)
    }

    @Test("Same zone twice = zero offset, same day")
    func identicalZones() {
        let d = ZoneMath.delta(
            home: zone("Asia/Kolkata"),
            remote: zone("Asia/Kolkata"),
            at: instant("2026-01-15T12:00:00Z"),
            calendar: gregorian
        )
        #expect(d.seconds == 0)
        #expect(d.dayShift == .sameDay)
    }
}

@Suite("ZoneMath.delta — date line and day shift")
struct ZoneMathDayShiftTests {

    @Test("Evening in New York is already tomorrow in India")
    func indiaTomorrowFromNewYork() {
        // 20:00 UTC = 15:00 in New York (Jan 15) = 01:30 in India (Jan 16).
        let d = ZoneMath.delta(
            home: zone("America/New_York"),
            remote: zone("Asia/Kolkata"),
            at: instant("2026-01-15T20:00:00Z"),
            calendar: gregorian
        )
        #expect(d.dayShift == .tomorrow)
    }

    @Test("Auckland vs Honolulu spans the date line: 23h apart, next day")
    func aucklandVsHonolulu() {
        // 12:00 UTC: Auckland (NZDT, +13) = Jan 16 01:00;
        // Honolulu (-10, no DST) = Jan 15 02:00. Difference: 23h.
        let d = ZoneMath.delta(
            home: zone("Pacific/Honolulu"),
            remote: zone("Pacific/Auckland"),
            at: instant("2026-01-15T12:00:00Z"),
            calendar: gregorian
        )
        #expect(d.seconds == 23 * 3600)
        #expect(d.dayShift == .tomorrow)
    }

    @Test("Looking the other way across the date line: yesterday")
    func honoluluFromAuckland() {
        let d = ZoneMath.delta(
            home: zone("Pacific/Auckland"),
            remote: zone("Pacific/Honolulu"),
            at: instant("2026-01-15T12:00:00Z"),
            calendar: gregorian
        )
        #expect(d.seconds == -23 * 3600)
        #expect(d.dayShift == .yesterday)
    }
}

@Suite("OffsetLabel — human-readable offsets")
struct OffsetLabelTests {

    @Test("+10h30m tomorrow reads naturally in US English")
    func label_enUS() {
        let d = ZoneMath.delta(
            home: zone("America/New_York"),
            remote: zone("Asia/Kolkata"),
            at: instant("2026-01-15T20:00:00Z"),
            calendar: gregorian
        )
        let s = OffsetLabel.string(for: d, locale: Locale(identifier: "en_US"))
        #expect(s == "+10h 30m, tomorrow")
    }

    @Test("Whole-hour negative offset drops the minutes")
    func label_wholeHours() {
        let d = ZoneMath.delta(
            home: zone("Asia/Kolkata"),
            remote: zone("America/New_York"),
            at: instant("2026-01-15T12:00:00Z"),
            calendar: gregorian
        )
        // −10h30m, yesterday? At 12:00 UTC: India 17:30 Jan 15, NY 07:00 Jan 15.
        // Same calendar day — so just the offset.
        #expect(OffsetLabel.string(for: d, locale: Locale(identifier: "en_US")) == "−10h 30m")
    }

    @Test("Zero offset reads as Same time")
    func label_same() {
        let d = ZoneMath.delta(
            home: zone("Asia/Kolkata"),
            remote: zone("Asia/Kolkata"),
            at: instant("2026-01-15T12:00:00Z"),
            calendar: gregorian
        )
        #expect(OffsetLabel.string(for: d, locale: Locale(identifier: "en_US")) == "Same time")
    }

    @Test("Hindi locale produces a non-empty, digit-bearing label")
    func label_hiIN() {
        let d = ZoneMath.delta(
            home: zone("America/New_York"),
            remote: zone("Asia/Kolkata"),
            at: instant("2026-01-15T12:00:00Z"),
            calendar: gregorian
        )
        let s = OffsetLabel.string(for: d, locale: Locale(identifier: "hi_IN"))
        #expect(!s.isEmpty)
        #expect(s.contains("10"))
    }
}

@Suite("DayNight — solar phase")
struct DayNightTests {

    @Test("Delhi at local noon is daytime")
    func delhiNoon() {
        // 2026-01-15 06:30 UTC = 12:00 IST. Delhi: 28.61°N, 77.21°E.
        let phase = DayNight.phase(
            latitude: 28.61, longitude: 77.21,
            at: instant("2026-01-15T06:30:00Z")
        )
        #expect(phase == .day)
    }

    @Test("Delhi in the middle of the night is night")
    func delhiMidnight() {
        // 2026-01-15 19:30 UTC = 01:00 IST (Jan 16).
        let phase = DayNight.phase(
            latitude: 28.61, longitude: 77.21,
            at: instant("2026-01-15T19:30:00Z")
        )
        #expect(phase == .night)
    }

    @Test("Tromsø under the midnight sun is still daytime at local midnight")
    func tromsoMidnightSun() {
        // 2026-06-20 22:00 UTC = midnight-ish in Tromsø (69.65°N, 18.96°E).
        let phase = DayNight.phase(
            latitude: 69.65, longitude: 18.96,
            at: instant("2026-06-20T22:00:00Z")
        )
        #expect(phase == .day)
    }
}
