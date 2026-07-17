import SwiftUI

/// One cell of the contribution heatmap.
///
/// The heatmap component is deliberately "dumb": it draws whatever cells
/// it is given. All the *rules* (which day earns which level, timezone
/// handling) live in StreakKit where they are unit-tested.
public struct HHeatmapCell: Identifiable, Hashable, Sendable {
    public let id: Int
    /// 0 = no activity … 4 = most intense. See `HPalette.heatmap(level:)`.
    public let level: Int
    /// Today gets a 1.5pt accent outline so the eye finds "now" instantly.
    public let isToday: Bool
    /// Undistracted (flip-to-focus) days show a subtle dot.
    public let showsDot: Bool
    /// Part of the current streak run — connected by a hairline underline.
    public let isInCurrentStreak: Bool
    /// What VoiceOver reads: "March 3, 45 focused minutes".
    public let accessibilityText: String
    /// What a tap reveals: "Tue, Mar 3 · 1h 45m · 3 sessions".
    public let detailText: String

    public init(
        id: Int,
        level: Int,
        isToday: Bool = false,
        showsDot: Bool = false,
        isInCurrentStreak: Bool = false,
        accessibilityText: String,
        detailText: String
    ) {
        self.id = id
        self.level = level
        self.isToday = isToday
        self.showsDot = showsDot
        self.isInCurrentStreak = isInCurrentStreak
        self.accessibilityText = accessibilityText
        self.detailText = detailText
    }
}

/// The GitHub-style contribution heatmap: columns are weeks, rows are
/// weekdays. Tapping a cell reports it through `onSelect` so the host
/// screen can show the day's detail.
public struct HHeatmap: View {
    @Environment(\.hPalette) private var palette

    /// Weeks, oldest first. Each inner array has up to 7 cells
    /// (nil = day outside the tracked range, drawn as empty space).
    private let weeks: [[HHeatmapCell?]]
    private let onSelect: ((HHeatmapCell) -> Void)?

    // Cell geometry. These are component-internal constants, not layout
    // decisions screens are allowed to make — which is why they live here.
    private static let cellSize: CGFloat = 12
    private static let cellGap: CGFloat = 3
    private static let cellRadius: CGFloat = 3

    public init(weeks: [[HHeatmapCell?]], onSelect: ((HHeatmapCell) -> Void)? = nil) {
        self.weeks = weeks
        self.onSelect = onSelect
    }

    public var body: some View {
        HStack(alignment: .top, spacing: Self.cellGap) {
            ForEach(Array(weeks.enumerated()), id: \.offset) { _, week in
                VStack(spacing: Self.cellGap) {
                    ForEach(Array(week.enumerated()), id: \.offset) { _, cell in
                        if let cell {
                            cellView(cell)
                        } else {
                            // Keeps the grid aligned for partial weeks.
                            Color.clear
                                .frame(width: Self.cellSize, height: Self.cellSize)
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Focus heatmap", bundle: .module))
    }

    @ViewBuilder
    private func cellView(_ cell: HHeatmapCell) -> some View {
        RoundedRectangle(cornerRadius: Self.cellRadius, style: .continuous)
            .fill(palette.heatmap(level: cell.level))
            .frame(width: Self.cellSize, height: Self.cellSize)
            .overlay {
                // Today: a 1.5pt accent outline (color is never the only
                // signal — the outline shape marks today even in grayscale).
                if cell.isToday {
                    RoundedRectangle(cornerRadius: Self.cellRadius, style: .continuous)
                        .strokeBorder(palette.accent, lineWidth: 1.5)
                }
            }
            .overlay {
                // Undistracted day: a tiny dot, readable without color.
                if cell.showsDot {
                    Circle()
                        .fill(palette.textOnAccent.opacity(0.55))
                        .frame(width: Spacing.xxs + 1, height: Spacing.xxs + 1)
                }
            }
            .overlay(alignment: .bottom) {
                // The hairline that visually connects the current streak.
                if cell.isInCurrentStreak {
                    Rectangle()
                        .fill(palette.accent)
                        .frame(height: 1)
                        .offset(y: Self.cellGap - 1)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture { onSelect?(cell) }
            .accessibilityElement()
            .accessibilityLabel(cell.accessibilityText)
            .accessibilityAddTraits(onSelect == nil ? [] : [.isButton])
    }
}

#Preview("HHeatmap") {
    // Fake data: 20 weeks of pseudo-random levels.
    let weeks: [[HHeatmapCell?]] = (0..<20).map { w in
        (0..<7).map { d in
            let id = w * 7 + d
            return HHeatmapCell(
                id: id,
                level: (id * 7) % 5,
                isToday: id == 137,
                showsDot: id % 11 == 0,
                isInCurrentStreak: id > 130,
                accessibilityText: "Day \(id), \(id % 5 * 30) focused minutes",
                detailText: "Day \(id) · \(id % 5 * 30)m"
            )
        }
    }
    ScrollView(.horizontal) {
        HHeatmap(weeks: weeks) { _ in }
            .padding(Spacing.lg)
    }
}
