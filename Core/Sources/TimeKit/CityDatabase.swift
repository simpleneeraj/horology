import Foundation

/// The offline city database: ~15k cities, bundled as JSON, searched
/// entirely in memory. No network, ever.
///
/// Memory note: the decoded array costs a few MB, so ONLY the add-city
/// screen should load this. Menu-bar and widget code paths must never touch
/// it (they work with already-chosen city IDs) — that is how the Mac menu
/// bar stays under its 50 MB budget.
public struct CityDatabase: Sendable {

    public enum LoadError: Error {
        case resourceMissing
    }

    public let cities: [City]
    // Precomputed lowercase/accent-free names, aligned with `cities` by
    // index. Folding 15k strings once at load (~milliseconds) makes every
    // keystroke's search fast and allocation-free.
    private let foldedNames: [String]
    private let foldedAsciiNames: [String]
    private let byID: [Int32: Int]

    /// Loads the database that ships inside TimeKit.
    public static func bundled() throws -> CityDatabase {
        guard let url = Bundle.module.url(forResource: "cities", withExtension: "json") else {
            throw LoadError.resourceMissing
        }
        let data = try Data(contentsOf: url)
        let cities = try JSONDecoder().decode([City].self, from: data)
        return CityDatabase(cities: cities)
    }

    public init(cities: [City]) {
        self.cities = cities
        self.foldedNames = cities.map { Self.fold($0.name) }
        self.foldedAsciiNames = cities.map { Self.fold($0.asciiName) }
        var index: [Int32: Int] = [:]
        for (i, city) in cities.enumerated() {
            index[city.id] = i
        }
        self.byID = index
    }

    /// Fast lookup for a saved clock: "which city is id 1273294?"
    public func city(id: Int32) -> City? {
        byID[id].map { cities[$0] }
    }

    /// Search-as-you-type.
    ///
    /// Ranking (best first):
    ///   0. the whole name matches the query exactly
    ///   1. the name starts with the query          ("delh" → Delhi)
    ///   2. any word in the name starts with it     ("york" → New York City)
    ///   3. the name merely contains it
    /// Ties break by population, so "Paris" means France before Texas.
    public func search(_ query: String, limit: Int = 25) -> [City] {
        let folded = Self.fold(query.trimmingCharacters(in: .whitespaces))
        guard !folded.isEmpty else { return [] }

        var scored: [(rank: Int, population: Int32, index: Int)] = []
        for i in cities.indices {
            let rank = min(
                Self.rank(of: folded, in: foldedNames[i]),
                Self.rank(of: folded, in: foldedAsciiNames[i])
            )
            if rank < Int.max {
                scored.append((rank, cities[i].population, i))
            }
        }

        scored.sort {
            $0.rank != $1.rank ? $0.rank < $1.rank : $0.population > $1.population
        }
        return scored.prefix(limit).map { cities[$0.index] }
    }

    /// Lowercases and strips accents so "KÖLN", "köln" and "koln" all
    /// become the same key.
    private static func fold(_ s: String) -> String {
        s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
    }

    private static func rank(of query: String, in name: String) -> Int {
        if name == query { return 0 }
        if name.hasPrefix(query) { return 1 }
        // "Word-prefix": does any later word start with the query?
        if name.contains(" " + query) { return 2 }
        if name.contains(query) { return 3 }
        return .max
    }
}
