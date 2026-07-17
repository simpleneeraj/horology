import WidgetKit
import SwiftUI
import DesignSystem

/// Focus-session widget. While a session runs, `Text(timerInterval:)`
/// counts down BY ITSELF — the system animates it with zero timeline
/// entries from us. The app reloads widgets on every session event, so
/// this widget uses a single entry and `.never`.
struct FocusWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "FocusWidget", provider: FocusProvider()) { entry in
            FocusWidgetView(entry: entry)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("Focus Session")
        .description("The running session's countdown, or a nudge to start one.")
        .supportedFamilies([.systemSmall])
    }
}

struct FocusEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct FocusProvider: TimelineProvider {
    func placeholder(in context: Context) -> FocusEntry {
        FocusEntry(date: .now, snapshot: .preview)
    }

    func getSnapshot(in context: Context, completion: @escaping (FocusEntry) -> Void) {
        completion(FocusEntry(date: .now, snapshot: context.isPreview ? .preview : SharedStore.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FocusEntry>) -> Void) {
        var entries = [FocusEntry(date: .now, snapshot: SharedStore.load())]
        var policy = TimelineReloadPolicy.never

        // If a session is running, add one entry at its end so the widget
        // flips back to the idle look without the app's help.
        if let end = entries[0].snapshot.sessionEndDate, end > .now {
            var finished = SharedStore.load()
            finished.sessionEndDate = nil
            entries.append(FocusEntry(date: end, snapshot: finished))
            policy = .atEnd
        }
        completion(Timeline(entries: entries, policy: policy))
    }
}

struct FocusWidgetView: View {
    let entry: FocusEntry
    private let palette = HPalette()

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            if let end = entry.snapshot.sessionEndDate, end > entry.date {
                Image(systemName: entry.snapshot.sessionKind == "break" ? "cup.and.saucer.fill" : "brain.head.profile")
                    .foregroundStyle(entry.snapshot.sessionKind == "break" ? palette.meetingBlue : palette.focusGreen)
                // The self-updating countdown.
                Text(timerInterval: entry.date...end, countsDown: true)
                    .font(TypeScale.timerMedium)
                    .foregroundStyle(palette.textPrimary)
                Text(entry.snapshot.sessionKind == "break" ? "On a break" : "Focusing")
                    .font(TypeScale.caption)
                    .foregroundStyle(palette.textSecondary)
            } else {
                Image(systemName: "timer")
                    .foregroundStyle(palette.accent)
                Text("Ready to focus")
                    .font(TypeScale.headline)
                    .foregroundStyle(palette.textPrimary)
                Text("\(entry.snapshot.todayMinutes) min today")
                    .font(TypeScale.caption)
                    .foregroundStyle(palette.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.xs)
        .accessibilityElement(children: .combine)
    }
}
