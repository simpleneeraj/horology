import SwiftUI

/// The type scale — every text style Horology uses.
///
/// Two rules this file enforces:
///  1. All styles map to Dynamic Type (`.largeTitle`, `.body`, …) so text
///     grows when the user increases their preferred text size. Fixed point
///     sizes would break accessibility, so none exist here.
///  2. Every numeral that *ticks* (clocks, timers, countdowns) must use
///     monospaced digits, so "11:11" is exactly as wide as "00:00" and the
///     text never jitters left-right as digits change.
public enum TypeScale {
    /// Hero display text — onboarding/paywall headlines and large empty-state
    /// glyphs. Bigger than `largeTitle`, still fully Dynamic-Type driven.
    public static let hero = Font.system(.largeTitle, design: .rounded).weight(.bold)
    /// Large screen titles ("Clocks").
    public static let largeTitle = Font.largeTitle.weight(.bold)
    /// Section-leading titles.
    public static let title = Font.title.weight(.semibold)
    /// Secondary titles.
    public static let title2 = Font.title2.weight(.semibold)
    /// Emphasized row/card headings.
    public static let headline = Font.headline
    /// Default reading text.
    public static let body = Font.body
    /// Slightly-smaller supporting text.
    public static let callout = Font.callout
    /// De-emphasized labels.
    public static let subheadline = Font.subheadline
    /// Fine print.
    public static let footnote = Font.footnote
    /// Smallest labels (axis labels, timestamps).
    public static let caption = Font.caption

    /// The big ticking time display (clock faces, session countdowns).
    /// `.rounded` softens it; `monospacedDigit()` stops the jitter.
    public static let timerDisplay = Font.system(.largeTitle, design: .rounded)
        .weight(.semibold)
        .monospacedDigit()

    /// Medium ticking digits (menu bar dropdown clock, timer rows).
    public static let timerMedium = Font.system(.title2, design: .rounded)
        .weight(.medium)
        .monospacedDigit()

    /// The terminal-style clock face and inline ticking numerals.
    public static let mono = Font.system(.body, design: .monospaced)
}

extension View {
    /// Apply to ANY text that displays changing numbers (times, counts).
    /// Keeps digit widths constant so layouts never shimmy.
    public func tickingDigits() -> some View {
        monospacedDigit()
    }
}
