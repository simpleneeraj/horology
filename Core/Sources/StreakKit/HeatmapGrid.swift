import Foundation

/// The GitHub-style contribution grid as pure DATA: columns are weeks
/// (oldest first), rows are weekday slots. The DesignSystem's `HHeatmap`
/// view draws whatever this says — rules here, pixels there.
public struct HeatmapGrid: Sendable, Equatable {

    public struct Cell: Sendable, Equatable {
        public let day: DayKey
        /// nil = the day exists in the grid but has no recorded activity.
        public let stat: DayStat?
        public let isToday: Bool
    }

    /// `weeks[column][row]` — row 0 is the locale's first weekday
    /// (Monday in most of the world, Sunday in the US). nil = a slot after
    /// today in the final week (not drawn).
    public let weeks: [[Cell?]]
}

extension StreakEngine {

    /// Builds the grid ending in the week containing `asOf`.
    public static func heatmap(
        _ stats: StreakStats,
        weeks weekCount: Int = 53,
        timeZone: TimeZone,
        calendar baseCalendar: Calendar,
        asOf now: Date
    ) -> HeatmapGrid {
        var calendar = baseCalendar
        calendar.timeZone = timeZone

        let today = dayKey(for: now, calendar: calendar)
        // The first day of the CURRENT week, per the user's locale
        // (`firstWeekday` handles Monday-vs-Sunday starts automatically).
        guard let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now) else {
            return HeatmapGrid(weeks: [])
        }
        // Walk back (weekCount − 1) whole weeks.
        guard let gridStart = calendar.date(
            byAdding: .weekOfYear, value: -(weekCount - 1), to: thisWeek.start
        ) else {
            return HeatmapGrid(weeks: [])
        }

        var columns: [[HeatmapGrid.Cell?]] = []
        var weekCursor = gridStart

        for _ in 0..<weekCount {
            var column: [HeatmapGrid.Cell?] = []
            for offset in 0..<7 {
                guard let dayDate = calendar.date(byAdding: .day, value: offset, to: weekCursor) else {
                    column.append(nil)
                    continue
                }
                let key = dayKey(for: dayDate, calendar: calendar)
                if key > today {
                    // The future doesn't get cells.
                    column.append(nil)
                } else {
                    column.append(HeatmapGrid.Cell(
                        day: key,
                        stat: stats.days[key],
                        isToday: key == today
                    ))
                }
            }
            columns.append(column)
            weekCursor = calendar.date(byAdding: .weekOfYear, value: 1, to: weekCursor) ?? weekCursor
        }

        return HeatmapGrid(weeks: columns)
    }
}
