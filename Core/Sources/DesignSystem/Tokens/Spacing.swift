import CoreGraphics

/// The spacing scale — the ONLY distances allowed in Horology's UI.
///
/// Why a fixed scale instead of typing numbers like `.padding(13)`?
/// Consistent rhythm is most of what makes an app feel "Apple-built".
/// When every gap is one of these ten values, screens automatically align
/// to an 8-point-ish grid and nothing looks accidentally off-by-a-little.
///
/// Usage: `.padding(Spacing.lg)` — never `.padding(16)` in a view.
public enum Spacing {
    /// 2pt — hairline gaps (icon-to-badge).
    public static let xxs: CGFloat = 2
    /// 4pt — tight gaps inside a small control.
    public static let xs: CGFloat = 4
    /// 8pt — the base grid unit; gaps between related elements.
    public static let sm: CGFloat = 8
    /// 12pt — gaps inside cards.
    public static let md: CGFloat = 12
    /// 16pt — standard screen margins and card padding.
    public static let lg: CGFloat = 16
    /// 20pt — roomy padding for hero content.
    public static let xl: CGFloat = 20
    /// 24pt — separation between sections.
    public static let xxl: CGFloat = 24
    /// 32pt — big section breaks.
    public static let xl3: CGFloat = 32
    /// 40pt — top-of-screen breathing room.
    public static let xl4: CGFloat = 40
    /// 48pt — maximum: hero spacing on large screens.
    public static let xl5: CGFloat = 48
}

/// Layout constants that are rules, not style choices.
public enum Layout {
    /// Apple's Human Interface Guidelines minimum tappable size.
    /// Every interactive element must be at least this tall AND wide.
    public static let minTouchTarget: CGFloat = 44
}
