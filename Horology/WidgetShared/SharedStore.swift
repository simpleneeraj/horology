import Foundation

/// The data contract between the app and its widgets.
///
/// Widgets run in a separate, tiny process. They can't query SwiftData or
/// run the engines — instead the APP precomputes everything a widget could
/// want, saves this one small struct into the shared app-group container,
/// and pokes WidgetKit to reload. The widget just draws the struct.
struct WidgetSnapshot: Codable {
    var currentStreak: Int = 0
    var todayQualifies: Bool = false
    var todayMinutes: Int = 0
    /// Heatmap levels (0–4) for the last 28 days, oldest first — enough
    /// for a small-widget 7×4 mini-grid.
    var recentLevels: [Int] = []
    /// Absolute end of the running focus segment (nil = no session).
    /// The widget renders it with `Text(timerInterval:)`, which counts
    /// down BY ITSELF — no timeline entries needed while it runs.
    var sessionEndDate: Date?
    /// "work" / "break" for tinting.
    var sessionKind: String?
    var pinnedClocks: [PinnedClock] = []

    struct PinnedClock: Codable, Hashable {
        var name: String
        var timeZoneID: String
    }
}

/// Reads/writes the snapshot in the shared container.
///
/// Free-team resilience: if the app-group container isn't available
/// (unsigned dev build), we quietly fall back to standard UserDefaults —
/// the app keeps working; only the widgets go stale.
enum SharedStore {
    static let appGroupID = "group.com.neeraj.horology"
    private static let key = "widgetSnapshot"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    static func save(_ snapshot: WidgetSnapshot) {
        if let data = try? JSONEncoder().encode(snapshot) {
            defaults.set(data, forKey: key)
        }
    }

    static func load() -> WidgetSnapshot {
        guard
            let data = defaults.data(forKey: key),
            let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
        else { return WidgetSnapshot() }
        return snapshot
    }
}
