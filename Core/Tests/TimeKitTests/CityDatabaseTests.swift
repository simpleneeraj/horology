import Foundation
import Testing
@testable import TimeKit

@Suite("CityDatabase")
struct CityDatabaseTests {

    // Loading is cheap enough to do per-suite; each @Test method gets a
    // fresh struct, so share one database via a static.
    static let db = try! CityDatabase.bundled()

    @Test("Bundled database has the expected ~15k cities")
    func bundledSize() {
        #expect(Self.db.cities.count >= 14_000)
        #expect(Self.db.cities.count <= 17_000)
    }

    @Test("Every bundled city resolves to a real TimeZone")
    func allZonesResolve() {
        let broken = Self.db.cities.filter { $0.timeZone == nil }
        #expect(broken.isEmpty, "Unresolvable zones: \(broken.map(\.timeZoneID))")
    }

    @Test("Prefix search: 'delh' finds Delhi first")
    func delhiPrefix() {
        let results = Self.db.search("delh")
        #expect(results.first?.name == "Delhi")
    }

    @Test("Diacritic-insensitive: 'koln' finds Köln")
    func kolnFold() {
        let results = Self.db.search("koln")
        #expect(results.contains { $0.name == "Köln" })
    }

    @Test("Word-prefix: 'york' still surfaces New York City near the top")
    func yorkWordPrefix() {
        let results = Self.db.search("york")
        #expect(results.prefix(3).contains { $0.name == "New York City" })
    }

    @Test("Population tie-break: plain 'paris' means France, not Texas")
    func parisRanking() {
        let results = Self.db.search("paris")
        #expect(results.first?.countryCode == "FR")
    }

    @Test("ID lookup round-trips")
    func idLookup() {
        let delhi = Self.db.search("Delhi").first
        let found = delhi.flatMap { Self.db.city(id: $0.id) }
        #expect(found == delhi)
    }

    @Test("Empty and whitespace queries return nothing")
    func emptyQuery() {
        #expect(Self.db.search("").isEmpty)
        #expect(Self.db.search("   ").isEmpty)
    }
}
