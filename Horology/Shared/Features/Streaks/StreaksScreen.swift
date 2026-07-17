import SwiftUI
import SwiftData
import DesignSystem
import FocusKit
import StreakKit

/// The streak + heatmap screen: current/best streak, the 53-week
/// contribution graph, and a tap-to-inspect day detail.
struct StreaksScreen: View {
    @Environment(\.hPalette) private var palette
    @Query private var sessions: [FocusSessionModel]

    @State private var selectedDetail: String?

    var body: some View {
        // Recomputed on each render from raw records — days are derived in
        // the CURRENT time zone at display time (the travel-proof rule).
        let records = sessions.map(\.record)
        let stats = StreakEngine.stats(
            records: records,
            timeZone: .current,
            calendar: .current,
            asOf: .now
        )
        let grid = StreakEngine.heatmap(
            stats,
            timeZone: .current,
            calendar: .current,
            asOf: .now
        )

        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xxl) {
                statTiles(stats)

                HSectionHeader("Focus history")
                heatmap(grid)

                if let selectedDetail {
                    Text(selectedDetail)
                        .font(TypeScale.subheadline)
                        .foregroundStyle(palette.textSecondary)
                        .padding(.horizontal, Spacing.lg)
                        .transition(.opacity)
                }

                if records.isEmpty {
                    HEmptyState(
                        systemImage: "flame",
                        title: "Your streak starts today",
                        message: "Finish one focus session and this graph lights up."
                    )
                }
            }
            .padding(.vertical, Spacing.xxl)
        }
        .background(palette.surfacePrimary)
        .navigationTitle(Text("Today"))
    }

    // MARK: Stat tiles

    private func statTiles(_ stats: StreakStats) -> some View {
        HStack(spacing: Spacing.md) {
            HStatTile(
                value: "\(stats.currentStreak)",
                label: stats.todayQualifies ? "Day streak · alive today" : "Day streak",
                systemImage: "flame.fill",
                tint: stats.todayQualifies ? palette.positive : nil
            )
            HStatTile(
                value: "\(stats.longestStreak)",
                label: "Best streak",
                systemImage: "trophy.fill"
            )
        }
        .padding(.horizontal, Spacing.lg)
    }

    // MARK: Heatmap

    private func heatmap(_ grid: HeatmapGrid) -> some View {
        // Newest week is last — scroll there on appear so "now" is visible.
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HHeatmap(weeks: designCells(from: grid)) { cell in
                    withAnimation(Motion.smooth()) {
                        selectedDetail = cell.detailText
                    }
                }
                .padding(.horizontal, Spacing.lg)
                .id("heatmap")
                Color.clear.frame(width: 1, height: 1).id("end")
            }
            .onAppear { proxy.scrollTo("end", anchor: .trailing) }
        }
    }

    /// Adapts StreakKit's pure data grid into the design-system's cells,
    /// attaching the localized strings VoiceOver and the tap detail need.
    private func designCells(from grid: HeatmapGrid) -> [[HHeatmapCell?]] {
        grid.weeks.enumerated().map { weekIndex, week in
            week.enumerated().map { dayIndex, cell -> HHeatmapCell? in
                guard let cell else { return nil }
                let minutes = cell.stat?.focusedMinutes ?? 0
                let count = cell.stat?.sessionCount ?? 0
                let date = date(of: cell.day)

                // "March 3, 45 focused minutes" — the exact VoiceOver
                // phrasing from the spec.
                let spokenDate = date.formatted(.dateTime.month(.wide).day())
                let accessibilityText = String(
                    localized: "\(spokenDate), \(minutes) focused minutes"
                )

                // "Tue, Mar 3 · 1h 45m · 3 sessions"
                let shortDate = date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
                let duration = Duration.seconds(minutes * 60)
                    .formatted(.units(allowed: [.hours, .minutes], width: .narrow))
                let detailText = String(
                    localized: "\(shortDate) · \(duration) · \(count) sessions"
                )

                return HHeatmapCell(
                    id: weekIndex * 7 + dayIndex,
                    level: cell.stat?.level ?? 0,
                    isToday: cell.isToday,
                    showsDot: false, // flip-to-focus arrives in Phase 2
                    isInCurrentStreak: cell.stat?.qualifies ?? false,
                    accessibilityText: accessibilityText,
                    detailText: detailText
                )
            }
        }
    }

    private func date(of day: DayKey) -> Date {
        Calendar.current.date(
            from: DateComponents(year: day.year, month: day.month, day: day.day)
        ) ?? .now
    }
}
