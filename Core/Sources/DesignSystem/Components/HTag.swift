import SwiftUI

/// A small capsule chip — used for duration presets ("15m", "45m"),
/// project tags, and filter pills. Tappable when given an action.
public struct HTag: View {
    @Environment(\.hPalette) private var palette

    private let title: LocalizedStringKey
    private let isSelected: Bool
    private let action: (() -> Void)?

    public init(
        _ title: LocalizedStringKey,
        isSelected: Bool = false,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        if let action {
            Button(action: action) { label }
                .buttonStyle(.plain)
        } else {
            label
        }
    }

    private var label: some View {
        Text(title)
            .font(TypeScale.subheadline.weight(.medium))
            .tickingDigits()
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.xs)
            // Chips look small, but an invisible 44pt hit area keeps them
            // comfortably tappable (HIG minimum).
            .frame(minHeight: Spacing.xl + Spacing.sm)
            .foregroundStyle(isSelected ? palette.textOnAccent : palette.textPrimary)
            .background(isSelected ? palette.accent : palette.surfaceTertiary)
            .clipShape(Capsule())
            .contentShape(Rectangle().inset(by: -Spacing.sm))
            .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

#Preview("HTag") {
    HStack(spacing: Spacing.sm) {
        HTag("15m") {}
        HTag("25m", isSelected: true) {}
        HTag("45m") {}
        HTag("Deep Work")
    }
    .padding(Spacing.lg)
}
