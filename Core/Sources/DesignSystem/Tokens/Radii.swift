import SwiftUI

/// Corner radii — three sizes, always with *continuous* corner curves.
///
/// "Continuous" is the subtly-smoother corner shape Apple uses on app icons
/// and system cards (the curvature eases in instead of being a quarter
/// circle). Using `RoundedRectangle(cornerRadius:style:)` with `.continuous`
/// everywhere is one of those invisible details that reads as "native".
public enum Radius {
    /// 8pt — small controls: buttons, tags, text fields.
    public static let control: CGFloat = 8
    /// 12pt — cards and tiles.
    public static let card: CGFloat = 12
    /// 16pt — sheets and large surfaces.
    public static let sheet: CGFloat = 16
}

extension View {
    /// Clips the view to a continuous-corner rounded rectangle.
    /// Prefer this over `.cornerRadius(_:)` (deprecated, non-continuous).
    public func hCornerRadius(_ radius: CGFloat) -> some View {
        clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}
