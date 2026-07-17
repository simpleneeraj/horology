import Foundation
import Observation
import EventKit
import FocusKit

/// Drives the text in the macOS menu bar — the ONLY timer in the whole
/// menu-bar surface, deliberately coalesced for the perf budget
/// (<50 MB, ~0% idle CPU):
///
///  • Idle: ticks once per minute, aligned to the minute boundary
///    (label shows "17:42" — seconds aren't displayed, so a 1 s timer
///    would be 59 wasted wakeups a minute).
///  • Focus session running: ticks once per second (label shows "24:12"
///    counting down — now the seconds ARE the content).
///
/// The dropdown UI uses SwiftUI `TimelineView`s that only run while the
/// dropdown is open, so they cost nothing when closed.
@Observable
@MainActor
final class MenuBarClock {

    private(set) var text: String = ""
    private(set) var symbolName: String = "clock"

    private let focus: FocusStore
    private let meetings: MeetingStore
    private var timer: DispatchSourceTimer?
    /// Which cadence the current timer was built for.
    private var fastMode = false

    init(focus: FocusStore, meetings: MeetingStore) {
        self.focus = focus
        self.meetings = meetings
        refresh()
    }

    /// Recomputes the label and (re)schedules the tick if the needed
    /// cadence changed.
    func refresh(now: Date = .now) {
        focus.tick(now: now)
        let snapshot = focus.snapshot(at: now)

        if snapshot.isActive {
            // "24:12" — the running countdown IS the menu bar.
            text = Duration.seconds(max(snapshot.remaining, 0))
                .formatted(.time(pattern: .minuteSecond))
            symbolName = snapshot.segmentKind == .work ? "timer" : "cup.and.saucer"
        } else if let event = meetings.nextEvent,
                  event.startDate.timeIntervalSince(now) < 45 * 60,
                  event.startDate > now {
            // "in 12m" — an imminent meeting takes over the label.
            let minutes = max(Int(event.startDate.timeIntervalSince(now) / 60), 0)
            text = String(localized: "in \(minutes)m")
            symbolName = "video"
        } else {
            text = now.formatted(date: .omitted, time: .shortened)
            symbolName = "clock"
        }

        reschedule(wantsFast: snapshot.isActive)
    }

    private func reschedule(wantsFast: Bool) {
        if timer != nil && wantsFast == fastMode { return }

        timer?.cancel()
        fastMode = wantsFast

        let source = DispatchSource.makeTimerSource(queue: .main)
        if wantsFast {
            // 1 Hz with 100 ms leeway — the OS may coalesce with other work.
            source.schedule(deadline: .now() + 1, repeating: 1, leeway: .milliseconds(100))
        } else {
            // Align to the next minute so "17:42" flips exactly on time,
            // then repeat every 60 s.
            let toNextMinute = 60 - Date.now.timeIntervalSince1970
                .truncatingRemainder(dividingBy: 60)
            source.schedule(
                deadline: .now() + toNextMinute,
                repeating: 60,
                leeway: .seconds(1)
            )
        }
        source.setEventHandler { [weak self] in
            // The timer fires on the main queue; hop into MainActor formally.
            MainActor.assumeIsolated { self?.refresh() }
        }
        source.resume()
        timer = source
    }
}
