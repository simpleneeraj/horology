import Foundation
import Testing
@testable import TimeKit

@Suite("DayNight — subsolar point & landmass")
struct SubsolarPointTests {

    // A couple of arbitrary but fixed instants (UTC seconds since 1970).
    static let winter = Date(timeIntervalSince1970: 1_704_067_200) // 2024-01-01 00:00
    static let solstice = Date(timeIntervalSince1970: 1_718_928_000) // 2024-06-21 00:00

    @Test("At the subsolar point the sun is directly overhead (~90° elevation)")
    func subsolarIsOverhead() {
        for instant in [Self.winter, Self.solstice] {
            let p = DayNight.subsolarPoint(at: instant)
            let elevation = DayNight.solarElevation(
                latitude: p.latitude, longitude: p.longitude, at: instant
            )
            #expect(abs(elevation - 90) < 0.5, "elevation \(elevation) at \(instant)")
        }
    }

    @Test("Subsolar latitude stays within the tropics (±23.45°)")
    func subsolarLatitudeBounded() {
        for instant in [Self.winter, Self.solstice] {
            let p = DayNight.subsolarPoint(at: instant)
            #expect(abs(p.latitude) <= 23.45)
        }
    }

    @Test("Subsolar longitude is normalised to −180…180")
    func subsolarLongitudeNormalised() {
        let p = DayNight.subsolarPoint(at: Self.solstice)
        #expect(p.longitude >= -180 && p.longitude <= 180)
    }

    @Test("June solstice sun sits near the Tropic of Cancer (+23.4°)")
    func juneSolsticeDeclination() {
        let p = DayNight.subsolarPoint(at: Self.solstice)
        #expect(abs(p.latitude - 23.4) < 0.6, "latitude \(p.latitude)")
    }

    @Test("Landmass data loads a full set of coastline rings")
    func landmassLoads() {
        #expect(WorldLandmass.rings.count >= 100)
        #expect(WorldLandmass.rings.allSatisfy { !$0.points.isEmpty })
    }
}
