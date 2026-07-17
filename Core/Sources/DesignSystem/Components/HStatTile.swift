import SwiftUI

/// A compact statistic tile: big value, small label, optional icon.
/// Used on the stats dashboard and in Focus Wrapped cards.
///
/// ```swift
/// HStatTile(value: "12 h", label: "Focused this week", systemImage: "flame.fill")
/// ```
public struct HStatTile: View {
    @Environment(\.hPalette) private var palette

    private let value: String
    private let label: LocalizedStringKey
    private let systemImage: String?
    private let tint: Color?

    public init(
        value: String,
        label: LocalizedStringKey,
        systemImage: String? = nil,
        tint: Color? = nil
    ) {
        self.value = value
        self.label = label
        self.systemImage = systemImage
        self.tint = tint
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(TypeScale.subheadline)
                    .foregroundStyle(tint ?? palette.accent)
            }
            Text(value)
                .font(TypeScale.title2)
                .tickingDigits()
                .foregroundStyle(palette.textPrimary)
            Text(label)
                .font(TypeScale.footnote)
                .foregroundStyle(palette.textSecondary)
        }
        .padding(Spacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.surfaceSecondary)
        .hCornerRadius(Radius.card)
        // VoiceOver reads the tile as one sentence, value first.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label))
        .accessibilityValue(value)
    }
}

#Preview("HStatTile") {
    HStack(spacing: Spacing.md) {
        HStatTile(value: "12 h", label: "Focused", systemImage: "brain.head.profile")
        HStatTile(value: "9", label: "Day streak", systemImage: "flame.fill")
    }
    .padding(Spacing.lg)
}
