import WidgetKit
import SwiftUI
import DesignSystem

/// World-clock widget: up to three pinned cities.
///
/// Widgets can't run live clocks, so we hand WidgetKit a batch of
/// pre-rendered minutes: 30 entries, one per minute, then `.atEnd` asks
/// for the next batch. That's the standard budget-friendly pattern for
/// clock widgets (48 batch requests a day, far under the limit).
struct WorldClockWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "WorldClockWidget", provider: WorldClockProvider()) { entry in
            WorldClockWidgetView(entry: entry)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("World Clock")
        .description("Your pinned cities, always current.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct WorldClockEntry: TimelineEntry {
    let date: Date
    let clocks: [WidgetSnapshot.PinnedClock]
}

struct WorldClockProvider: TimelineProvider {
    func placeholder(in context: Context) -> WorldClockEntry {
        WorldClockEntry(date: .now, clocks: WidgetSnapshot.preview.pinnedClocks)
    }

    func getSnapshot(in context: Context, completion: @escaping (WorldClockEntry) -> Void) {
        let clocks = context.isPreview
            ? WidgetSnapshot.preview.pinnedClocks
            : SharedStore.load().pinnedClocks
        completion(WorldClockEntry(date: .now, clocks: clocks))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WorldClockEntry>) -> Void) {
        let clocks = SharedStore.load().pinnedClocks
        // Entries aligned to minute boundaries so displayed times flip
        // exactly when real clocks do.
        let calendar = Calendar.current
        let start = calendar.nextDate(
            after: .now,
            matching: DateComponents(second: 0),
            matchingPolicy: .nextTime
        ) ?? .now
        var entries = [WorldClockEntry(date: .now, clocks: clocks)]
        for minute in 0..<30 {
            entries.append(WorldClockEntry(
                date: start.addingTimeInterval(TimeInterval(minute * 60)),
                clocks: clocks
            ))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct WorldClockWidgetView: View {
    let entry: WorldClockEntry
    private let palette = HPalette()

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            if entry.clocks.isEmpty {
                Image(systemName: "globe")
                    .foregroundStyle(palette.accent)
                Text("Add cities in Horology")
                    .font(TypeScale.caption)
                    .foregroundStyle(palette.textSecondary)
            } else {
                ForEach(entry.clocks, id: \.self) { clock in
                    if let zone = TimeZone(identifier: clock.timeZoneID) {
                        HStack {
                            Text(clock.name)
                                .font(TypeScale.subheadline)
                                .foregroundStyle(palette.textSecondary)
                                .lineLimit(1)
                            Spacer(minLength: Spacing.sm)
                            Text(entry.date, format: Date.FormatStyle(date: .none, time: .shortened, timeZone: zone))
                                .font(TypeScale.subheadline.weight(.semibold))
                                .tickingDigits()
                                .foregroundStyle(palette.textPrimary)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(Spacing.xs)
        .accessibilityElement(children: .combine)
    }
}
