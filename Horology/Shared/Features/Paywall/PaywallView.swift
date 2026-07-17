import SwiftUI
import StoreKit
import DesignSystem

/// The one paywall. Always presented CONTEXTUALLY — the user just tried a
/// Pro feature, and the headline names it. Never shown on first launch.
struct PaywallView: View {
    @Environment(\.hPalette) private var palette
    @Environment(ProStore.self) private var pro
    @Environment(\.dismiss) private var dismiss

    /// What the user bumped into (shapes the headline).
    let feature: ProFeature

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.xxl) {
                header

                VStack(spacing: 0) {
                    HPaywallRow(
                        systemImage: "globe",
                        title: "Unlimited clocks",
                        subtitle: "Every city your day touches."
                    )
                    HPaywallRow(
                        systemImage: "timer",
                        title: "Unlimited timers & routines",
                        subtitle: "Custom focus sequences, Flowmodoro, and more."
                    )
                    HPaywallRow(
                        systemImage: "moon.stars.fill",
                        title: "Midnight theme & all faces",
                        subtitle: "The look from the screenshots."
                    )
                    HPaywallRow(
                        systemImage: "snowflake",
                        title: "Streak freeze & repair",
                        subtitle: "Two misses a month, forgiven."
                    )
                }
                .padding(.horizontal, Spacing.lg)

                // Apple's subscription picker, restyled to our tokens. It
                // handles price display, the 7-day trial badge, purchase,
                // and family-sharing rules for us.
                SubscriptionStoreView(groupID: ProStore.subscriptionGroupID)
                    .storeButton(.visible, for: .restorePurchases)
                    .subscriptionStoreControlStyle(.prominentPicker)
                    .tint(palette.accent)
                    .frame(minHeight: 320)

                lifetimeRow

                Text("Subscriptions renew until cancelled. Manage anytime in App Store settings.")
                    .font(TypeScale.caption)
                    .foregroundStyle(palette.textTertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Spacing.lg)
            }
            .padding(.vertical, Spacing.xxl)
        }
        .background(palette.surfacePrimary)
        .onChange(of: pro.isPro) { _, unlocked in
            // The moment the purchase lands, get out of the way.
            if unlocked { dismiss() }
        }
    }

    private var header: some View {
        VStack(spacing: Spacing.sm) {
            Image(systemName: "clock.badge.checkmark")
                .font(.system(.largeTitle))
                .foregroundStyle(palette.accent)
                .accessibilityHidden(true)
            Text(headline)
                .font(TypeScale.title)
                .foregroundStyle(palette.textPrimary)
                .multilineTextAlignment(.center)
            Text("One clock for your whole day.")
                .font(TypeScale.subheadline)
                .foregroundStyle(palette.textSecondary)
        }
        .padding(.horizontal, Spacing.lg)
    }

    private var headline: LocalizedStringKey {
        switch feature {
        case .unlimitedClocks: "Keep every city in sight"
        case .unlimitedTimers: "Run all the timers you need"
        case .midnightTheme: "Unlock Midnight"
        }
    }

    @ViewBuilder
    private var lifetimeRow: some View {
        if let product = pro.lifetimeProduct {
            VStack(spacing: Spacing.xs) {
                HButton("Lifetime · \(product.displayPrice)", kind: .secondary) {
                    Task { await pro.purchaseLifetime() }
                }
                .padding(.horizontal, Spacing.lg)
                Text("Pay once, keep everything forever.")
                    .font(TypeScale.caption)
                    .foregroundStyle(palette.textTertiary)
            }
        }
    }
}
