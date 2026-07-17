import WidgetKit
import SwiftUI
import DesignSystem

/// Home-screen streak widget: flame, day count, 28-day mini heatmap.
///
/// Timeline economics: streak data changes at most a few times a day, so
/// ONE entry per refresh is enough. The app pokes `WidgetCenter` whenever
/// a session ends; we also ask to be refreshed after midnight so the
/// "today" column rolls over even if the app never opens.
struct StreakWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "StreakWidget", provider: StreakProvider()) { entry in
            StreakWidgetView(entry: entry)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("Focus Streak")
        .description("Your streak and the last four weeks at a glance.")
        .supportedFamilies([.systemSmall])
    }
}

struct StreakEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct StreakProvider: TimelineProvider {
    func placeholder(in context: Context) -> StreakEntry {
        StreakEntry(date: .now, snapshot: .preview)
    }

    func getSnapshot(in context: Context, completion: @escaping (StreakEntry) -> Void) {
        completion(StreakEntry(date: .now, snapshot: context.isPreview ? .preview : SharedStore.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StreakEntry>) -> Void) {
        let entry = StreakEntry(date: .now, snapshot: SharedStore.load())
        // Refresh shortly after local midnight so "today" moves on.
        let nextMidnight = Calendar.current.startOfDay(for: .now).addingTimeInterval(24 * 3600 + 60)
        completion(Timeline(entries: [entry], policy: .after(nextMidnight)))
    }
}

struct StreakWidgetView: View {
    let entry: StreakEntry
    private let palette = HPalette()

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack(spacing: Spacing.xs) {
                Image(systemName: "flame.fill")
                    .foregroundStyle(entry.snapshot.todayQualifies ? palette.positive : palette.accent)
                Text("\(entry.snapshot.currentStreak)")
                    .font(TypeScale.title)
                    .tickingDigits()
                Spacer()
            }
            Text(entry.snapshot.todayQualifies ? "Alive today" : "Not yet today")
                .font(TypeScale.caption)
                .foregroundStyle(palette.textSecondary)
            miniGrid
        }
        .padding(Spacing.xs)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(entry.snapshot.currentStreak) day focus streak")
    }

    /// 7 columns × 4 rows of the last 28 days.
    private var miniGrid: some View {
        let levels = entry.snapshot.recentLevels
        return Grid(horizontalSpacing: Spacing.xxs, verticalSpacing: Spacing.xxs) {
            ForEach(0..<4, id: \.self) { row in
                GridRow {
                    ForEach(0..<7, id: \.self) { column in
                        let index = row * 7 + column
                        RoundedRectangle(cornerRadius: Spacing.xxs, style: .continuous)
                            .fill(palette.heatmap(level: index < levels.count ? levels[index] : 0))
                            .aspectRatio(1, contentMode: .fit)
                    }
                }
            }
        }
    }
}

extension WidgetSnapshot {
    /// Believable fake data for the widget gallery.
    static var preview: WidgetSnapshot {
        var snapshot = WidgetSnapshot()
        snapshot.currentStreak = 9
        snapshot.todayQualifies = true
        snapshot.todayMinutes = 75
        snapshot.recentLevels = (0..<28).map { ($0 * 5) % 5 }
        snapshot.pinnedClocks = [
            .init(name: "Delhi", timeZoneID: "Asia/Kolkata"),
            .init(name: "New York", timeZoneID: "America/New_York"),
            .init(name: "London", timeZoneID: "Europe/London"),
        ]
        return snapshot
    }
}
