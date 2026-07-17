import Foundation
import ActivityKit
import FocusKit

/// Starts, updates, and ends the focus Live Activity to mirror the
/// session engine. All updates are LOCAL (no push tokens, no server —
/// and no paid developer account needed).
@MainActor
enum LiveActivityManager {

    /// Reconciles the Live Activity with the current engine snapshot.
    /// Cheap to call after every session event.
    static func sync(with snapshot: SessionEngine.Snapshot, now: Date = .now) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        guard snapshot.isActive else {
            // Session over → dismiss immediately. The activity is looked
            // up INSIDE the task so the non-Sendable Activity object never
            // crosses an isolation boundary (Swift 6 strict concurrency).
            Task {
                await Activity<FocusActivityAttributes>.activities.first?
                    .end(nil, dismissalPolicy: .immediate)
            }
            return
        }

        let state = FocusActivityAttributes.ContentState(
            endDate: now.addingTimeInterval(max(snapshot.remaining, 0)),
            isBreak: snapshot.segmentKind != .work,
            isPaused: snapshot.isPaused
        )

        if Activity<FocusActivityAttributes>.activities.isEmpty {
            _ = try? Activity.request(
                attributes: FocusActivityAttributes(),
                content: ActivityContent(state: state, staleDate: nil)
            )
        } else {
            Task {
                await Activity<FocusActivityAttributes>.activities.first?
                    .update(ActivityContent(state: state, staleDate: nil))
            }
        }
    }
}
