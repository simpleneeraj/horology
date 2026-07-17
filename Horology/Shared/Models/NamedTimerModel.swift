import Foundation
import SwiftData
import FocusKit

/// A saved named timer ("Chai · 4:00"), persisted so timers survive app
/// restarts — including ones that are mid-countdown (wall-clock anchors
/// make that free).
@Model
final class NamedTimerModel {
    var timerID: UUID = UUID()
    var name: String = ""
    var durationSeconds: Int = 240
    var sortOrder: Int = 0

    // The engine state, flattened into plain columns (CloudKit-friendly).
    /// "idle" | "running" | "paused"
    var stateRaw: String = "idle"
    var endsAt: Date?
    var pausedRemainingSeconds: Int = 0

    init(name: String, durationSeconds: Int, sortOrder: Int) {
        self.name = name
        self.durationSeconds = durationSeconds
        self.sortOrder = sortOrder
    }

    /// Rebuilds the pure engine value from the stored columns.
    var engine: CountdownTimer {
        get {
            var timer = CountdownTimer(
                id: timerID,
                name: name,
                duration: TimeInterval(durationSeconds)
            )
            switch stateRaw {
            case "running":
                if let endsAt {
                    // Re-anchor: start then fast-forward to the stored end.
                    timer.start(at: endsAt.addingTimeInterval(-timer.duration))
                }
            case "paused":
                timer.start(at: .distantPast)
                timer.pause(at: .distantPast)
                timer = restoredPaused()
            default:
                break
            }
            return timer
        }
        set {
            timerID = newValue.id
            name = newValue.name
            durationSeconds = Int(newValue.duration)
            switch newValue.state {
            case .idle:
                stateRaw = "idle"
                endsAt = nil
            case .running(let end):
                stateRaw = "running"
                endsAt = end
            case .paused(let remaining):
                stateRaw = "paused"
                endsAt = nil
                pausedRemainingSeconds = Int(remaining)
            }
        }
    }

    /// Builds a paused engine with the exact stored remaining time.
    private func restoredPaused() -> CountdownTimer {
        var timer = CountdownTimer(
            id: timerID,
            name: name,
            duration: TimeInterval(durationSeconds)
        )
        // Start, then pause at the moment that leaves `pausedRemaining`.
        let anchor = Date(timeIntervalSince1970: 0)
        timer.start(at: anchor)
        timer.pause(at: anchor.addingTimeInterval(
            TimeInterval(durationSeconds - pausedRemainingSeconds)
        ))
        return timer
    }
}
