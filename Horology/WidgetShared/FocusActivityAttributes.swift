#if os(iOS)
import ActivityKit
import Foundation

/// The Live Activity contract between the app (which starts/updates it)
/// and the widget extension (which draws it in the Dynamic Island and on
/// the Lock Screen).
///
/// Everything mutable lives in `ContentState`; ActivityKit diffs states
/// and re-renders. The countdown itself uses `Text(timerInterval:)`, so
/// the ONLY updates we ever push are segment changes and pauses — the
/// ticking is free.
struct FocusActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// When the current segment ends (the countdown target).
        var endDate: Date
        /// Break segments tint blue instead of green.
        var isBreak: Bool
        var isPaused: Bool
    }
}
#endif
