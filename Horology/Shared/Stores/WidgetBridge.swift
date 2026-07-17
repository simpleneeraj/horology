import Foundation
import SwiftData
import WidgetKit
import FocusKit
import StreakKit

/// Recomputes the `WidgetSnapshot` from the app's real data and tells
/// WidgetKit to redraw. Called whenever something widget-visible changes:
/// session events, adding clocks, app backgrounding.
@MainActor
enum WidgetBridge {

    static func refresh(modelContext: ModelContext, focus: FocusStore) {
        var snapshot = WidgetSnapshot()

        // Streaks — same engine, same rules as the in-app screen.
        let sessions = (try? modelContext.fetch(FetchDescriptor<FocusSessionModel>())) ?? []
        let records = sessions.map(\.record)
        let stats = StreakEngine.stats(
            records: records,
            timeZone: .current,
            calendar: .current,
            asOf: .now
        )
        snapshot.currentStreak = stats.currentStreak
        snapshot.todayQualifies = stats.todayQualifies

        let today = StreakEngine.dayKey(for: .now, calendar: .current)
        snapshot.todayMinutes = stats.days[today]?.focusedMinutes ?? 0

        // Last 28 days of levels, oldest first, for the mini-grid.
        var calendar = Calendar.current
        calendar.timeZone = .current
        var levels: [Int] = []
        var cursor = today
        for _ in 0..<28 {
            levels.append(stats.days[cursor]?.level ?? 0)
            cursor = StreakEngine.previousDay(of: cursor, calendar: calendar)
        }
        snapshot.recentLevels = levels.reversed()

        // Running session → the focus widget's self-updating countdown.
        let snap = focus.snapshot()
        if snap.isActive && !snap.isPaused {
            snapshot.sessionEndDate = Date.now.addingTimeInterval(snap.remaining)
            snapshot.sessionKind = snap.segmentKind == .work ? "work" : "break"
        }

        // Pinned clocks (cached fields — no city DB).
        var clockFetch = FetchDescriptor<ClockCityModel>(
            sortBy: [SortDescriptor(\.sortOrder)]
        )
        clockFetch.fetchLimit = 3
        let clocks = (try? modelContext.fetch(clockFetch)) ?? []
        snapshot.pinnedClocks = clocks.map {
            WidgetSnapshot.PinnedClock(
                name: $0.customLabel ?? $0.cachedName,
                timeZoneID: $0.cachedTimeZoneID
            )
        }

        SharedStore.save(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
