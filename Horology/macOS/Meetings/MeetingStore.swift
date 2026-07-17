import Foundation
import Observation
import EventKit
import AppKit
import TimeKit

/// Reads the user's calendar (whatever Calendar.app already has — iCloud,
/// Google, Exchange; zero account linking) and tracks the next meeting.
///
/// Permission etiquette: we NEVER prompt at launch. The dropdown shows a
/// "Connect Calendar" row, and only that explicit click triggers the
/// system permission dialog.
@Observable
@MainActor
final class MeetingStore {

    enum Access {
        case notRequested
        case granted
        case denied
    }

    private(set) var access: Access = .notRequested
    private(set) var nextEvent: EKEvent?
    private(set) var nextLink: MeetingLink?

    private let eventStore = EKEventStore()

    init() {
        // If the user granted access in a previous run, load silently.
        if EKEventStore.authorizationStatus(for: .event) == .fullAccess {
            access = .granted
            refresh()
        } else if EKEventStore.authorizationStatus(for: .event) == .denied {
            access = .denied
        }
        // Calendar database changed (new events, edits) → re-read.
        NotificationCenter.default.addObserver(
            forName: .EKEventStoreChanged,
            object: eventStore,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
    }

    /// Called by the explicit "Connect Calendar" button — the ONLY place
    /// that shows the system permission prompt.
    func requestAccess() async {
        let granted = (try? await eventStore.requestFullAccessToEvents()) ?? false
        access = granted ? .granted : .denied
        if granted { refresh() }
    }

    /// Finds the next event that hasn't ended yet (looking 48 h ahead).
    func refresh(now: Date = .now) {
        guard access == .granted else { return }
        let predicate = eventStore.predicateForEvents(
            withStart: now.addingTimeInterval(-4 * 3600),
            end: now.addingTimeInterval(48 * 3600),
            calendars: nil
        )
        let events = eventStore.events(matching: predicate)
            .filter { !$0.isAllDay && $0.endDate > now }
            .sorted { $0.startDate < $1.startDate }

        nextEvent = events.first
        nextLink = nextEvent.flatMap { event in
            MeetingURLDetector.detect(in: [
                event.url?.absoluteString,
                event.location,
                event.notes,
            ])
        }
    }

    /// ⌘⇧J and the dropdown's Join button both land here.
    func joinNextMeeting() {
        guard let nextLink else { return }
        NSWorkspace.shared.open(nextLink.url)
    }
}
