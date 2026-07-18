import SwiftUI
import SwiftData
import EventKit
import DesignSystem
import FocusKit

/// The menu bar dropdown — Horology's Mac cockpit.
///
/// Order is deliberate: the big clock orients you, the FOCUS BLOCK is one
/// click away (the user's #1 ask: start focusing without opening any
/// window), then the next meeting, then pinned world clocks.
struct MenuBarDropdownView: View {
    @Environment(\.hPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(FocusStore.self) private var focus
    @Environment(MeetingStore.self) private var meetings
    @Environment(\.openWindow) private var openWindow

    @Query(sort: \ClockCityModel.sortOrder) private var savedClocks: [ClockCityModel]

    var body: some View {
        // TimelineView only ticks while the dropdown is OPEN — zero cost
        // the rest of the time. 1 s cadence: the session countdown shows
        // seconds here even when the label doesn't.
        TimelineView(.periodic(from: .now, by: 1)) { context in
            VStack(alignment: .leading, spacing: Spacing.lg) {
                header(now: context.date)
                Divider()
                focusBlock(now: context.date)
                Divider()
                meetingBlock(now: context.date)
                if !savedClocks.isEmpty {
                    Divider()
                    pinnedClocks(now: context.date)
                }
                Divider()
                footer
            }
            .padding(Spacing.lg)
        }
        .frame(width: 320)
        .onAppear { meetings.refresh() }
    }

    // MARK: Header

    private func header(now: Date) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            // Smoothly rolls each changing digit once a second (no jump), and
            // stays still when the user has asked to reduce motion.
            Text(now, format: Date.FormatStyle(date: .none, time: .standard))
                .font(TypeScale.timerDisplay)
                .foregroundStyle(palette.textPrimary)
                .contentTransition(.numericText())
                .animation(reduceMotion ? nil : .default, value: now)
            Text(now, format: Date.FormatStyle(date: .complete, time: .none))
                .font(TypeScale.subheadline)
                .foregroundStyle(palette.textSecondary)
        }
    }

    // MARK: Focus block — the one-tap requirement

    @ViewBuilder
    private func focusBlock(now: Date) -> some View {
        let snap = focus.snapshot(at: now)
        if snap.isActive {
            HStack(spacing: Spacing.lg) {
                HRing(
                    progress: snap.progress,
                    lineWidth: 5,
                    tint: snap.segmentKind == .work ? palette.focusGreen : palette.meetingBlue
                ) {
                    Image(systemName: snap.segmentKind == .work ? "brain.head.profile" : "cup.and.saucer")
                        .font(TypeScale.footnote)
                }
                .frame(width: Spacing.xl5, height: Spacing.xl5)

                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(Duration.seconds(max(snap.remaining, 0)).formatted(.time(pattern: .minuteSecond)))
                        .font(TypeScale.timerMedium)
                        .foregroundStyle(palette.textPrimary)
                    Text(snap.segmentKind == .work ? "Focusing" : "On a break")
                        .font(TypeScale.caption)
                        .foregroundStyle(palette.textSecondary)
                }
                Spacer()
                if snap.isPaused {
                    iconButton("play.fill", label: "Resume") { focus.resume() }
                } else {
                    iconButton("pause.fill", label: "Pause") { focus.pause() }
                }
                iconButton("stop.fill", label: "Stop") { focus.stop() }
            }
        } else {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                // THE one-tap start: a single click begins a 25-minute
                // session — no window, no configuration.
                HButton("Start Focus · 25 min", systemImage: "play.fill") {
                    focus.start(.classicPomodoro())
                }
                HStack(spacing: Spacing.sm) {
                    ForEach([15, 45, 60], id: \.self) { minutes in
                        HTag("\(minutes)m") {
                            focus.start(.single(minutes: minutes))
                        }
                    }
                    Spacer()
                }
            }
        }
    }

    // MARK: Meeting block

    @ViewBuilder
    private func meetingBlock(now: Date) -> some View {
        switch meetings.access {
        case .granted:
            if let event = meetings.nextEvent {
                HStack(spacing: Spacing.md) {
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text(event.title ?? String(localized: "Meeting"))
                            .font(TypeScale.headline)
                            .foregroundStyle(palette.textPrimary)
                            .lineLimit(1)
                        Text(countdown(to: event.startDate, now: now))
                            .font(TypeScale.footnote)
                            .foregroundStyle(palette.textSecondary)
                    }
                    Spacer()
                    if meetings.nextLink != nil {
                        HButton("Join", systemImage: "video.fill", kind: .secondary) {
                            meetings.joinNextMeeting()
                        }
                        .fixedSize()
                        .help("⌘⇧J from anywhere")
                    }
                }
            } else {
                Text("No more meetings today 🎉")
                    .font(TypeScale.subheadline)
                    .foregroundStyle(palette.textSecondary)
            }
        case .notRequested:
            HStack {
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text("See your next meeting here")
                        .font(TypeScale.subheadline)
                        .foregroundStyle(palette.textPrimary)
                    Text("Horology reads Calendar on this Mac only.")
                        .font(TypeScale.caption)
                        .foregroundStyle(palette.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                HButton("Connect", kind: .secondary) {
                    Task { await meetings.requestAccess() }
                }
                .fixedSize()
            }
        case .denied:
            Text("Calendar access is off — enable it in System Settings → Privacy.")
                .font(TypeScale.caption)
                .foregroundStyle(palette.textTertiary)
        }
    }

    // MARK: Pinned clocks (cached fields only — never the city database)

    private func pinnedClocks(now: Date) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            ForEach(savedClocks.prefix(3)) { clock in
                if let zone = TimeZone(identifier: clock.cachedTimeZoneID) {
                    HStack {
                        Text(clock.customLabel ?? clock.cachedName)
                            .font(TypeScale.subheadline)
                            .foregroundStyle(palette.textSecondary)
                        Spacer()
                        Text(now, format: Date.FormatStyle(date: .none, time: .shortened, timeZone: zone))
                            .font(TypeScale.subheadline)
                            .tickingDigits()
                            .foregroundStyle(palette.textPrimary)
                    }
                }
            }
        }
    }

    // MARK: Footer

    private var footer: some View {
        HStack {
            Button("Open Horology", systemImage: "macwindow") {
                // Restore the Dock icon / regular presentation before showing
                // the window (the app may be running as a menu-bar accessory).
                (NSApp.delegate as? AppDelegate)?.showMainWindow()
                openWindow(id: "main")
            }
            Spacer()
            Button("Quit", systemImage: "power", role: .destructive) {
                NSApp.terminate(nil)
            }
        }
        .buttonStyle(.glass)
        .controlSize(.small)
        .font(TypeScale.footnote)
    }

    // MARK: Helpers

    private func iconButton(
        _ symbol: String, label: LocalizedStringKey, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(TypeScale.headline)
                .frame(width: Spacing.xl3, height: Spacing.xl3)
                .background(palette.surfaceTertiary)
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
    }

    private func countdown(to start: Date, now: Date) -> String {
        if start <= now {
            return String(localized: "Happening now")
        }
        let minutes = Int(start.timeIntervalSince(now) / 60)
        if minutes < 60 {
            return String(localized: "in \(minutes) min")
        }
        return start.formatted(date: .omitted, time: .shortened)
    }
}
