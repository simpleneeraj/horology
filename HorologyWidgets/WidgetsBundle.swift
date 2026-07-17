import WidgetKit
import SwiftUI

/// The widget extension's entry point.
///
/// A `WidgetBundle` lists every widget this app offers. Real widgets
/// (streak heatmap, world clock, focus session) arrive in Checkpoint 15;
/// this placeholder exists so the extension target builds from day one.
@main
struct HorologyWidgetsBundle: WidgetBundle {
    var body: some Widget {
        PlaceholderWidget()
    }
}

/// A minimal clock widget used as scaffolding.
struct PlaceholderWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PlaceholderWidget", provider: PlaceholderProvider()) { entry in
            // `style: .time` makes the system update the text every minute
            // for free — no timeline entries needed. We reuse this trick for
            // the real world-clock widget later.
            Text(entry.date, style: .time)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("Horology")
        .description("Your whole day, one clock.")
    }
}

/// One "frame" of the widget: WidgetKit renders entries, not live views.
struct PlaceholderEntry: TimelineEntry {
    let date: Date
}

/// Tells WidgetKit what to show and when to ask again.
struct PlaceholderProvider: TimelineProvider {
    func placeholder(in context: Context) -> PlaceholderEntry {
        PlaceholderEntry(date: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (PlaceholderEntry) -> Void) {
        completion(PlaceholderEntry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PlaceholderEntry>) -> Void) {
        // `.never`: this placeholder never needs a refresh — the self-updating
        // `Text(date:style:)` above handles the ticking clock.
        completion(Timeline(entries: [PlaceholderEntry(date: .now)], policy: .never))
    }
}
