import SwiftUI

/// Standard animations — the only two springs Horology uses.
///
/// A consistent motion language matters as much as consistent colors:
/// when every control answers with the same spring, the app feels like one
/// object instead of a pile of screens.
///
/// Accessibility rule: when the user enables "Reduce Motion", springs and
/// slides become quick crossfades. Always request animations through
/// `Motion.snappy(reduceMotion:)` so that rule is impossible to forget —
/// read the flag with `@Environment(\.accessibilityReduceMotion)`.
public enum Motion {
    /// For controls answering a tap: buttons, toggles, chips.
    public static func snappy(reduceMotion: Bool = false) -> Animation {
        reduceMotion ? .easeInOut(duration: 0.12) : .snappy
    }

    /// For larger transitions: cards appearing, session start/stop,
    /// face switching.
    public static func smooth(reduceMotion: Bool = false) -> Animation {
        reduceMotion ? .easeInOut(duration: 0.15) : .smooth(duration: 0.35)
    }
}
