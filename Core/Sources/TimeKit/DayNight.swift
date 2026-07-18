import Foundation

/// Where the sun is for a given place and moment — drives the day/night
/// tinting of world-clock cards (and, later, the "solar day" mode).
public enum SolarPhase: Sendable, Equatable {
    /// Sun above the horizon.
    case day
    /// Sun just below the horizon (0° to −6°): dusk/dawn glow.
    case civilTwilight
    /// Sun well below the horizon.
    case night
}

/// Astronomical math, no network: computes the sun's elevation using the
/// standard NOAA/astronomical-almanac approximation (accurate to well under
/// a degree — plenty for tinting a card).
public enum DayNight {

    public static func phase(latitude: Double, longitude: Double, at instant: Date) -> SolarPhase {
        let elevation = solarElevation(latitude: latitude, longitude: longitude, at: instant)
        // −0.833° is the conventional sunrise/sunset elevation: it accounts
        // for atmospheric refraction plus the width of the solar disc.
        if elevation >= -0.833 {
            return .day
        } else if elevation >= -6 {
            return .civilTwilight
        } else {
            return .night
        }
    }

    /// The point on Earth where the sun is directly overhead right now.
    ///
    /// Its latitude equals the sun's declination; its longitude is where the
    /// sun crosses the meridian (derived from Greenwich sidereal time and the
    /// sun's right ascension). Drives the day/night terminator on the world map.
    /// Longitude is normalised to −180…180.
    public static func subsolarPoint(at instant: Date) -> (latitude: Double, longitude: Double) {
        let sun = solarPosition(at: instant)
        // The subsolar longitude is where local sidereal time equals the sun's
        // right ascension, i.e. longitude = RA − GMST (in degrees), wrapped.
        let lon = normalizeLongitude(sun.rightAscensionDegrees - sun.gmstDegrees)
        return (latitude: sun.declinationDegrees, longitude: lon)
    }

    /// Wrap any longitude into the −180…180 range used by the map projection.
    static func normalizeLongitude(_ degrees: Double) -> Double {
        var value = degrees.truncatingRemainder(dividingBy: 360)
        if value < -180 { value += 360 }
        if value > 180 { value -= 360 }
        return value
    }

    /// The sun's angle above the horizon, in degrees. Negative = below.
    static func solarElevation(latitude: Double, longitude: Double, at instant: Date) -> Double {
        let sun = solarPosition(at: instant)
        let declination = degToRad(sun.declinationDegrees)

        // Local sidereal time tells us how far the sky has rotated overhead;
        // the hour angle is how far past the local meridian the sun is.
        let localSiderealDegrees = wrap360(sun.gmstDegrees + longitude)
        let hourAngle = degToRad(wrap360(localSiderealDegrees - sun.rightAscensionDegrees))

        let lat = degToRad(latitude)
        let sinElevation = sin(lat) * sin(declination) + cos(lat) * cos(declination) * cos(hourAngle)
        return radToDeg(asin(sinElevation))
    }

    /// The sun's position on the celestial sphere, plus Greenwich sidereal
    /// time — the shared core of both the elevation and subsolar-point math.
    struct SolarPosition {
        var declinationDegrees: Double
        var rightAscensionDegrees: Double
        var gmstDegrees: Double
    }

    static func solarPosition(at instant: Date) -> SolarPosition {
        // Days since J2000.0 (the astronomy epoch: 2000-01-01 12:00 UTC).
        let julianDay = instant.timeIntervalSince1970 / 86_400 + 2_440_587.5
        let n = julianDay - 2_451_545.0

        // Mean solar longitude and mean anomaly (degrees).
        let meanLongitude = wrap360(280.460 + 0.985_647_4 * n)
        let meanAnomaly = degToRad(wrap360(357.528 + 0.985_600_3 * n))

        // Ecliptic longitude, corrected for the ellipse of Earth's orbit.
        let eclipticLongitude = degToRad(
            meanLongitude + 1.915 * sin(meanAnomaly) + 0.020 * sin(2 * meanAnomaly)
        )

        // Tilt of Earth's axis.
        let obliquity = degToRad(23.439 - 0.000_000_4 * n)

        // Where the sun sits on the celestial sphere.
        let rightAscension = atan2(
            cos(obliquity) * sin(eclipticLongitude),
            cos(eclipticLongitude)
        )
        let declination = asin(sin(obliquity) * sin(eclipticLongitude))

        // Sidereal time: how far Earth has rotated relative to the stars.
        let gmstHours = 18.697_374_558 + 24.065_709_824_419_08 * n
        let gmstDegrees = wrap360(gmstHours.truncatingRemainder(dividingBy: 24) * 15)

        return SolarPosition(
            declinationDegrees: radToDeg(declination),
            rightAscensionDegrees: wrap360(radToDeg(rightAscension)),
            gmstDegrees: gmstDegrees
        )
    }

    // MARK: - Angle helpers

    static func degToRad(_ d: Double) -> Double { d * .pi / 180 }
    static func radToDeg(_ r: Double) -> Double { r * 180 / .pi }
    static func wrap360(_ d: Double) -> Double {
        let w = d.truncatingRemainder(dividingBy: 360)
        return w < 0 ? w + 360 : w
    }
}
