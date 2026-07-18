import Foundation

/// The world's coastlines as flat polygon rings, for drawing an offline world
/// map (no MapKit, no network). Data © Natural Earth (public domain, 1:110m),
/// pre-flattened at build time into `world_land.json` as arrays of
/// `[lon, lat, lon, lat, …]`.
public enum WorldLandmass {

    /// A single closed coastline ring in lon/lat degrees.
    public struct Ring: Sendable {
        /// Longitude/latitude pairs, in −180…180 / −90…90 degrees.
        public let points: [SIMD2<Double>]
        public init(points: [SIMD2<Double>]) { self.points = points }
    }

    /// Decoded once and reused — the file is tiny (~64 KB) and immutable.
    public static let rings: [Ring] = load()

    private static func load() -> [Ring] {
        guard
            let url = Bundle.module.url(forResource: "world_land", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let flat = try? JSONDecoder().decode([[Double]].self, from: data)
        else {
            return []
        }
        return flat.map { coords in
            var points: [SIMD2<Double>] = []
            points.reserveCapacity(coords.count / 2)
            var index = 0
            while index + 1 < coords.count {
                points.append(SIMD2(coords[index], coords[index + 1]))
                index += 2
            }
            return Ring(points: points)
        }
    }
}
