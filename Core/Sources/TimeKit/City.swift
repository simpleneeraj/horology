import Foundation

/// One city from the offline database.
///
/// The JSON on disk uses single-letter keys to keep the 15k-city file small;
/// `CodingKeys` maps them back to readable names, so the rest of the app
/// never sees the compact form.
public struct City: Sendable, Codable, Hashable, Identifiable {
    public let id: Int32
    /// Display name, possibly with accents: "Köln".
    public let name: String
    /// Accent-free name: "Koln" — lets a search for "koln" find "Köln".
    public let asciiName: String
    /// ISO country code, e.g. "IN".
    public let countryCode: String
    /// IANA time-zone identifier, e.g. "Asia/Kolkata".
    public let timeZoneID: String
    public let latitude: Double
    public let longitude: Double
    /// Used for search ranking (bigger city = higher).
    public let population: Int32

    enum CodingKeys: String, CodingKey {
        case id = "i"
        case name = "n"
        case asciiName = "a"
        case countryCode = "c"
        case timeZoneID = "z"
        case latitude = "la"
        case longitude = "lo"
        case population = "p"
    }

    /// The resolved zone. Every bundled city was validated at generation
    /// time, so this only returns nil if the OS tz database shrinks —
    /// callers may treat nil as "skip this city", never as a crash.
    public var timeZone: TimeZone? {
        TimeZone(identifier: timeZoneID)
    }

    /// The country's display name in the user's language ("भारत" in Hindi).
    public func localizedCountryName(locale: Locale) -> String {
        locale.localizedString(forRegionCode: countryCode) ?? countryCode
    }
}
