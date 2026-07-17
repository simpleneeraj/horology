import Foundation
import SwiftData

/// One saved world clock, persisted with SwiftData.
///
/// Two design rules apply to EVERY @Model in Horology:
///
/// 1. **Dumb rows.** Models only store data. All *logic* (time-zone math,
///    search) lives in the Core package where it is unit-tested. A model is
///    just "what we remember between launches".
///
/// 2. **CloudKit-compatible from day one.** iCloud sync arrives in a later
///    phase, and CloudKit refuses schemas with unique constraints or
///    non-optional properties without defaults. Every property below has a
///    default value, and there are no `@Attribute(.unique)` markers — so
///    flipping sync on later is a settings change, not a migration.
@Model
final class ClockCityModel {
    /// GeoNames city id — the key into TimeKit's `CityDatabase`.
    var cityID: Int32 = 0
    /// Position in the user's list (0 = first). Reordering rewrites these.
    var sortOrder: Int = 0
    /// Optional user-given label ("Mom", "HQ") shown instead of the city name.
    var customLabel: String?
    /// When the clock was added — handy for "recently added" sorting later.
    var createdAt: Date = Date.now

    /// Denormalized copies of the city's name and zone, written when the
    /// clock is added. WHY: the Mac menu bar shows pinned clocks but must
    /// stay under a 50 MB budget — these two strings let it render without
    /// ever loading the 15k-city database.
    var cachedName: String = ""
    var cachedTimeZoneID: String = ""

    init(
        cityID: Int32,
        sortOrder: Int,
        customLabel: String? = nil,
        cachedName: String = "",
        cachedTimeZoneID: String = ""
    ) {
        self.cityID = cityID
        self.sortOrder = sortOrder
        self.customLabel = customLabel
        self.cachedName = cachedName
        self.cachedTimeZoneID = cachedTimeZoneID
    }
}
