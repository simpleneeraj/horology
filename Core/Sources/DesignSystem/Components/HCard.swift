import SwiftUI

/// The standard content card — a padded, rounded surface.
///
/// Every "block" of content in Horology (a world clock, a stat, a setting
/// group) sits inside one of these, so cards look identical everywhere.
///
/// ```swift
/// HCard {
///     Text("Delhi")
/// }
/// ```
public struct HCard<Content: View>: View {
    @Environment(\.hPalette) private var palette
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        content
            .padding(Spacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.surfaceSecondary)
            .hCornerRadius(Radius.card)
    }
}

#Preview("HCard") {
    VStack(spacing: Spacing.md) {
        HCard { Text("A simple card") }
        HCard {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text("Delhi").font(TypeScale.headline)
                Text("+10h 30m, tomorrow").font(TypeScale.footnote)
            }
        }
    }
    .padding(Spacing.lg)
}
