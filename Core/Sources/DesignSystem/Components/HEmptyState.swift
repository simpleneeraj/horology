import SwiftUI

/// The designed empty state: icon + one line + one action.
///
/// Every list/screen in Horology must show one of these when it has no
/// content — a blank screen is never acceptable.
///
/// ```swift
/// HEmptyState(
///     systemImage: "globe.asia.australia",
///     title: "No clocks yet",
///     actionTitle: "Add a City"
/// ) { showAddCity = true }
/// ```
public struct HEmptyState: View {
    @Environment(\.hPalette) private var palette

    private let systemImage: String
    private let title: LocalizedStringKey
    private let message: LocalizedStringKey?
    private let actionTitle: LocalizedStringKey?
    private let action: (() -> Void)?

    public init(
        systemImage: String,
        title: LocalizedStringKey,
        message: LocalizedStringKey? = nil,
        actionTitle: LocalizedStringKey? = nil,
        action: (() -> Void)? = nil
    ) {
        self.systemImage = systemImage
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        VStack(spacing: Spacing.lg) {
            Image(systemName: systemImage)
                .font(.system(.largeTitle))
                .imageScale(.large)
                .foregroundStyle(palette.textTertiary)
                .accessibilityHidden(true) // decorative; the title says it all
            VStack(spacing: Spacing.xs) {
                Text(title)
                    .font(TypeScale.headline)
                    .foregroundStyle(palette.textPrimary)
                if let message {
                    Text(message)
                        .font(TypeScale.subheadline)
                        .foregroundStyle(palette.textSecondary)
                        .multilineTextAlignment(.center)
                }
            }
            if let actionTitle, let action {
                HButton(actionTitle, kind: .secondary, action: action)
                    .fixedSize()
            }
        }
        .padding(Spacing.xl3)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview("HEmptyState") {
    HEmptyState(
        systemImage: "globe.asia.australia",
        title: "No clocks yet",
        message: "Add the cities your day revolves around.",
        actionTitle: "Add a City"
    ) {}
}
