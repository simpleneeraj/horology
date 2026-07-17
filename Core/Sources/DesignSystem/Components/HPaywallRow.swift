import SwiftUI

/// One feature row on the paywall: icon, name, one-line benefit.
///
/// The paywall lists what Pro unlocks using a column of these, so every
/// contextual paywall (4th clock, stats, sequences…) looks consistent.
public struct HPaywallRow: View {
    @Environment(\.hPalette) private var palette

    private let systemImage: String
    private let title: LocalizedStringKey
    private let subtitle: LocalizedStringKey

    public init(
        systemImage: String,
        title: LocalizedStringKey,
        subtitle: LocalizedStringKey
    ) {
        self.systemImage = systemImage
        self.title = title
        self.subtitle = subtitle
    }

    public var body: some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: systemImage)
                .font(TypeScale.title2)
                .foregroundStyle(palette.accent)
                .frame(width: Spacing.xl3)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(title)
                    .font(TypeScale.headline)
                    .foregroundStyle(palette.textPrimary)
                Text(subtitle)
                    .font(TypeScale.footnote)
                    .foregroundStyle(palette.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, Spacing.sm)
        .accessibilityElement(children: .combine)
    }
}

#Preview("HPaywallRow") {
    VStack(spacing: 0) {
        HPaywallRow(
            systemImage: "globe",
            title: "Unlimited clocks",
            subtitle: "Every city your day touches."
        )
        HPaywallRow(
            systemImage: "snowflake",
            title: "Streak freeze",
            subtitle: "Two misses a month, forgiven."
        )
    }
    .padding(Spacing.lg)
}
