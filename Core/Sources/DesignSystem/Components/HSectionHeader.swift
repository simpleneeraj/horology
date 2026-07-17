import SwiftUI

/// A section heading with an optional trailing action ("See All").
/// Using this everywhere keeps section rhythm identical across screens.
public struct HSectionHeader: View {
    @Environment(\.hPalette) private var palette

    private let title: LocalizedStringKey
    private let actionTitle: LocalizedStringKey?
    private let action: (() -> Void)?

    public init(
        _ title: LocalizedStringKey,
        actionTitle: LocalizedStringKey? = nil,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(TypeScale.title2)
                .foregroundStyle(palette.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(TypeScale.subheadline.weight(.medium))
                        .foregroundStyle(palette.accent)
                        // Small text, full-size tap area.
                        .frame(minHeight: Layout.minTouchTarget)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, Spacing.lg)
    }
}

#Preview("HSectionHeader") {
    VStack {
        HSectionHeader("World Clock", actionTitle: "Edit") {}
        HSectionHeader("Today")
    }
}
