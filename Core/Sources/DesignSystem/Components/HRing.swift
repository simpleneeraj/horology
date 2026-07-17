import SwiftUI

/// The progress ring — the visual heart of a focus session.
///
/// A ring fills clockwise from 12 o'clock as `progress` goes 0 → 1.
/// Whatever you pass as `center` (usually the remaining time) is shown
/// in the middle.
///
/// ```swift
/// HRing(progress: 0.4) {
///     Text("14:32").font(TypeScale.timerDisplay)
/// }
/// ```
public struct HRing<Center: View>: View {
    @Environment(\.hPalette) private var palette

    private let progress: Double
    private let lineWidth: CGFloat
    private let tint: Color?
    private let center: Center

    public init(
        progress: Double,
        lineWidth: CGFloat = 12,
        tint: Color? = nil,
        @ViewBuilder center: () -> Center
    ) {
        // Clamp so a buggy caller can never draw a broken ring.
        self.progress = min(max(progress, 0), 1)
        self.lineWidth = lineWidth
        self.tint = tint
        self.center = center()
    }

    public var body: some View {
        ZStack {
            // The faint full-circle track.
            Circle()
                .stroke(palette.surfaceTertiary, lineWidth: lineWidth)
            // The filled portion. `.trim` cuts the circle at `progress`;
            // the -90° rotation moves the start from 3 o'clock to 12.
            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    tint ?? palette.focusGreen,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            center
        }
        .padding(lineWidth / 2)
        .accessibilityElement(children: .combine)
        .accessibilityValue("\(Int(progress * 100)) percent complete")
    }
}

#Preview("HRing") {
    HRing(progress: 0.4) {
        VStack {
            Text("14:32").font(TypeScale.timerDisplay)
            Text("Focus").font(TypeScale.subheadline)
        }
    }
    .frame(width: 220, height: 220)
    .padding(Spacing.lg)
}
