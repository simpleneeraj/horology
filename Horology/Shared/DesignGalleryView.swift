import SwiftUI
import DesignSystem

/// A living catalog of every design-system component.
///
/// This screen exists for development: it proves each component renders on
/// both platforms and gives a place to eyeball spacing, colors, and Dynamic
/// Type. It stays out of the shipping tab bar but remains reachable from
/// Settings → "Design Gallery" for debugging.
struct DesignGalleryView: View {
    @Environment(\.hPalette) private var palette
    @State private var selectedDetail: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xxl) {
                HSectionHeader("Buttons")
                VStack(spacing: Spacing.md) {
                    HButton("Start Focus", systemImage: "play.fill") {}
                    HButton("Add City", kind: .secondary) {}
                    HButton("Stop Session", kind: .destructive) {}
                    HButton("Maybe Later", kind: .quiet) {}
                }
                .padding(.horizontal, Spacing.lg)

                HSectionHeader("Tags")
                HStack(spacing: Spacing.sm) {
                    HTag("15m") {}
                    HTag("25m", isSelected: true) {}
                    HTag("45m") {}
                    HTag("Deep Work")
                }
                .padding(.horizontal, Spacing.lg)

                HSectionHeader("Ring")
                HRing(progress: 0.4) {
                    VStack {
                        Text(verbatim: "14:32").font(TypeScale.timerDisplay)
                        Text("Focus").font(TypeScale.subheadline)
                            .foregroundStyle(palette.textSecondary)
                    }
                }
                .frame(width: 200, height: 200)
                .frame(maxWidth: .infinity)

                HSectionHeader("Stats")
                HStack(spacing: Spacing.md) {
                    HStatTile(value: "12 h", label: "Focused", systemImage: "brain.head.profile")
                    HStatTile(value: "9", label: "Day streak", systemImage: "flame.fill")
                }
                .padding(.horizontal, Spacing.lg)

                HSectionHeader("Heatmap")
                ScrollView(.horizontal, showsIndicators: false) {
                    HHeatmap(weeks: Self.demoWeeks) { cell in
                        selectedDetail = cell.detailText
                    }
                    .padding(.horizontal, Spacing.lg)
                }
                if let selectedDetail {
                    Text(selectedDetail)
                        .font(TypeScale.footnote)
                        .foregroundStyle(palette.textSecondary)
                        .padding(.horizontal, Spacing.lg)
                }

                HSectionHeader("Paywall rows")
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
                .padding(.horizontal, Spacing.lg)

                HSectionHeader("Empty state")
                HCard {
                    HEmptyState(
                        systemImage: "globe.asia.australia",
                        title: "No clocks yet",
                        message: "Add the cities your day revolves around.",
                        actionTitle: "Add a City"
                    ) {}
                }
                .padding(.horizontal, Spacing.lg)
            }
            .padding(.vertical, Spacing.xxl)
        }
        .background(palette.surfacePrimary)
    }

    /// Demo cells for the gallery only; real data comes from StreakKit.
    private static let demoWeeks: [[HHeatmapCell?]] = (0..<20).map { w in
        (0..<7).map { d in
            let id = w * 7 + d
            return HHeatmapCell(
                id: id,
                level: (id * 7) % 5,
                isToday: id == 137,
                showsDot: id % 11 == 0,
                isInCurrentStreak: id > 130,
                accessibilityText: "Day \(id), \((id % 5) * 30) focused minutes",
                detailText: "Day \(id) · \((id % 5) * 30)m focused"
            )
        }
    }
}

#Preview("Gallery — system") {
    DesignGalleryView()
}

#Preview("Gallery — midnight") {
    DesignGalleryView()
        .hTheme(.midnight)
        .preferredColorScheme(.dark)
}
